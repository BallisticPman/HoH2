class EquipmentGiverShopContent : AShopContent
{
	array<Equipment::Equipment@> m_equipmentChoices;
	Equipment::Equipment@ m_pickedItem;

	bool m_used;
	bool m_pickedAP;

	EquipmentGiverShopContent(UnitPtr u, SValue& params)
	{
		super(u, params);
	}

	AWindowObject@ MakeShopWindow(GUIBuilder@ guiBuilder) override
	{ 
		@m_window = EquipmentGiverWindow(guiBuilder, this);
		return m_window;
	}

	string GetName() override { return ".npc.shop.equip.take"; }

	bool Buy(const string &in func, uint hash, IShopItem@ item) override
	{
		if (m_used)
			return false;
		if (func == "ap_buy")
		{
			auto apItem = cast<APFloorShopItem>(item);
			bool claimed = (apItem !is null)
				? HoH2Archipelago::ClaimFloorShopCheck(m_player, apItem.m_zoneIdx, apItem.m_slotNum)
				: HoH2Archipelago::ClaimFloorShopCheck(m_player);
			if (!claimed)
				return false;
			m_pickedAP = true;
			m_used = true;
			m_unit.SetMinimapFaded(true);
			m_window.ForceClose();
			return true;
		}
		if (func != "buy")
			return false;
		
		auto equipmentItem = cast<EquipmentSellerShopContentItem>(item).m_item;
		m_player.GiveItem(equipmentItem);

		@m_pickedItem = equipmentItem;

		m_used = true;
		m_unit.SetMinimapFaded(true);
		
		m_window.ForceClose();
		
		return true;
	}

	array<IShopItem@> GetItems() override
	{
		if (m_equipmentChoices.length() <= 0)
		{
			Equipment::Generator gen;
			gen.m_qualities = Item::Quality(int(Item::Quality::Uncommon) | int(Item::Quality::Rare));
			
			while (m_equipmentChoices.length() < 5)
			{
				gen.m_ilvl = min(m_player.GetEquipmentDropLevelCap(), max(2, int(g_diffLevel + Modifiers::lerp(vec2(-1, 3), randf()))));
				
				Equipment::Equipment@ bestItem = null;
				int bestItemScore = -1000000;
				for (uint i = 0; i < 5; i++)
				{
					auto newItem = gen.GenerateItem();
					auto req = newItem.GetRequirements();
					
					int goodness = 0;
					if (req.m_str > 0)
						goodness += (m_player.currStats.Str >= req.m_str) ? req.m_str : -req.m_str;
					if (req.m_dex > 0)
						goodness += (m_player.currStats.Dex >= req.m_dex) ? req.m_dex : -req.m_dex;
					if (req.m_int > 0)
						goodness += (m_player.currStats.Int >= req.m_int) ? req.m_int : -req.m_int;
					if (req.m_foc > 0)
						goodness += (m_player.currStats.Foc >= req.m_foc) ? req.m_foc : -req.m_foc;
					if (req.m_vit > 0)
						goodness += (m_player.currStats.Vit >= req.m_vit) ? req.m_vit : -req.m_vit;
					
					if (goodness > bestItemScore)
					{
						@bestItem = newItem;
						bestItemScore = goodness;
					}
				}
				
				auto@ newItem = bestItem;
				
				bool duplicate = false;
				auto bItem = cast<Equipment::Item>(newItem);

				if(bItem !is null && !CheckGlobalConditionals(bItem.baseItem.m_conditionals))
				{
					continue;
				}
				
				for (uint i = 0; i < m_equipmentChoices.length(); i++)
				{
					auto aItem = cast<Equipment::Item>(m_equipmentChoices[i]);
					
					if (aItem !is null && bItem !is null && aItem.baseItem is bItem.baseItem)
					{
						duplicate = true;
						break;
					}
				}
				
				if (duplicate || newItem is null)
					continue;
				
				m_equipmentChoices.insertLast(newItem);
			}
		}
		
		array<IShopItem@> ret;
		for (uint i = 0; i < m_equipmentChoices.length(); i++)
			ret.insertLast(EquipmentSellerShopContentItem(this, m_equipmentChoices[i], i, null));
		AppendAPFloorShopItems(ret, 1, true);
		return ret;
	}

	void Save(SValueBuilder& builder) override
	{
		builder.PushBoolean("used", m_used);
		builder.PushBoolean("picked-ap", m_pickedAP);
		builder.PushArray("choices");
		for (uint i = 0; i < m_equipmentChoices.length(); i++)
			Item::SaveItem(builder, m_equipmentChoices[i]);
		builder.PopArray();
	}
	
	void Load(SValue@ sval) override
	{
		m_used = GetParamBool(UnitPtr(), sval, "used", false);
		m_pickedAP = GetParamBool(UnitPtr(), sval, "picked-ap", false);
		if (m_used)
			m_unit.SetMinimapFaded(true);
		
		auto choiceArr = GetParamArray(UnitPtr(), sval, "choices", false);
		if (choiceArr !is null)
		{
			m_equipmentChoices.removeRange(0, m_equipmentChoices.length());
			for (uint i = 0; i < choiceArr.length(); i++)
			{
				auto choice = cast<Equipment::Equipment>(Item::LoadItem(choiceArr[i]));
				if (choice !is null)
					m_equipmentChoices.insertLast(choice);
			}
		}
	}
}

class MapMissionRewardGiverShopContent : EquipmentGiverShopContent
{
	int m_numPicks;

	MapMissionRewardGiverShopContent(UnitPtr u, SValue& params)
	{
		super(u, params);
		
		m_numPicks = GetParamInt(u, params, "num-picks", false, 3);
	}

	array<IShopItem@> GetItems() override
	{
		if (m_equipmentChoices.length() <= 0)
		{
			Equipment::Generator gen;
			//MissionManager::g_module.m_missionRewardSeed
			gen.m_qualities = Item::Quality::Epic;
			gen.m_slots = MissionManager::g_module.m_missionRewardEqSlot;
			gen.m_ilvl = MissionManager::g_module.m_missionRewardILvl;
			
			//gen.m_slots = Equipment::Slot::Hands;
			//gen.m_ilvl = 50;
			
			
			int j = 0;
			uint numToShow = m_numPicks;
			while (m_equipmentChoices.length() < numToShow)
			{
				auto@ newItem = gen.GenerateKindItem(m_player);
				if (newItem is null)
				{
					print("Failed to generate item (" + j + ")");
					if (j++ > 100)
						break;
					continue;
				}
				
				m_equipmentChoices.insertLast(newItem);
				
				if (m_equipmentChoices.length() == numToShow)
				{
					auto primaryStat = cast<Equipment::Item>(m_equipmentChoices[0]).baseItem.primaryStat;
					for (uint i = 1; i < m_equipmentChoices.length(); i++)
					{
						if (primaryStat != cast<Equipment::Item>(m_equipmentChoices[i]).baseItem.primaryStat)
						{
							primaryStat = Modifiers::ConvertableStat::Num;
							break;
						}
					}
					if (primaryStat != Modifiers::ConvertableStat::Num)
						m_equipmentChoices.removeAt(randi(m_equipmentChoices.length()));
				}
			}
		}
		
		array<IShopItem@> ret;
		for (uint i = 0; i < m_equipmentChoices.length(); i++)
			ret.insertLast(EquipmentSellerShopContentItem(this, m_equipmentChoices[i], i, null));
		return ret;
	}
	
	void Load(SValue@ sval) override
	{
		m_used = true;
		m_unit.SetMinimapFaded(true);
	}
}

class EquipmentGiverWindow : ShopWindow
{
	EquipmentGiverWindow(GUIBuilder@ b, AShopContent@ content, const string &in fileName = "gui/shops/default.gui", bool skipCost = false)
	{
		super(b, content, fileName, skipCost);
	}

	void Refresh() override
	{
		m_itemList.ClearChildren();

		m_shopItems = m_shopContent.GetItems();
		for (uint i = 0; i < m_shopItems.length(); i++)
		{
			auto currItem = m_shopItems[i];
			auto eqShopItem = cast<EquipmentSellerShopContentItem>(currItem);
			
			auto newButton = cast<EntryShopItemWidget>(m_buttonTemplate.Clone());
			newButton.SetID(currItem.GetID());
			newButton.m_visible = true;
			newButton.SetTitle(currItem.GetTitle());
			newButton.SetSubTitle(currItem.GetSubTitle());
			newButton.SetCostText("");
			
			newButton.SetIcon(currItem.GetIcon());
			newButton.SetBackground(currItem.GetBackground());
			@newButton.m_shopItem = currItem;

			auto sc = cast<EquipmentGiverShopContent>(m_shopContent);
			if (sc !is null && sc.m_used)
			{
				bool isPicked = (eqShopItem !is null) ? (eqShopItem.m_item is sc.m_pickedItem) : sc.m_pickedAP;
				if (!isPicked)
					newButton.m_color = vec4(0.1f, 0.1f, 0.1f, 1.0f);
			}

			if (!m_skipCost)
			{
				auto cost = currItem.GetCost();
				if (cost !is null)
				{
					newButton.SetCostText(cost.GetText(m_shopContent.m_player));

					m_gold = m_gold || cost.GetCost(MaterialType::Gold) != 0;
					m_wood = m_wood || cost.GetCost(MaterialType::Wood) != 0;
					m_stone = m_stone || cost.GetCost(MaterialType::Stone) != 0;
					m_iron = m_iron || cost.GetCost(MaterialType::Iron) != 0;
					m_crystal = m_crystal || cost.GetCost(MaterialType::Crystals) != 0;
					m_dust = m_dust || cost.GetCost(MaterialType::Dust) != 0;
					m_ore = m_ore || cost.GetCost(MaterialType::Ore) != 0;
				}
			}

			newButton.m_navPos = ivec2(0, i);

			m_itemList.AddChild(newButton);
		}

		if (m_currencyText !is null)
		{
			m_currencyText.SetText("");

			auto record = GetLocalPlayerRecord();
			StringBuilder sb;
		
			if (m_gold && record.GetMaterial(MaterialType::Gold) != 0)
			{
				sb += Resources::GetString(".tab.overlay.player.gold", {{ "amount", record.GetMaterial(MaterialType::Gold) }});
				sb += " ";
			}
			
			if (m_wood && record.GetMaterial(MaterialType::Wood) != 0)
			{
				sb += Resources::GetString(".tab.overlay.player.wood", {{ "amount", record.GetMaterial(MaterialType::Wood) }});
				sb += " ";
			}
			
			if (m_stone && record.GetMaterial(MaterialType::Stone) != 0)
			{
				sb += Resources::GetString(".tab.overlay.player.stone", {{ "amount", record.GetMaterial(MaterialType::Stone) }});
				sb += " ";
			}
			
			if (m_iron && record.GetMaterial(MaterialType::Iron) != 0)
			{
				sb += Resources::GetString(".tab.overlay.player.iron", {{ "amount", record.GetMaterial(MaterialType::Iron) }});
				sb += " ";
			}
			
			if (m_crystal && record.GetMaterial(MaterialType::Crystals) != 0)
			{
				sb += Resources::GetString(".tab.overlay.player.crys", {{ "amount", record.GetMaterial(MaterialType::Crystals) }});
				sb += " ";
			}
			
			if (m_dust && record.GetMaterial(MaterialType::Dust) != 0)
			{
				sb += Resources::GetString(".tab.overlay.player.dust", {{ "amount", record.GetMaterial(MaterialType::Dust) }});
				sb += " ";
			}
			
			if (m_ore && record.GetMaterial(MaterialType::Ore) != 0)
			{
				sb += Resources::GetString(".tab.overlay.player.ore", {{ "amount", record.GetMaterial(MaterialType::Ore) }});
				sb += " ";
			}

			m_currencyText.SetText(sb.String());
		}
	}
}
