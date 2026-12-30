class APFloorShopItem : IShopItem
{
	int m_zoneIdx;
	int m_slotNum;
	ShopCost@ m_cost;

	APFloorShopItem(int zoneIdx, int slotNum, int goldPrice)
	{
		m_zoneIdx = zoneIdx;
		m_slotNum = slotNum;
		if (goldPrice > 0)
			@m_cost = ShopCost(MaterialType::Gold, goldPrice);
		else
			@m_cost = null;
	}

	string GetID() { return "ap_shop_" + m_zoneIdx + "_" + m_slotNum; }
	uint GetIDHash() { return HashString(GetID()); }
	string GetTitle() { return "\\cffd700Archipelago Item"; }
	string GetSubTitle() { return "Act " + (m_zoneIdx + 1) + " Check #" + m_slotNum; }
	string GetDescription() { return "Sends an Archipelago item check for Act " + (m_zoneIdx + 1) + "."; }
	ScriptSprite@ GetIcon() { return null; }
	Sprite@ GetBackground() { return GetQualitySprite(Item::Quality::Rare); }
	ShopCost@ GetCost() { return m_cost; }
	bool AutoSpendCost() { return m_cost !is null; }
	string OnFunc() { return "ap_buy"; }
	bool IsAvailable(PlayerRecord@ player) { return HoH2Archipelago::GetRemainingShopChecksInCurrentZone() > 0; }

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

	int added = 0;
	for (int slot = 0; slot < limit && added < maxToShow; slot++)
	{
		int locId = HoH2Archipelago::LOC_SHOP_BASE + (zoneIdx * HoH2Archipelago::MAX_ZONE_CHECKS) + slot;
		if (HoH2Archipelago::HasSentCheck(locId))
			continue;
		int slotNum = slot + 1;
		int price = isFreeChoice ? 0 : HoH2Archipelago::GetShopCheckPriceGold(zoneIdx, slotNum);
		ret.insertLast(APFloorShopItem(zoneIdx, slotNum, price));
		added++;
	}
}
