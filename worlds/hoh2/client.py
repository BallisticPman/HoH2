from __future__ import annotations

import asyncio
import ctypes
import html
import json
import os
import re
import sys
from collections import deque
from pathlib import Path
from typing import Any, ClassVar

import Utils
from CommonClient import (
    ClientCommandProcessor,
    CommonContext,
    get_base_parser,
    gui_enabled,
    logger,
    server_loop,
)
from NetUtils import ClientStatus

from .items import ITEM_NAME_TO_ID
from .locations import LOCATION_NAME_TO_ID

ITEM_ID_TO_NAME: dict[int, str] = {v: k for k, v in ITEM_NAME_TO_ID.items()}
LOCATION_ID_TO_NAME: dict[int, str] = {v: k for k, v in LOCATION_NAME_TO_ID.items()}

DEFAULT_STEAM_PATHS: tuple[Path, ...] = (
    Path(r"C:\Program Files (x86)\Steam\steamapps\common\Heroes of Hammerwatch 2"),
    Path(r"C:\Program Files\Steam\steamapps\common\Heroes of Hammerwatch 2"),
    Path.home() / ".local/share/Steam/steamapps/common/Heroes of Hammerwatch 2",
)

LOG_CHECK_RE = re.compile(r"\[AP_CHECK\]\s*(\d+)")
LOG_GOAL_RE = re.compile(r"\[AP_GOAL\]")
LOG_DEATH_RE = re.compile(r"\[AP_DEATH\]\s*(.*)")


VDF_PATH_RE = re.compile(r'"path"\s+"([^"]+)"', re.IGNORECASE)
HOH2_EXE_NAME = "hwr2.exe"
HOH2_STEAM_SUBPATH = Path("steamapps") / "common" / "Heroes of Hammerwatch 2"


def detect_running_hoh2_directory() -> Path | None:
    """Scan running processes for HWR2.exe and return its installation directory."""
    if sys.platform == "win32":
        try:
            from ctypes import wintypes

            th32cs_snapprocess = 0x00000002
            process_query_limited_information = 0x1000
            invalid_handle_value = ctypes.c_void_p(-1).value

            class PROCESSENTRY32W(ctypes.Structure):
                _fields_: ClassVar[list[tuple[str, Any]]] = [
                    ("dwSize", wintypes.DWORD),
                    ("cntUsage", wintypes.DWORD),
                    ("th32ProcessID", wintypes.DWORD),
                    ("th32DefaultHeapID", ctypes.POINTER(ctypes.c_ulong)),
                    ("th32ModuleID", wintypes.DWORD),
                    ("cntThreads", wintypes.DWORD),
                    ("th32ParentProcessID", wintypes.DWORD),
                    ("pcPriClassBase", ctypes.c_long),
                    ("dwFlags", wintypes.DWORD),
                    ("szExeFile", wintypes.WCHAR * 260),
                ]

            kernel32 = ctypes.WinDLL("kernel32", use_last_error=True)
            kernel32.CreateToolhelp32Snapshot.argtypes = [wintypes.DWORD, wintypes.DWORD]
            kernel32.CreateToolhelp32Snapshot.restype = wintypes.HANDLE
            kernel32.Process32FirstW.argtypes = [wintypes.HANDLE, ctypes.POINTER(PROCESSENTRY32W)]
            kernel32.Process32FirstW.restype = wintypes.BOOL
            kernel32.Process32NextW.argtypes = [wintypes.HANDLE, ctypes.POINTER(PROCESSENTRY32W)]
            kernel32.Process32NextW.restype = wintypes.BOOL
            kernel32.OpenProcess.argtypes = [wintypes.DWORD, wintypes.BOOL, wintypes.DWORD]
            kernel32.OpenProcess.restype = wintypes.HANDLE
            kernel32.QueryFullProcessImageNameW.argtypes = [
                wintypes.HANDLE,
                wintypes.DWORD,
                wintypes.LPWSTR,
                ctypes.POINTER(wintypes.DWORD),
            ]
            kernel32.QueryFullProcessImageNameW.restype = wintypes.BOOL
            kernel32.CloseHandle.argtypes = [wintypes.HANDLE]
            kernel32.CloseHandle.restype = wintypes.BOOL

            snapshot = kernel32.CreateToolhelp32Snapshot(th32cs_snapprocess, 0)
            if not snapshot or snapshot == invalid_handle_value:
                return None
            try:
                entry = PROCESSENTRY32W()
                entry.dwSize = ctypes.sizeof(PROCESSENTRY32W)
                if not kernel32.Process32FirstW(snapshot, ctypes.byref(entry)):
                    return None
                while True:
                    if entry.szExeFile.lower() == HOH2_EXE_NAME:
                        proc = kernel32.OpenProcess(process_query_limited_information, False, entry.th32ProcessID)
                        if proc:
                            try:
                                buf_len = wintypes.DWORD(1024)
                                buf = ctypes.create_unicode_buffer(buf_len.value)
                                if kernel32.QueryFullProcessImageNameW(proc, 0, buf, ctypes.byref(buf_len)):
                                    exe_path = Path(buf.value)
                                    if exe_path.parent.exists():
                                        return exe_path.parent
                            finally:
                                kernel32.CloseHandle(proc)
                    if not kernel32.Process32NextW(snapshot, ctypes.byref(entry)):
                        break
            finally:
                kernel32.CloseHandle(snapshot)
        except Exception:
            return None
    elif sys.platform.startswith("linux"):
        proc_root = Path("/proc")
        if proc_root.exists():
            for pid_dir in proc_root.iterdir():
                if not pid_dir.name.isdigit():
                    continue
                try:
                    cmdline = (pid_dir / "cmdline").read_bytes().decode("utf-8", errors="ignore")
                except OSError:
                    continue
                for arg in cmdline.split("\x00"):
                    if arg.lower().endswith(HOH2_EXE_NAME):
                        exe_path = Path(arg.replace("\\", "/"))
                        if exe_path.is_absolute() and exe_path.is_file():
                            return exe_path.parent
                        try:
                            cwd = (pid_dir / "cwd").resolve()
                            if (cwd / "HWR2.exe").is_file():
                                return cwd
                        except OSError:
                            continue
    return None


def _get_steam_root_paths() -> list[Path]:
    roots: list[Path] = []
    if sys.platform == "win32":
        try:
            import winreg

            reg_locations = (
                (winreg.HKEY_CURRENT_USER, r"Software\Valve\Steam", "SteamPath"),
                (winreg.HKEY_LOCAL_MACHINE, r"SOFTWARE\WOW6432Node\Valve\Steam", "InstallPath"),
                (winreg.HKEY_LOCAL_MACHINE, r"SOFTWARE\Valve\Steam", "InstallPath"),
            )
            for hive, subkey, value_name in reg_locations:
                try:
                    with winreg.OpenKey(hive, subkey) as key:
                        val, _ = winreg.QueryValueEx(key, value_name)
                        if isinstance(val, str) and val:
                            roots.append(Path(val))
                except OSError:
                    continue
        except Exception:
            pass
        roots.extend([Path(r"C:\Program Files (x86)\Steam"), Path(r"C:\Program Files\Steam")])
    else:
        roots.extend([Path.home() / ".local/share/Steam", Path.home() / ".steam/steam"])
    return roots


def detect_steam_library_hoh2_directory() -> Path | None:
    """Locate Heroes of Hammerwatch 2 across all Steam library folders."""
    seen: set[Path] = set()
    for steam_root in _get_steam_root_paths():
        if not steam_root.exists():
            continue
        libraries: list[Path] = [steam_root]
        vdf = steam_root / "steamapps" / "libraryfolders.vdf"
        if vdf.exists():
            try:
                content = vdf.read_text(encoding="utf-8", errors="ignore")
                for match in VDF_PATH_RE.finditer(content):
                    lib_path = Path(match.group(1).replace("\\\\", "\\"))
                    libraries.append(lib_path)
            except OSError:
                pass
        for lib in libraries:
            candidate = lib / HOH2_STEAM_SUBPATH
            if candidate in seen:
                continue
            seen.add(candidate)
            if (candidate / "HWR2.exe").is_file():
                return candidate
    return None


def detect_hoh2_directory() -> Path | None:
    env_dir = os.environ.get("HOH2_INSTALL_DIR")
    if env_dir:
        candidate = Path(env_dir)
        if candidate.exists():
            return candidate
    running_dir = detect_running_hoh2_directory()
    if running_dir is not None:
        return running_dir
    steam_dir = detect_steam_library_hoh2_directory()
    if steam_dir is not None:
        return steam_dir
    for candidate in DEFAULT_STEAM_PATHS:
        if candidate.exists():
            return candidate
    return None


def serialize_incoming_sval(payload: dict[str, Any]) -> str:
    """Serialize incoming AP state to HoH2's XML-like .sval format for direct SValue loading."""
    lines = ["<dict>"]
    lines.append(f'  <bool name="connected">{"true" if payload["connected"] else "false"}</bool>')
    lines.append(f'  <int name="item_count">{len(payload["items_received"])}</int>')
    lines.append(f'  <int name="death_link_seq">{payload["death_link_seq"]}</int>')
    slot_data = payload.get("slot_data", {})
    lines.append(f'  <int name="goal">{int(slot_data.get("goal", 0))}</int>')
    lines.append(f'  <int name="ng_plus_goal">{int(slot_data.get("ng_plus_goal", 0))}</int>')
    lines.append(
        f'  <bool name="include_celestial_ruins_dlc">'
        f'{"true" if slot_data.get("include_celestial_ruins_dlc") else "false"}</bool>'
    )
    lines.append(f'  <int name="building_unlock_mode">{int(slot_data.get("building_unlock_mode", 0))}</int>')
    lines.append(f'  <bool name="gear_sanity">{"true" if slot_data.get("gear_sanity") else "false"}</bool>')
    lines.append(
        f'  <bool name="include_shop_checks">'
        f'{"true" if slot_data.get("include_shop_checks", False) else "false"}</bool>'
    )
    lines.append(f'  <int name="shop_checks_per_zone">{int(slot_data.get("shop_checks_per_zone", 0))}</int>')
    lines.append(
        f'  <bool name="include_chest_checks">'
        f'{"true" if slot_data.get("include_chest_checks", False) else "false"}</bool>'
    )
    lines.append(f'  <int name="chest_checks_per_zone">{int(slot_data.get("chest_checks_per_zone", 0))}</int>')
    lines.append(f'  <bool name="skip_intro">{"true" if slot_data.get("skip_intro", False) else "false"}</bool>')
    lines.append(
        f'  <bool name="auto_build_buildings">'
        f'{"true" if slot_data.get("auto_build_buildings", False) else "false"}</bool>'
    )
    lines.append(
        f'  <bool name="include_accomplishments">'
        f'{"true" if slot_data.get("include_accomplishments", False) else "false"}</bool>'
    )
    lines.append(
        f'  <bool name="shuffle_potion_upgrades">'
        f'{"true" if slot_data.get("shuffle_potion_upgrades", False) else "false"}</bool>'
    )
    lines.append(
        f'  <bool name="include_level_checks">'
        f'{"true" if slot_data.get("include_level_checks", False) else "false"}</bool>'
    )
    lines.append(f'  <int name="move_speed_boost">{int(slot_data.get("move_speed_boost", 0))}</int>')
    lines.append(f'  <int name="dash_recharge_boost">{int(slot_data.get("dash_recharge_boost", 0))}</int>')
    lines.append(f'  <int name="damage_boost">{int(slot_data.get("damage_boost", 0))}</int>')
    lines.append(f'  <int name="health_boost">{int(slot_data.get("health_boost", 0))}</int>')
    lines.append(f'  <int name="attack_speed_boost">{int(slot_data.get("attack_speed_boost", 0))}</int>')
    feed_joined = "|".join(_sanitize_feed_line(line) for line in payload.get("feed_lines", []) if line.strip())
    lines.append(f'  <string name="feed">{html.escape(feed_joined, quote=True)}</string>')
    lines.append('  <array name="items">')
    for entry in payload["items_received"]:
        lines.append("    <dict>")
        lines.append(f'      <int name="index">{int(entry["index"])}</int>')
        lines.append(f'      <int name="item_id">{int(entry["item_id"])}</int>')
        lines.append("    </dict>")
    lines.append("  </array>")
    lines.append("</dict>")
    return "\n".join(lines) + "\n"


AP_CVAR_KEYS: tuple[str, ...] = (
    "ap_connected",
    "ap_goal",
    "ap_ng_plus_goal",
    "ap_dlc_enabled",
    "ap_building_mode",
    "ap_auto_build",
    "ap_skip_intro",
    "ap_gear_sanity",
    "ap_shop_checks",
    "ap_shop_checks_per_zone",
    "ap_chest_checks",
    "ap_chest_checks_per_zone",
    "ap_accomplishments",
    "ap_shuffle_potions",
    "ap_level_checks",
    "ap_boost_move_speed",
    "ap_boost_dash",
    "ap_boost_damage",
    "ap_boost_health",
    "ap_boost_attack_speed",
    "ap_death_link_seq",
    "ap_items",
    "ap_feed",
)


ANSI_ESCAPE_RE = re.compile(r"\x1b\[[0-9;]*[A-Za-z]")


def _sanitize_feed_line(text: str) -> str:
    cleaned = ANSI_ESCAPE_RE.sub("", text)
    cleaned = re.sub(r"[\x00-\x1f\x7f|<>\"\\]+", " ", cleaned).strip()
    cleaned = re.sub(r"\s+", " ", cleaned)
    return cleaned[:96]


def serialize_incoming_cvars(payload: dict[str, Any]) -> dict[str, str]:
    """Serialize incoming AP state to HoH2 cvar key/value pairs for HWR2.exe.cfg."""
    slot_data = payload.get("slot_data", {})
    items_csv = ",".join(
        f'{int(entry["index"])}:{int(entry["item_id"])}'
        for entry in payload.get("items_received", [])
    )
    feed_joined = "|".join(_sanitize_feed_line(line) for line in payload.get("feed_lines", []) if line.strip())
    return {
        "ap_connected": "true" if payload.get("connected") else "false",
        "ap_goal": str(int(slot_data.get("goal", 0))),
        "ap_ng_plus_goal": str(int(slot_data.get("ng_plus_goal", 0))),
        "ap_dlc_enabled": "true" if slot_data.get("include_celestial_ruins_dlc") else "false",
        "ap_building_mode": str(int(slot_data.get("building_unlock_mode", 0))),
        "ap_auto_build": "true" if slot_data.get("auto_build_buildings", False) else "false",
        "ap_skip_intro": "true" if slot_data.get("skip_intro", False) else "false",
        "ap_gear_sanity": "true" if slot_data.get("gear_sanity") else "false",
        "ap_shop_checks": "true" if slot_data.get("include_shop_checks", False) else "false",
        "ap_shop_checks_per_zone": str(int(slot_data.get("shop_checks_per_zone", 0))),
        "ap_chest_checks": "true" if slot_data.get("include_chest_checks", False) else "false",
        "ap_chest_checks_per_zone": str(int(slot_data.get("chest_checks_per_zone", 0))),
        "ap_accomplishments": "true" if slot_data.get("include_accomplishments", False) else "false",
        "ap_shuffle_potions": "true" if slot_data.get("shuffle_potion_upgrades", False) else "false",
        "ap_level_checks": "true" if slot_data.get("include_level_checks", False) else "false",
        "ap_boost_move_speed": str(int(slot_data.get("move_speed_boost", 0))),
        "ap_boost_dash": str(int(slot_data.get("dash_recharge_boost", 0))),
        "ap_boost_damage": str(int(slot_data.get("damage_boost", 0))),
        "ap_boost_health": str(int(slot_data.get("health_boost", 0))),
        "ap_boost_attack_speed": str(int(slot_data.get("attack_speed_boost", 0))),
        "ap_death_link_seq": str(int(payload.get("death_link_seq", 0))),
        "ap_items": items_csv if items_csv else "none",
        "ap_feed": feed_joined if feed_joined else "none",
    }


def update_hoh2_cfg(cfg_path: Path, cvars: dict[str, str]) -> None:
    """Update only ap_* cvar entries in HWR2.exe.cfg while preserving all user settings."""
    managed = set(AP_CVAR_KEYS)
    preserved_lines: list[str] = []
    if cfg_path.exists():
        for line in cfg_path.read_text(encoding="utf-8", errors="ignore").splitlines():
            stripped = line.strip()
            key = stripped.split(None, 1)[0] if stripped else ""
            if key in managed:
                continue
            preserved_lines.append(line)

    out_lines = preserved_lines + [f"{key} {cvars[key]}" for key in AP_CVAR_KEYS if key in cvars]
    tmp_path = cfg_path.with_suffix(cfg_path.suffix + ".ap.tmp")
    tmp_path.write_text("\n".join(out_lines) + "\n", encoding="utf-8")
    tmp_path.replace(cfg_path)


class HoH2CommandProcessor(ClientCommandProcessor):
    ctx: HoH2Context

    def _cmd_hoh2_dir(self, path: str = "") -> bool:
        """Set or display the Heroes of Hammerwatch 2 installation directory."""
        if not path:
            self.output(f"Current HoH2 directory: {self.ctx.hoh2_dir or 'Not set'}")
            return True
        candidate = Path(path.strip().strip('"'))
        if candidate.is_file():
            candidate = candidate.parent
        if not candidate.is_dir():
            self.output(f"Directory does not exist: {candidate}")
            return False
        self.ctx.set_hoh2_dir(candidate, manual=True)
        self.output(f"HoH2 directory set to: {candidate}")
        return True

    def _cmd_resync(self) -> bool:
        """Force a full resync of received items and checked locations with the game bridge."""
        self.ctx.syncing = True
        self.ctx.write_bridge_state()
        self.output("Resyncing Heroes of Hammerwatch 2 bridge state.")
        return True

    def _cmd_status(self) -> bool:
        """Show Heroes of Hammerwatch 2 bridge status."""
        self.output(
            f"HoH2 dir: {self.ctx.hoh2_dir or 'Not set'} | "
            f"Items received: {len(self.ctx.items_received)} | "
            f"Locations checked: {len(self.ctx.locations_checked)}"
        )
        return True


class HoH2Context(CommonContext):
    command_processor = HoH2CommandProcessor
    game = "Heroes of Hammerwatch 2"
    items_handling = 0b111  # full remote item handling

    def __init__(self, server_address: str | None, password: str | None) -> None:
        super().__init__(server_address, password)
        env_dir = os.environ.get("HOH2_INSTALL_DIR")
        self.hoh2_dir: Path | None = detect_hoh2_directory()
        self._manual_hoh2_dir: bool = bool(env_dir and Path(env_dir).is_dir())
        self.bridge_dir: Path = self._resolve_bridge_dir()
        self.slot_data: dict[str, Any] = {}
        self.syncing: bool = False
        self.death_link_seq: int = 0
        self._log_offset: int = 0
        self._local_checked: set[int] = set()
        self._local_victory: bool = False
        self._session_key: tuple[str | None, int | None] | None = None
        self._feed_lines: deque[str] = deque(maxlen=6)
        if self.hoh2_dir is not None:
            logger.info(f"Auto-detected Heroes of Hammerwatch 2 at: {self.hoh2_dir}")
        else:
            logger.info("Waiting for HWR2.exe to launch (will auto-attach when detected)...")

    def _resolve_bridge_dir(self) -> Path:
        if self.hoh2_dir is not None:
            unpacked_mod_dir = self.hoh2_dir / "mods" / "hoh2_archipelago"
            if (unpacked_mod_dir / "info.xml").is_file():
                return unpacked_mod_dir / "ap_bridge"
        return Path(Utils.user_path("hoh2_ap_bridge"))

    def set_hoh2_dir(self, path: Path, manual: bool = False) -> None:
        if manual:
            self._manual_hoh2_dir = True
        self.hoh2_dir = path
        self.bridge_dir = self._resolve_bridge_dir()
        self._log_offset = 0
        self.write_bridge_state()

    async def server_auth(self, password_requested: bool = False) -> None:
        if password_requested and not self.password:
            await super().server_auth(password_requested)
        await self.get_username()
        await self.send_connect()

    def _reset_session_progress(self) -> None:
        self._local_checked.clear()
        self._local_victory = False
        self.death_link_seq = 0
        if self.hoh2_dir is not None:
            log_file = self.hoh2_dir / "HWR2.exe.log"
            if log_file.exists():
                try:
                    self._log_offset = log_file.stat().st_size
                except OSError:
                    self._log_offset = 0

    def _push_feed(self, message: str) -> None:
        cleaned = _sanitize_feed_line(message)
        if cleaned:
            self._feed_lines.append(cleaned)

    def on_print_json(self, args: dict[str, Any]) -> None:
        super().on_print_json(args)
        try:
            text = self.jsontotextparser(args.get("data", []))
            if isinstance(text, str) and text.strip():
                self._push_feed(text)
                self.write_bridge_state()
        except Exception:
            pass

    def on_package(self, cmd: str, args: dict[str, Any]) -> None:
        if cmd == "Connected":
            new_key = (self.seed_name, args.get("slot", self.slot))
            if self._session_key is not None and new_key != self._session_key:
                self._reset_session_progress()
                self._feed_lines.clear()
            self._session_key = new_key
            self.slot_data = args.get("slot_data", {})
            if self.slot_data.get("death_link"):
                Utils.async_start(self.update_death_link(True))
            self._push_feed(f"Connected as {self.auth or 'Player'}")
            self.write_bridge_state()
        elif cmd in {"ReceivedItems", "RoomUpdate"}:
            self.write_bridge_state()

    def on_deathlink(self, data: dict[str, Any]) -> None:
        super().on_deathlink(data)
        self.death_link_seq += 1
        source = str(data.get("source", "Ally"))
        cause = str(data.get("cause", "died"))
        self._push_feed(f"DeathLink: {source} {cause}")
        self.write_bridge_state()

    def build_incoming_payload(self) -> dict[str, Any]:
        return {
            "connected": self.server is not None and not self.server.socket.closed,
            "slot_name": self.auth or "",
            "seed_name": self.seed_name or "",
            "slot_data": self.slot_data,
            "death_link_seq": self.death_link_seq,
            "checked_locations": sorted(self.checked_locations),
            "feed_lines": list(self._feed_lines),
            "items_received": [
                {
                    "index": idx,
                    "item_id": net_item.item,
                    "item_name": ITEM_ID_TO_NAME.get(net_item.item, str(net_item.item)),
                    "player": net_item.player,
                }
                for idx, net_item in enumerate(self.items_received)
            ],
        }

    def write_bridge_state(self) -> None:
        try:
            self.bridge_dir.mkdir(parents=True, exist_ok=True)
            payload = self.build_incoming_payload()

            json_tmp = self.bridge_dir / "ap_incoming.json.tmp"
            json_dest = self.bridge_dir / "ap_incoming.json"
            json_tmp.write_text(json.dumps(payload, indent=2), encoding="utf-8")
            json_tmp.replace(json_dest)

            sval_tmp = self.bridge_dir / "ap_incoming.sval.tmp"
            sval_dest = self.bridge_dir / "ap_incoming.sval"
            sval_tmp.write_text(serialize_incoming_sval(payload), encoding="utf-8")
            sval_tmp.replace(sval_dest)

            if self.hoh2_dir is not None:
                update_hoh2_cfg(self.hoh2_dir / "HWR2.exe.cfg", serialize_incoming_cvars(payload))
        except OSError as exc:
            logger.warning(f"Failed to write HoH2 bridge state: {exc}")

    def poll_outgoing_bridge(self) -> tuple[set[int], bool, str | None]:
        """Read outgoing checks/goal/deaths from ap_outgoing.json and HWR2.exe.log."""
        new_checks: set[int] = set()
        victory = self._local_victory
        death_reason: str | None = None

        outgoing_json = self.bridge_dir / "ap_outgoing.json"
        if outgoing_json.exists():
            try:
                data = json.loads(outgoing_json.read_text(encoding="utf-8"))
                for loc_id in data.get("checked_locations", []):
                    if isinstance(loc_id, int) and loc_id in LOCATION_ID_TO_NAME:
                        new_checks.add(loc_id)
                if data.get("goal_completed"):
                    victory = True
            except (OSError, json.JSONDecodeError):
                pass

        if self.hoh2_dir is not None:
            log_file = self.hoh2_dir / "HWR2.exe.log"
            if log_file.exists():
                try:
                    size = log_file.stat().st_size
                    if size < self._log_offset:
                        self._log_offset = 0
                    with open(log_file, "r", encoding="utf-8", errors="replace") as fh:
                        fh.seek(self._log_offset)
                        chunk = fh.read()
                        self._log_offset = fh.tell()
                    for line in chunk.splitlines():
                        check_match = LOG_CHECK_RE.search(line)
                        if check_match:
                            loc_id = int(check_match.group(1))
                            if loc_id in LOCATION_ID_TO_NAME:
                                new_checks.add(loc_id)
                        if LOG_GOAL_RE.search(line):
                            victory = True
                        death_match = LOG_DEATH_RE.search(line)
                        if death_match:
                            death_reason = death_match.group(1).strip() or "Died in Heroes of Hammerwatch 2"
                except OSError:
                    pass

        self._local_checked |= new_checks
        self._local_victory = victory
        return set(self._local_checked), victory, death_reason

    def run_gui(self) -> None:
        from kvui import GameManager

        class HoH2Manager(GameManager):
            logging_pairs: ClassVar[list[tuple[str, str]]] = [("Client", "Archipelago")]
            base_title = "Archipelago Heroes of Hammerwatch 2 Client"

        self.ui = HoH2Manager(self)
        self.ui_task = asyncio.create_task(self.ui.async_run(), name="UI")


async def game_watcher(ctx: HoH2Context) -> None:
    scan_counter = 0
    while not ctx.exit_event.is_set():
        scan_counter += 1
        if scan_counter >= 4:
            scan_counter = 0
            if not ctx._manual_hoh2_dir:
                detected = detect_running_hoh2_directory()
                if detected is None and ctx.hoh2_dir is None:
                    detected = detect_hoh2_directory()
                if detected is not None and detected != ctx.hoh2_dir:
                    ctx.set_hoh2_dir(detected)
                    logger.info(f"Auto-attached to Heroes of Hammerwatch 2 at: {detected}")

        if ctx.server is not None and ctx.slot is not None:
            if ctx.syncing:
                sync_msgs: list[dict[str, Any]] = [{"cmd": "Sync"}]
                if ctx.locations_checked:
                    sync_msgs.append({"cmd": "LocationChecks", "locations": sorted(ctx.locations_checked)})
                await ctx.send_msgs(sync_msgs)
                ctx.syncing = False

            checked, victory, death_reason = ctx.poll_outgoing_bridge()
            unsent = sorted(checked - ctx.checked_locations)
            if unsent:
                ctx.locations_checked |= set(unsent)
                await ctx.send_msgs([{"cmd": "LocationChecks", "locations": unsent}])

            if victory and not ctx.finished_game:
                await ctx.send_msgs([{"cmd": "StatusUpdate", "status": ClientStatus.CLIENT_GOAL}])
                ctx.finished_game = True

            if death_reason and ctx.slot_data.get("death_link"):
                await ctx.send_death(death_reason)

        await asyncio.sleep(0.5)


def launch_client(*args: str) -> None:
    Utils.init_logging("HoH2Client", exception_logger="Client")

    async def main(parsed_args: Any) -> None:
        ctx = HoH2Context(parsed_args.connect, parsed_args.password)
        ctx.server_task = asyncio.create_task(server_loop(ctx), name="server loop")
        if gui_enabled:
            ctx.run_gui()
        ctx.run_cli()
        watcher_task = asyncio.create_task(game_watcher(ctx), name="HoH2GameWatcher")
        await ctx.exit_event.wait()
        await ctx.shutdown()
        watcher_task.cancel()

    parser = get_base_parser(description="Heroes of Hammerwatch 2 Archipelago Client")
    parsed_args, _ = parser.parse_known_args(args)
    asyncio.run(main(parsed_args))
