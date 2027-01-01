namespace HoH2Archipelago
{
	int g_lastProcessedItemIndex = -1;
	int g_lastDeathLinkSeq = 0;
	int g_goalType = GOAL_AVATAR;
	int g_ngPlusGoal = 0;
	bool g_dlcEnabled = false;
	int g_buildingUnlockMode = BUILDING_MODE_UNGROUPED;
	bool g_autoBuildBuildings = false;
	bool g_skipIntro = false;
	bool g_gearSanity = false;
	bool g_includeShopChecks = false;
	int g_shopChecksPerZone = 0;
	bool g_includeChestChecks = false;
	int g_chestChecksPerZone = 0;
	bool g_includeAccomplishments = false;
	bool g_shufflePotionUpgrades = false;
	bool g_includeLevelChecks = false;
	int g_boostMoveSpeed = 0;
	int g_boostDashRecharge = 0;
	int g_boostDamage = 0;
	int g_boostHealth = 0;
	int g_boostAttackSpeed = 0;
	int g_highestActReached = -1;
	int g_apPotionChargesLevel = 0;
	int g_apPotionHealingLevel = 0;
	int g_apPotionManaLevel = 0;
	int g_groupedConstructionTier = 0;
	bool g_goalSent = false;
	bool g_ignoringDeathLink = false;
	uint g_lastTrinketCount = 0;
	string g_lastFeedRaw = "";
	array<string> g_feedLines;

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
		if (g_autoBuildBuildings)
		{
			if (!TryBuildOrUpgradeBuilding(town, buildingId))
				g_pendingBuildings.insertLast(buildingId);
		}
		else if (town !is null)
		{
			// Unlock mode: send bonus materials directly to town so the player can build at their own pace
			town.GiveMaterial(MaterialType::Wood, 60);
			town.GiveMaterial(MaterialType::Stone, 40);
			town.GiveMaterial(MaterialType::Gold, 250);
		}
	}

	void ProcessPendingBuildings()
	{
		if (!g_autoBuildBuildings)
			return;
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
		if (!plr.trinketInventory.HasItem(trinket))
		{
			trinket.m_seen = true;
			plr.trinketInventory.Add(trinket);
			LootLog::PresentTrinket(plr, trinket);
			plr.RefreshModifiers();
		}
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

		bool addedAny = false;
		for (uint i = 0; i < g_persistentTrinketHashes.length(); i++)
		{
			uint tHash = g_persistentTrinketHashes[i];
			auto trinket = Item::Trinket::Get(tHash);
			if (trinket !is null && !plr.trinketInventory.HasItem(trinket))
			{
				trinket.m_seen = true;
				plr.trinketInventory.Add(trinket);
				addedAny = true;
			}
		}
		if (addedAny)
			plr.RefreshModifiers();
		g_lastTrinketCount = plr.trinketInventory.m_items.length();
	}

	void GiveTownMaterialDirect(TownRecord@ town, PlayerRecord@ plr, MaterialType matType, int amount)
	{
		if (town !is null)
			town.GiveMaterial(matType, amount);
		else if (plr !is null)
			plr.GiveMaterial(matType, amount, true);
	}

	void ApplyPotionUpgrade(PlayerRecord@ plr, const string &in upgradeId, int maxLevel)
	{
		int count = 0;
		if (upgradeId == "potion-charges")
		{
			if (g_apPotionChargesLevel < maxLevel) g_apPotionChargesLevel++;
			count = g_apPotionChargesLevel;
		}
		else if (upgradeId == "potion-healing")
		{
			if (g_apPotionHealingLevel < maxLevel) g_apPotionHealingLevel++;
			count = g_apPotionHealingLevel;
		}
		else if (upgradeId == "potion-mana")
		{
			if (g_apPotionManaLevel < maxLevel) g_apPotionManaLevel++;
			count = g_apPotionManaLevel;
		}
		if (plr is null || count <= 0)
			return;
		// HoH2 shop upgrade steps are 0-based (-1 = unpurchased, 0 = Tier 1, maxLevel-1 = max tier)
		int targetStep = count - 1;
		uint shopHash = HashString("apothecary");
		uint upgrHash = HashString(upgradeId);
		int cur = plr.GetShopUpgradeLevel(shopHash, upgrHash);
		if (targetStep > cur)
		{
			plr.SetShopUpgradeLevel(shopHash, upgrHash, targetStep);
			plr.RefreshModifiers();
			LootLog::PresentBuff(plr, "Archipelago", "Potion Upgrade (" + upgradeId + " Lv " + count + ")");
		}
	}

	void EnsureApPotionUpgrades()
	{
		if (g_apPotionChargesLevel <= 0 && g_apPotionHealingLevel <= 0 && g_apPotionManaLevel <= 0)
			return;
		auto plr = GetLocalPlayerRecord();
		if (plr is null)
			return;
		uint shopHash = HashString("apothecary");
		bool updated = false;
		if (g_apPotionChargesLevel > 0)
		{
			uint h = HashString("potion-charges");
			int targetStep = g_apPotionChargesLevel - 1;
			if (plr.GetShopUpgradeLevel(shopHash, h) < targetStep)
			{
				plr.SetShopUpgradeLevel(shopHash, h, targetStep);
				updated = true;
			}
		}
		if (g_apPotionHealingLevel > 0)
		{
			uint h = HashString("potion-healing");
			int targetStep = g_apPotionHealingLevel - 1;
			if (plr.GetShopUpgradeLevel(shopHash, h) < targetStep)
			{
				plr.SetShopUpgradeLevel(shopHash, h, targetStep);
				updated = true;
			}
		}
		if (g_apPotionManaLevel > 0)
		{
			uint h = HashString("potion-mana");
			int targetStep = g_apPotionManaLevel - 1;
			if (plr.GetShopUpgradeLevel(shopHash, h) < targetStep)
			{
				plr.SetShopUpgradeLevel(shopHash, h, targetStep);
				updated = true;
			}
		}
		if (updated)
			plr.RefreshModifiers();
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

			// Shuffled Apothecary Potion Upgrades
			case ITEM_PROG_POTION_CHARGES:
				ApplyPotionUpgrade(plr, "potion-charges", 4);
				break;
			case ITEM_PROG_POTION_HEALING:
				ApplyPotionUpgrade(plr, "potion-healing", 5);
				break;
			case ITEM_PROG_POTION_MANA:
				ApplyPotionUpgrade(plr, "potion-mana", 5);
				break;

			// Filler resource bundles (sent directly to town storage with boosted Wood)
			case ITEM_GOLD_POUCH:
				GiveTownMaterialDirect(town, plr, MaterialType::Gold, 750);
				break;
			case ITEM_WOOD_BUNDLE:
				GiveTownMaterialDirect(town, plr, MaterialType::Wood, 100);
				break;
			case ITEM_STONE_BUNDLE:
				GiveTownMaterialDirect(town, plr, MaterialType::Stone, 75);
				break;
			case ITEM_CRYSTAL_BUNDLE:
				GiveTownMaterialDirect(town, plr, MaterialType::Crystals, 50);
				break;
			case ITEM_IRON_BUNDLE:
				GiveTownMaterialDirect(town, plr, MaterialType::Iron, 35);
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
		if (!VarExists("ap_auto_build")) AddVar("ap_auto_build", false);
		if (!VarExists("ap_skip_intro")) AddVar("ap_skip_intro", false);
		if (!VarExists("ap_gear_sanity")) AddVar("ap_gear_sanity", false);
		if (!VarExists("ap_shop_checks")) AddVar("ap_shop_checks", false);
		if (!VarExists("ap_shop_checks_per_zone")) AddVar("ap_shop_checks_per_zone", 0);
		if (!VarExists("ap_chest_checks")) AddVar("ap_chest_checks", false);
		if (!VarExists("ap_chest_checks_per_zone")) AddVar("ap_chest_checks_per_zone", 0);
		if (!VarExists("ap_accomplishments")) AddVar("ap_accomplishments", false);
		if (!VarExists("ap_shuffle_potions")) AddVar("ap_shuffle_potions", false);
		if (!VarExists("ap_level_checks")) AddVar("ap_level_checks", false);
		if (!VarExists("ap_boost_move_speed")) AddVar("ap_boost_move_speed", 0);
		if (!VarExists("ap_boost_dash")) AddVar("ap_boost_dash", 0);
		if (!VarExists("ap_boost_damage")) AddVar("ap_boost_damage", 0);
		if (!VarExists("ap_boost_health")) AddVar("ap_boost_health", 0);
		if (!VarExists("ap_boost_attack_speed")) AddVar("ap_boost_attack_speed", 0);
		if (!VarExists("ap_death_link_seq")) AddVar("ap_death_link_seq", 0);
		if (!VarExists("ap_items")) AddVar("ap_items", "");
		if (!VarExists("ap_feed")) AddVar("ap_feed", "");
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
		SetVar("ap_auto_build", GetParamBool(u, data, "auto_build_buildings", false, false));
		SetVar("ap_skip_intro", GetParamBool(u, data, "skip_intro", false, false));
		SetVar("ap_gear_sanity", GetParamBool(u, data, "gear_sanity", false, false));
		SetVar("ap_shop_checks", GetParamBool(u, data, "include_shop_checks", false, false));
		SetVar("ap_shop_checks_per_zone", GetParamInt(u, data, "shop_checks_per_zone", false, 0));
		SetVar("ap_chest_checks", GetParamBool(u, data, "include_chest_checks", false, false));
		SetVar("ap_chest_checks_per_zone", GetParamInt(u, data, "chest_checks_per_zone", false, 0));
		SetVar("ap_accomplishments", GetParamBool(u, data, "include_accomplishments", false, false));
		SetVar("ap_shuffle_potions", GetParamBool(u, data, "shuffle_potion_upgrades", false, false));
		SetVar("ap_level_checks", GetParamBool(u, data, "include_level_checks", false, false));
		SetVar("ap_boost_move_speed", GetParamInt(u, data, "move_speed_boost", false, 0));
		SetVar("ap_boost_dash", GetParamInt(u, data, "dash_recharge_boost", false, 0));
		SetVar("ap_boost_damage", GetParamInt(u, data, "damage_boost", false, 0));
		SetVar("ap_boost_health", GetParamInt(u, data, "health_boost", false, 0));
		SetVar("ap_boost_attack_speed", GetParamInt(u, data, "attack_speed_boost", false, 0));
		SetVar("ap_death_link_seq", GetParamInt(u, data, "death_link_seq", false, 0));
		SetVar("ap_feed", GetParamString(u, data, "feed", false, ""));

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
		g_autoBuildBuildings = GetVarBool("ap_auto_build");
		g_skipIntro = GetVarBool("ap_skip_intro");
		g_gearSanity = GetVarBool("ap_gear_sanity");
		g_includeShopChecks = GetVarBool("ap_shop_checks");
		g_shopChecksPerZone = GetVarInt("ap_shop_checks_per_zone");
		g_includeChestChecks = GetVarBool("ap_chest_checks");
		g_chestChecksPerZone = GetVarInt("ap_chest_checks_per_zone");
		g_includeAccomplishments = GetVarBool("ap_accomplishments");
		g_shufflePotionUpgrades = GetVarBool("ap_shuffle_potions");
		g_includeLevelChecks = GetVarBool("ap_level_checks");

		int newMove = GetVarInt("ap_boost_move_speed");
		int newDash = GetVarInt("ap_boost_dash");
		int newDmg = GetVarInt("ap_boost_damage");
		int newHp = GetVarInt("ap_boost_health");
		int newAtkSpd = GetVarInt("ap_boost_attack_speed");
		bool boostsChanged = (newMove != g_boostMoveSpeed || newDash != g_boostDashRecharge
			|| newDmg != g_boostDamage || newHp != g_boostHealth || newAtkSpd != g_boostAttackSpeed);
		g_boostMoveSpeed = newMove;
		g_boostDashRecharge = newDash;
		g_boostDamage = newDmg;
		g_boostHealth = newHp;
		g_boostAttackSpeed = newAtkSpd;
		if (boostsChanged)
		{
			auto plr = GetLocalPlayerRecord();
			if (plr !is null)
				plr.RefreshModifiers();
		}

		string feedRaw = GetVarString("ap_feed");
		if (feedRaw != g_lastFeedRaw)
		{
			g_lastFeedRaw = feedRaw;
			g_feedLines.removeRange(0, g_feedLines.length());
			if (feedRaw.length() > 0 && feedRaw != "none" && feedRaw != "\"\"")
			{
				array<string>@ lines = feedRaw.split("|");
				for (uint i = 0; i < lines.length(); i++)
				{
					if (lines[i].length() > 0)
						g_feedLines.insertLast(lines[i]);
				}
			}
		}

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
		if (zoneIdx == 0)
			return 100 + (slotNum - 1) * 25;
		return (zoneIdx + 1) * 150 + (slotNum - 1) * 25;
	}

	bool ClaimApothecaryCheck(PlayerRecord@ plr, int locId, const string &in label)
	{
		if (!g_shufflePotionUpgrades || HasSentCheck(locId))
			return false;
		SendLocationCheck(locId);
		if (plr !is null)
			LootLog::PresentBuff(plr, "Archipelago", label);
		return true;
	}

	bool IsUnsentGearSanityCandidate(Equipment::Slot slot, Item::Quality q)
	{
		if (!g_gearSanity)
			return false;
		int locId = 0;
		if (q == Item::Quality::Common)
		{
			if (slot == Equipment::Slot::Head) locId = LOC_GEAR_HEAD_COMMON;
			else if (slot == Equipment::Slot::Hands) locId = LOC_GEAR_HANDS_COMMON;
			else if (slot == Equipment::Slot::Back) locId = LOC_GEAR_BACK_COMMON;
		}
		else if (q == Item::Quality::Uncommon)
		{
			if (slot == Equipment::Slot::MainHand) locId = LOC_GEAR_MAINHAND_UNCOMMON;
			else if (slot == Equipment::Slot::OffHand) locId = LOC_GEAR_OFFHAND_UNCOMMON;
			else if (slot == Equipment::Slot::TwoHanded) locId = LOC_GEAR_TWOHAND_UNCOMMON;
			else if (slot == Equipment::Slot::Head) locId = LOC_GEAR_HEAD_UNCOMMON;
			else if (slot == Equipment::Slot::Chest) locId = LOC_GEAR_CHEST_UNCOMMON;
			else if (slot == Equipment::Slot::Feet) locId = LOC_GEAR_FEET_UNCOMMON;
			else if (slot == Equipment::Slot::Hands) locId = LOC_GEAR_HANDS_UNCOMMON;
			else if (slot == Equipment::Slot::Back) locId = LOC_GEAR_BACK_UNCOMMON;
		}
		else if (q == Item::Quality::Rare)
		{
			if (slot == Equipment::Slot::MainHand) locId = LOC_GEAR_MAINHAND_RARE;
			else if (slot == Equipment::Slot::OffHand) locId = LOC_GEAR_OFFHAND_RARE;
			else if (slot == Equipment::Slot::TwoHanded) locId = LOC_GEAR_TWOHAND_RARE;
			else if (slot == Equipment::Slot::Head) locId = LOC_GEAR_HEAD_RARE;
			else if (slot == Equipment::Slot::Chest) locId = LOC_GEAR_CHEST_RARE;
			else if (slot == Equipment::Slot::Feet) locId = LOC_GEAR_FEET_RARE;
			else if (slot == Equipment::Slot::Hands) locId = LOC_GEAR_HANDS_RARE;
			else if (slot == Equipment::Slot::Back) locId = LOC_GEAR_BACK_RARE;
		}
		return locId > 0 && !HasSentCheck(locId);
	}

	void EnsureSkipIntro()
	{
		if (!g_skipIntro)
			return;
		auto town = g_myTownRecord;
		if (town is null)
			return;
		uint hIntro = HashString("town_intro_done");
		if (!town.HasTownFlag(hIntro))
			town.SetTownFlag(hIntro, true, false);
		uint hIntroMission = HashString("mission_story_intro_find_npcs_done");
		if (!town.HasTownFlag(hIntroMission))
			town.SetTownFlag(hIntroMission, true, false);
	}

	void CheckAccomplishment(Stats::StatList@ stats, const string &in statId, int64 threshold, int offset)
	{
		if (stats is null)
			return;
		int locId = LOC_ACCOMPLISHMENT_BASE + offset;
		if (HasSentCheck(locId))
			return;
		if (stats.GetStatCurr(HashString(statId)) >= threshold)
			SendLocationCheck(locId);
	}

	void ScanAccomplishmentChecks()
	{
		if (!g_includeAccomplishments || g_myTownRecord is null)
			return;
		auto stats = g_myTownRecord.statsTown;
		if (stats is null)
			return;
		CheckAccomplishment(stats, "enemy-kills", 100, 0);
		CheckAccomplishment(stats, "enemy-kills", 500, 1);
		CheckAccomplishment(stats, "damage-dealt", 10000, 2);
		CheckAccomplishment(stats, "damage-dealt", 100000, 3);
		CheckAccomplishment(stats, "crit-count", 100, 4);
		CheckAccomplishment(stats, "potion-charges-used", 10, 5);
		CheckAccomplishment(stats, "spent-mana", 1000, 6);
		CheckAccomplishment(stats, "shrines-used", 5, 7);
		CheckAccomplishment(stats, "wells-used", 5, 8);
		CheckAccomplishment(stats, "pyres-used", 3, 9);
		CheckAccomplishment(stats, "secrets-found", 3, 10);
		CheckAccomplishment(stats, "shady-trades", 3, 11);
		CheckAccomplishment(stats, "traveling-cook-meals", 2, 12);
		CheckAccomplishment(stats, "pickup-health", 25, 13);
		CheckAccomplishment(stats, "pickup-mana", 25, 14);
		CheckAccomplishment(stats, "collected-trinket-common", 5, 15);
		CheckAccomplishment(stats, "collected-trinket-uncommon", 3, 16);
		CheckAccomplishment(stats, "elixirs-collected", 3, 17);
		CheckAccomplishment(stats, "buildings-built", 3, 18);
		CheckAccomplishment(stats, "buildings-built", 8, 19);
	}

	void ScanLevelChecks()
	{
		if (!g_includeLevelChecks)
			return;
		auto plr = GetLocalPlayerRecord();
		if (plr is null)
			return;
		int curLvl = int(plr.level);
		int maxLvl = 20 + 5 * g_ngPlusGoal;
		if (maxLvl > 35)
			maxLvl = 35;
		for (int lvl = 2; lvl <= maxLvl && lvl <= curLvl; lvl++)
			SendLocationCheck(LOC_LEVEL_BASE + (lvl - 2));
	}

	void UpdateHighestActReached()
	{
		int zoneIdx = GetCurrentDarkCitadelZone();
		if (zoneIdx > g_highestActReached)
			g_highestActReached = zoneIdx;
	}

	class APStatBoostModifier : Modifiers::StatModifier
	{
		APStatBoostModifier()
		{
			SValueBuilder b;
			b.PushDictionary();
			b.PopDictionary();
			super(UnitPtr(), b.Build());
			Ordering = 9999;
		}

		void Modify(PlayerRecord@ player, PlayerStats@ stats, float intensity) override
		{
			if (player is null || !player.local || stats is null)
				return;
			if (g_boostMoveSpeed > 0)
				stats.MoveSpeed = float(stats.MoveSpeed) * (1.0f + float(g_boostMoveSpeed) / 100.0f);
			if (g_boostDashRecharge > 0)
				stats.DashRechargeMul = float(stats.DashRechargeMul) / (1.0f + float(g_boostDashRecharge) / 100.0f);
			if (g_boostDamage > 0)
				stats.DamageMul = float(stats.DamageMul) * (1.0f + float(g_boostDamage) / 100.0f);
			if (g_boostHealth > 0)
				stats.Health = int(float(int(stats.Health)) * (1.0f + float(g_boostHealth) / 100.0f));
			if (g_boostAttackSpeed > 0)
			{
				float atkMul = 1.0f + float(g_boostAttackSpeed) / 100.0f;
				if (stats.MainHand !is null)
					stats.MainHand.AttackSpeed = float(stats.MainHand.AttackSpeed) * atkMul;
				if (stats.OffHand !is null)
					stats.OffHand.AttackSpeed = float(stats.OffHand.AttackSpeed) * atkMul;
				stats.CastSpeed = float(stats.CastSpeed) * atkMul;
			}
		}
	}

	APStatBoostModifier@ g_apStatBoostMod = null;

	[Hook]
	void PlayerRecordRefreshModifiers(PlayerRecord@ plr)
	{
		if (plr is null || !plr.local)
			return;
		if (g_boostMoveSpeed <= 0 && g_boostDashRecharge <= 0 && g_boostDamage <= 0
			&& g_boostHealth <= 0 && g_boostAttackSpeed <= 0)
			return;
		if (g_apStatBoostMod is null)
			@g_apStatBoostMod = APStatBoostModifier();
		plr.modifiers.AddModifier(g_apStatBoostMod, 1.0f, null);
	}

	class APClientFeedHUD : HUDComponent
	{
		BitmapFont@ m_font;

		APClientFeedHUD(GUIBuilder@ b)
		{
			super(b, "");
			@m_font = Resources::GetBitmapFont("system/system.fnt");
			m_drawOnTop = true;
		}

		void Draw(SpriteBatch& sb, int idt) override
		{
			if (!m_visible || m_font is null || g_feedLines.length() == 0)
				return;

			vec2 pos = vec2(8, g_gameMode.m_wndHeight * g_gameMode.m_wndScale - 24);
			mat4 tform;
			tform *= g_gameMode.m_wndInvScaleTransform;
			tform *= mat::scale(mat4(), m_scale);

			sb.PushTransformation(tform);
			for (int i = int(g_feedLines.length()) - 1; i >= 0; i--)
			{
				auto txt = m_font.BuildText("\\cffffff" + g_feedLines[i]);
				pos.y -= txt.GetHeight() + 2;
				sb.DrawString(pos, txt);
			}
			sb.PopTransformation();
		}
	}

	[Hook]
	void HUDConstructor(HUD@ hud, GUIBuilder@ b)
	{
		if (hud !is null)
			hud.m_components.insertLast(APClientFeedHUD(b));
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
		EnsureSkipIntro();
		ProcessPendingBuildings();
		EnsurePersistentTrinkets();
		EnsureApPotionUpgrades();
		UpdateHighestActReached();
		ScanTownChecks();
		ScanGearChecks();
		ScanAccomplishmentChecks();
		ScanLevelChecks();
	}

	[Hook]
	void GameModeUpdate(BaseGameMode@ gm, int ms, GameInput& gameInput, MenuInput& menuInput)
	{
		// Re-apply persistent trinkets immediately whenever a new run clears trinketInventory
		auto plrNow = GetLocalPlayerRecord();
		if (plrNow !is null && plrNow.trinketInventory !is null
			&& g_persistentTrinketHashes.length() > 0
			&& plrNow.trinketInventory.m_items.length() < g_lastTrinketCount)
		{
			EnsurePersistentTrinkets();
		}

		g_pollTimerMs += ms;
		if (g_pollTimerMs < POLL_INTERVAL_MS)
			return;
		g_pollTimerMs = 0;

		PollIncomingBridge();
		EnsureSkipIntro();
		ProcessPendingBuildings();
		EnsurePersistentTrinkets();
		EnsureApPotionUpgrades();
		UpdateHighestActReached();
		ScanTownChecks();
		ScanGearChecks();
		ScanAccomplishmentChecks();
		ScanLevelChecks();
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
		builder.PushInteger("ap_highest_act_reached", g_highestActReached);
		builder.PushInteger("ap_potion_charges_lvl", g_apPotionChargesLevel);
		builder.PushInteger("ap_potion_healing_lvl", g_apPotionHealingLevel);
		builder.PushInteger("ap_potion_mana_lvl", g_apPotionManaLevel);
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
		g_highestActReached = GetParamInt(u, save, "ap_highest_act_reached", false, -1);
		g_apPotionChargesLevel = GetParamInt(u, save, "ap_potion_charges_lvl", false, 0);
		g_apPotionHealingLevel = GetParamInt(u, save, "ap_potion_healing_lvl", false, 0);
		g_apPotionManaLevel = GetParamInt(u, save, "ap_potion_mana_lvl", false, 0);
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
