import tempfile
import unittest
from pathlib import Path
from typing import Any, ClassVar

from BaseClasses import ItemClassification

from ..client import HoH2Context, serialize_incoming_sval
from ..items import PERSISTENT_TRINKET_ITEMS
from ..locations import (
    ACCOMPLISHMENT_LOCATIONS,
    APOTHECARY_POTION_LOCATIONS,
    CELESTIAL_RUINS_DLC_LOCATIONS,
    CHEST_CHECK_LOCATIONS,
    GEAR_SANITY_LOCATIONS,
    LOCATION_NAME_TO_ID,
    SHOP_CHECK_LOCATIONS,
)
from .bases import HoH2TestBase


class TestHoH2Default(HoH2TestBase):
    """Default options: Avatar goal, DLC disabled, side missions/buildings/NPCs enabled."""

    def test_dlc_disabled_locked_to_local_filler(self) -> None:
        for loc_name in CELESTIAL_RUINS_DLC_LOCATIONS:
            loc = self.world.get_location(loc_name)
            self.assertTrue(loc.locked, f"{loc_name} should be locked when DLC is disabled")
            self.assertIsNotNone(loc.item, f"{loc_name} should have a placed item")
            assert loc.item is not None
            self.assertEqual(loc.item.player, self.player, f"{loc_name} item must be local")
            self.assertEqual(
                loc.item.classification,
                ItemClassification.filler,
                f"{loc_name} must only contain filler when DLC is disabled",
            )

    def test_act_progression_requires_buildings(self) -> None:
        self.assertTrue(self.can_reach_location("Forest - Level 1 Clear"))
        self.assertTrue(self.can_reach_location("Boss: Totem Pole"))
        self.assertFalse(self.can_reach_location("Boss: Shadow Face"))
        self.assertFalse(self.can_reach_location("Boss: Avatar"))

        self.collect_by_name(["Progressive Guild Hall", "Progressive Blacksmith"])
        self.assertTrue(self.can_reach_location("Boss: Shadow Face"))
        self.assertTrue(self.can_reach_location("Boss: Arista"))
        self.assertFalse(self.can_reach_location("Boss: Avatar"))

        self.collect_by_name(["Progressive Magic Shop", "Progressive Chapel"])
        self.assertTrue(self.can_reach_location("Boss: Avatar"))


class TestHoH2WithDLC(HoH2TestBase):
    """Celestial Ruins DLC enabled with Celestial Champion goal."""

    options: ClassVar[dict[str, Any]] = {
        "goal": "celestial_champion",
        "include_celestial_ruins_dlc": True,
    }

    def test_dlc_locations_unfilled_and_gated(self) -> None:
        for loc_name in CELESTIAL_RUINS_DLC_LOCATIONS:
            loc = self.world.get_location(loc_name)
            self.assertFalse(loc.locked, f"{loc_name} should not be locked when DLC is enabled")

        self.assertFalse(self.can_reach_location("DLC: Trial of Valor - Spirit of Valor"))
        self.collect_by_name(["Progressive Guild Hall", "Progressive Blacksmith", "Progressive Chapel"])
        self.assertFalse(self.can_reach_location("DLC: Trial of Valor - Spirit of Valor"))
        self.collect_by_name(["Celestial Ruins Key"])
        self.assertTrue(self.can_reach_location("DLC: Trial of Valor - Spirit of Valor"))
        priest_items = [item for item in self.multiworld.itempool if item.name == "Priest Class Unlock"]
        self.assertEqual(len(priest_items), 1)
        self.assertEqual(priest_items[0].classification, ItemClassification.progression)


class TestHoH2MinimalOptions(HoH2TestBase):
    """All optional location groups disabled to verify itempool never exceeds location count."""

    options: ClassVar[dict[str, Any]] = {
        "goal": "avatar",
        "include_celestial_ruins_dlc": False,
        "include_side_missions": False,
        "include_building_upgrades": False,
        "include_shop_checks": False,
        "include_chest_checks": False,
        "include_accomplishments": False,
        "shuffle_potion_upgrades": False,
        "include_level_checks": False,
        "include_npc_rescues": False,
        "trap_chance": 25,
    }

    def test_minimal_completable(self) -> None:
        self.assertTrue(self.can_reach_location("Rescue Townsfolk (Intro)"))
        self.assertTrue(self.can_reach_location("Boss: Totem Pole"))
        for loc_name in CELESTIAL_RUINS_DLC_LOCATIONS:
            loc = self.world.get_location(loc_name)
            self.assertTrue(loc.locked)
            assert loc.item is not None
            self.assertEqual(loc.item.player, self.player)
            self.assertEqual(loc.item.classification, ItemClassification.filler)


class TestHoH2AllBaseBossesGoal(HoH2TestBase):
    """All Base Bosses goal forces side missions on."""

    options: ClassVar[dict[str, Any]] = {
        "goal": "all_base_bosses",
        "include_side_missions": False,
    }

    def test_side_missions_auto_enabled(self) -> None:
        self.assertTrue(bool(self.world.options.include_side_missions))
        self.assertFalse(self.can_reach_location("Side Mission: Spider Caves - Spider Queen"))
        self.collect_by_name(["Griffin Map Desk"])
        self.assertTrue(self.can_reach_location("Side Mission: Spider Caves - Spider Queen"))


class TestHoH2GroupedBuildings(HoH2TestBase):
    """Grouped construction mode unlocks all building tiers via Progressive Guild Hall."""

    options: ClassVar[dict[str, Any]] = {
        "building_unlock_mode": "grouped",
        "include_building_upgrades": True,
    }

    def test_grouped_mode_uses_guild_hall_only(self) -> None:
        pool_names = [item.name for item in self.multiworld.itempool]
        self.assertEqual(pool_names.count("Progressive Guild Hall"), 5)
        self.assertNotIn("Progressive Blacksmith", pool_names)
        self.assertNotIn("General Store Unlock", pool_names)
        self.assertFalse(self.can_reach_location("Build Blacksmith Tier 2"))
        self.collect_by_name(["Progressive Guild Hall"])
        self.assertTrue(self.can_reach_location("Build Blacksmith Tier 2"))


class TestHoH2GearSanityAndPersistentTrinkets(HoH2TestBase):
    """Gear sanity (slot x NG+0 rarity) and persistent trinkets capped by max rarity."""

    options: ClassVar[dict[str, Any]] = {
        "gear_sanity": True,
        "persistent_trinket_max_rarity": "uncommon",
        "persistent_trinket_count": 6,
    }

    def test_gear_sanity_19_slot_rarity_locations(self) -> None:
        world_locs = set(self.world.multiworld.regions.location_cache[1].keys())
        self.assertEqual(len(GEAR_SANITY_LOCATIONS), 19)
        for loc_name in GEAR_SANITY_LOCATIONS:
            self.assertIn(loc_name, world_locs)
        for starting_common in (
            "Gear: Main Hand (Common)",
            "Gear: Off Hand (Common)",
            "Gear: Two-Handed (Common)",
            "Gear: Chest (Common)",
            "Gear: Feet (Common)",
        ):
            self.assertNotIn(starting_common, world_locs)

    def test_persistent_trinkets_respect_max_rarity(self) -> None:
        trinket_items = [item for item in self.multiworld.itempool if item.name in PERSISTENT_TRINKET_ITEMS]
        self.assertEqual(len(trinket_items), 6)
        for item in trinket_items:
            self.assertEqual(item.classification, ItemClassification.useful)
            self.assertIn(item.name, {"Persistent Trinket (Common)", "Persistent Trinket (Uncommon)"})


class TestHoH2PersistentTrinketsDisabled(HoH2TestBase):
    """Persistent trinkets omitted when max rarity is set to none."""

    options: ClassVar[dict[str, Any]] = {
        "persistent_trinket_max_rarity": "none",
        "persistent_trinket_count": 6,
    }

    def test_no_persistent_trinkets_when_max_rarity_none(self) -> None:
        trinket_items = [item for item in self.multiworld.itempool if item.name in PERSISTENT_TRINKET_ITEMS]
        self.assertEqual(len(trinket_items), 0)


class TestHoH2ShopAndChestChecksMax(HoH2TestBase):
    """Floor shop checks and dungeon chest checks scale up to 20 per zone (120 each)."""

    options: ClassVar[dict[str, Any]] = {
        "include_shop_checks": True,
        "shop_checks_per_zone": 20,
        "include_chest_checks": True,
        "chest_checks_per_zone": 20,
    }

    def test_max_shop_and_chest_locations_created(self) -> None:
        world_locs = set(self.world.multiworld.regions.location_cache[1].keys())
        self.assertEqual(len(SHOP_CHECK_LOCATIONS), 120)
        self.assertEqual(len(CHEST_CHECK_LOCATIONS), 120)
        for loc_name in SHOP_CHECK_LOCATIONS:
            self.assertIn(loc_name, world_locs)
        for loc_name in CHEST_CHECK_LOCATIONS:
            self.assertIn(loc_name, world_locs)

    def test_zone_gating_on_shop_and_chest_checks(self) -> None:
        self.assertTrue(self.can_reach_location("Act 1 Shop Item 1"))
        self.assertTrue(self.can_reach_location("Act 1 Chest Drop 20"))
        self.assertFalse(self.can_reach_location("Act 2 Shop Item 1"))
        self.assertFalse(self.can_reach_location("Act 6 Chest Drop 1"))
        self.collect_by_name(["Progressive Guild Hall", "Progressive Blacksmith"])
        self.assertTrue(self.can_reach_location("Act 2 Shop Item 1"))
        self.assertTrue(self.can_reach_location("Act 2 Chest Drop 20"))


class TestHoH2ClientBridge(unittest.IsolatedAsyncioTestCase):
    def test_serialize_incoming_sval(self) -> None:
        sval = serialize_incoming_sval(
            {
                "connected": True,
                "death_link_seq": 2,
                "slot_data": {
                    "goal": 0,
                    "ng_plus_goal": 1,
                    "include_celestial_ruins_dlc": True,
                    "include_shop_checks": True,
                    "shop_checks_per_zone": 12,
                    "include_chest_checks": True,
                    "chest_checks_per_zone": 8,
                },
                "items_received": [{"index": 0, "item_id": 260001}],
                "feed_lines": ["\x1b[32mBrian\x1b[0m found \x1b[35mGuild Hall\x1b[0m"],
            }
        )
        self.assertIn('<bool name="connected">true</bool>', sval)
        self.assertIn('<int name="item_id">260001</int>', sval)
        self.assertIn('<bool name="include_celestial_ruins_dlc">true</bool>', sval)
        self.assertIn('<int name="shop_checks_per_zone">12</int>', sval)
        self.assertIn('<int name="chest_checks_per_zone">8</int>', sval)
        self.assertIn('<string name="feed">Brian found Guild Hall</string>', sval)
        self.assertNotIn("\x1b", sval)

    async def test_poll_outgoing_log_and_json(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            hoh2_dir = Path(tmp)
            ctx = HoH2Context(None, None)
            try:
                ctx.set_hoh2_dir(hoh2_dir)
                totem_id = LOCATION_NAME_TO_ID["Boss: Totem Pole"]
                (hoh2_dir / "HWR2.exe.log").write_text(
                    f"INFO [AP_CHECK] {totem_id}\nINFO [AP_GOAL]\nINFO [AP_DEATH] Fell to Totem Pole\n",
                    encoding="utf-8",
                )
                checked, victory, death = ctx.poll_outgoing_bridge()
                self.assertIn(totem_id, checked)
                self.assertTrue(victory)
                self.assertEqual(death, "Fell to Totem Pole")
            finally:
                ctx.keep_alive_task.cancel()

    async def test_room_switch_clears_cached_progress(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            game_dir = Path(tmp)
            ctx = HoH2Context(None, None)
            try:
                ctx.set_hoh2_dir(game_dir)
                ctx.seed_name = "seed-a"
                ctx.on_package("Connected", {"slot": 1, "slot_data": {}})

                log_file = game_dir / "HWR2.exe.log"
                log_file.write_text("[AP_CHECK] 260001\n[AP_GOAL]\n", encoding="utf-8")
                ctx.death_link_seq = 2
                checked, victory, _ = ctx.poll_outgoing_bridge()
                self.assertEqual(checked, {260001})
                self.assertTrue(victory)

                # Switching to a different room/slot must not carry over previous checks, victory, or DeathLinks
                ctx.seed_name = "seed-b"
                ctx.on_package("Connected", {"slot": 2, "slot_data": {}})
                checked_after, victory_after, _ = ctx.poll_outgoing_bridge()
                self.assertEqual(checked_after, set())
                self.assertFalse(victory_after)
                self.assertEqual(ctx.death_link_seq, 0)
            finally:
                ctx.keep_alive_task.cancel()

    def test_cvar_serialization_and_cfg_update(self) -> None:
        from ..client import serialize_incoming_cvars, update_hoh2_cfg

        payload = {
            "connected": True,
            "death_link_seq": 3,
            "slot_data": {
                "goal": 1,
                "ng_plus_goal": 2,
                "include_celestial_ruins_dlc": True,
                "building_unlock_mode": 1,
                "gear_sanity": True,
                "include_shop_checks": True,
                "shop_checks_per_zone": 8,
                "include_chest_checks": True,
                "chest_checks_per_zone": 6,
            },
            "items_received": [
                {"index": 0, "item_id": 260001},
                {"index": 1, "item_id": 260201},
            ],
        }
        cvars = serialize_incoming_cvars(payload)
        self.assertEqual(cvars["ap_connected"], "true")
        self.assertEqual(cvars["ap_goal"], "1")
        self.assertEqual(cvars["ap_items"], "0:260001,1:260201")
        self.assertEqual(cvars["ap_shop_checks_per_zone"], "8")
        self.assertEqual(cvars["ap_chest_checks_per_zone"], "6")

        with tempfile.TemporaryDirectory() as tmp:
            cfg = Path(tmp) / "HWR2.exe.cfg"
            cfg.write_text("v_fps_limit 250\nap_goal 0\nsnd_volume 0.3\n", encoding="utf-8")
            update_hoh2_cfg(cfg, cvars)
            lines = cfg.read_text(encoding="utf-8").splitlines()
            self.assertIn("v_fps_limit 250", lines)
            self.assertIn("snd_volume 0.3", lines)
            self.assertIn("ap_goal 1", lines)
            self.assertIn("ap_items 0:260001,1:260201", lines)
            self.assertEqual(sum(1 for line in lines if line.startswith("ap_goal ")), 1)


class TestHoH2PlaytestEnhancements(HoH2TestBase):
    """Skip intro, accomplishments, shuffled potion upgrades, NG+ level checks, and stat boosts."""

    options: ClassVar[dict[str, Any]] = {
        "skip_intro": True,
        "include_accomplishments": True,
        "shuffle_potion_upgrades": True,
        "include_level_checks": True,
        "ng_plus_goal": 2,
        "auto_build_buildings": True,
        "move_speed_boost": 25,
        "dash_recharge_boost": 40,
        "damage_boost": 30,
        "health_boost": 30,
        "attack_speed_boost": 25,
    }

    def test_skip_intro_excludes_intro_location(self) -> None:
        world_locs = set(self.world.multiworld.regions.location_cache[1].keys())
        self.assertNotIn("Rescue Townsfolk (Intro)", world_locs)

    def test_accomplishments_and_level_checks_and_potions(self) -> None:
        world_locs = set(self.world.multiworld.regions.location_cache[1].keys())
        for loc_name in ACCOMPLISHMENT_LOCATIONS:
            self.assertIn(loc_name, world_locs)
        for loc_name in APOTHECARY_POTION_LOCATIONS:
            self.assertIn(loc_name, world_locs)
        # ng_plus_goal=2 => levels 2..30 inclusive (29 checks), level 31 excluded
        for lvl in range(2, 31):
            self.assertIn(f"Character Level {lvl}", world_locs)
        self.assertNotIn("Character Level 31", world_locs)

        pool_names = [item.name for item in self.multiworld.itempool]
        self.assertEqual(pool_names.count("Progressive Potion Charges"), 4)
        self.assertEqual(pool_names.count("Progressive Potion Healing"), 5)
        self.assertEqual(pool_names.count("Progressive Potion Mana"), 5)

        self.assertFalse(self.can_reach_location("Apothecary: Potion Charges 1"))
        self.collect_by_name(["Apothecary Unlock"])
        self.assertTrue(self.can_reach_location("Apothecary: Potion Charges 1"))

    def test_slot_data_contains_stat_boosts_and_toggles(self) -> None:
        slot_data = self.world.fill_slot_data()
        self.assertEqual(slot_data["skip_intro"], 1)
        self.assertEqual(slot_data["auto_build_buildings"], 1)
        self.assertEqual(slot_data["move_speed_boost"], 25)
        self.assertEqual(slot_data["dash_recharge_boost"], 40)
        self.assertEqual(slot_data["damage_boost"], 30)
        self.assertEqual(slot_data["health_boost"], 30)
        self.assertEqual(slot_data["attack_speed_boost"], 25)
