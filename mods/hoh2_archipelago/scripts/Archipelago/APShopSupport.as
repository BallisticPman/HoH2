class APFloorShopItem : IShopItem
{
	int m_zoneIdx;
	int m_slotNum;
	bool m_isCatchUp;
	ShopCost@ m_cost;

	APFloorShopItem(int zoneIdx, int slotNum, int goldPrice, bool isCatchUp = false)
	{
		m_zoneIdx = zoneIdx;
		m_slotNum = slotNum;
		m_isCatchUp = isCatchUp;
		if (goldPrice > 0)
			@m_cost = ShopCost(MaterialType::Gold, goldPrice);
		else
			@m_cost = null;
	}

	string GetID() { return "ap_shop_" + m_zoneIdx + "_" + m_slotNum; }
	uint GetIDHash() { return HashString(GetID()); }
	string GetTitle() { return m_isCatchUp ? "\\cffd700Catch-Up AP Item" : "\\cffd700Archipelago Item"; }
	string GetSubTitle() { return "Act " + (m_zoneIdx + 1) + " Check #" + m_slotNum; }
	string GetDescription()
	{
		if (m_isCatchUp)
			return "Chapter Catch-Up: sends an uncollected Archipelago shop check from Act " + (m_zoneIdx + 1) + ".";
		return "Sends an Archipelago item check for Act " + (m_zoneIdx + 1) + ".";
	}
	ScriptSprite@ GetIcon() { return null; }
	Sprite@ GetBackground() { return GetQualitySprite(Item::Quality::Rare); }
	ShopCost@ GetCost() { return m_cost; }
	bool AutoSpendCost() { return m_cost !is null; }
	string OnFunc() { return "ap_buy"; }
	bool IsAvailable(PlayerRecord@ player)
	{
		int locId = HoH2Archipelago::LOC_SHOP_BASE + (m_zoneIdx * HoH2Archipelago::MAX_ZONE_CHECKS) + (m_slotNum - 1);
		return HoH2Archipelago::g_includeShopChecks && !HoH2Archipelago::HasSentCheck(locId);
	}

	void ShowTooltip(WindowManager@ manager, bool compare)
	{
		manager.CloseTooltip();
	}

	Item::Item@ GetItem() { return null; }
}

class APApothecaryShopItem : IShopItem
{
	int m_locId;
	string m_title;
	string m_subTitle;
	ShopCost@ m_cost;

	APApothecaryShopItem(int locId, const string &in title, const string &in subTitle, int goldPrice)
	{
		m_locId = locId;
		m_title = title;
		m_subTitle = subTitle;
		@m_cost = ShopCost(MaterialType::Gold, goldPrice);
	}

	string GetID() { return "ap_apoth_" + m_locId; }
	uint GetIDHash() { return HashString(GetID()); }
	string GetTitle() { return "\\cffd700" + m_title; }
	string GetSubTitle() { return m_subTitle; }
	string GetDescription() { return "Shuffled Apothecary check: sends an Archipelago item to the multiworld."; }
	ScriptSprite@ GetIcon() { return null; }
	Sprite@ GetBackground() { return GetQualitySprite(Item::Quality::Uncommon); }
	ShopCost@ GetCost() { return m_cost; }
	bool AutoSpendCost() { return true; }
	string OnFunc() { return "ap_apothecary_buy"; }
	bool IsAvailable(PlayerRecord@ player)
	{
		return HoH2Archipelago::g_shufflePotionUpgrades && !HoH2Archipelago::HasSentCheck(m_locId);
	}

	void ShowTooltip(WindowManager@ manager, bool compare)
	{
		manager.CloseTooltip();
	}

	Item::Item@ GetItem() { return null; }
}

void AppendAPFloorShopItems(array<IShopItem@>@ ret, int maxToShow, bool isFreeChoice)
{
	if (!HoH2Archipelago::g_includeShopChecks || maxToShow <= 0)
		return;
	int zoneIdx = HoH2Archipelago::GetCurrentDarkCitadelZone();
	if (zoneIdx < 0)
		return;

	int limit = HoH2Archipelago::g_shopChecksPerZone;
	if (limit > HoH2Archipelago::MAX_ZONE_CHECKS)
		limit = HoH2Archipelago::MAX_ZONE_CHECKS;

	// Act 1 traders are sparser, so expose extra AP slots per Act 1 trader
	int effectiveMax = (zoneIdx == 0 && !isFreeChoice && maxToShow < 6) ? 6 : maxToShow;

	int added = 0;
	for (int slot = 0; slot < limit && added < effectiveMax; slot++)
	{
		int locId = HoH2Archipelago::LOC_SHOP_BASE + (zoneIdx * HoH2Archipelago::MAX_ZONE_CHECKS) + slot;
		if (HoH2Archipelago::HasSentCheck(locId))
			continue;
		int slotNum = slot + 1;
		int price = isFreeChoice ? 0 : HoH2Archipelago::GetShopCheckPriceGold(zoneIdx, slotNum);
		ret.insertLast(APFloorShopItem(zoneIdx, slotNum, price, false));
		added++;
	}

	// Dark Citadel Chapter Catch-Up: also offer uncollected shop checks from any earlier reached chapter
	if (!isFreeChoice)
	{
		int catchUpAdded = 0;
		int maxZone = HoH2Archipelago::g_highestActReached;
		if (zoneIdx > maxZone)
			maxZone = zoneIdx;
		for (int prevZone = 0; prevZone <= maxZone && catchUpAdded < 4; prevZone++)
		{
			if (prevZone == zoneIdx)
				continue;
			for (int slot = 0; slot < limit && catchUpAdded < 4; slot++)
			{
				int locId = HoH2Archipelago::LOC_SHOP_BASE + (prevZone * HoH2Archipelago::MAX_ZONE_CHECKS) + slot;
				if (HoH2Archipelago::HasSentCheck(locId))
					continue;
				int slotNum = slot + 1;
				int price = HoH2Archipelago::GetShopCheckPriceGold(prevZone, slotNum);
				ret.insertLast(APFloorShopItem(prevZone, slotNum, price, true));
				catchUpAdded++;
			}
		}
	}
}
