from __future__ import annotations

from typing import TYPE_CHECKING

from rule_builder.rules import Has, HasAll, Rule

from .options import BuildingUnlockMode, Goal

if TYPE_CHECKING:
    from .world import HoH2World


def set_all_rules(world: HoH2World) -> None:
    set_entrance_rules(world)
    set_location_rules(world)
    set_completion_condition(world)


def set_entrance_rules(world: HoH2World) -> None:
    grouped = world.options.building_unlock_mode == BuildingUnlockMode.option_grouped

    if grouped:
        world.set_rule(
            world.get_entrance("Act 1 to Act 2"),
            Has("Totem Pole Defeated") & Has("Progressive Guild Hall", 1),
        )
        world.set_rule(
            world.get_entrance("Act 2 to Act 3"),
            Has("Shadow Face Defeated") & Has("Progressive Guild Hall", 2),
        )
        world.set_rule(
            world.get_entrance("Act 3 to Act 4"),
            Has("Arista Defeated") & Has("Progressive Guild Hall", 3),
        )
        world.set_rule(
            world.get_entrance("Act 4 to Act 5"),
            Has("Harbingers of Dread Defeated") & Has("Progressive Guild Hall", 4),
        )
        world.set_rule(
            world.get_entrance("Act 5 to Act 6"),
            Has("Serpents of Demise Defeated") & Has("Progressive Guild Hall", 5),
        )
    else:
        world.set_rule(
            world.get_entrance("Act 1 to Act 2"),
            Has("Totem Pole Defeated") & Has("Progressive Guild Hall", 1) & Has("Progressive Blacksmith", 1),
        )
        world.set_rule(
            world.get_entrance("Act 2 to Act 3"),
            Has("Shadow Face Defeated") & Has("Progressive Guild Hall", 2) & Has("Progressive Blacksmith", 2),
        )
        world.set_rule(
            world.get_entrance("Act 3 to Act 4"),
            Has("Arista Defeated") & Has("Progressive Guild Hall", 3) & Has("Progressive Magic Shop", 1),
        )
        world.set_rule(
            world.get_entrance("Act 4 to Act 5"),
            Has("Harbingers of Dread Defeated")
            & Has("Progressive Guild Hall", 4)
            & Has("Progressive Blacksmith", 3)
            & Has("Progressive Chapel", 1),
        )
        world.set_rule(
            world.get_entrance("Act 5 to Act 6"),
            Has("Serpents of Demise Defeated")
            & Has("Progressive Guild Hall", 5)
            & Has("Progressive Blacksmith", 4)
            & Has("Progressive Magic Shop", 2),
        )

    if world.options.include_side_missions:
        world.set_rule(
            world.get_entrance("Town to Side Missions"),
            Has("Griffin Map Desk") & Has("Totem Pole Defeated"),
        )

    chapel_req: Rule = Has("Progressive Guild Hall", 2) if grouped else Has("Progressive Chapel", 1)
    if world.options.include_celestial_ruins_dlc:
        world.set_rule(
            world.get_entrance("Town to Celestial Ruins"),
            chapel_req & Has("Celestial Ruins Key") & Has("Shadow Face Defeated"),
        )
    else:
        world.set_rule(
            world.get_entrance("Town to Celestial Ruins"),
            chapel_req,
        )


def set_location_rules(world: HoH2World) -> None:
    if world.options.include_building_upgrades:
        grouped = world.options.building_unlock_mode == BuildingUnlockMode.option_grouped
        if grouped:
            building_rules: dict[str, Rule] = {
                "Build Guild Hall Tier 1": Has("Progressive Guild Hall", 1),
                "Build Guild Hall Tier 2": Has("Progressive Guild Hall", 2),
                "Build Guild Hall Tier 3": Has("Progressive Guild Hall", 3),
                "Build Guild Hall Tier 4": Has("Progressive Guild Hall", 4),
                "Build Guild Hall Tier 5": Has("Progressive Guild Hall", 5),
                "Build Blacksmith Tier 1": Has("Progressive Guild Hall", 1),
                "Build Blacksmith Tier 2": Has("Progressive Guild Hall", 2),
                "Build Blacksmith Tier 3": Has("Progressive Guild Hall", 3),
                "Build Blacksmith Tier 4": Has("Progressive Guild Hall", 4),
                "Build Magic Shop Tier 1": Has("Progressive Guild Hall", 2),
                "Build Magic Shop Tier 2": Has("Progressive Guild Hall", 3),
                "Build Magic Shop Tier 3": Has("Progressive Guild Hall", 4),
                "Build Chapel Tier 1": Has("Progressive Guild Hall", 2),
                "Build Chapel Tier 2": Has("Progressive Guild Hall", 3),
                "Build Chapel Tier 3": Has("Progressive Guild Hall", 4),
                "Build Training Grounds Tier 1": Has("Progressive Guild Hall", 1),
                "Build Training Grounds Tier 2": Has("Progressive Guild Hall", 2),
                "Build General Store Tier 1": Has("Progressive Guild Hall", 1),
                "Build Hunters Cabin Tier 1": Has("Progressive Guild Hall", 1),
                "Build Tavern Tier 1": Has("Progressive Guild Hall", 2),
                "Build Trading Post Tier 1": Has("Progressive Guild Hall", 2),
                "Build Apothecary Tier 1": Has("Progressive Guild Hall", 2),
                "Build Architect Tier 1": Has("Progressive Guild Hall", 3),
                "Build Library Tier 1": Has("Progressive Guild Hall", 3),
                "Build Tailor Tier 1": Has("Progressive Guild Hall", 2),
                "Build Enchanter Tier 1": Has("Progressive Guild Hall", 2),
            }
        else:
            building_rules = {
                "Build Guild Hall Tier 1": Has("Progressive Guild Hall", 1),
                "Build Guild Hall Tier 2": Has("Progressive Guild Hall", 2),
                "Build Guild Hall Tier 3": Has("Progressive Guild Hall", 3),
                "Build Guild Hall Tier 4": Has("Progressive Guild Hall", 4),
                "Build Guild Hall Tier 5": Has("Progressive Guild Hall", 5),
                "Build Blacksmith Tier 1": Has("Progressive Blacksmith", 1),
                "Build Blacksmith Tier 2": Has("Progressive Blacksmith", 2),
                "Build Blacksmith Tier 3": Has("Progressive Blacksmith", 3),
                "Build Blacksmith Tier 4": Has("Progressive Blacksmith", 4),
                "Build Magic Shop Tier 1": Has("Progressive Magic Shop", 1),
                "Build Magic Shop Tier 2": Has("Progressive Magic Shop", 2),
                "Build Magic Shop Tier 3": Has("Progressive Magic Shop", 3),
                "Build Chapel Tier 1": Has("Progressive Chapel", 1),
                "Build Chapel Tier 2": Has("Progressive Chapel", 2),
                "Build Chapel Tier 3": Has("Progressive Chapel", 3),
                "Build Training Grounds Tier 1": Has("Progressive Training Grounds", 1),
                "Build Training Grounds Tier 2": Has("Progressive Training Grounds", 2),
                "Build General Store Tier 1": Has("General Store Unlock"),
                "Build Hunters Cabin Tier 1": Has("Hunters Cabin Unlock"),
                "Build Tavern Tier 1": Has("Tavern Unlock"),
                "Build Trading Post Tier 1": Has("Trading Post Unlock"),
                "Build Apothecary Tier 1": Has("Apothecary Unlock"),
                "Build Architect Tier 1": Has("Architect Unlock"),
                "Build Library Tier 1": Has("Library Unlock"),
                "Build Tailor Tier 1": Has("Tailor Unlock"),
                "Build Enchanter Tier 1": Has("Enchanter Unlock"),
            }
        for loc_name, rule in building_rules.items():
            world.set_rule(world.get_location(loc_name), rule)

    if world.options.shuffle_potion_upgrades:
        from .locations import APOTHECARY_POTION_LOCATIONS

        grouped = world.options.building_unlock_mode == BuildingUnlockMode.option_grouped
        apothecary_req: Rule = Has("Progressive Guild Hall", 2) if grouped else Has("Apothecary Unlock")
        for loc_name in APOTHECARY_POTION_LOCATIONS:
            world.set_rule(world.get_location(loc_name), apothecary_req)


def set_completion_condition(world: HoH2World) -> None:
    if world.options.goal == Goal.option_all_base_bosses and world.options.include_side_missions:
        world.set_completion_rule(HasAll("Avatar Defeated", "All Side Bosses Defeated"))
    elif world.options.goal == Goal.option_celestial_champion and world.options.include_celestial_ruins_dlc:
        world.set_completion_rule(HasAll("Avatar Defeated", "All Spirit Trials Completed"))
    else:
        world.set_completion_rule(Has("Avatar Defeated"))
