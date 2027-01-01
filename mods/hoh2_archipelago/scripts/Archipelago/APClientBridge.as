namespace HoH2Archipelago
{
	int g_lastProcessedItemIndex = -1;
	int g_lastDeathLinkSeq = 0;
	int g_goalType = GOAL_AVATAR;
	int g_ngPlusGoal = 0;
	bool g_dlcEnabled = false;
	int g_buildingUnlockMode = BUILDING_MODE_UNGROUPED;
	bool g_gearSanity = false;
	bool g_includeShopChecks = false;
	int g_shopChecksPerZone = 0;
	bool g_includeChestChecks = false;
	int g_chestChecksPerZone = 0;
	int g_groupedConstructionTier = 0;
	bool g_goalSent = false;
	bool g_ignoringDeathLink = false;

	int g_pollTimerMs = 0;
	const int POLL_INTERVAL_MS = 1000;

	uint g_lastMissionHash = 0;
	uint g_lastLevelIndex = 999;
	int g_lastMissionState = -1;

	array<int> g_sentChecks;
	array<uint> g_apGrantedFlags;
	array<string> g_pendingBuildings;
	array<uint> g_persistentTrinketHashes;
	array<int> g_pendingTrinketQualities;

	bool HasSentCheck(int locId)
	{
		return g_sentChecks.find(locId) >= 0;
	}

	bool IsApGrantedFlag(uint flagHash)
	{
		return g_apGrantedFlags.find(flagHash) >= 0;
	}

	void SetApGrantedTownFlag(TownRecord@ town, const string &in flagName)
	{
		if (town is null)
			return;
		uint flagHash = HashString(flagName);
		if (!town.HasTownFlag(flagHash) && !IsApGrantedFlag(flagHash))
			g_apGrantedFlags.insertLast(flagHash);
		town.SetTownFlag(flagHash, true, false);
	}

	void SendLocationCheck(int locId)
	{
		if (!HasSentCheck(locId))
		{
			g_sentChecks.insertLast(locId);
			print("[AP_CHECK] " + locId);
		}
		EvaluateGoalCompletion();
	}

	void ReplayAllSentChecks()
	{
		for (uint i = 0; i < g_sentChecks.length(); i++)
			print("[AP_CHECK] " + g_sentChecks[i]);
		if (g_goalSent)
			print("[AP_GOAL]");
	}

	PlayerRecord@ GetLocalPlayerRecord()
	{
		for (uint i = 0; i < g_players.length(); i++)
		{
			if (g_players[i].local)
				return g_players[i];
		}
		return null;
	}

	bool TryBuildOrUpgradeBuilding(TownRecord@ town, const string &in buildingId)
	{
		if (town is null)
			return false;
		uint bHash = HashString(buildingId);
		auto def = BuildingManagement::BuildingDef::Get(bHash);
		if (def is null)
			return true;

		if (town.GetVariationOnBuilding(bHash) >= 0)
		{
			town.IncrementVariationOnBuilding(def);
			return true;
		}

		if (def.m_plotHash == 0)
		{
			town.AddBuilding(def, null, 0);
			return true;
		}

		array<WorldScript::BuildingPlot@> plots;
		for (uint i = 0; i < town.m_plots.length(); i++)
		{
			if (def.m_plotHash != town.m_plots[i].m_plotDefHash)
				continue;
			if (!town.m_plots[i].IsBuildable())
				continue;
			plots.insertLast(town.m_plots[i]);
		}
		if (plots.length() > 0)
		{
			town.AddBuilding(def, plots[randi(plots.length())], 0);
			return true;
		}
		return false;
	}

	void GrantBuildingOrUpgrade(TownRecord@ town, const string &in buildingId)
	{
		if (!TryBuildOrUpgradeBuilding(town, buildingId))
			g_pendingBuildings.insertLast(buildingId);
	}

	void ProcessPendingBuildings()
	{
		auto town = g_myTownRecord;
		if (town is null || g_pendingBuildings.length() == 0)
			return;

		array<string> remaining;
		for (uint i = 0; i < g_pendingBuildings.length(); i++)
		{
			if (!TryBuildOrUpgradeBuilding(town, g_pendingBuildings[i]))
				remaining.insertLast(g_pendingBuildings[i]);
		}
		g_pendingBuildings = remaining;
	}

	void GrantGroupedConstructionTier(TownRecord@ town, int tier)
	{
		if (tier == 1)
		{
			GrantBuildingOrUpgrade(town, "guild_hall");
			SetApGrantedTownFlag(town, "mission_story_unlocked_blacksmith");
			GrantBuildingOrUpgrade(town, "blacksmith");
			GrantBuildingOrUpgrade(town, "training_grounds");
			GrantBuildingOrUpgrade(town, "general_store");
			GrantBuildingOrUpgrade(town, "hunters_cabin");
		}
		else if (tier == 2)
		{
			GrantBuildingOrUpgrade(town, "guild_hall");
			GrantBuildingOrUpgrade(town, "blacksmith");
			GrantBuildingOrUpgrade(town, "magic_shop");
			GrantBuildingOrUpgrade(town, "chapel");
			GrantBuildingOrUpgrade(town, "training_grounds");
			GrantBuildingOrUpgrade(town, "tavern");
			GrantBuildingOrUpgrade(town, "trading_post");
			SetApGrantedTownFlag(town, "mission_story_unlocked_dyer");
			GrantBuildingOrUpgrade(town, "tailor");
			GrantBuildingOrUpgrade(town, "apothecary");
			SetApGrantedTownFlag(town, "mission_story_unlocked_enchanter");
			GrantBuildingOrUpgrade(town, "enchanter");
		}
		else if (tier == 3)
		{
			GrantBuildingOrUpgrade(town, "guild_hall");
			GrantBuildingOrUpgrade(town, "blacksmith");
			GrantBuildingOrUpgrade(town, "magic_shop");
			GrantBuildingOrUpgrade(town, "chapel");
			SetApGrantedTownFlag(town, "mission_story_unlocked_architect");
			GrantBuildingOrUpgrade(town, "architect");
			SetApGrantedTownFlag(town, "mission_story_unlocked_librarian");
			GrantBuildingOrUpgrade(town, "library");
		}
		else if (tier == 4)
		{
			GrantBuildingOrUpgrade(town, "guild_hall");
			GrantBuildingOrUpgrade(town, "blacksmith");
			GrantBuildingOrUpgrade(town, "magic_shop");
			GrantBuildingOrUpgrade(town, "chapel");
		}
		else if (tier >= 5)
		{
			GrantBuildingOrUpgrade(town, "guild_hall");
		}
	}

	void GrantPersistentTrinket(PlayerRecord@ plr, Item::Quality quality)
	{
		if (plr is null || plr.trinketInventory is null)
		{
			g_pendingTrinketQualities.insertLast(int(quality));
			return;
		}
		auto trinket = Item::GetRandomTrinket(plr, quality);
		if (trinket is null)
			return;
		if (g_persistentTrinketHashes.find(trinket.m_idHash) < 0)
			g_persistentTrinketHashes.insertLast(trinket.m_idHash);
		if (!plr.trinketInventory.HasItem(trinket.m_idHash))
			plr.trinketInventory.Add(trinket);
	}

	void EnsurePersistentTrinkets()
	{
		auto plr = GetLocalPlayerRecord();
		if (plr is null || plr.trinketInventory is null)
			return;

		if (g_pendingTrinketQualities.length() > 0)
		{
			array<int> pending = g_pendingTrinketQualities;
			g_pendingTrinketQualities.removeRange(0, g_pendingTrinketQualities.length());
			for (uint i = 0; i < pending.length(); i++)
				GrantPersistentTrinket(plr, Item::Quality(pending[i]));
		}

		for (uint i = 0; i < g_persistentTrinketHashes.length(); i++)
		{
			uint tHash = g_persistentTrinketHashes[i];
			if (!plr.trinketInventory.HasItem(tHash))
			{
				auto trinket = Item::Trinket::Get(tHash);
				if (trinket !is null)
					plr.trinketInventory.Add(trinket);
			}
		}
	}

	void ApplyReceivedItem(int itemId)
	{
		auto town = g_myTownRecord;
		auto plr = GetLocalPlayerRecord();

		switch (itemId)
		{
			// Town buildings & unlocks
			case ITEM_PROG_GUILD_HALL:
				if (g_buildingUnlockMode == BUILDING_MODE_GROUPED)
				{
					g_groupedConstructionTier++;
					GrantGroupedConstructionTier(town, g_groupedConstructionTier);
				}
				else
				{
					GrantBuildingOrUpgrade(town, "guild_hall");
				}
				break;
			case ITEM_PROG_BLACKSMITH:
				SetApGrantedTownFlag(town, "mission_story_unlocked_blacksmith");
				GrantBuildingOrUpgrade(town, "blacksmith");
				break;
			case ITEM_PROG_MAGIC_SHOP:
				GrantBuildingOrUpgrade(town, "magic_shop");
				break;
			case ITEM_PROG_CHAPEL:
				GrantBuildingOrUpgrade(town, "chapel");
				break;
			case ITEM_PROG_TRAINING_GROUNDS:
				GrantBuildingOrUpgrade(town, "training_grounds");
				break;
			case ITEM_UNLOCK_GENERAL_STORE:
				GrantBuildingOrUpgrade(town, "general_store");
				break;
			case ITEM_UNLOCK_HUNTERS_CABIN:
				GrantBuildingOrUpgrade(town, "hunters_cabin");
				break;
			case ITEM_UNLOCK_TAVERN:
				GrantBuildingOrUpgrade(town, "tavern");
				break;
			case ITEM_UNLOCK_TRADING_POST:
				GrantBuildingOrUpgrade(town, "trading_post");
				break;
			case ITEM_UNLOCK_APOTHECARY:
				GrantBuildingOrUpgrade(town, "apothecary");
				break;
			case ITEM_UNLOCK_ARCHITECT:
				SetApGrantedTownFlag(town, "mission_story_unlocked_architect");
				GrantBuildingOrUpgrade(town, "architect");
				break;
			case ITEM_UNLOCK_LIBRARY:
				SetApGrantedTownFlag(town, "mission_story_unlocked_librarian");
				GrantBuildingOrUpgrade(town, "library");
				break;
			case ITEM_UNLOCK_TAILOR:
				SetApGrantedTownFlag(town, "mission_story_unlocked_dyer");
				GrantBuildingOrUpgrade(town, "tailor");
				break;
			case ITEM_UNLOCK_ENCHANTER:
				SetApGrantedTownFlag(town, "mission_story_unlocked_enchanter");
				GrantBuildingOrUpgrade(town, "enchanter");
				break;
			case ITEM_GRIFFIN_MAP_DESK:
				if (town !is null)
					town.SetTownFlag(HashString("ap_griffin_map_desk"), true, false);
				break;
			case ITEM_CELESTIAL_RUINS_KEY:
				if (town !is null)
					town.SetTownFlag(HashString("ap_celestial_ruins_key"), true, false);
				break;

			// Hidden classes & shortcuts
			case ITEM_CLASS_ROGUE:
				SetApGrantedTownFlag(town, "unlocked_class_rogue");
				break;
			case ITEM_CLASS_WARLOCK:
				SetApGrantedTownFlag(town, "unlocked_class_warlock");
				break;
			case ITEM_CLASS_SORCERER:
				SetApGrantedTownFlag(town, "unlocked_class_sorcerer");
				break;
			case ITEM_CLASS_PRIEST:
				SetApGrantedTownFlag(town, "unlocked_class_priest");
				break;
			case ITEM_DARK_CITADEL_SHORTCUT:
				SetApGrantedTownFlag(town, "mission_story_unlocked_architect");
				break;

			// Spirit Boons (DLC — logical placeholders for v0.1)
			case ITEM_BOON_VALOR:
				if (town !is null) town.SetTownFlag(HashString("ap_boon_valor"), true, false);
				break;
			case ITEM_BOON_ARCANE:
				if (town !is null) town.SetTownFlag(HashString("ap_boon_arcane"), true, false);
				break;
			case ITEM_BOON_HUNT:
				if (town !is null) town.SetTownFlag(HashString("ap_boon_hunt"), true, false);
				break;
			case ITEM_BOON_AVARICE:
				if (town !is null) town.SetTownFlag(HashString("ap_boon_avarice"), true, false);
				break;
			case ITEM_BOON_BENEVOLENCE:
				if (town !is null) town.SetTownFlag(HashString("ap_boon_benevolence"), true, false);
				break;

			// Persistent Trinkets (do not reset between runs)
			case ITEM_PERSISTENT_TRINKET_COMMON:
				GrantPersistentTrinket(plr, Item::Quality::Common);
				break;
			case ITEM_PERSISTENT_TRINKET_UNCOMMON:
				GrantPersistentTrinket(plr, Item::Quality::Uncommon);
				break;
			case ITEM_PERSISTENT_TRINKET_RARE:
				GrantPersistentTrinket(plr, Item::Quality::Rare);
				break;
			case ITEM_PERSISTENT_TRINKET_EPIC:
				GrantPersistentTrinket(plr, Item::Quality::Epic);
				break;

			// Filler resource bundles
			case ITEM_GOLD_POUCH:
				if (plr !is null) plr.GiveMaterial(MaterialType::Gold, 500, true);
				break;
			case ITEM_WOOD_BUNDLE:
				if (plr !is null) plr.GiveMaterial(MaterialType::Wood, 25, true);
				break;
			case ITEM_STONE_BUNDLE:
				if (plr !is null) plr.GiveMaterial(MaterialType::Stone, 25, true);
				break;
			case ITEM_CRYSTAL_BUNDLE:
				if (plr !is null) plr.GiveMaterial(MaterialType::Crystals, 20, true);
				break;
			case ITEM_IRON_BUNDLE:
				if (plr !is null) plr.GiveMaterial(MaterialType::Iron, 10, true);
				break;
			case ITEM_XP_TOME:
				if (plr !is null) plr.GiveExperience(2500, true);
				break;

			// Traps
			case ITEM_TRAP_CURSE:
				if (plr !is null) plr.GiveShadowCurse(null, 5.0f, true);
				break;
			case ITEM_TRAP_TAX:
				if (plr !is null) plr.GiveMaterial(MaterialType::Gold, -250, true);
				break;
			case ITEM_TRAP_AMBUSH:
				if (plr !is null) plr.GiveShadowCurse(null, 3.0f, true);
				break;
		}
	}

	bool g_cvarsRegistered = false;

	void EnsureCvarsRegistered()
	{
		if (g_cvarsRegistered)
			return;
		g_cvarsRegistered = true;

		if (!VarExists("ap_connected")) AddVar("ap_connected", false);
		if (!VarExists("ap_goal")) AddVar("ap_goal", GOAL_AVATAR);
		if (!VarExists("ap_ng_plus_goal")) AddVar("ap_ng_plus_goal", 0);
		if (!VarExists("ap_dlc_enabled")) AddVar("ap_dlc_enabled", false);
		if (!VarExists("ap_building_mode")) AddVar("ap_building_mode", BUILDING_MODE_UNGROUPED);
		if (!VarExists("ap_gear_sanity")) AddVar("ap_gear_sanity", false);
		if (!VarExists("ap_shop_checks")) AddVar("ap_shop_checks", false);
		if (!VarExists("ap_shop_checks_per_zone")) AddVar("ap_shop_checks_per_zone", 0);
		if (!VarExists("ap_chest_checks")) AddVar("ap_chest_checks", false);
		if (!VarExists("ap_chest_checks_per_zone")) AddVar("ap_chest_checks_per_zone", 0);
		if (!VarExists("ap_death_link_seq")) AddVar("ap_death_link_seq", 0);
		if (!VarExists("ap_items")) AddVar("ap_items", "");
	}

	void SyncSvalBridgeToCvars()
	{
		SValue@ data = Resources::GetSValue("ap_bridge/ap_incoming.sval");
		if (data is null)
			return;

		UnitPtr u;
		bool connected = GetParamBool(u, data, "connected", false, false);
		SetVar("ap_connected", connected);
		if (!connected)
			return;
		SetVar("ap_goal", GetParamInt(u, data, "goal", false, GOAL_AVATAR));
		SetVar("ap_ng_plus_goal", GetParamInt(u, data, "ng_plus_goal", false, 0));
		SetVar("ap_dlc_enabled", GetParamBool(u, data, "include_celestial_ruins_dlc", false, false));
		SetVar("ap_building_mode", GetParamInt(u, data, "building_unlock_mode", false, BUILDING_MODE_UNGROUPED));
		SetVar("ap_gear_sanity", GetParamBool(u, data, "gear_sanity", false, false));
		SetVar("ap_shop_checks", GetParamBool(u, data, "include_shop_checks", false, false));
		SetVar("ap_shop_checks_per_zone", GetParamInt(u, data, "shop_checks_per_zone", false, 0));
		SetVar("ap_chest_checks", GetParamBool(u, data, "include_chest_checks", false, false));
		SetVar("ap_chest_checks_per_zone", GetParamInt(u, data, "chest_checks_per_zone", false, 0));
		SetVar("ap_death_link_seq", GetParamInt(u, data, "death_link_seq", false, 0));

		auto arr = GetParamArray(u, data, "items", false);
		if (arr is null)
			return;

		string csv = "";
		for (uint i = 0; i < arr.length(); i++)
		{
			SValue@ entry = arr[i];
			if (entry is null)
				continue;
			int idx = GetParamInt(u, entry, "index", false, -1);
			int itemId = GetParamInt(u, entry, "item_id", false, 0);
			if (idx >= 0 && itemId > 0)
			{
				if (csv.length() > 0)
					csv += ",";
				csv += "" + idx + ":" + itemId;
			}
		}
		SetVar("ap_items", csv);
	}

	void PollIncomingBridge()
	{
		EnsureCvarsRegistered();
		SyncSvalBridgeToCvars();

		if (!GetVarBool("ap_connected"))
			return;

		g_goalType = GetVarInt("ap_goal");
		g_ngPlusGoal = GetVarInt("ap_ng_plus_goal");
		g_dlcEnabled = GetVarBool("ap_dlc_enabled");
		g_buildingUnlockMode = GetVarInt("ap_building_mode");
		g_gearSanity = GetVarBool("ap_gear_sanity");
		g_includeShopChecks = GetVarBool("ap_shop_checks");
		g_shopChecksPerZone = GetVarInt("ap_shop_checks_per_zone");
		g_includeChestChecks = GetVarBool("ap_chest_checks");
		g_chestChecksPerZone = GetVarInt("ap_chest_checks_per_zone");

		int dlSeq = GetVarInt("ap_death_link_seq");
		if (dlSeq < g_lastDeathLinkSeq)
			g_lastDeathLinkSeq = dlSeq;
		if (dlSeq > g_lastDeathLinkSeq)
		{
			g_lastDeathLinkSeq = dlSeq;
			auto plr = GetLocalPlayerRecord();
			if (plr !is null && plr.actor !is null && !plr.IsDead())
			{
				g_ignoringDeathLink = true;
				plr.KillSoulLinked();
				g_ignoringDeathLink = false;
			}
		}

		string itemsCsv = GetVarString("ap_items");
		if (itemsCsv.length() == 0 || itemsCsv == "\"\"" || itemsCsv == "none")
			return;

		array<string>@ pairs = itemsCsv.split(",");
		for (uint i = 0; i < pairs.length(); i++)
		{
			array<string>@ parts = pairs[i].split(":");
			if (parts.length() != 2)
				continue;
			int idx = parseInt(parts[0]);
			int itemId = parseInt(parts[1]);
			if (idx > g_lastProcessedItemIndex && itemId > 0)
			{
				ApplyReceivedItem(itemId);
				g_lastProcessedItemIndex = idx;
			}
		}
	}

	void ScanTownChecks()
	{
		auto town = g_myTownRecord;
		if (town is null)
			return;

		// NPC & Class Rescue flags (ignore flags granted by Archipelago items)
		uint hBlacksmith = HashString("mission_story_unlocked_blacksmith");
		if (town.HasTownFlag(hBlacksmith) && !IsApGrantedFlag(hBlacksmith))
			SendLocationCheck(LOC_RESCUE_BLACKSMITH);
		uint hDyer = HashString("mission_story_unlocked_dyer");
		if (town.HasTownFlag(hDyer) && !IsApGrantedFlag(hDyer))
			SendLocationCheck(LOC_RESCUE_DYER);
		uint hRogue = HashString("unlocked_class_rogue");
		if (town.HasTownFlag(hRogue) && !IsApGrantedFlag(hRogue))
			SendLocationCheck(LOC_RESCUE_ROGUE);
		uint hWarlock = HashString("unlocked_class_warlock");
		if (town.HasTownFlag(hWarlock) && !IsApGrantedFlag(hWarlock))
			SendLocationCheck(LOC_RESCUE_WARLOCK);
		uint hArchitect = HashString("mission_story_unlocked_architect");
		if (town.HasTownFlag(hArchitect) && !IsApGrantedFlag(hArchitect))
			SendLocationCheck(LOC_RESCUE_ARCHITECT);
		uint hLibrarian = HashString("mission_story_unlocked_librarian");
		if (town.HasTownFlag(hLibrarian) && !IsApGrantedFlag(hLibrarian))
			SendLocationCheck(LOC_RESCUE_LIBRARIAN);
		uint hSorcerer = HashString("unlocked_class_sorcerer");
		if (town.HasTownFlag(hSorcerer) && !IsApGrantedFlag(hSorcerer))
			SendLocationCheck(LOC_RESCUE_SORCERER);
		uint hEnchanter = HashString("mission_story_unlocked_enchanter");
		if (town.HasTownFlag(hEnchanter) && !IsApGrantedFlag(hEnchanter))
			SendLocationCheck(LOC_RESCUE_ENCHANTER);
		uint hPriest = HashString("unlocked_class_priest");
		if (g_dlcEnabled && town.HasTownFlag(hPriest) && !IsApGrantedFlag(hPriest))
			SendLocationCheck(LOC_DLC_UNLOCK_PRIEST);

		// Building tier checks (variation 0 = Tier 1, variation 1 = Tier 2, etc.)
		int gh = town.GetVariationOnBuilding(HashString("guild_hall"));
		if (gh >= 0) SendLocationCheck(LOC_BLDG_GUILD_HALL_1);
		if (gh >= 1) SendLocationCheck(LOC_BLDG_GUILD_HALL_2);
		if (gh >= 2) SendLocationCheck(LOC_BLDG_GUILD_HALL_3);
		if (gh >= 3) SendLocationCheck(LOC_BLDG_GUILD_HALL_4);
		if (gh >= 4) SendLocationCheck(LOC_BLDG_GUILD_HALL_5);

		int bs = town.GetVariationOnBuilding(HashString("blacksmith"));
		if (bs >= 0) SendLocationCheck(LOC_BLDG_BLACKSMITH_1);
		if (bs >= 1) SendLocationCheck(LOC_BLDG_BLACKSMITH_2);
		if (bs >= 2) SendLocationCheck(LOC_BLDG_BLACKSMITH_3);
		if (bs >= 3) SendLocationCheck(LOC_BLDG_BLACKSMITH_4);

		int ms = town.GetVariationOnBuilding(HashString("magic_shop"));
		if (ms >= 0) SendLocationCheck(LOC_BLDG_MAGIC_SHOP_1);
		if (ms >= 1) SendLocationCheck(LOC_BLDG_MAGIC_SHOP_2);
		if (ms >= 2) SendLocationCheck(LOC_BLDG_MAGIC_SHOP_3);

		int ch = town.GetVariationOnBuilding(HashString("chapel"));
		if (ch >= 0) SendLocationCheck(LOC_BLDG_CHAPEL_1);
		if (ch >= 1) SendLocationCheck(LOC_BLDG_CHAPEL_2);
		if (ch >= 2) SendLocationCheck(LOC_BLDG_CHAPEL_3);

		int tg = town.GetVariationOnBuilding(HashString("training_grounds"));
		if (tg >= 0) SendLocationCheck(LOC_BLDG_TRAINING_1);
		if (tg >= 1) SendLocationCheck(LOC_BLDG_TRAINING_2);

		if (town.GetVariationOnBuilding(HashString("general_store")) >= 0)
			SendLocationCheck(LOC_BLDG_GENERAL_STORE_1);
		if (town.GetVariationOnBuilding(HashString("hunters_cabin")) >= 0)
			SendLocationCheck(LOC_BLDG_HUNTERS_CABIN_1);
		if (town.GetVariationOnBuilding(HashString("tavern")) >= 0)
			SendLocationCheck(LOC_BLDG_TAVERN_1);
		if (town.GetVariationOnBuilding(HashString("trading_post")) >= 0)
			SendLocationCheck(LOC_BLDG_TRADING_POST_1);
		if (town.GetVariationOnBuilding(HashString("apothecary")) >= 0)
			SendLocationCheck(LOC_BLDG_APOTHECARY_1);
		if (town.GetVariationOnBuilding(HashString("architect")) >= 0)
			SendLocationCheck(LOC_BLDG_ARCHITECT_1);
		if (town.GetVariationOnBuilding(HashString("library")) >= 0)
			SendLocationCheck(LOC_BLDG_LIBRARY_1);
		if (town.GetVariationOnBuilding(HashString("tailor")) >= 0)
			SendLocationCheck(LOC_BLDG_TAILOR_1);
		if (town.GetVariationOnBuilding(HashString("enchanter")) >= 0)
			SendLocationCheck(LOC_BLDG_ENCHANTER_1);
	}

	void ScanMissionProgress()
	{
		auto mm = MissionManager::g_module;
		if (mm is null)
			return;

		uint mHash = mm.m_missionDefHash;
		uint lIdx = mm.m_missionLevelIndex;
		int mState = int(mm.m_missionState);

		// Floor cleared when advancing to a higher level index in The Dark Citadel
		if (mHash == HashString("dark_citadel") && mHash == g_lastMissionHash && lIdx > g_lastLevelIndex)
		{
			auto def = MissionDef::Get(mHash);
			if (def !is null && g_lastLevelIndex < def.m_levels.length())
			{
				uint clearedHash = def.m_levels[g_lastLevelIndex].m_idHash;
				if (clearedHash == HashString("forest_1")) SendLocationCheck(LOC_FOREST_1);
				else if (clearedHash == HashString("forest_2")) SendLocationCheck(LOC_FOREST_2);
				else if (clearedHash == HashString("cave_dark_1")) SendLocationCheck(LOC_DARK_CAVES_1);
				else if (clearedHash == HashString("cave_dark_2")) SendLocationCheck(LOC_DARK_CAVES_2);
				else if (clearedHash == HashString("cave_dark_boss")) SendLocationCheck(LOC_BOSS_TOTEM_POLE);
				else if (clearedHash == HashString("forest_3")) SendLocationCheck(LOC_FOREST_3);
				else if (clearedHash == HashString("temple_1")) SendLocationCheck(LOC_TEMPLE_1);
				else if (clearedHash == HashString("crypt_1")) SendLocationCheck(LOC_CRYPT_1);
				else if (clearedHash == HashString("crypt_2")) SendLocationCheck(LOC_CRYPT_2);
				else if (clearedHash == HashString("crypt_boss")) SendLocationCheck(LOC_BOSS_SHADOW_FACE);
				else if (clearedHash == HashString("dungeon_1")) SendLocationCheck(LOC_DUNGEON_1);
				else if (clearedHash == HashString("dungeon_2")) SendLocationCheck(LOC_DUNGEON_2);
				else if (clearedHash == HashString("dungeon_boss")) SendLocationCheck(LOC_BOSS_ARISTA);
				else if (clearedHash == HashString("barracks_1")) SendLocationCheck(LOC_BARRACKS_1);
				else if (clearedHash == HashString("barracks_2")) SendLocationCheck(LOC_BARRACKS_2);
				else if (clearedHash == HashString("barracks_boss")) SendLocationCheck(LOC_BOSS_HARBINGERS);
				else if (clearedHash == HashString("courts_1")) SendLocationCheck(LOC_COURTS_1);
				else if (clearedHash == HashString("courts_2")) SendLocationCheck(LOC_COURTS_2);
				else if (clearedHash == HashString("courts_boss")) SendLocationCheck(LOC_BOSS_SERPENTS);
				else if (clearedHash == HashString("dark_halls_1")) SendLocationCheck(LOC_DARK_HALLS_1);
				else if (clearedHash == HashString("dark_halls_boss")) SendLocationCheck(LOC_BOSS_AVATAR);
			}
		}

		// Mission succeeded checks
		if (mState == int(MissionManager::MissionState::Succeeded) && mState != g_lastMissionState)
		{
			if (mHash == HashString("story_intro_find_npcs"))
				SendLocationCheck(LOC_INTRO);
			else if (mHash == HashString("dark_citadel"))
				SendLocationCheck(LOC_BOSS_AVATAR);
			else if (mHash == HashString("spider_caves"))
				SendLocationCheck(LOC_SIDE_SPIDER_QUEEN);
			else if (mHash == HashString("bandit_keep"))
				SendLocationCheck(LOC_SIDE_BANDIT_LORD);
			else if (mHash == HashString("crypt"))
				SendLocationCheck(LOC_SIDE_WRAITH);
			else if (g_dlcEnabled && mHash == HashString("heaven_test_valor"))
				SendLocationCheck(LOC_DLC_TRIAL_VALOR);
			else if (g_dlcEnabled && mHash == HashString("heaven_test_arcane"))
				SendLocationCheck(LOC_DLC_TRIAL_ARCANE);
			else if (g_dlcEnabled && mHash == HashString("heaven_test_hunt"))
				SendLocationCheck(LOC_DLC_TRIAL_HUNT);
			else if (g_dlcEnabled && mHash == HashString("heaven_test_avarice"))
				SendLocationCheck(LOC_DLC_TRIAL_AVARICE);
			else if (g_dlcEnabled && mHash == HashString("heaven_test_benevolence"))
				SendLocationCheck(LOC_DLC_TRIAL_BENEVOLENCE);
		}

		g_lastMissionHash = mHash;
		g_lastLevelIndex = lIdx;
		g_lastMissionState = mState;
	}

	void EvaluateGoalCompletion()
	{
		if (g_goalSent)
			return;

		bool avatarDone = HasSentCheck(LOC_BOSS_AVATAR);
		if (g_ngPlusGoal > 0 && g_myTownRecord !is null && g_myTownRecord.m_ngp < g_ngPlusGoal)
			avatarDone = false;

		if (!avatarDone)
			return;

		bool goalMet = false;
		if (g_goalType == GOAL_AVATAR)
		{
			goalMet = true;
		}
		else if (g_goalType == GOAL_ALL_BASE_BOSSES)
		{
			goalMet = HasSentCheck(LOC_SIDE_SPIDER_QUEEN)
				&& HasSentCheck(LOC_SIDE_BANDIT_LORD)
				&& HasSentCheck(LOC_SIDE_WRAITH);
		}
		else if (g_goalType == GOAL_CELESTIAL_CHAMPION)
		{
			goalMet = HasSentCheck(LOC_DLC_TRIAL_VALOR)
				&& HasSentCheck(LOC_DLC_TRIAL_ARCANE)
				&& HasSentCheck(LOC_DLC_TRIAL_HUNT)
				&& HasSentCheck(LOC_DLC_TRIAL_AVARICE)
				&& HasSentCheck(LOC_DLC_TRIAL_BENEVOLENCE);
		}

		if (goalMet)
		{
			g_goalSent = true;
			print("[AP_GOAL]");
		}
	}

	void CheckEquipmentItem(Equipment::Equipment@ eq)
	{
		if (eq is null)
			return;

		Item::Quality q = eq.GetQuality();
		Equipment::Slot slot = eq.GetSlot();

		if (q == Item::Quality::Common)
		{
			if (slot == Equipment::Slot::Head)
				SendLocationCheck(LOC_GEAR_HEAD_COMMON);
			else if (slot == Equipment::Slot::Hands)
				SendLocationCheck(LOC_GEAR_HANDS_COMMON);
			else if (slot == Equipment::Slot::Back)
				SendLocationCheck(LOC_GEAR_BACK_COMMON);
		}
		else if (q == Item::Quality::Uncommon)
		{
			if (slot == Equipment::Slot::MainHand)
				SendLocationCheck(LOC_GEAR_MAINHAND_UNCOMMON);
			else if (slot == Equipment::Slot::OffHand)
				SendLocationCheck(LOC_GEAR_OFFHAND_UNCOMMON);
			else if (slot == Equipment::Slot::TwoHanded)
				SendLocationCheck(LOC_GEAR_TWOHAND_UNCOMMON);
			else if (slot == Equipment::Slot::Head)
				SendLocationCheck(LOC_GEAR_HEAD_UNCOMMON);
			else if (slot == Equipment::Slot::Chest)
				SendLocationCheck(LOC_GEAR_CHEST_UNCOMMON);
			else if (slot == Equipment::Slot::Feet)
				SendLocationCheck(LOC_GEAR_FEET_UNCOMMON);
			else if (slot == Equipment::Slot::Hands)
				SendLocationCheck(LOC_GEAR_HANDS_UNCOMMON);
			else if (slot == Equipment::Slot::Back)
				SendLocationCheck(LOC_GEAR_BACK_UNCOMMON);
		}
		else if (q == Item::Quality::Rare)
		{
			if (slot == Equipment::Slot::MainHand)
				SendLocationCheck(LOC_GEAR_MAINHAND_RARE);
			else if (slot == Equipment::Slot::OffHand)
				SendLocationCheck(LOC_GEAR_OFFHAND_RARE);
			else if (slot == Equipment::Slot::TwoHanded)
				SendLocationCheck(LOC_GEAR_TWOHAND_RARE);
			else if (slot == Equipment::Slot::Head)
				SendLocationCheck(LOC_GEAR_HEAD_RARE);
			else if (slot == Equipment::Slot::Chest)
				SendLocationCheck(LOC_GEAR_CHEST_RARE);
			else if (slot == Equipment::Slot::Feet)
				SendLocationCheck(LOC_GEAR_FEET_RARE);
			else if (slot == Equipment::Slot::Hands)
				SendLocationCheck(LOC_GEAR_HANDS_RARE);
			else if (slot == Equipment::Slot::Back)
				SendLocationCheck(LOC_GEAR_BACK_RARE);
		}
	}

	void ScanGearChecks()
	{
		if (!g_gearSanity)
			return;
		auto plr = GetLocalPlayerRecord();
		if (plr is null)
			return;

		if (plr.equipped !is null)
		{
			for (uint i = 0; i < plr.equipped.m_items.length(); i++)
				CheckEquipmentItem(plr.equipped.m_items[i]);
		}
		if (plr.equipInventory !is null)
		{
			for (uint i = 0; i < plr.equipInventory.m_items.length(); i++)
				CheckEquipmentItem(plr.equipInventory.m_items[i]);
		}
	}

	int GetCurrentDarkCitadelZone()
	{
		auto mm = MissionManager::g_module;
		if (mm is null || mm.m_missionDefHash != HashString("dark_citadel"))
			return -1;
		auto def = MissionDef::Get(mm.m_missionDefHash);
		if (def is null || mm.m_missionLevelIndex >= def.m_levels.length())
			return -1;

		uint lvlHash = def.m_levels[mm.m_missionLevelIndex].m_idHash;
		if (lvlHash == HashString("forest_1") || lvlHash == HashString("forest_2")
			|| lvlHash == HashString("cave_dark_1") || lvlHash == HashString("cave_dark_2")
			|| lvlHash == HashString("cave_dark_boss"))
			return 0;
		if (lvlHash == HashString("forest_3") || lvlHash == HashString("temple_1")
			|| lvlHash == HashString("crypt_1") || lvlHash == HashString("crypt_2")
			|| lvlHash == HashString("crypt_boss"))
			return 1;
		if (lvlHash == HashString("dungeon_1") || lvlHash == HashString("dungeon_2")
			|| lvlHash == HashString("dungeon_boss"))
			return 2;
		if (lvlHash == HashString("barracks_1") || lvlHash == HashString("barracks_2")
			|| lvlHash == HashString("barracks_boss"))
			return 3;
		if (lvlHash == HashString("courts_1") || lvlHash == HashString("courts_2")
			|| lvlHash == HashString("courts_boss"))
			return 4;
		if (lvlHash == HashString("dark_halls_1") || lvlHash == HashString("dark_halls_boss"))
			return 5;
		return -1;
	}

	bool SendNextZoneCheck(int baseId, int zoneIdx, int maxPerZone)
	{
		if (zoneIdx < 0 || zoneIdx >= 6)
			return false;
		int limit = maxPerZone;
		if (limit > MAX_ZONE_CHECKS)
			limit = MAX_ZONE_CHECKS;
		for (int slot = 0; slot < limit; slot++)
		{
			int locId = baseId + (zoneIdx * MAX_ZONE_CHECKS) + slot;
			if (!HasSentCheck(locId))
			{
				SendLocationCheck(locId);
				return true;
			}
		}
		return false;
	}

	int GetRemainingZoneChecks(int baseId, int zoneIdx, int maxPerZone)
	{
		if (zoneIdx < 0 || zoneIdx >= 6 || maxPerZone <= 0)
			return 0;
		int limit = maxPerZone;
		if (limit > MAX_ZONE_CHECKS)
			limit = MAX_ZONE_CHECKS;
		int remaining = 0;
		for (int slot = 0; slot < limit; slot++)
		{
			int locId = baseId + (zoneIdx * MAX_ZONE_CHECKS) + slot;
			if (!HasSentCheck(locId))
				remaining++;
		}
		return remaining;
	}

	int GetNextZoneCheckSlot(int baseId, int zoneIdx, int maxPerZone)
	{
		if (zoneIdx < 0 || zoneIdx >= 6 || maxPerZone <= 0)
			return 0;
		int limit = maxPerZone;
		if (limit > MAX_ZONE_CHECKS)
			limit = MAX_ZONE_CHECKS;
		for (int slot = 0; slot < limit; slot++)
		{
			int locId = baseId + (zoneIdx * MAX_ZONE_CHECKS) + slot;
			if (!HasSentCheck(locId))
				return slot + 1;
		}
		return 0;
	}

	int GetRemainingShopChecksInCurrentZone()
	{
		if (!g_includeShopChecks)
			return 0;
		int zoneIdx = GetCurrentDarkCitadelZone();
		if (zoneIdx < 0)
			return 0;
		return GetRemainingZoneChecks(LOC_SHOP_BASE, zoneIdx, g_shopChecksPerZone);
	}

	int GetShopCheckPriceGold(int zoneIdx, int slotNum)
	{
		return (zoneIdx + 1) * 150 + (slotNum - 1) * 25;
	}

	bool ClaimFloorShopCheck(PlayerRecord@ plr, int zoneIdx = -1, int slotNum = 0)
	{
		if (!g_includeShopChecks)
			return false;
		if (zoneIdx < 0)
			zoneIdx = GetCurrentDarkCitadelZone();
		if (zoneIdx < 0 || zoneIdx >= 6)
			return false;
		int limit = g_shopChecksPerZone;
		if (limit > MAX_ZONE_CHECKS)
			limit = MAX_ZONE_CHECKS;
		if (slotNum <= 0)
			slotNum = GetNextZoneCheckSlot(LOC_SHOP_BASE, zoneIdx, limit);
		if (slotNum <= 0 || slotNum > limit)
			return false;
		int locId = LOC_SHOP_BASE + (zoneIdx * MAX_ZONE_CHECKS) + (slotNum - 1);
		if (HasSentCheck(locId))
			return false;
		SendLocationCheck(locId);
		if (plr !is null)
			LootLog::PresentBuff(plr, "Archipelago", "Act " + (zoneIdx + 1) + " Shop Check #" + slotNum);
		return true;
	}

	bool TryInterceptChestTrinketDrop(PlayerRecord@ looter)
	{
		if (!g_includeChestChecks || looter is null || !looter.local)
			return false;
		int zoneIdx = GetCurrentDarkCitadelZone();
		if (zoneIdx < 0)
			return false;
		int slotNum = GetNextZoneCheckSlot(LOC_CHEST_BASE, zoneIdx, g_chestChecksPerZone);
		if (slotNum <= 0)
			return false;
		if (!SendNextZoneCheck(LOC_CHEST_BASE, zoneIdx, g_chestChecksPerZone))
			return false;
		LootLog::PresentBuff(looter, "Archipelago", "Act " + (zoneIdx + 1) + " Chest Check #" + slotNum);
		return true;
	}

	[Hook]
	void GameModeStart(AGameplayGameMode@ gm, SValue@ save)
	{
		g_pollTimerMs = 0;
		ReplayAllSentChecks();
		PollIncomingBridge();
		ProcessPendingBuildings();
		EnsurePersistentTrinkets();
		ScanTownChecks();
		ScanGearChecks();
	}

	[Hook]
	void GameModeUpdate(BaseGameMode@ gm, int ms, GameInput& gameInput, MenuInput& menuInput)
	{
		g_pollTimerMs += ms;
		if (g_pollTimerMs < POLL_INTERVAL_MS)
			return;
		g_pollTimerMs = 0;

		PollIncomingBridge();
		ProcessPendingBuildings();
		EnsurePersistentTrinkets();
		ScanTownChecks();
		ScanGearChecks();
		ScanMissionProgress();
	}

	[Hook]
	void GameModeSpawnPlayerCorpse(AGameplayGameMode@ gm, PlayerRecord@ record)
	{
		if (g_ignoringDeathLink)
			return;
		if (record !is null && record.local)
			print("[AP_DEATH] " + record.GetName() + " fell in Heroes of Hammerwatch 2");
	}

	[Hook]
	void TownRecordSave(TownRecord@ townRecord, SValueBuilder& builder)
	{
		if (townRecord !is g_myTownRecord)
			return;
		builder.PushInteger("ap_last_item_index", g_lastProcessedItemIndex);
		builder.PushInteger("ap_last_death_link_seq", g_lastDeathLinkSeq);
		builder.PushInteger("ap_grouped_construction_tier", g_groupedConstructionTier);
		builder.PushBoolean("ap_goal_sent", g_goalSent);
		builder.PushArray("ap_sent_checks");
		for (uint i = 0; i < g_sentChecks.length(); i++)
			builder.PushInteger(g_sentChecks[i]);
		builder.PopArray();
		builder.PushArray("ap_granted_flags");
		for (uint i = 0; i < g_apGrantedFlags.length(); i++)
			builder.PushInteger(int(g_apGrantedFlags[i]));
		builder.PopArray();
		builder.PushArray("ap_pending_buildings");
		for (uint i = 0; i < g_pendingBuildings.length(); i++)
			builder.PushString(g_pendingBuildings[i]);
		builder.PopArray();
		builder.PushArray("ap_persistent_trinkets");
		for (uint i = 0; i < g_persistentTrinketHashes.length(); i++)
			builder.PushInteger(int(g_persistentTrinketHashes[i]));
		builder.PopArray();
		builder.PushArray("ap_pending_trinket_qualities");
		for (uint i = 0; i < g_pendingTrinketQualities.length(); i++)
			builder.PushInteger(g_pendingTrinketQualities[i]);
		builder.PopArray();
	}

	[Hook]
	void TownRecordLoad(TownRecord@ townRecord, SValue@ save)
	{
		if (save is null)
			return;
		UnitPtr u;
		g_lastProcessedItemIndex = GetParamInt(u, save, "ap_last_item_index", false, -1);
		g_lastDeathLinkSeq = GetParamInt(u, save, "ap_last_death_link_seq", false, 0);
		g_groupedConstructionTier = GetParamInt(u, save, "ap_grouped_construction_tier", false, 0);
		g_goalSent = GetParamBool(u, save, "ap_goal_sent", false, false);
		g_sentChecks.removeRange(0, g_sentChecks.length());
		g_apGrantedFlags.removeRange(0, g_apGrantedFlags.length());
		g_pendingBuildings.removeRange(0, g_pendingBuildings.length());
		g_persistentTrinketHashes.removeRange(0, g_persistentTrinketHashes.length());
		g_pendingTrinketQualities.removeRange(0, g_pendingTrinketQualities.length());

		auto arr = GetParamArray(u, save, "ap_sent_checks", false);
		if (arr !is null)
		{
			for (uint i = 0; i < arr.length(); i++)
				g_sentChecks.insertLast(arr[i].GetInteger());
		}

		auto flagsArr = GetParamArray(u, save, "ap_granted_flags", false);
		if (flagsArr !is null)
		{
			for (uint i = 0; i < flagsArr.length(); i++)
				g_apGrantedFlags.insertLast(uint(flagsArr[i].GetInteger()));
		}

		auto bldgArr = GetParamArray(u, save, "ap_pending_buildings", false);
		if (bldgArr !is null)
		{
			for (uint i = 0; i < bldgArr.length(); i++)
				g_pendingBuildings.insertLast(bldgArr[i].GetString());
		}

		auto trinketArr = GetParamArray(u, save, "ap_persistent_trinkets", false);
		if (trinketArr !is null)
		{
			for (uint i = 0; i < trinketArr.length(); i++)
				g_persistentTrinketHashes.insertLast(uint(trinketArr[i].GetInteger()));
		}

		auto pendingTrinketArr = GetParamArray(u, save, "ap_pending_trinket_qualities", false);
		if (pendingTrinketArr !is null)
		{
			for (uint i = 0; i < pendingTrinketArr.length(); i++)
				g_pendingTrinketQualities.insertLast(pendingTrinketArr[i].GetInteger());
		}
		ReplayAllSentChecks();
	}
}
