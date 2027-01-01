class UpgradeShop : SVO
{
	string m_name;
	array<UpgradeShopUpgrade@> m_upgrades;

	UpgradeShop(SValue& params)
	{
		UnitPtr u;

		m_name = Resources::GetString(GetParamString(u, params, "name"));

		auto upgradesArr = GetParamArray(u, params, "upgrades", true);
		for (uint i = 0; i < upgradesArr.length(); i++)
			m_upgrades.insertLast(UpgradeShopUpgrade(upgradesArr[i]));
	}
}

class UpgradeShopUpgrade
{
	string m_id;
	uint m_idHash;

	ScriptSprite@ m_icon;

	array<UpgradeShopUpgradeStep@> m_steps;

	UpgradeShopUpgrade(SValue& params)
	{
		UnitPtr u;

		m_id = GetParamString(u, params, "id");
		m_idHash = HashString(m_id);

		@m_icon = MakeScriptSprite(GetParamArray(u, params, "icon", false));

		auto stepArr = GetParamArray(u, params, "steps", true);
		for (uint i = 0; i < stepArr.length(); i++)
			m_steps.insertLast(UpgradeShopUpgradeStep(this, i, stepArr[i]));
	}
}

class UpgradeShopUpgradeStep : IShopItem, IModifierProvider
{
	UpgradeShopUpgrade@ m_upgrade;
	int m_stepNum;

	string m_name;
	string m_subTitle;
	string m_desc;

	int m_shopMinLvl;
	ShopCost@ m_cost;

	array<Modifiers::IModifier@>@ m_modifiers;

	ConditionalList@ m_conditionals;

	string GetModifierProviderName() { return m_name; }

	UpgradeShopUpgradeStep(UpgradeShopUpgrade@ upgrade, int stepNum, SValue& params)
	{
		@m_upgrade = upgrade;
		m_stepNum = stepNum;

		UnitPtr u;

		m_name = Resources::GetString(GetParamString(u, params, "name"));
		m_subTitle = Resources::GetString(GetParamString(u, params, "sub-title", false));
		m_desc = Resources::GetString(GetParamString(u, params, "desc", false));

		m_shopMinLvl = GetParamInt(u, params, "shop-level-min", false, 0);

		@m_cost = LoadShopCost(u, params);
		@m_modifiers = Modifiers::LoadIModifiers(u, params, Modifiers::Role::Both, "", Modifiers::SyncVerb::Upgrade, m_upgrade.m_idHash);

		@m_conditionals = LoadConditionals(u, params);
	}

	string GetID() { return m_upgrade.m_id; }
	uint GetIDHash() { return m_upgrade.m_idHash; }
	string GetTitle() { return m_name; }
	string GetSubTitle() { return m_subTitle; }
	string GetDescription() { return m_desc; }
	ScriptSprite@ GetIcon() { return m_upgrade.m_icon; }
	Sprite@ GetBackground() { return null; }
	ShopCost@ GetCost() { return m_cost; }
	bool AutoSpendCost() { return true; }
	string OnFunc() { return "buy"; }
	bool IsAvailable(PlayerRecord@ player) { return true; }
	void ShowTooltip(WindowManager@ manager, bool compare) {}
	Item::Item@ GetItem() { return null; }
}

class UpgradeShopContent : AShopContent
{
	UpgradeShop@ m_shop;

	UpgradeShopContent(UpgradeShop@ shop)
	{
		@m_shop = shop;
		
		if (shop is null)
			PrintError("ERROR! Opening null shop");
	}

	UpgradeShopContent(UnitPtr u, SValue& params)
	{
		super(u, params);
		@m_shop = UpgradeShop::Get(GetParamString(u, params, "upgrades", true));
	}

	string GetName() override { return m_shop.m_name; }

	string GetEmptyShopText() override
	{
		array<IShopItem@> ret;
		
		for (uint i = 0; i < m_shop.m_upgrades.length(); i++)
		{
			auto upgrade = m_shop.m_upgrades[i];
			auto nextStep = m_player.GetShopUpgradeLevel(m_shop.m_idHash, upgrade.m_idHash) + 1;
			
			if (int(upgrade.m_steps.length()) <= nextStep)
				continue;
			
			auto step = upgrade.m_steps[nextStep];
			if (step.m_shopMinLvl > m_shopLevel)
				return ".npc.shop.upgrades.empty.shoplvl";
		}
		
		return ".npc.shop.upgrades.empty";
	}

	bool Buy(const string &in func, uint hash, IShopItem@ item) override
	{
		if (func == "ap_apothecary_buy")
		{
			auto apItem = cast<APApothecaryShopItem>(item);
			if (apItem is null)
				return false;
			if (!HoH2Archipelago::ClaimApothecaryCheck(m_player, apItem.m_locId, apItem.m_title))
				return false;
			cast<AGameplayGameMode>(g_gameMode).SavePlayerAndTown();
			return true;
		}
		if (func == "ap_buy")
		{
			auto apFloor = cast<APFloorShopItem>(item);
			if (apFloor is null)
				return false;
			if (!HoH2Archipelago::ClaimFloorShopCheck(m_player, apFloor.m_zoneIdx, apFloor.m_slotNum))
				return false;
			cast<AGameplayGameMode>(g_gameMode).SavePlayerAndTown();
			return true;
		}
		if (func != "buy")
			return false;
		
		auto upgrStep = cast<UpgradeShopUpgradeStep>(item);
		m_player.SetShopUpgradeLevel(m_shop.m_idHash, upgrStep.m_upgrade.m_idHash, upgrStep.m_stepNum);
		m_player.RefreshModifiers();
		
		cast<AGameplayGameMode>(g_gameMode).SavePlayerAndTown();
		return true;
	}

	void AppendShuffledApothecaryChecks(array<IShopItem@>@ ret)
	{
		// Potion Charges (4 checks: 261200-261203)
		for (int i = 0; i < 4; i++)
		{
			int locId = HoH2Archipelago::LOC_APOTHECARY_BASE + i;
			if (!HoH2Archipelago::HasSentCheck(locId))
			{
				ret.insertLast(APApothecaryShopItem(locId, "Archipelago: Potion Charges " + (i + 1), "Shuffled Apothecary Check", 150 + i * 100));
				break;
			}
		}
		// Potion Healing (5 checks: 261204-261208)
		for (int i = 0; i < 5; i++)
		{
			int locId = HoH2Archipelago::LOC_APOTHECARY_BASE + 4 + i;
			if (!HoH2Archipelago::HasSentCheck(locId))
			{
				ret.insertLast(APApothecaryShopItem(locId, "Archipelago: Potion Healing " + (i + 1), "Shuffled Apothecary Check", 125 + i * 100));
				break;
			}
		}
		// Potion Mana (5 checks: 261209-261213)
		for (int i = 0; i < 5; i++)
		{
			int locId = HoH2Archipelago::LOC_APOTHECARY_BASE + 9 + i;
			if (!HoH2Archipelago::HasSentCheck(locId))
			{
				ret.insertLast(APApothecaryShopItem(locId, "Archipelago: Potion Mana " + (i + 1), "Shuffled Apothecary Check", 125 + i * 100));
				break;
			}
		}
	}

	void AppendTownCatchUpShopChecks(array<IShopItem@>@ ret)
	{
		if (!HoH2Archipelago::g_includeShopChecks || HoH2Archipelago::g_highestActReached < 0)
			return;
		int limit = HoH2Archipelago::g_shopChecksPerZone;
		if (limit > HoH2Archipelago::MAX_ZONE_CHECKS)
			limit = HoH2Archipelago::MAX_ZONE_CHECKS;
		int added = 0;
		for (int z = 0; z <= HoH2Archipelago::g_highestActReached && added < 6; z++)
		{
			for (int slot = 0; slot < limit && added < 6; slot++)
			{
				int locId = HoH2Archipelago::LOC_SHOP_BASE + (z * HoH2Archipelago::MAX_ZONE_CHECKS) + slot;
				if (HoH2Archipelago::HasSentCheck(locId))
					continue;
				int slotNum = slot + 1;
				int price = HoH2Archipelago::GetShopCheckPriceGold(z, slotNum);
				ret.insertLast(APFloorShopItem(z, slotNum, price, true));
				added++;
			}
		}
	}

	array<IShopItem@> GetItems() override
	{
		array<IShopItem@> ret;
		bool isApothecary = (m_shop.m_idHash == HashString("apothecary"));
		bool shufflePotions = isApothecary && HoH2Archipelago::g_shufflePotionUpgrades;

		if (shufflePotions)
			AppendShuffledApothecaryChecks(ret);
		
		for (uint i = 0; i < m_shop.m_upgrades.length(); i++)
		{
			auto upgrade = m_shop.m_upgrades[i];
			if (shufflePotions && (upgrade.m_idHash == HashString("potion-charges")
				|| upgrade.m_idHash == HashString("potion-healing")
				|| upgrade.m_idHash == HashString("potion-mana")))
				continue;

			auto nextStep = m_player.GetShopUpgradeLevel(m_shop.m_idHash, upgrade.m_idHash) + 1;
			
			if (int(upgrade.m_steps.length()) <= nextStep)
				continue;
			
			auto step = upgrade.m_steps[nextStep];
			if (step.m_shopMinLvl > m_shopLevel)
				continue;
			
			if (!CheckConditionals(step.m_conditionals, m_player))
				continue;
			
			ret.insertLast(step);
		}

		// Town Catch-Up Shopkeeper: General Store also lets players buy missed Dark Citadel chapter shop checks
		if (m_shop.m_idHash == HashString("general_store"))
			AppendTownCatchUpShopChecks(ret);
		
		return ret;
	}
}
