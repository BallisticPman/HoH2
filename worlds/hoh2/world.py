from collections.abc import Mapping
from typing import Any

from worlds.AutoWorld import World

from . import items, locations, regions, rules, web_world
from . import options as hoh2_options


class HoH2World(World):
    """
    Heroes of Hammerwatch 2 is a roguelite action RPG by Crackshell. Fight through
    The Dark Citadel floor by floor, rescue townsfolk and hidden classes, rebuild
    your town, and defeat the Avatar across randomized multiworld progression.
    """

    game = "Heroes of Hammerwatch 2"
    web = web_world.HoH2WebWorld()

    options_dataclass = hoh2_options.HoH2Options
    options: hoh2_options.HoH2Options

    location_name_to_id = locations.LOCATION_NAME_TO_ID
    item_name_to_id = items.ITEM_NAME_TO_ID
    item_name_groups = items.ITEM_NAME_GROUPS
    location_name_groups = locations.LOCATION_NAME_GROUPS

    origin_region_name = "Town"

    def generate_early(self) -> None:
        if (
            self.options.goal == hoh2_options.Goal.option_celestial_champion
            and not self.options.include_celestial_ruins_dlc
        ):
            self.options.include_celestial_ruins_dlc.value = 1

        if (
            self.options.goal == hoh2_options.Goal.option_all_base_bosses
            and not self.options.include_side_missions
        ):
            self.options.include_side_missions.value = 1

    def create_regions(self) -> None:
        regions.create_and_connect_regions(self)
        locations.create_all_locations(self)

    def set_rules(self) -> None:
        rules.set_all_rules(self)

    def create_items(self) -> None:
        items.create_all_items(self)

    def create_item(self, name: str) -> items.HoH2Item:
        return items.create_item_with_correct_classification(self, name)

    def get_filler_item_name(self) -> str:
        return items.get_random_filler_item_name(self)

    def fill_slot_data(self) -> Mapping[str, Any]:
        return self.options.as_dict(
            "goal",
            "skip_intro",
            "include_celestial_ruins_dlc",
            "include_side_missions",
            "include_building_upgrades",
            "building_unlock_mode",
            "auto_build_buildings",
            "gear_sanity",
            "include_shop_checks",
            "shop_checks_per_zone",
            "include_chest_checks",
            "chest_checks_per_zone",
            "include_accomplishments",
            "shuffle_potion_upgrades",
            "include_level_checks",
            "persistent_trinket_max_rarity",
            "persistent_trinket_count",
            "include_npc_rescues",
            "ng_plus_goal",
            "move_speed_boost",
            "dash_recharge_boost",
            "damage_boost",
            "health_boost",
            "attack_speed_boost",
            "death_link",
        )
