"""Create a spoiler log from an existing .archipelago multidata file.

Standard library only: nothing from this repository is required, as long as the multidata file embeds its data
package (anything generated locally does). Only if names are missing does it try to load the worlds next to this file.

    python MultidataSpoiler.py AP_12345.archipelago
    python MultidataSpoiler.py AP_12345.zip --walkthrough -o spoiler.txt

The multidata file holds the placements and the logical spheres, but not the logic rules. The walkthrough is therefore
the progression items of each sphere, not the pruned "required items only" playthrough that generation writes.
"""
from __future__ import annotations

import argparse
import enum
import io
import os
import pickle
import sys
import typing
import zipfile
import zlib

PROGRESSION = 0b001
SLOT_TYPE_GROUP = 0b10


class NetworkSlot(typing.NamedTuple):
    name: str
    game: str
    type: int
    group_members: typing.Sequence[int] = ()


class _AnyTuple(tuple):
    """Stand-in for NetUtils NamedTuples whose fields are not needed here."""
    def __new__(cls, *args: typing.Any) -> "_AnyTuple":
        return super().__new__(cls, args)


class _AnyInt(int):
    """Stand-in for NetUtils enums."""


_net_utils_classes: dict[str, type] = {
    "NetworkSlot": NetworkSlot,
    "SlotType": _AnyInt,
    "HintStatus": _AnyInt,
    "ClientStatus": _AnyInt,
    "Hint": _AnyTuple,
    "NetworkItem": _AnyTuple,
}


class _MultidataUnpickler(pickle.Unpickler):
    def find_class(self, module: str, name: str) -> type:
        if module == "builtins" and name in ("set", "frozenset"):
            return {"set": set, "frozenset": frozenset}[name]
        if module == "NetUtils" and name in _net_utils_classes:
            return _net_utils_classes[name]
        raise pickle.UnpicklingError(f"global '{module}.{name}' is forbidden")


def load_multidata(path: str) -> dict[str, typing.Any]:
    if zipfile.is_zipfile(path):
        with zipfile.ZipFile(path) as zf:
            for name in zf.namelist():
                if name.endswith(".archipelago"):
                    data = zf.read(name)
                    break
            else:
                raise ValueError(f"No .archipelago file found in {path}")
    else:
        with open(path, "rb") as f:
            data = f.read()

    if not data or data[0] > 3:
        raise ValueError(f"{path} is not a supported multidata file.")
    return _MultidataUnpickler(io.BytesIO(zlib.decompress(data[1:]))).load()


class Names:
    """Resolves item and location ids to names, per game."""

    def __init__(self, multidata: dict[str, typing.Any]) -> None:
        self.slot_info: dict[int, NetworkSlot] = multidata["slot_info"]
        self.multi = sum(not slot.type & SLOT_TYPE_GROUP for slot in self.slot_info.values()) > 1
        self.items: dict[str, dict[int, str]] = {}
        self.locations: dict[str, dict[int, str]] = {}
        self._load(multidata.get("datapackage", {}))

        games = {slot.game for slot in self.slot_info.values()}
        if any(game not in self.items or game not in self.locations for game in games):
            try:
                sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
                import worlds
                self._load(worlds.network_data_package["games"], keep_existing=True)
            except Exception as e:
                print(f"Warning: names are missing from the multidata and the worlds could not be loaded ({e}). "
                      f"Falling back to ids.", file=sys.stderr)

    def _load(self, data_package: dict[str, dict[str, typing.Any]], keep_existing: bool = False) -> None:
        for game, package in data_package.items():
            for key, target in (("item_name_to_id", self.items), ("location_name_to_id", self.locations)):
                if key in package and not (keep_existing and game in target):
                    target[game] = {code: name for name, code in package[key].items()}

    def player(self, slot: int) -> str:
        return self.slot_info[slot].name if slot in self.slot_info else f"Player {slot}"

    def _name(self, table: dict[str, dict[int, str]], kind: str, code: int, slot: int) -> str:
        game = self.slot_info[slot].game if slot in self.slot_info else ""
        name = table.get(game, {}).get(code) or table.get("Archipelago", {}).get(code) or f"Unknown {kind} (ID:{code})"
        return f"{name} ({self.player(slot)})" if self.multi else name

    def item(self, code: int, slot: int) -> str:
        return self._name(self.items, "item", code, slot)

    def location(self, code: int, slot: int) -> str:
        return self._name(self.locations, "location", code, slot)


def write_spoiler(multidata: dict[str, typing.Any], out: typing.TextIO, walkthrough: bool = False) -> None:
    names = Names(multidata)
    slot_info = names.slot_info
    locations: dict[int, dict[int, tuple[int, int, int]]] = multidata["locations"]
    players = sorted(slot for slot, info in slot_info.items() if not info.type & SLOT_TYPE_GROUP)
    groups = sorted(slot for slot, info in slot_info.items() if info.type & SLOT_TYPE_GROUP)

    def placement(slot: int, location: int) -> tuple[str, str, int]:
        item, receiver, flags = locations[slot][location]
        return names.location(location, slot), names.item(item, receiver), flags

    def sphere_placements(sphere: dict[int, typing.Iterable[int]]) -> list[tuple[str, str, int]]:
        return sorted(placement(slot, location) for slot in sorted(sphere) for location in sphere[slot]
                      if location in locations.get(slot, {}))

    out.write("Archipelago Version %s  -  Seed: %s\n\n" % (".".join(map(str, multidata["version"])),
                                                         multidata["seed_name"]))
    out.write("Created from multidata, so options, entrances and paths are not available.\n")
    out.write(f"Players:                         {len(players)}\n")
    if len(players) > 1:
        out.write(f"Total Location Count:            {sum(len(locations.get(slot, ())) for slot in players)}\n")
    out.write(f"Race Mode:                       {'Yes' if multidata.get('race_mode') else 'No'}\n")

    for slot in players:
        if len(players) > 1:
            out.write(f"\nPlayer {slot}: {names.player(slot)}\n")
        out.write(f"Game:                            {slot_info[slot].game}\n")
        out.write(f"Location Count:                  {len(locations.get(slot, ()))}\n")

    if groups:
        out.write("\n\nItem Groups:\n\n")
        out.write("\n".join(f"{names.player(slot)} ({slot_info[slot].game}): "
                            f"{', '.join(names.player(member) for member in slot_info[slot].group_members)}"
                            for slot in groups))

    starting_items = [names.item(item, slot) for slot, items in sorted(multidata.get("precollected_items", {}).items())
                      for item in items]
    if starting_items:
        out.write("\n\nStarting Items:\n\n")
        out.write("\n".join(starting_items))

    out.write("\n\nLocations:\n\n")
    out.write("\n".join(f"{location}: {item}" for slot in sorted(locations)
                        for location, item, _ in sorted(placement(slot, location) for location in locations[slot])))

    spheres: list[dict[int, set[int]]] = multidata.get("spheres", [])
    if not spheres:
        out.write("\n\nThis multidata file does not contain logical spheres.\n")
        return

    def write_spheres(title: str, progression_only: bool) -> None:
        out.write(f"\n\n{title}:\n\n")
        blocks = []
        for number, sphere in enumerate(spheres, 1):
            lines = [f"  {location}: {item}" for location, item, flags in sphere_placements(sphere)
                     if flags & PROGRESSION or not progression_only]
            if lines:
                blocks.append("%d: {\n%s\n}" % (number, "\n".join(lines)))
        out.write("\n".join(blocks))

    write_spheres("Spheres", progression_only=False)
    if walkthrough:
        write_spheres("Playthrough", progression_only=True)

    in_spheres = {(slot, location) for sphere in spheres for slot in sphere for location in sphere[slot]}
    leftover = sorted(placement(slot, location) for slot in locations for location in locations[slot]
                      if (slot, location) not in in_spheres)
    if leftover:
        out.write("\n\nLocations Outside Of Spheres:\n\n")
        out.write("\n".join(f"{location}: {item}" for location, item, _ in leftover))
    out.write("\n")


def main() -> None:
    parser = argparse.ArgumentParser(description="Create a spoiler log from an .archipelago multidata file.")
    parser.add_argument("multidata", help="Path to an .archipelago file or the generated .zip containing one.")
    parser.add_argument("-w", "--walkthrough", action="store_true",
                        help="Also write a playthrough: the progression items of every sphere.")
    parser.add_argument("-o", "--output", help="Output file. Defaults to <multidata name>_MultidataSpoiler.txt next to "
                                               "the multidata file. Use - for stdout.")
    args = parser.parse_args()

    multidata = load_multidata(args.multidata)
    if args.output == "-":
        write_spoiler(multidata, sys.stdout, args.walkthrough)
        return
    output = args.output or os.path.splitext(args.multidata)[0] + "_MultidataSpoiler.txt"
    with open(output, "w", encoding="utf-8-sig") as f:
        write_spoiler(multidata, f, args.walkthrough)
    print(f"Spoiler written to {output}")


if __name__ == "__main__":
    main()
