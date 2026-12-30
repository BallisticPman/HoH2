class TrinketShopShopContent : AShopContent
{
	int m_toBuy;
	array<Item::Item@> m_trinketChoices;

	TrinketShopShopContent(UnitPtr u, SValue& params)
	{
		super(u, params); 
		m_toBuy = 2;
	}

	string GetName() override { return ".npc.shop.trinket.buy"; }

	bool Buy(const string &in func, uint hash, IShopItem@ item) override
	{
		if (m_toBuy <= 0)
			return false;
		if (func == "ap_buy")
		{
			auto apItem = cast<APFloorShopItem>(item);
			bool claimed = (apItem !is null)
				? HoH2Archipelago::ClaimFloorShopCheck(m_player, apItem.m_zoneIdx, apItem.m_slotNum)
				: HoH2Archipelago::ClaimFloorShopCheck(m_player);
			if (!claimed)
				return false;
			m_toBuy--;
			if (m_toBuy <= 0)
				m_unit.SetMinimapFaded(true);
			return true;
		}
		if (func != "buy")
			return false;
		
		auto trinketItem = cast<TrinketShopShopContentItem>(item).m_item;
		m_player.GiveItem(trinketItem);
		m_toBuy--;
		
		if (m_toBuy <= 0)
			m_unit.SetMinimapFaded(true);
		
		for (uint i = 0; i < m_trinketChoices.length(); i++)
		{
			if (m_trinketChoices[i] is trinketItem)
			{
				m_trinketChoices.removeAt(i);
				break;
			}
		}
		
		return true;
	}

	array<IShopItem@> GetItems() override
	{
		array<IShopItem@> ret;
		if (m_toBuy <= 0)
			return ret;
		
		float priceRate = 1.0f + m_shopLevel * 0.2f;
		if (m_trinketChoices.length() <= 0)
		{
			if (m_shopLevel > 2)
				m_trinketChoices.insertLast(Item::GetRandomTrinket(m_player, Item::Quality::Rare));
			else
				m_trinketChoices.insertLast(Item::GetRandomTrinket(m_player, Item::Quality::Uncommon));
			
			m_trinketChoices.insertLast(Item::GetRandomTrinket(m_player, Item::Quality::Uncommon));
			
			if (m_shopLevel > 1)
				m_trinketChoices.insertLast(Item::GetRandomTrinket(m_player, Item::Quality::Uncommon));
			else
				m_trinketChoices.insertLast(Item::GetRandomTrinket(m_player, Item::Quality::Common));
			
			m_trinketChoices.insertLast(Item::GetRandomTrinket(m_player, Item::Quality::Common));
			m_trinketChoices.insertLast(Item::GetRandomTrinket(m_player, Item::Quality::Common));
		}
		
		for (uint i = 0; i < m_trinketChoices.length(); i++)
			ret.insertLast(TrinketShopShopContentItem(this, m_trinketChoices[i], i, priceRate));
		AppendAPFloorShopItems(ret, m_toBuy, false);
		return ret;
	}

	bool ShowInfo() override { return false; }


	void Save(SValueBuilder& builder) override
	{
		builder.PushInteger("to-buy", m_toBuy);
		builder.PushArray("choices");
		for (uint i = 0; i < m_trinketChoices.length(); i++)
			Item::SaveItem(builder, m_trinketChoices[i]);
		builder.PopArray();
	}
	
	void Load(SValue@ sval) override
	{
		m_toBuy = GetParamInt(UnitPtr(), sval, "to-buy", false);
		auto choiceArr = GetParamArray(UnitPtr(), sval, "choices", false);
		if (choiceArr !is null)
		{
			m_trinketChoices.removeRange(0, m_trinketChoices.length());
			for (uint i = 0; i < choiceArr.length(); i++)
			{
				auto choice = Item::LoadItem(choiceArr[i]);
				if (choice !is null)
					m_trinketChoices.insertLast(choice);
			}
		}
		
		if (m_toBuy <= 0)
			m_unit.SetMinimapFaded(true);
	}

	AWindowObject@ MakeShopWindow(GUIBuilder@ guiBuilder) override
	{
		@m_window = TrinketShopWindow(guiBuilder, this);
		return m_window; 
	}
}

class TrinketShopShopContentItem : IShopItem
{
	TrinketShopShopContent@ m_shop;
	Item::Item@ m_item;
	int m_index;
	ShopCost@ m_cost;

	TrinketShopShopContentItem(TrinketShopShopContent@ shop, Item::Item@ item, int index, float priceRate)
	{
		@m_shop = shop;
		@m_item = item;
		m_index = index;
		@m_cost = ShopCost(MaterialType::Gold, int(m_item.GetPrice() * priceRate));
	}

	string GetID() { return m_index; }
	uint GetIDHash() { return m_index; }
	string GetTitle() { return "\\c" + Item::QualityColorString(m_item.GetQuality()) + m_item.GetName(); }

	string GetSubTitle() 
	{ 
		auto trinketItem = cast<Item::Trinket>(m_item);
		if (trinketItem is null)
			return "";

		if (trinketItem.m_set !is null)
			return trinketItem.m_set.m_name;

		return "";
	}

	string GetDescription() { return m_item.GetDescription(m_shop.m_player); }
	ScriptSprite@ GetIcon() { return m_item.GetIcon(); }
	Sprite@ GetBackground() { return GetQualitySprite(m_item.GetQuality()); }
	ShopCost@ GetCost() { return m_cost; }
	bool AutoSpendCost() { return true; }
	string OnFunc() { return "buy"; }
	bool IsAvailable(PlayerRecord@ player) { return m_shop.m_toBuy > 0; }

	void ShowTooltip(WindowManager@ manager, bool compare) 
	{
		auto tt = Item::BuildItemTooltip(m_item, m_item.GetPrice(), 1, false);
		manager.SetTooltip(tt, true);
	}

	Item::Item@ GetItem() { return null; }
}


class TrinketShopWindow : ShopWindow
{
	TrinketShopWindow(GUIBuilder@ b, AShopContent@ content, const string &in fileName = "gui/shops/default.gui", bool skipCost = false)
	{
		super(b, content, fileName, skipCost);
	}

	void Refresh() override
	{
		ShopWindow::Refresh();
		
		auto extraInfoW = cast<TextWidget>(m_widget.GetWidgetById("extra-info"));
		if (extraInfoW !is null)
			extraInfoW.SetText(Resources::GetString(".npc.shop.trinket.left", {{ "num", cast<TrinketShopShopContent>(m_shopContent).m_toBuy }}));
	}
}

Exit code: 0
