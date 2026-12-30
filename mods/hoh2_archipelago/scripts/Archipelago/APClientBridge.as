namespace HoH2Archipelago
{
	int g_lastProcessedItemIndex = -1;
	int g_lastDeathLinkSeq = 0;
	int g_goalType = GOAL_AVATAR;
	int g_ngPlusGoal = 0;
	bool g_dlcEnabled = false;
	bool g_goalSent = false;
	bool g_ignoringDeathLink = false;

	int g_pollTimerMs = 0;
	const int POLL_INTERVAL_MS = 1000;

	uint g_lastMissionHash = 0;
	uint g_lastLevelIndex = 999;
	int g_lastMissionState = -1;

	array<int> g_sentChecks;
	array<uint> g_apGrantedFlags;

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

	void GrantBuildingOrUpgrade(TownRecord@ town, const string &in buildingId)
	{
		if (town is null)
			return;
		uint bHash = HashString(buildingId);
		auto def = BuildingManagement::BuildingDef::Get(bHash);
		if (def is null)
		{
			town.SetTownFlag(HashString("ap_building_" + buildingId), true, false);
			return;
		}
		if (town.GetVariationOnBuilding(bHash) >= 0)
			town.IncrementVariationOnBuilding(def);
		else
			town.SetTownFlag(HashString("ap_building_" + buildingId), true, false);
	}

	void ApplyReceivedItem(int itemId)
	{
		auto town = g_myTownRecord;
		auto plr = GetLocalPlayerRecord();

		switch (itemId)
		{
			// Town buildings & unlocks
			case ITEM_PROG_GUILD_HALL:
				GrantBuildingOrUpgrade(town, "guild_hall");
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

			// Spirit Boons (DLC)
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

	void PollIncomingBridge()
	{
		SValue@ data = Resources::GetSValue("ap_bridge/ap_incoming.sval");
		if (data is null)
			return;

		UnitPtr u;
		g_goalType = GetParamInt(u, data, "goal", false, GOAL_AVATAR);
		g_ngPlusGoal = GetParamInt(u, data, "ng_plus_goal", false, 0);
		g_dlcEnabled = GetParamBool(u, data, "include_celestial_ruins_dlc", false, false);

		int dlSeq = GetParamInt(u, data, "death_link_seq", false, 0);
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

		auto arr = GetParamArray(u, data, "items", false);
		if (arr is null)
			return;

		for (uint i = 0; i < arr.length(); i++)
		{
			SValue@ entry = arr[i];
			if (entry is null)
				continue;
			int idx = GetParamInt(u, entry, "index", false, -1);
			int itemId = GetParamInt(u, entry, "item_id", false, 0);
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
			else if (mHash == HashString("heaven_test_valor"))
				SendLocationCheck(LOC_DLC_TRIAL_VALOR);
			else if (mHash == HashString("heaven_test_arcane"))
				SendLocationCheck(LOC_DLC_TRIAL_ARCANE);
			else if (mHash == HashString("heaven_test_hunt"))
				SendLocationCheck(LOC_DLC_TRIAL_HUNT);
			else if (mHash == HashString("heaven_test_avarice"))
				SendLocationCheck(LOC_DLC_TRIAL_AVARICE);
			else if (mHash == HashString("heaven_test_benevolence"))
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

	[Hook]
	void GameModeStart(AGameplayGameMode@ gm, SValue@ save)
	{
		g_pollTimerMs = 0;
		ReplayAllSentChecks();
		PollIncomingBridge();
		ScanTownChecks();
	}

	[Hook]
	void GameModeUpdate(BaseGameMode@ gm, int ms, GameInput& gameInput, MenuInput& menuInput)
	{
		g_pollTimerMs += ms;
		if (g_pollTimerMs < POLL_INTERVAL_MS)
			return;
		g_pollTimerMs = 0;

		PollIncomingBridge();
		ScanTownChecks();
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
		builder.PushBoolean("ap_goal_sent", g_goalSent);
		builder.PushArray("ap_sent_checks");
		for (uint i = 0; i < g_sentChecks.length(); i++)
			builder.PushInteger(g_sentChecks[i]);
		builder.PopArray();
		builder.PushArray("ap_granted_flags");
		for (uint i = 0; i < g_apGrantedFlags.length(); i++)
			builder.PushInteger(int(g_apGrantedFlags[i]));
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
		g_goalSent = GetParamBool(u, save, "ap_goal_sent", false, false);
		g_sentChecks.removeRange(0, g_sentChecks.length());
		g_apGrantedFlags.removeRange(0, g_apGrantedFlags.length());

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
		ReplayAllSentChecks();
	}
}
