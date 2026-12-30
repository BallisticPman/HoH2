from __future__ import annotations

import asyncio
import json
import os
import re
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


def detect_hoh2_directory() -> Path | None:
    env_dir = os.environ.get("HOH2_INSTALL_DIR")
    if env_dir:
        candidate = Path(env_dir)
        if candidate.exists():
            return candidate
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
    lines.append('  <array name="items">')
    for entry in payload["items_received"]:
        lines.append("    <dict>")
        lines.append(f'      <int name="index">{int(entry["index"])}</int>')
        lines.append(f'      <int name="item_id">{int(entry["item_id"])}</int>')
        lines.append("    </dict>")
    lines.append("  </array>")
    lines.append("</dict>")
    return "\n".join(lines) + "\n"


class HoH2CommandProcessor(ClientCommandProcessor):
    ctx: HoH2Context

    def _cmd_hoh2_dir(self, path: str = "") -> bool:
        """Set or display the Heroes of Hammerwatch 2 installation directory."""
        if not path:
            self.output(f"Current HoH2 directory: {self.ctx.hoh2_dir or 'Not set'}")
            return True
        candidate = Path(path.strip().strip('"'))
        if not candidate.exists():
            self.output(f"Directory does not exist: {candidate}")
            return False
        self.ctx.set_hoh2_dir(candidate)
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
        self.hoh2_dir: Path | None = detect_hoh2_directory()
        self.bridge_dir: Path = self._resolve_bridge_dir()
        self.slot_data: dict[str, Any] = {}
        self.syncing: bool = False
        self.death_link_seq: int = 0
        self._log_offset: int = 0
        self._local_checked: set[int] = set()
        self._local_victory: bool = False
        self._session_key: tuple[str | None, int | None] | None = None

    def _resolve_bridge_dir(self) -> Path:
        if self.hoh2_dir is not None:
            return self.hoh2_dir / "mods" / "hoh2_archipelago" / "ap_bridge"
        return Path(Utils.user_path("hoh2_ap_bridge"))

    def set_hoh2_dir(self, path: Path) -> None:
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

    def on_package(self, cmd: str, args: dict[str, Any]) -> None:
        if cmd == "Connected":
            new_key = (self.seed_name, args.get("slot", self.slot))
            if self._session_key is not None and new_key != self._session_key:
                self._reset_session_progress()
            self._session_key = new_key
            self.slot_data = args.get("slot_data", {})
            if self.slot_data.get("death_link"):
                Utils.async_start(self.update_death_link(True))
            self.write_bridge_state()
        elif cmd in {"ReceivedItems", "RoomUpdate"}:
            self.write_bridge_state()

    def on_deathlink(self, data: dict[str, Any]) -> None:
        super().on_deathlink(data)
        self.death_link_seq += 1
        self.write_bridge_state()

    def build_incoming_payload(self) -> dict[str, Any]:
        return {
            "connected": self.server is not None and not self.server.socket.closed,
            "slot_name": self.auth or "",
            "seed_name": self.seed_name or "",
            "slot_data": self.slot_data,
            "death_link_seq": self.death_link_seq,
            "checked_locations": sorted(self.checked_locations),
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
    while not ctx.exit_event.is_set():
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
