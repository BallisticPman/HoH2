from __future__ import annotations

from typing import TYPE_CHECKING

from BaseClasses import Item, ItemClassification

if TYPE_CHECKING:
    from .world import HoH2World

BASE_ITEM_ID = 260000

ITEM_NAME_TO_ID: dict[str, int] = {
    # Progression — Town Buildings & Unlocks
    "Progressive Guild Hall": BASE_ITEM_ID + 1,
    "Progressive Blacksmith": BASE_ITEM_ID + 2,
    "Progressive Magic Shop": BASE_ITEM_ID + 3,
    "Progressive Chapel": BASE_ITEM_ID + 4,
    "Progressive Training Grounds": BASE_ITEM_ID + 5,
    "General Store Unlock": BASE_ITEM_ID + 6,
    "Hunters Cabin Unlock": BASE_ITEM_ID + 7,
    "Tavern Unlock": BASE_ITEM_ID + 8,
    "Trading Post Unlock": BASE_ITEM_ID + 9,
    "Apothecary Unlock": BASE_ITEM_ID + 10,
    "Architect Unlock": BASE_ITEM_ID + 11,
    "Library Unlock": BASE_ITEM_ID + 12,
    "Tailor Unlock": BASE_ITEM_ID + 13,
    "Enchanter Unlock": BASE_ITEM_ID + 14,
    "Griffin Map Desk": BASE_ITEM_ID + 15,
    "Celestial Ruins Key": BASE_ITEM_ID + 16,
    # Useful — Classes, Shortcuts & DLC Boons
    "Rogue Class Unlock": BASE_ITEM_ID + 101,
    "Warlock Class Unlock": BASE_ITEM_ID + 102,
    "Sorcerer Class Unlock": BASE_ITEM_ID + 103,
    "Priest Class Unlock": BASE_ITEM_ID + 104,
    "Dark Citadel Shortcut": BASE_ITEM_ID + 105,
    "Spirit Boon: Valor": BASE_ITEM_ID + 106,
    "Spirit Boon: Arcane": BASE_ITEM_ID + 107,
    "Spirit Boon: Hunt": BASE_ITEM_ID + 108,
    "Spirit Boon: Avarice": BASE_ITEM_ID + 109,
    "Spirit Boon: Benevolence": BASE_ITEM_ID + 110,
    # Useful — Persistent Trinkets (do not reset between runs)
    "Persistent Trinket (Common)": BASE_ITEM_ID + 111,
    "Persistent Trinket (Uncommon)": BASE_ITEM_ID + 112,
    "Persistent Trinket (Rare)": BASE_ITEM_ID + 113,
    "Persistent Trinket (Epic)": BASE_ITEM_ID + 114,
    # Useful — Shuffled Apothecary Potion Upgrades
    "Progressive Potion Charges": BASE_ITEM_ID + 115,
    "Progressive Potion Healing": BASE_ITEM_ID + 116,
    "Progressive Potion Mana": BASE_ITEM_ID + 117,
    # Filler — Resources & XP
    "Gold Pouch": BASE_ITEM_ID + 201,
    "Wood Bundle": BASE_ITEM_ID + 202,
    "Stone Bundle": BASE_ITEM_ID + 203,
    "Crystal Shard Bundle": BASE_ITEM_ID + 204,
    "Iron Ore Bundle": BASE_ITEM_ID + 205,
    "Experience Tome": BASE_ITEM_ID + 206,
    # Traps
    "Curse Trap": BASE_ITEM_ID + 301,
    "Tax Trap": BASE_ITEM_ID + 302,
    "Ambush Trap": BASE_ITEM_ID + 303,
}

FILLER_ITEMS: tuple[str, ...] = (
    "Gold Pouch",
    "Wood Bundle",
    "Stone Bundle",
    "Crystal Shard Bundle",
    "Iron Ore Bundle",
    "Experience Tome",
)

PERSISTENT_TRINKET_ITEMS: tuple[str, ...] = (
    "Persistent Trinket (Common)",
    "Persistent Trinket (Uncommon)",
    "Persistent Trinket (Rare)",
    "Persistent Trinket (Epic)",
)

TRAP_ITEMS: tuple[str, ...] = (
    "Curse Trap",
    "Tax Trap",
    "Ambush Trap",
)

DEFAULT_ITEM_CLASSIFICATIONS: dict[str, ItemClassification] = {
    "Progressive Guild Hall": ItemClassification.progression,
    "Progressive Blacksmith": ItemClassification.progression,
    "Progressive Magic Shop": ItemClassification.progression,
    "Progressive Chapel": ItemClassification.progression,
    "Progressive Training Grounds": ItemClassification.progression,
    "General Store Unlock": ItemClassification.progression,
    "Hunters Cabin Unlock": ItemClassification.progression,
    "Tavern Unlock": ItemClassification.progression,
    "Trading Post Unlock": ItemClassification.progression,
    "Apothecary Unlock": ItemClassification.progression,
    "Architect Unlock": ItemClassification.progression,
    "Library Unlock": ItemClassification.progression,
    "Tailor Unlock": ItemClassification.progression,
    "Enchanter Unlock": ItemClassification.progression,
    "Griffin Map Desk": ItemClassification.progression,
    "Celestial Ruins Key": ItemClassification.progression,
    "Rogue Class Unlock": ItemClassification.useful,
    "Warlock Class Unlock": ItemClassification.useful,
    "Sorcerer Class Unlock": ItemClassification.useful,
    "Priest Class Unlock": ItemClassification.progression,
    "Dark Citadel Shortcut": ItemClassification.useful,
    "Spirit Boon: Valor": ItemClassification.useful,
    "Spirit Boon: Arcane": ItemClassification.useful,
    "Spirit Boon: Hunt": ItemClassification.useful,
    "Spirit Boon: Avarice": ItemClassification.useful,
    "Spirit Boon: Benevolence": ItemClassification.useful,
    "Persistent Trinket (Common)": ItemClassification.useful,
    "Persistent Trinket (Uncommon)": ItemClassification.useful,
    "Persistent Trinket (Rare)": ItemClassification.useful,
    "Persistent Trinket (Epic)": ItemClassification.useful,
    "Progressive Potion Charges": ItemClassification.useful,
    "Progressive Potion Healing": ItemClassification.useful,
    "Progressive Potion Mana": ItemClassification.useful,
    "Gold Pouch": ItemClassification.filler,
    "Wood Bundle": ItemClassification.filler,
    "Stone Bundle": ItemClassification.filler,
    "Crystal Shard Bundle": ItemClassification.filler,
    "Iron Ore Bundle": ItemClassification.filler,
    "Experience Tome": ItemClassification.filler,
    "Curse Trap": ItemClassification.trap,
    "Tax Trap": ItemClassification.trap,
    "Ambush Trap": ItemClassification.trap,
}

ITEM_NAME_GROUPS: dict[str, set[str]] = {
    "Buildings": {
        "Progressive Guild Hall",
        "Progressive Blacksmith",
        "Progressive Magic Shop",
        "Progressive Chapel",
        "Progressive Training Grounds",
        "General Store Unlock",
        "Hunters Cabin Unlock",
        "Tavern Unlock",
        "Trading Post Unlock",
        "Apothecary Unlock",
        "Architect Unlock",
        "Library Unlock",
        "Tailor Unlock",
        "Enchanter Unlock",
    },
    "Classes": {
        "Rogue Class Unlock",
        "Warlock Class Unlock",
        "Sorcerer Class Unlock",
        "Priest Class Unlock",
    },
    "Celestial Ruins DLC": {
        "Celestial Ruins Key",
        "Priest Class Unlock",
        "Spirit Boon: Valor",
        "Spirit Boon: Arcane",
        "Spirit Boon: Hunt",
        "Spirit Boon: Avarice",
        "Spirit Boon: Benevolence",
    },
    "Resources": set(FILLER_ITEMS),
    "Persistent Trinkets": set(PERSISTENT_TRINKET_ITEMS),
    "Potion Upgrades": {
        "Progressive Potion Charges",
        "Progressive Potion Healing",
        "Progressive Potion Mana",
    },
    "Traps": set(TRAP_ITEMS),
}


class HoH2Item(Item):
    game = "Heroes of Hammerwatch 2"


def get_random_filler_item_name(world: HoH2World) -> str:
    if world.random.randint(0, 99) < world.options.trap_chance:
        return world.random.choice(TRAP_ITEMS)
    return world.random.choice(FILLER_ITEMS)


def create_pure_filler_item(world: HoH2World) -> HoH2Item:
    """Create a guaranteed non-trap local filler item (used for disabled DLC locations)."""
    name = world.random.choice(FILLER_ITEMS)
    return HoH2Item(name, ItemClassification.filler, ITEM_NAME_TO_ID[name], world.player)


def create_item_with_correct_classification(world: HoH2World, name: str) -> HoH2Item:
    classification = DEFAULT_ITEM_CLASSIFICATIONS[name]
    if not world.options.include_celestial_ruins_dlc and name in ITEM_NAME_GROUPS["Celestial Ruins DLC"]:
        classification = ItemClassification.filler
    elif not world.options.include_building_upgrades and name in {
        "Progressive Training Grounds",
        "General Store Unlock",
        "Hunters Cabin Unlock",
        "Tavern Unlock",
        "Trading Post Unlock",
        "Architect Unlock",
        "Library Unlock",
        "Tailor Unlock",
        "Enchanter Unlock",
    }:
        classification = ItemClassification.useful
    elif (
        not world.options.include_building_upgrades
        and not world.options.shuffle_potion_upgrades
        and name == "Apothecary Unlock"
    ):
        classification = ItemClassification.useful
    return HoH2Item(name, classification, ITEM_NAME_TO_ID[name], world.player)


def create_all_items(world: HoH2World) -> None:
    from .options import BuildingUnlockMode

    itempool: list[Item] = []
    grouped_buildings = world.options.building_unlock_mode == BuildingUnlockMode.option_grouped

    # Core Dark Citadel progression buildings
    itempool.extend(world.create_item("Progressive Guild Hall") for _ in range(5))
    if not grouped_buildings:
        itempool.extend(world.create_item("Progressive Blacksmith") for _ in range(4))
        itempool.extend(world.create_item("Progressive Magic Shop") for _ in range(2))
        itempool.append(world.create_item("Progressive Chapel"))

    # Useful base-game unlocks
    itempool.append(world.create_item("Rogue Class Unlock"))
    itempool.append(world.create_item("Warlock Class Unlock"))
    itempool.append(world.create_item("Sorcerer Class Unlock"))
    itempool.append(world.create_item("Dark Citadel Shortcut"))

    # Individual shop/building items (ungrouped mode only; grouped mode unlocks all tier buildings via Guild Hall)
    if not grouped_buildings and world.options.include_building_upgrades:
        itempool.append(world.create_item("Progressive Magic Shop"))
        itempool.extend(world.create_item("Progressive Chapel") for _ in range(2))
        itempool.extend(world.create_item("Progressive Training Grounds") for _ in range(2))
        itempool.append(world.create_item("General Store Unlock"))
        itempool.append(world.create_item("Hunters Cabin Unlock"))
        itempool.append(world.create_item("Tavern Unlock"))
        itempool.append(world.create_item("Trading Post Unlock"))
        itempool.append(world.create_item("Apothecary Unlock"))
        itempool.append(world.create_item("Architect Unlock"))
        itempool.append(world.create_item("Library Unlock"))
        itempool.append(world.create_item("Tailor Unlock"))
        itempool.append(world.create_item("Enchanter Unlock"))

    # Shuffled Apothecary potion upgrades
    if world.options.shuffle_potion_upgrades:
        if not grouped_buildings and not world.options.include_building_upgrades:
            itempool.append(world.create_item("Apothecary Unlock"))
        itempool.extend(world.create_item("Progressive Potion Charges") for _ in range(4))
        itempool.extend(world.create_item("Progressive Potion Healing") for _ in range(5))
        itempool.extend(world.create_item("Progressive Potion Mana") for _ in range(5))

    # Side mission unlock
    if world.options.include_side_missions:
        itempool.append(world.create_item("Griffin Map Desk"))

    # Celestial Ruins DLC items (only added when DLC is enabled)
    if world.options.include_celestial_ruins_dlc:
        itempool.append(world.create_item("Celestial Ruins Key"))
        itempool.append(world.create_item("Priest Class Unlock"))
        itempool.append(world.create_item("Spirit Boon: Valor"))
        itempool.append(world.create_item("Spirit Boon: Arcane"))
        itempool.append(world.create_item("Spirit Boon: Hunt"))
        itempool.append(world.create_item("Spirit Boon: Avarice"))
        itempool.append(world.create_item("Spirit Boon: Benevolence"))

    unfilled_locations = len(world.multiworld.get_unfilled_locations(world.player))

    # Persistent trinkets (useful, capped by max rarity option and available pool slots)
    max_rarity = int(world.options.persistent_trinket_max_rarity)
    trinket_count = int(world.options.persistent_trinket_count)
    if max_rarity > 0 and trinket_count > 0:
        allowed_trinkets = PERSISTENT_TRINKET_ITEMS[:max_rarity]
        available_slots = max(0, unfilled_locations - len(itempool))
        itempool.extend(
            world.create_item(allowed_trinkets[i % len(allowed_trinkets)])
            for i in range(min(trinket_count, available_slots))
        )

    needed_filler = unfilled_locations - len(itempool)
    if needed_filler < 0:
        raise ValueError(
            f"Heroes of Hammerwatch 2 created {len(itempool)} items for only {unfilled_locations} unfilled locations."
        )

    itempool.extend(world.create_filler() for _ in range(needed_filler))
    world.multiworld.itempool += itempool
