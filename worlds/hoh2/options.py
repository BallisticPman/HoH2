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


class IncludeNpcRescues(DefaultOnToggle):
    """
    Include dungeon NPC and hidden class rescues (Blacksmith, Dyer, Architect, Librarian, Enchanter,
    Rogue, Warlock, Sorcerer) as locations.
    """

    display_name = "Include NPC Rescues"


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
    include_celestial_ruins_dlc: IncludeCelestialRuinsDLC
    include_side_missions: IncludeSideMissions
    include_building_upgrades: IncludeBuildingUpgrades
    include_npc_rescues: IncludeNpcRescues
    ng_plus_goal: NgPlusGoal
    trap_chance: TrapChance
    death_link: DeathLink


option_groups = [
    OptionGroup(
        "Goal & Content",
        [
            Goal,
            NgPlusGoal,
            IncludeCelestialRuinsDLC,
            IncludeSideMissions,
            IncludeBuildingUpgrades,
            IncludeNpcRescues,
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
        "include_npc_rescues": True,
        "ng_plus_goal": 0,
        "trap_chance": 0,
    },
    "Full Content + DLC": {
        "goal": Goal.option_celestial_champion,
        "include_celestial_ruins_dlc": True,
        "include_side_missions": True,
        "include_building_upgrades": True,
        "include_npc_rescues": True,
        "ng_plus_goal": 0,
        "trap_chance": 10,
    },
    "Quick Dark Citadel": {
        "goal": Goal.option_avatar,
        "include_celestial_ruins_dlc": False,
        "include_side_missions": False,
        "include_building_upgrades": False,
        "include_npc_rescues": True,
        "ng_plus_goal": 0,
        "trap_chance": 0,
    },
}
