from dataclasses import dataclass

from Options import Choice, DeathLink, DefaultOnToggle, OptionGroup, PerGameCommonOptions, Range, Toggle


class Goal(Choice):
    """
    Determines the victory condition for Heroes of Hammerwatch 2.

    - Avatar: Defeat the Avatar on Floor 21 of The Dark Citadel.
    - All Base Bosses: Defeat the Avatar plus all three side-mission bosses (Spider Queen, Bandit Lord, Wraith).
    - Celestial Champion: Defeat the Avatar and all five Celestial Ruins Spirit Trials (requires DLC enabled).
    """

    display_name = "Goal"
    option_avatar = 0
    option_all_base_bosses = 1
    option_celestial_champion = 2
    default = option_avatar


class IncludeCelestialRuinsDLC(Toggle):
    """
    Enable Celestial Ruins DLC progression (Priest class and the five Spirit Trials).
    When disabled, Celestial Ruins DLC locations are filled exclusively with local filler items
    and DLC progression items are excluded from the item pool.
    """

    display_name = "Include Celestial Ruins DLC"


class IncludeSideMissions(DefaultOnToggle):
    """
    Include the three side map missions (Spider Caves, Bandit Keep, Ghostly Crypt) as locations
    and add the Griffin Map Desk unlock to the item pool.
    """

    display_name = "Include Side Missions"


class IncludeBuildingUpgrades(DefaultOnToggle):
    """
    Include town building construction and tier upgrades as locations.
    """

    display_name = "Include Building Upgrades"


class BuildingUnlockMode(Choice):
    """
    Controls how town buildings and shop tiers are unlocked from the item pool.

    - Ungrouped: Each town building/shop and its progressive upgrades are individual items in the pool;
      receiving one immediately builds or upgrades that building in town.
    - Grouped: All buildings and shop tiers are grouped behind Progressive Guild Hall (construction)
      tiers; each Progressive Guild Hall received builds/upgrades every building belonging to that tier.
    """

    display_name = "Building Unlock Mode"
    option_ungrouped = 0
    option_grouped = 1
    default = option_ungrouped


class GearSanity(Toggle):
    """
    Add one location check per equipment slot (Main Hand, Off Hand, Two-Handed, Head, Chest,
    Feet, Hands, Back) for each NG+0 rarity (Common, Uncommon, Rare), excluding Common checks
    for starting gear slots (Main Hand, Off Hand, Two-Handed, Chest, Feet) — 19 checks total.
    """

    display_name = "Gear Sanity"


class IncludeShopChecks(DefaultOnToggle):
    """
    Add Archipelago checks to dungeon floor traders and gear-choice vendors in each
    Dark Citadel zone/chapter (Acts 1-6).
    """

    display_name = "Include Floor Shop Checks"


class ShopChecksPerZone(Range):
    """
    Number of floor trader / vendor Archipelago checks per Dark Citadel zone/chapter
    (Acts 1-6) when Include Floor Shop Checks is enabled. Allowed values: 1-20.
    """

    display_name = "Shop Checks Per Zone"
    range_start = 1
    range_end = 20
    default = 5


class IncludeChestChecks(DefaultOnToggle):
    """
    Replace dungeon chest trinket drops with Archipelago item checks in each
    Dark Citadel zone/chapter (Acts 1-6).
    """

    display_name = "Include Chest Checks"


class ChestChecksPerZone(Range):
    """
    Number of dungeon chest Archipelago checks per Dark Citadel zone/chapter (Acts 1-6)
    when Include Chest Checks is enabled. Allowed values: 1-20.
    """

    display_name = "Chest Checks Per Zone"
    range_start = 1
    range_end = 20
    default = 5


class PersistentTrinketMaxRarity(Choice):
    """
    Maximum rarity of persistent trinket items placed in the item pool.
    Persistent trinkets are re-applied automatically across runs and never reset.
    """

    display_name = "Persistent Trinket Max Rarity"
    option_none = 0
    option_common = 1
    option_uncommon = 2
    option_rare = 3
    option_epic = 4
    default = option_rare


class PersistentTrinketCount(Range):
    """
    Number of persistent trinket items added to the item pool (up to Persistent Trinket Max Rarity).
    """

    display_name = "Persistent Trinket Count"
    range_start = 0
    range_end = 12
    default = 4


class IncludeNpcRescues(DefaultOnToggle):
    """
    Include dungeon NPC and hidden class rescues (Blacksmith, Dyer, Architect, Librarian, Enchanter,
    Rogue, Warlock, Sorcerer) as locations.
    """

    display_name = "Include NPC Rescues"


class SkipIntro(Toggle):
    """
    Skip the town intro mission so a new profile starts directly in town with intro flags set.
    Excludes the Rescue Townsfolk (Intro) location check.
    """

    display_name = "Skip Intro"


class IncludeAccomplishments(DefaultOnToggle):
    """
    Add HoH2 Guild Hall accomplishment milestones (kills, damage, shrines, wells, trinkets,
    buildings, etc.) as Archipelago location checks.
    """

    display_name = "Include Accomplishments"


class ShufflePotionUpgrades(Toggle):
    """
    Shuffle Apothecary potion upgrades (Potion Charges, Potion Healing, Potion Mana) into the
    item pool and replace the Apothecary shop entries with Archipelago location checks.
    """

    display_name = "Shuffle Potion Upgrades"


class IncludeLevelChecks(DefaultOnToggle):
    """
    Add generic character level checks from Level 2 up to Level 20 (+5 levels per Target NG+ Tier).
    """

    display_name = "Include Character Level Checks"


class AutoBuildBuildings(Toggle):
    """
    Automatically construct and upgrade town buildings as soon as their Archipelago unlock items
    are received. When disabled, building items unlock construction in town and grant bonus
    materials directly to town storage instead.
    """

    display_name = "Auto-Build Received Buildings"


class MoveSpeedBoost(Range):
    """
    Percentage increase to player movement speed (e.g. 25 = +25% movement speed).
    """

    display_name = "Movement Speed Boost (%)"
    range_start = 0
    range_end = 200
    default = 25


class DashRechargeBoost(Range):
    """
    Percentage increase to dash recharge rate (e.g. 40 = +40% faster dash recharge).
    """

    display_name = "Dash Recharge Rate Boost (%)"
    range_start = 0
    range_end = 200
    default = 40


class DamageBoost(Range):
    """
    Percentage increase to player damage dealt (e.g. 30 = +30% damage).
    """

    display_name = "Damage Boost (%)"
    range_start = 0
    range_end = 200
    default = 30


class HealthBoost(Range):
    """
    Percentage increase to player maximum health (e.g. 30 = +30% max health).
    """

    display_name = "Health Boost (%)"
    range_start = 0
    range_end = 200
    default = 30


class AttackSpeedBoost(Range):
    """
    Percentage increase to player attack speed and cast speed (e.g. 25 = +25% attack speed).
    """

    display_name = "Attack Speed Boost (%)"
    range_start = 0
    range_end = 200
    default = 25


class NgPlusGoal(Range):
    """
    Target New Game+ tier required when defeating the Avatar for goal completion.
    0 means standard (NG+0) completion.
    """

    display_name = "Target NG+ Tier"
    range_start = 0
    range_end = 3
    default = 0


class TrapChance(Range):
    """
    Percentage chance that any filler item in the item pool is replaced by a trap
    (Curse Trap, Tax Trap, or Ambush Trap).
    """

    display_name = "Trap Chance"
    range_start = 0
    range_end = 100
    default = 0


@dataclass
class HoH2Options(PerGameCommonOptions):
    goal: Goal
    skip_intro: SkipIntro
    include_celestial_ruins_dlc: IncludeCelestialRuinsDLC
    include_side_missions: IncludeSideMissions
    include_building_upgrades: IncludeBuildingUpgrades
    building_unlock_mode: BuildingUnlockMode
    auto_build_buildings: AutoBuildBuildings
    gear_sanity: GearSanity
    include_shop_checks: IncludeShopChecks
    shop_checks_per_zone: ShopChecksPerZone
    include_chest_checks: IncludeChestChecks
    chest_checks_per_zone: ChestChecksPerZone
    include_accomplishments: IncludeAccomplishments
    shuffle_potion_upgrades: ShufflePotionUpgrades
    include_level_checks: IncludeLevelChecks
    persistent_trinket_max_rarity: PersistentTrinketMaxRarity
    persistent_trinket_count: PersistentTrinketCount
    include_npc_rescues: IncludeNpcRescues
    ng_plus_goal: NgPlusGoal
    move_speed_boost: MoveSpeedBoost
    dash_recharge_boost: DashRechargeBoost
    damage_boost: DamageBoost
    health_boost: HealthBoost
    attack_speed_boost: AttackSpeedBoost
    trap_chance: TrapChance
    death_link: DeathLink


option_groups = [
    OptionGroup(
        "Goal & Content",
        [
            Goal,
            NgPlusGoal,
            SkipIntro,
            IncludeCelestialRuinsDLC,
            IncludeSideMissions,
            IncludeBuildingUpgrades,
            BuildingUnlockMode,
            AutoBuildBuildings,
            GearSanity,
            IncludeShopChecks,
            ShopChecksPerZone,
            IncludeChestChecks,
            ChestChecksPerZone,
            IncludeAccomplishments,
            ShufflePotionUpgrades,
            IncludeLevelChecks,
            IncludeNpcRescues,
        ],
    ),
    OptionGroup(
        "Gameplay & Stat Boosts",
        [
            MoveSpeedBoost,
            DashRechargeBoost,
            DamageBoost,
            HealthBoost,
            AttackSpeedBoost,
        ],
    ),
    OptionGroup(
        "Rewards & Trinkets",
        [
            PersistentTrinketMaxRarity,
            PersistentTrinketCount,
        ],
    ),
    OptionGroup(
        "Traps & Multiplayer",
        [
            TrapChance,
            DeathLink,
        ],
    ),
]

option_presets = {
    "Standard": {
        "goal": Goal.option_avatar,
        "include_celestial_ruins_dlc": False,
        "include_side_missions": True,
        "include_building_upgrades": True,
        "building_unlock_mode": BuildingUnlockMode.option_ungrouped,
        "gear_sanity": False,
        "include_shop_checks": True,
        "shop_checks_per_zone": 5,
        "include_chest_checks": True,
        "chest_checks_per_zone": 5,
        "persistent_trinket_max_rarity": PersistentTrinketMaxRarity.option_rare,
        "persistent_trinket_count": 4,
        "include_npc_rescues": True,
        "ng_plus_goal": 0,
        "trap_chance": 0,
    },
    "Full Content + DLC": {
        "goal": Goal.option_celestial_champion,
        "include_celestial_ruins_dlc": True,
        "include_side_missions": True,
        "include_building_upgrades": True,
        "building_unlock_mode": BuildingUnlockMode.option_ungrouped,
        "gear_sanity": True,
        "include_shop_checks": True,
        "shop_checks_per_zone": 8,
        "include_chest_checks": True,
        "chest_checks_per_zone": 8,
        "persistent_trinket_max_rarity": PersistentTrinketMaxRarity.option_epic,
        "persistent_trinket_count": 6,
        "include_npc_rescues": True,
        "ng_plus_goal": 0,
        "trap_chance": 10,
    },
    "Grouped Construction": {
        "goal": Goal.option_avatar,
        "include_celestial_ruins_dlc": False,
        "include_side_missions": True,
        "include_building_upgrades": True,
        "building_unlock_mode": BuildingUnlockMode.option_grouped,
        "gear_sanity": True,
        "include_shop_checks": True,
        "shop_checks_per_zone": 5,
        "include_chest_checks": True,
        "chest_checks_per_zone": 5,
        "persistent_trinket_max_rarity": PersistentTrinketMaxRarity.option_rare,
        "persistent_trinket_count": 6,
        "include_npc_rescues": True,
        "ng_plus_goal": 0,
        "trap_chance": 0,
    },
    "Quick Dark Citadel": {
        "goal": Goal.option_avatar,
        "include_celestial_ruins_dlc": False,
        "include_side_missions": False,
        "include_building_upgrades": False,
        "building_unlock_mode": BuildingUnlockMode.option_grouped,
        "gear_sanity": False,
        "include_shop_checks": False,
        "shop_checks_per_zone": 1,
        "include_chest_checks": False,
        "chest_checks_per_zone": 1,
        "persistent_trinket_max_rarity": PersistentTrinketMaxRarity.option_uncommon,
        "persistent_trinket_count": 2,
        "include_npc_rescues": True,
        "ng_plus_goal": 0,
        "trap_chance": 0,
    },
}
