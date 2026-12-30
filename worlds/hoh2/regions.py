from __future__ import annotations

from typing import TYPE_CHECKING

from BaseClasses import Region

if TYPE_CHECKING:
    from .world import HoH2World


def create_and_connect_regions(world: HoH2World) -> None:
    town = Region("Town", world.player, world.multiworld)
    act1 = Region("Act 1 - Forest & Dark Caves", world.player, world.multiworld)
    act2 = Region("Act 2 - Temple & Crypt", world.player, world.multiworld)
    act3 = Region("Act 3 - Dungeon", world.player, world.multiworld)
    act4 = Region("Act 4 - Barracks", world.player, world.multiworld)
    act5 = Region("Act 5 - Courts", world.player, world.multiworld)
    act6 = Region("Act 6 - Dark Halls", world.player, world.multiworld)
    celestial = Region("Celestial Ruins", world.player, world.multiworld)

    regions = [town, act1, act2, act3, act4, act5, act6, celestial]

    town.connect(act1, "Town to Act 1")
    act1.connect(act2, "Act 1 to Act 2")
    act2.connect(act3, "Act 2 to Act 3")
    act3.connect(act4, "Act 3 to Act 4")
    act4.connect(act5, "Act 4 to Act 5")
    act5.connect(act6, "Act 5 to Act 6")
    town.connect(celestial, "Town to Celestial Ruins")

    if world.options.include_side_missions:
        side_missions = Region("Side Missions", world.player, world.multiworld)
        regions.append(side_missions)
        town.connect(side_missions, "Town to Side Missions")

    world.multiworld.regions += regions
