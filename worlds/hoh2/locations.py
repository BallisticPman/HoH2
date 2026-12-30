from __future__ import annotations

from typing import TYPE_CHECKING

from BaseClasses import ItemClassification, Location

from . import items

if TYPE_CHECKING:
    from .world import HoH2World

BASE_LOCATION_ID = 260000

LOCATION_NAME_TO_ID: dict[str, int] = {
    # Town / Intro
    "Rescue Townsfolk (Intro)": BASE_LOCATION_ID + 1,
    # Act 1 - Forest & Dark Caves
    "Forest - Level 1 Clear": BASE_LOCATION_ID + 10,
    "Forest - Level 2 Clear": BASE_LOCATION_ID + 11,
    "Dark Caves - Level 1 Clear": BASE_LOCATION_ID + 12,
    "Dark Caves - Level 2 Clear": BASE_LOCATION_ID + 13,
    "Boss: Totem Pole": BASE_LOCATION_ID + 14,
    # Act 2 - Temple & Crypt
    "Forest - Level 3 Clear": BASE_LOCATION_ID + 20,
    "Temple - Level 1 Clear": BASE_LOCATION_ID + 21,
    "Crypt - Level 1 Clear": BASE_LOCATION_ID + 22,
    "Crypt - Level 2 Clear": BASE_LOCATION_ID + 23,
    "Boss: Shadow Face": BASE_LOCATION_ID + 24,
    # Act 3 - Dungeon
    "Dungeon - Level 1 Clear": BASE_LOCATION_ID + 30,
    "Dungeon - Level 2 Clear": BASE_LOCATION_ID + 31,
    "Boss: Arista": BASE_LOCATION_ID + 32,
    # Act 4 - Barracks
    "Barracks - Level 1 Clear": BASE_LOCATION_ID + 40,
    "Barracks - Level 2 Clear": BASE_LOCATION_ID + 41,
    "Boss: Harbingers of Dread": BASE_LOCATION_ID + 42,
    # Act 5 - Courts
    "Courts - Level 1 Clear": BASE_LOCATION_ID + 50,
    "Courts - Level 2 Clear": BASE_LOCATION_ID + 51,
    "Boss: Serpents of Demise": BASE_LOCATION_ID + 52,
    # Act 6 - Dark Halls
    "Dark Halls - Level 1 Clear": BASE_LOCATION_ID + 60,
    "Boss: Avatar": BASE_LOCATION_ID + 61,
    # NPC & Class Rescues
    "Rescue Blacksmith": BASE_LOCATION_ID + 101,
    "Rescue Dyer": BASE_LOCATION_ID + 102,
    "Rescue Rogue": BASE_LOCATION_ID + 103,
    "Rescue Warlock": BASE_LOCATION_ID + 104,
    "Rescue Architect": BASE_LOCATION_ID + 105,
    "Rescue Librarian": BASE_LOCATION_ID + 106,
    "Rescue Sorcerer": BASE_LOCATION_ID + 107,
    "Rescue Enchanter": BASE_LOCATION_ID + 108,
    # Town Building Upgrades
    "Build Guild Hall Tier 1": BASE_LOCATION_ID + 201,
    "Build Guild Hall Tier 2": BASE_LOCATION_ID + 202,
    "Build Guild Hall Tier 3": BASE_LOCATION_ID + 203,
    "Build Guild Hall Tier 4": BASE_LOCATION_ID + 204,
    "Build Guild Hall Tier 5": BASE_LOCATION_ID + 205,
    "Build Blacksmith Tier 1": BASE_LOCATION_ID + 206,
    "Build Blacksmith Tier 2": BASE_LOCATION_ID + 207,
    "Build Blacksmith Tier 3": BASE_LOCATION_ID + 208,
    "Build Blacksmith Tier 4": BASE_LOCATION_ID + 209,
    "Build Magic Shop Tier 1": BASE_LOCATION_ID + 210,
    "Build Magic Shop Tier 2": BASE_LOCATION_ID + 211,
    "Build Magic Shop Tier 3": BASE_LOCATION_ID + 212,
    "Build Chapel Tier 1": BASE_LOCATION_ID + 213,
    "Build Chapel Tier 2": BASE_LOCATION_ID + 214,
    "Build Chapel Tier 3": BASE_LOCATION_ID + 215,
    "Build Training Grounds Tier 1": BASE_LOCATION_ID + 216,
    "Build Training Grounds Tier 2": BASE_LOCATION_ID + 217,
    "Build General Store Tier 1": BASE_LOCATION_ID + 218,
    "Build Hunters Cabin Tier 1": BASE_LOCATION_ID + 219,
    "Build Tavern Tier 1": BASE_LOCATION_ID + 220,
    "Build Trading Post Tier 1": BASE_LOCATION_ID + 221,
    "Build Apothecary Tier 1": BASE_LOCATION_ID + 222,
    "Build Architect Tier 1": BASE_LOCATION_ID + 223,
    "Build Library Tier 1": BASE_LOCATION_ID + 224,
    "Build Tailor Tier 1": BASE_LOCATION_ID + 225,
    "Build Enchanter Tier 1": BASE_LOCATION_ID + 226,
    # Side Map Missions
    "Side Mission: Spider Caves - Spider Queen": BASE_LOCATION_ID + 301,
    "Side Mission: Bandit Keep - Bandit Lord": BASE_LOCATION_ID + 302,
    "Side Mission: Ghostly Crypt - Wraith": BASE_LOCATION_ID + 303,
    # Celestial Ruins DLC
    "DLC: Trial of Valor - Spirit of Valor": BASE_LOCATION_ID + 401,
    "DLC: Trial of the Arcane - Spirit of the Arcane": BASE_LOCATION_ID + 402,
    "DLC: Trial of the Hunt - Spirit of the Hunt": BASE_LOCATION_ID + 403,
    "DLC: Trial of Avarice - Spirit of Avarice": BASE_LOCATION_ID + 404,
    "DLC: Trial of Benevolence - Spirit of Benevolence": BASE_LOCATION_ID + 405,
    "DLC: Unlock Priest Class": BASE_LOCATION_ID + 406,
    # Gear Sanity (8 equipment slots x 3 NG+0 rarities: Common, Uncommon, Rare)
    "Gear: Main Hand (Common)": BASE_LOCATION_ID + 501,
    "Gear: Main Hand (Uncommon)": BASE_LOCATION_ID + 502,
    "Gear: Main Hand (Rare)": BASE_LOCATION_ID + 503,
    "Gear: Off Hand (Common)": BASE_LOCATION_ID + 504,
    "Gear: Off Hand (Uncommon)": BASE_LOCATION_ID + 505,
    "Gear: Off Hand (Rare)": BASE_LOCATION_ID + 506,
    "Gear: Two-Handed (Common)": BASE_LOCATION_ID + 507,
    "Gear: Two-Handed (Uncommon)": BASE_LOCATION_ID + 508,
    "Gear: Two-Handed (Rare)": BASE_LOCATION_ID + 509,
    "Gear: Head (Common)": BASE_LOCATION_ID + 510,
    "Gear: Head (Uncommon)": BASE_LOCATION_ID + 511,
    "Gear: Head (Rare)": BASE_LOCATION_ID + 512,
    "Gear: Chest (Common)": BASE_LOCATION_ID + 513,
    "Gear: Chest (Uncommon)": BASE_LOCATION_ID + 514,
    "Gear: Chest (Rare)": BASE_LOCATION_ID + 515,
    "Gear: Feet (Common)": BASE_LOCATION_ID + 516,
    "Gear: Feet (Uncommon)": BASE_LOCATION_ID + 517,
    "Gear: Feet (Rare)": BASE_LOCATION_ID + 518,
    "Gear: Hands (Common)": BASE_LOCATION_ID + 519,
    "Gear: Hands (Uncommon)": BASE_LOCATION_ID + 520,
    "Gear: Hands (Rare)": BASE_LOCATION_ID + 521,
    "Gear: Back (Common)": BASE_LOCATION_ID + 522,
    "Gear: Back (Uncommon)": BASE_LOCATION_ID + 523,
    "Gear: Back (Rare)": BASE_LOCATION_ID + 524,
    # Floor Shop / Trader Checks (6 Dark Citadel zones x up to 20 items each: 260600-260719)
    **{
        f"Act {zone} Shop Item {slot}": BASE_LOCATION_ID + 600 + ((zone - 1) * 20) + (slot - 1)
        for zone in range(1, 7)
        for slot in range(1, 21)
    },
    # Dungeon Chest Checks replacing trinket drops (6 Dark Citadel zones x up to 20 drops each: 260800-260919)
    **{
        f"Act {zone} Chest Drop {slot}": BASE_LOCATION_ID + 800 + ((zone - 1) * 20) + (slot - 1)
        for zone in range(1, 7)
        for slot in range(1, 21)
    },
}

MAX_ZONE_CHECKS = 20

ACT_REGION_NAMES: tuple[str, ...] = (
    "Act 1 - Forest & Dark Caves",
    "Act 2 - Temple & Crypt",
    "Act 3 - Dungeon",
    "Act 4 - Barracks",
    "Act 5 - Courts",
    "Act 6 - Dark Halls",
)

SHOP_CHECK_LOCATIONS: tuple[str, ...] = tuple(
    f"Act {zone} Shop Item {slot}" for zone in range(1, 7) for slot in range(1, MAX_ZONE_CHECKS + 1)
)

CHEST_CHECK_LOCATIONS: tuple[str, ...] = tuple(
    f"Act {zone} Chest Drop {slot}" for zone in range(1, 7) for slot in range(1, MAX_ZONE_CHECKS + 1)
)

CELESTIAL_RUINS_DLC_LOCATIONS: tuple[str, ...] = (
    "DLC: Trial of Valor - Spirit of Valor",
    "DLC: Trial of the Arcane - Spirit of the Arcane",
    "DLC: Trial of the Hunt - Spirit of the Hunt",
    "DLC: Trial of Avarice - Spirit of Avarice",
    "DLC: Trial of Benevolence - Spirit of Benevolence",
    "DLC: Unlock Priest Class",
)

BUILDING_LOCATIONS: tuple[str, ...] = (
    "Build Guild Hall Tier 1",
    "Build Guild Hall Tier 2",
    "Build Guild Hall Tier 3",
    "Build Guild Hall Tier 4",
    "Build Guild Hall Tier 5",
    "Build Blacksmith Tier 1",
    "Build Blacksmith Tier 2",
    "Build Blacksmith Tier 3",
    "Build Blacksmith Tier 4",
    "Build Magic Shop Tier 1",
    "Build Magic Shop Tier 2",
    "Build Magic Shop Tier 3",
    "Build Chapel Tier 1",
    "Build Chapel Tier 2",
    "Build Chapel Tier 3",
    "Build Training Grounds Tier 1",
    "Build Training Grounds Tier 2",
    "Build General Store Tier 1",
    "Build Hunters Cabin Tier 1",
    "Build Tavern Tier 1",
    "Build Trading Post Tier 1",
    "Build Apothecary Tier 1",
    "Build Architect Tier 1",
    "Build Library Tier 1",
    "Build Tailor Tier 1",
    "Build Enchanter Tier 1",
)

SIDE_MISSION_LOCATIONS: tuple[str, ...] = (
    "Side Mission: Spider Caves - Spider Queen",
    "Side Mission: Bandit Keep - Bandit Lord",
    "Side Mission: Ghostly Crypt - Wraith",
)

GEAR_SANITY_COMMON_LOCATIONS: tuple[str, ...] = (
    "Gear: Main Hand (Common)",
    "Gear: Off Hand (Common)",
    "Gear: Two-Handed (Common)",
    "Gear: Head (Common)",
    "Gear: Chest (Common)",
    "Gear: Feet (Common)",
    "Gear: Hands (Common)",
    "Gear: Back (Common)",
)

GEAR_SANITY_UNCOMMON_LOCATIONS: tuple[str, ...] = (
    "Gear: Main Hand (Uncommon)",
    "Gear: Off Hand (Uncommon)",
    "Gear: Two-Handed (Uncommon)",
    "Gear: Head (Uncommon)",
    "Gear: Chest (Uncommon)",
    "Gear: Feet (Uncommon)",
    "Gear: Hands (Uncommon)",
    "Gear: Back (Uncommon)",
)

GEAR_SANITY_RARE_LOCATIONS: tuple[str, ...] = (
    "Gear: Main Hand (Rare)",
    "Gear: Off Hand (Rare)",
    "Gear: Two-Handed (Rare)",
    "Gear: Head (Rare)",
    "Gear: Chest (Rare)",
    "Gear: Feet (Rare)",
    "Gear: Hands (Rare)",
    "Gear: Back (Rare)",
)

GEAR_SANITY_LOCATIONS: tuple[str, ...] = (
    *GEAR_SANITY_COMMON_LOCATIONS,
    *GEAR_SANITY_UNCOMMON_LOCATIONS,
    *GEAR_SANITY_RARE_LOCATIONS,
)

LOCATION_NAME_GROUPS: dict[str, set[str]] = {
    "Bosses": {
        "Boss: Totem Pole",
        "Boss: Shadow Face",
        "Boss: Arista",
        "Boss: Harbingers of Dread",
        "Boss: Serpents of Demise",
        "Boss: Avatar",
    },
    "NPC Rescues": {
        "Rescue Blacksmith",
        "Rescue Dyer",
        "Rescue Rogue",
        "Rescue Warlock",
        "Rescue Architect",
        "Rescue Librarian",
        "Rescue Sorcerer",
        "Rescue Enchanter",
    },
    "Building Upgrades": set(BUILDING_LOCATIONS),
    "Side Missions": set(SIDE_MISSION_LOCATIONS),
    "Celestial Ruins DLC": set(CELESTIAL_RUINS_DLC_LOCATIONS),
    "Gear Sanity": set(GEAR_SANITY_LOCATIONS),
    "Floor Shops": set(SHOP_CHECK_LOCATIONS),
    "Dungeon Chests": set(CHEST_CHECK_LOCATIONS),
}


class HoH2Location(Location):
    game = "Heroes of Hammerwatch 2"


def get_location_names_with_ids(location_names: list[str] | tuple[str, ...]) -> dict[str, int | None]:
    return {name: LOCATION_NAME_TO_ID[name] for name in location_names}


def create_all_locations(world: HoH2World) -> None:
    create_regular_locations(world)
    create_events(world)


def create_regular_locations(world: HoH2World) -> None:
    town = world.get_region("Town")
    act1 = world.get_region("Act 1 - Forest & Dark Caves")
    act2 = world.get_region("Act 2 - Temple & Crypt")
    act3 = world.get_region("Act 3 - Dungeon")
    act4 = world.get_region("Act 4 - Barracks")
    act5 = world.get_region("Act 5 - Courts")
    act6 = world.get_region("Act 6 - Dark Halls")
    celestial = world.get_region("Celestial Ruins")

    town.add_locations(get_location_names_with_ids(["Rescue Townsfolk (Intro)"]), HoH2Location)

    act1.add_locations(
        get_location_names_with_ids(
            [
                "Forest - Level 1 Clear",
                "Forest - Level 2 Clear",
                "Dark Caves - Level 1 Clear",
                "Dark Caves - Level 2 Clear",
                "Boss: Totem Pole",
            ]
        ),
        HoH2Location,
    )
    act2.add_locations(
        get_location_names_with_ids(
            [
                "Forest - Level 3 Clear",
                "Temple - Level 1 Clear",
                "Crypt - Level 1 Clear",
                "Crypt - Level 2 Clear",
                "Boss: Shadow Face",
            ]
        ),
        HoH2Location,
    )
    act3.add_locations(
        get_location_names_with_ids(
            [
                "Dungeon - Level 1 Clear",
                "Dungeon - Level 2 Clear",
                "Boss: Arista",
            ]
        ),
        HoH2Location,
    )
    act4.add_locations(
        get_location_names_with_ids(
            [
                "Barracks - Level 1 Clear",
                "Barracks - Level 2 Clear",
                "Boss: Harbingers of Dread",
            ]
        ),
        HoH2Location,
    )
    act5.add_locations(
        get_location_names_with_ids(
            [
                "Courts - Level 1 Clear",
                "Courts - Level 2 Clear",
                "Boss: Serpents of Demise",
            ]
        ),
        HoH2Location,
    )
    act6.add_locations(
        get_location_names_with_ids(
            [
                "Dark Halls - Level 1 Clear",
                "Boss: Avatar",
            ]
        ),
        HoH2Location,
    )

    if world.options.include_npc_rescues:
        act1.add_locations(
            get_location_names_with_ids(["Rescue Blacksmith", "Rescue Dyer", "Rescue Rogue"]),
            HoH2Location,
        )
        act2.add_locations(
            get_location_names_with_ids(["Rescue Warlock", "Rescue Architect"]),
            HoH2Location,
        )
        act3.add_locations(get_location_names_with_ids(["Rescue Librarian"]), HoH2Location)
        act4.add_locations(get_location_names_with_ids(["Rescue Sorcerer"]), HoH2Location)
        act5.add_locations(get_location_names_with_ids(["Rescue Enchanter"]), HoH2Location)

    if world.options.include_building_upgrades:
        town.add_locations(get_location_names_with_ids(BUILDING_LOCATIONS), HoH2Location)

    if world.options.include_side_missions:
        side_missions = world.get_region("Side Missions")
        side_missions.add_locations(get_location_names_with_ids(SIDE_MISSION_LOCATIONS), HoH2Location)

    if world.options.gear_sanity:
        act1.add_locations(get_location_names_with_ids(GEAR_SANITY_COMMON_LOCATIONS), HoH2Location)
        act2.add_locations(get_location_names_with_ids(GEAR_SANITY_UNCOMMON_LOCATIONS), HoH2Location)
        act3.add_locations(get_location_names_with_ids(GEAR_SANITY_RARE_LOCATIONS), HoH2Location)

    act_regions = (act1, act2, act3, act4, act5, act6)
    if world.options.include_shop_checks:
        shop_count = int(world.options.shop_checks_per_zone)
        for zone_idx, region in enumerate(act_regions, start=1):
            zone_shop_locs = [f"Act {zone_idx} Shop Item {slot}" for slot in range(1, shop_count + 1)]
            region.add_locations(get_location_names_with_ids(zone_shop_locs), HoH2Location)

    if world.options.include_chest_checks:
        chest_count = int(world.options.chest_checks_per_zone)
        for zone_idx, region in enumerate(act_regions, start=1):
            zone_chest_locs = [f"Act {zone_idx} Chest Drop {slot}" for slot in range(1, chest_count + 1)]
            region.add_locations(get_location_names_with_ids(zone_chest_locs), HoH2Location)

    # Celestial Ruins DLC locations are always created; when DLC is disabled they are locked
    # to local filler items so they never hold progression, useful, or other players' items.
    celestial.add_locations(get_location_names_with_ids(CELESTIAL_RUINS_DLC_LOCATIONS), HoH2Location)
    if not world.options.include_celestial_ruins_dlc:
        for loc_name in CELESTIAL_RUINS_DLC_LOCATIONS:
            loc = world.get_location(loc_name)
            loc.place_locked_item(items.create_pure_filler_item(world))


def _add_event(world: HoH2World, region_name: str, location_name: str, event_item_name: str) -> None:
    region = world.get_region(region_name)
    event_location = HoH2Location(world.player, location_name, None, region)
    event_location.place_locked_item(
        items.HoH2Item(event_item_name, ItemClassification.progression, None, world.player)
    )
    region.locations.append(event_location)


def create_events(world: HoH2World) -> None:
    _add_event(world, "Act 1 - Forest & Dark Caves", "Defeat Totem Pole", "Totem Pole Defeated")
    _add_event(world, "Act 2 - Temple & Crypt", "Defeat Shadow Face", "Shadow Face Defeated")
    _add_event(world, "Act 3 - Dungeon", "Defeat Arista", "Arista Defeated")
    _add_event(world, "Act 4 - Barracks", "Defeat Harbingers of Dread", "Harbingers of Dread Defeated")
    _add_event(world, "Act 5 - Courts", "Defeat Serpents of Demise", "Serpents of Demise Defeated")
    _add_event(world, "Act 6 - Dark Halls", "Defeat Avatar", "Avatar Defeated")

    if world.options.include_side_missions:
        _add_event(world, "Side Missions", "Defeat All Side Bosses", "All Side Bosses Defeated")

    if world.options.include_celestial_ruins_dlc:
        _add_event(world, "Celestial Ruins", "Complete All Spirit Trials", "All Spirit Trials Completed")
