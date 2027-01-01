namespace HoH2Archipelago
{
	// Item IDs — must match worlds/hoh2/items.py
	const int ITEM_PROG_GUILD_HALL       = 260001;
	const int ITEM_PROG_BLACKSMITH       = 260002;
	const int ITEM_PROG_MAGIC_SHOP       = 260003;
	const int ITEM_PROG_CHAPEL           = 260004;
	const int ITEM_PROG_TRAINING_GROUNDS = 260005;
	const int ITEM_UNLOCK_GENERAL_STORE  = 260006;
	const int ITEM_UNLOCK_HUNTERS_CABIN  = 260007;
	const int ITEM_UNLOCK_TAVERN         = 260008;
	const int ITEM_UNLOCK_TRADING_POST   = 260009;
	const int ITEM_UNLOCK_APOTHECARY     = 260010;
	const int ITEM_UNLOCK_ARCHITECT      = 260011;
	const int ITEM_UNLOCK_LIBRARY        = 260012;
	const int ITEM_UNLOCK_TAILOR         = 260013;
	const int ITEM_UNLOCK_ENCHANTER      = 260014;
	const int ITEM_GRIFFIN_MAP_DESK      = 260015;
	const int ITEM_CELESTIAL_RUINS_KEY   = 260016;

	const int ITEM_CLASS_ROGUE           = 260101;
	const int ITEM_CLASS_WARLOCK         = 260102;
	const int ITEM_CLASS_SORCERER        = 260103;
	const int ITEM_CLASS_PRIEST          = 260104;
	const int ITEM_DARK_CITADEL_SHORTCUT = 260105;
	const int ITEM_BOON_VALOR            = 260106;
	const int ITEM_BOON_ARCANE           = 260107;
	const int ITEM_BOON_HUNT             = 260108;
	const int ITEM_BOON_AVARICE          = 260109;
	const int ITEM_BOON_BENEVOLENCE      = 260110;
	const int ITEM_PERSISTENT_TRINKET_COMMON   = 260111;
	const int ITEM_PERSISTENT_TRINKET_UNCOMMON = 260112;
	const int ITEM_PERSISTENT_TRINKET_RARE     = 260113;
	const int ITEM_PERSISTENT_TRINKET_EPIC     = 260114;
	const int ITEM_PROG_POTION_CHARGES         = 260115;
	const int ITEM_PROG_POTION_HEALING         = 260116;
	const int ITEM_PROG_POTION_MANA            = 260117;

	const int ITEM_GOLD_POUCH            = 260201;
	const int ITEM_WOOD_BUNDLE           = 260202;
	const int ITEM_STONE_BUNDLE          = 260203;
	const int ITEM_CRYSTAL_BUNDLE        = 260204;
	const int ITEM_IRON_BUNDLE           = 260205;
	const int ITEM_XP_TOME               = 260206;

	const int ITEM_TRAP_CURSE            = 260301;
	const int ITEM_TRAP_TAX              = 260302;
	const int ITEM_TRAP_AMBUSH           = 260303;

	// Location IDs — must match worlds/hoh2/locations.py
	const int LOC_INTRO                  = 260001;

	const int LOC_FOREST_1               = 260010;
	const int LOC_FOREST_2               = 260011;
	const int LOC_DARK_CAVES_1           = 260012;
	const int LOC_DARK_CAVES_2           = 260013;
	const int LOC_BOSS_TOTEM_POLE        = 260014;

	const int LOC_FOREST_3               = 260020;
	const int LOC_TEMPLE_1               = 260021;
	const int LOC_CRYPT_1                = 260022;
	const int LOC_CRYPT_2                = 260023;
	const int LOC_BOSS_SHADOW_FACE       = 260024;

	const int LOC_DUNGEON_1              = 260030;
	const int LOC_DUNGEON_2              = 260031;
	const int LOC_BOSS_ARISTA            = 260032;

	const int LOC_BARRACKS_1             = 260040;
	const int LOC_BARRACKS_2             = 260041;
	const int LOC_BOSS_HARBINGERS        = 260042;

	const int LOC_COURTS_1               = 260050;
	const int LOC_COURTS_2               = 260051;
	const int LOC_BOSS_SERPENTS          = 260052;

	const int LOC_DARK_HALLS_1           = 260060;
	const int LOC_BOSS_AVATAR            = 260061;

	const int LOC_RESCUE_BLACKSMITH      = 260101;
	const int LOC_RESCUE_DYER            = 260102;
	const int LOC_RESCUE_ROGUE           = 260103;
	const int LOC_RESCUE_WARLOCK         = 260104;
	const int LOC_RESCUE_ARCHITECT       = 260105;
	const int LOC_RESCUE_LIBRARIAN       = 260106;
	const int LOC_RESCUE_SORCERER        = 260107;
	const int LOC_RESCUE_ENCHANTER       = 260108;

	const int LOC_BLDG_GUILD_HALL_1      = 260201;
	const int LOC_BLDG_GUILD_HALL_2      = 260202;
	const int LOC_BLDG_GUILD_HALL_3      = 260203;
	const int LOC_BLDG_GUILD_HALL_4      = 260204;
	const int LOC_BLDG_GUILD_HALL_5      = 260205;
	const int LOC_BLDG_BLACKSMITH_1      = 260206;
	const int LOC_BLDG_BLACKSMITH_2      = 260207;
	const int LOC_BLDG_BLACKSMITH_3      = 260208;
	const int LOC_BLDG_BLACKSMITH_4      = 260209;
	const int LOC_BLDG_MAGIC_SHOP_1      = 260210;
	const int LOC_BLDG_MAGIC_SHOP_2      = 260211;
	const int LOC_BLDG_MAGIC_SHOP_3      = 260212;
	const int LOC_BLDG_CHAPEL_1          = 260213;
	const int LOC_BLDG_CHAPEL_2          = 260214;
	const int LOC_BLDG_CHAPEL_3          = 260215;
	const int LOC_BLDG_TRAINING_1        = 260216;
	const int LOC_BLDG_TRAINING_2        = 260217;
	const int LOC_BLDG_GENERAL_STORE_1   = 260218;
	const int LOC_BLDG_HUNTERS_CABIN_1   = 260219;
	const int LOC_BLDG_TAVERN_1          = 260220;
	const int LOC_BLDG_TRADING_POST_1    = 260221;
	const int LOC_BLDG_APOTHECARY_1      = 260222;
	const int LOC_BLDG_ARCHITECT_1       = 260223;
	const int LOC_BLDG_LIBRARY_1         = 260224;
	const int LOC_BLDG_TAILOR_1          = 260225;
	const int LOC_BLDG_ENCHANTER_1       = 260226;

	const int LOC_SIDE_SPIDER_QUEEN      = 260301;
	const int LOC_SIDE_BANDIT_LORD       = 260302;
	const int LOC_SIDE_WRAITH            = 260303;

	const int LOC_DLC_TRIAL_VALOR        = 260401;
	const int LOC_DLC_TRIAL_ARCANE       = 260402;
	const int LOC_DLC_TRIAL_HUNT         = 260403;
	const int LOC_DLC_TRIAL_AVARICE      = 260404;
	const int LOC_DLC_TRIAL_BENEVOLENCE  = 260405;
	const int LOC_DLC_UNLOCK_PRIEST      = 260406;

	// Gear Sanity (non-starting Common slots: Head, Hands, Back + all 8 Uncommon & Rare slots = 19 checks)
	const int LOC_GEAR_MAINHAND_UNCOMMON = 260502;
	const int LOC_GEAR_MAINHAND_RARE     = 260503;
	const int LOC_GEAR_OFFHAND_UNCOMMON  = 260505;
	const int LOC_GEAR_OFFHAND_RARE      = 260506;
	const int LOC_GEAR_TWOHAND_UNCOMMON  = 260508;
	const int LOC_GEAR_TWOHAND_RARE      = 260509;
	const int LOC_GEAR_HEAD_COMMON       = 260510;
	const int LOC_GEAR_HEAD_UNCOMMON     = 260511;
	const int LOC_GEAR_HEAD_RARE         = 260512;
	const int LOC_GEAR_CHEST_UNCOMMON    = 260514;
	const int LOC_GEAR_CHEST_RARE        = 260515;
	const int LOC_GEAR_FEET_UNCOMMON     = 260517;
	const int LOC_GEAR_FEET_RARE         = 260518;
	const int LOC_GEAR_HANDS_COMMON      = 260519;
	const int LOC_GEAR_HANDS_UNCOMMON    = 260520;
	const int LOC_GEAR_HANDS_RARE        = 260521;
	const int LOC_GEAR_BACK_COMMON       = 260522;
	const int LOC_GEAR_BACK_UNCOMMON     = 260523;
	const int LOC_GEAR_BACK_RARE         = 260524;

	// Floor Shop / Trader Checks (6 Dark Citadel zones x up to 20 items: 260600-260719)
	const int LOC_SHOP_BASE              = 260600;
	// Dungeon Chest Checks replacing trinket drops (6 Dark Citadel zones x up to 20 drops: 260800-260919)
	const int LOC_CHEST_BASE             = 260800;
	const int MAX_ZONE_CHECKS            = 20;

	// Accomplishments (261000-261019)
	const int LOC_ACCOMPLISHMENT_BASE    = 261000;
	// Generic Character Levels (Levels 2-35: 261100-261133)
	const int LOC_LEVEL_BASE             = 261100;
	// Shuffled Apothecary Potion Upgrades (14 checks: 261200-261213)
	const int LOC_APOTHECARY_BASE        = 261200;

	// Goal enum — must match worlds/hoh2/options.py
	const int GOAL_AVATAR                = 0;
	const int GOAL_ALL_BASE_BOSSES       = 1;
	const int GOAL_CELESTIAL_CHAMPION    = 2;

	// Building unlock mode — must match worlds/hoh2/options.py
	const int BUILDING_MODE_UNGROUPED    = 0;
	const int BUILDING_MODE_GROUPED      = 1;
}
