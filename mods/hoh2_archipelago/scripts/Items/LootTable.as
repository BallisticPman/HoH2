namespace Item
{
	LootTable@ GetLootTable(const string &in lootTable)
	{
		auto tbl = LootTable::Get(lootTable);
		if (tbl !is null)
			return tbl;

		auto item = Get(lootTable);
		if (item !is null)
			return LootTable(item);

		return null;
	}

	class LootTable : SVO
	{
		array<LootTablePool@> m_pools;

		LootTable(Item::Item@ item)
		{
			m_pools.insertLast(LootTablePool(item));
		}

		LootTable(SValue& params)
		{
			UnitPtr u;

			array<SValue@>@ poolsArr = GetParamArray(u, params, "pools");
			for (uint i = 0; i < poolsArr.length(); i ++)
				m_pools.insertLast(LootTablePool(poolsArr[i]));
		}

		int SpawnLoot(Actor@ looter, vec3 pos)
		{
			auto plr = cast<PlayerBase>(looter);
			if (plr !is null)
				return SpawnLootPlr(plr.m_record, pos);
			return SpawnLootPlr(null, pos);
		}

		int SpawnLootPlr(PlayerRecord@ looter, vec3 pos)
		{
			if (m_pools.length() <= 0)
				return 0;

			if (looter is null)
				@looter = GetLocalPlayerRecord();

			int numSpawned = 0;
			int skipAmount = 0;

			for (uint i = 0; i < m_pools.length(); i++)
				numSpawned += m_pools[i].SpawnLoot(looter, pos);

			return numSpawned;
		}
		
		

		void GiveLootPlr(PlayerRecord@ looter)
		{
			if (m_pools.length() <= 0)
				return;

			for (uint i = 0; i < m_pools.length(); i++)
				m_pools[i].GiveLoot(looter);
		}
	}

	class LootTablePool
	{
		vec3 m_spread;
		vec3 m_offset;

		array<LootEntry@> m_items;
		ConditionalList@ m_conditionals;


		LootTablePool(Item::Item@ item)
		{
			m_items.insertLast(LootSimpleItem(1000, item));
		}

		LootTablePool(SValue& params)
		{
			UnitPtr u;

			m_spread = GetParamVec3(u, params, "spread", false);
			m_offset = GetParamVec3(u, params, "offset", false);
			@m_conditionals = LoadConditionals(u, params);

			array<SValue@>@ dropsArr = GetParamArray(u, params, "drops");
			for (uint i = 0; i < dropsArr.length(); i += 2)
			{
				int chance = dropsArr[i].GetInteger();
				auto data = dropsArr[i+1];
				auto type = data.GetType();

				if (type == SValueType::String)
					m_items.insertLast(LootSimpleItem(chance, Get(data.GetString())));
				else if (type == SValueType::Array)
				{
					auto t = data.GetArray()[0].GetString();
					if (t == "material")
						m_items.insertLast(LootMaterial(chance, data));
					else if (t == "trinket")
						m_items.insertLast(LootTrinket(chance, data));
					else if (t == "unit")
						m_items.insertLast(LootUnit(chance, data));
					else if (t == "prefab")
						m_items.insertLast(LootPrefab(chance, data));
					else if (t == "item")
						m_items.insertLast(LootSimpleItem(chance, data));
					else if (t == "unique")
						m_items.insertLast(LootUniqueEquipment(chance, data));
					else if (t == "effect")
						m_items.insertLast(LootEffectList(chance, data));
					else if (t == "valuable")
						m_items.insertLast(LootValuable(chance, data));
					else if (t == "elixir")
						m_items.insertLast(LootElixir(chance, data));
				}
				else
					m_items.insertLast(LootEquipment(chance, data));
			}
		}

		int GetItems(PlayerRecord@ looter, array<Item::Item@>@ items)
		{
			if (!CheckConditionals(m_conditionals, looter.actor))
				return 0;

			int n = randi(1000);
			for (uint i = 0; i < m_items.length(); i++)
			{
				n -= m_items[i].m_chance;
				if (n < 0)
					return m_items[i].GetItems(looter, items);
			}

			return 0;
		}

		int SpawnLoot(PlayerRecord@ looter, vec3 pos)
		{
			if (!CheckConditionals(m_conditionals, looter.actor))
				return 0;

			vec3 spawnPos = pos + m_offset;
			spawnPos.x += (randf() - 0.5f) * m_spread.x;
			spawnPos.y += (randf() - 0.5f) * m_spread.y;
			spawnPos.z += randf() * m_spread.z;
			
			int numSpawned = 0;
			int n = randi(1000);
			for (uint i = 0; i < m_items.length(); i++)
			{
				n -= m_items[i].m_chance;
				if (n < 0)
				{
					auto rayRes = g_scene.RaycastClosest(xy(pos), xy(spawnPos), ~0, RaycastType::Any);
					
					for (uint p = 0; p < g_players.length(); p++)
					{
						@looter = g_players[p];
						if (looter.peer == 255)
							continue;
						
						if (!m_items[i].CanBeInstanced() && !looter.local)
							continue;
						
						int spawned = m_items[i].SpawnLoot(looter, vec3(rayRes.point.x, rayRes.point.y, spawnPos.z));
						if (looter.local)
							numSpawned += spawned;
					}
					
					break;
				}
			}
			
			return 0;
		}

		void GiveLoot(PlayerRecord@ looter)
		{
			if (!CheckConditionals(m_conditionals, looter.actor))
				return;

			int n = randi(1000);
			for (uint i = 0; i < m_items.length(); i++)
			{
				n -= m_items[i].m_chance;
				if (n < 0)
				{
					m_items[i].GiveLoot(looter);
					break;
				}
			}
		}


		bool ContainsNonInstanced()
		{
			for (uint i = 0; i < m_items.length(); i++)
				if (!m_items[i].CanBeInstanced())
					return false;

			return true;
		}
	}


	abstract class LootEntry
	{
		int m_chance;
		LootEntry(int chance) { m_chance = chance; }
		int SpawnLoot(PlayerRecord@ looter, vec3 pos) { return 0; }
		int GetItems(PlayerRecord@ looter, array<Item::Item@>@ items) { return 0; }
		void GiveLoot(PlayerRecord@ looter) { }
		bool CanBeInstanced() { return true; }
	}

	abstract class LootItem : LootEntry
	{
		bool m_shared;
		bool m_dropAnim;
		Modifiers::EffectTrigger m_pickupTrigger;

		LootItem(int chance, bool shared, bool dropAnim)
		{
			super(chance);
			m_shared = shared;
			m_dropAnim = dropAnim;
			m_pickupTrigger = Modifiers::EffectTrigger::None;
		}

		Item@ GetItem(PlayerRecord@ looter) { return null; }

		int SpawnLoot(PlayerRecord@ looter, vec3 pos) override
		{
			auto item = GetItem(looter);
			if (item is null)
				return 0;

			bool instancedLoot = true;
			if (item.GetQuality() == Quality::Quest || m_shared)
			{
				if (instancedLoot)
				{
					if (Network::IsServer() && looter.local)
						Item::DropItem(item, pos, 1, m_dropAnim, null);
				}
				else
					Item::DropItem(item, pos, 1, m_dropAnim, null);
			}
			else
			{
				if (instancedLoot)
				{
					@item = GetItem(looter);
					if (item !is null && item.GetQuality() != Quality::Quest)
						Item::DropItem(item, pos, 1, m_dropAnim, looter);
				}
				else
				{
					for (uint i = 0; i < g_players.length(); i++)
					{
						auto player = g_players[i];
						if (player.peer == 255)
							continue;

						@item = GetItem(player);
						if (item !is null)
							Item::DropItem(item, pos, 1, m_dropAnim, player);
					}
				}
			}

			return 1;
		}

		int GetItems(PlayerRecord@ looter, array<Item::Item@>@ items) override
		{
			auto item = GetItem(looter);
			if (item is null)
				return 0;

			items.insertLast(item);
			return 1;
		}

		void GiveLoot(PlayerRecord@ looter) override
		{
			auto item = GetItem(looter);
			if (item !is null)
			{
				if (m_pickupTrigger != Modifiers::EffectTrigger::None)
				{
					looter.TriggerModifierEffects(Modifiers::EffectTrigger::Pickup, null);
					if (m_pickupTrigger != Modifiers::EffectTrigger::Pickup)
						looter.TriggerModifierEffects(m_pickupTrigger, null);
				}
				looter.GiveItem(item);
			}
		}

		bool CanBeInstanced() override
		{
			return !m_shared;
		}
	}

	class LootEquipment : LootItem
	{
		Equipment::Slot m_slots;
		Quality m_quality;
		array<uint> m_tags;
		array<uint> m_modTags;
		ivec2 m_ilvl;
		bool m_forcePrimary;

		LootEquipment(int chance, SValue& params)
		{
			UnitPtr u;

			super(chance, GetParamBool(u, params, "shared", false, false), GetParamBool(u, params, "drop-anim", false, true));

			m_ilvl = GetParamIVec2(u, params, "ilvl", false, ivec2(0,0));
			m_quality = Item::ParseQuality(GetParamString(u, params, "quality", false));
			m_forcePrimary = GetParamBool(u, params, "force-primary", false, false);

			array<SValue@>@ slotArr = GetParamArray(u, params, "slot", false);
			if (slotArr !is null)
			{
				for (uint j = 0; j < slotArr.length(); j++)
					m_slots = Equipment::Slot(uint(m_slots) | uint(Equipment::ParseItemSlot(slotArr[j].GetString())));
			}
			else
				m_slots = Equipment::Slot(uint(Equipment::Slot::MainHand) | uint(Equipment::Slot::OffHand) | uint(Equipment::Slot::TwoHanded) | uint(Equipment::Slot::Head) | uint(Equipment::Slot::Chest) | uint(Equipment::Slot::Feet) | uint(Equipment::Slot::Hands) | (Equipment::Slot::Back));

			auto tagArr = GetParamArray(u, params, "tags", false);
			if (tagArr !is null)
			{
				for (uint j = 0; j < tagArr.length(); j++)
					m_tags.insertLast(HashString(tagArr[j].GetString()));
			}

			auto modTagArr = GetParamArray(u, params, "modifier-tags", false);
			if (modTagArr !is null)
			{
				for (uint j = 0; j < modTagArr.length(); j++)
					m_modTags.insertLast(HashString(modTagArr[j].GetString()));
			}
			/*
			else
			{
				for (uint j = 0; j < m_tags.length(); j++)
					m_modTags.insertLast(m_tags[j]);
			}
			*/
		}

		Item::Item@ GetItem(PlayerRecord@ looter) override
		{
			Equipment::Generator gen;
			gen.m_slots = m_slots;
			gen.m_qualities = m_quality;
			gen.m_ilvl = min(looter.GetEquipmentDropLevelCap(), max(1, int(g_diffLevel + 0.5f) + Modifiers::lerp(m_ilvl, randf())));
			gen.m_forcePrimary = m_forcePrimary;
			
			if (looter is null)
				return gen.GenerateItem(m_tags, m_modTags);
			return gen.GenerateKindItem(looter, m_tags, m_modTags);
		}
	}



	class LootUniqueEquipment : LootItem
	{
		array<uint> m_tags;
		Equipment::Slot m_slots;

		Item@ GetItem(PlayerRecord@ looter) override
		{
			Equipment::Generator gen;
			gen.m_slots = m_slots;
			gen.m_ilvl = min(looter.GetEquipmentDropLevelCap(), max(1, int(g_diffLevel + 0.5f) + randi(3) - 1));

			return gen.GenerateUnique(m_tags);
		}

		LootUniqueEquipment(int chance, SValue& params)
		{
			auto data = params.GetArray();
			if (data.length() > 1)
			{
				auto tagArr = data[1].GetArray();
				for (uint i = 0; i < tagArr.length(); i++)
					m_tags.insertLast(HashString(tagArr[i].GetString()));
			}

			if (data.length() > 2 && data[2].GetType() == SValueType::Array)
			{
				m_slots = Equipment::Slot(0);
				auto slotArr = data[2].GetArray();
				for (uint j = 0; j < slotArr.length(); j++)
					m_slots = Equipment::Slot(uint(m_slots) | uint(Equipment::ParseItemSlot(slotArr[j].GetString())));

				if (uint(m_slots) == 0)
					m_slots = Equipment::Slot(~0);
			}
			else
				m_slots = Equipment::Slot(~0);


			bool shared = false;
			bool dropAnim = true;
			if (data.length() > 4)
				shared = data[4].GetBool();
			if (data.length() > 5)
				dropAnim = data[5].GetBool();

			super(chance, shared, dropAnim);
		}
	}

	class LootSimpleItem : LootItem
	{
		Item@ m_item;
		LootSimpleItem(int chance, Item@ item) { super(chance, false, true); @m_item = item; }
		Item@ GetItem(PlayerRecord@ looter) override { return m_item; }

		LootSimpleItem(int chance, SValue& params)
		{
			auto data = params.GetArray();
			bool shared = false;
			bool dropAnim = true;
			if (data.length() > 2)
				shared = data[2].GetBool();
			if (data.length() > 2)
				dropAnim = data[2].GetBool();

			super(chance, shared, dropAnim);
			@m_item = Get(data[1].GetString());
		}
	}

	class LootMaterial : LootItem
	{
		MaterialType m_type;
		int m_min;
		int m_max;

		LootMaterial(int chance, SValue& params)
		{
			super(chance, true, true);

			auto data = params.GetArray();
			m_type = ParseMaterialType(data[1].GetString());
			
			if(m_type == MaterialType::Gold)
				m_pickupTrigger = Modifiers::EffectTrigger::PickupGold;
			
			m_min = data[2].GetInteger();

			if (data.length() > 3)
				m_max = data[3].GetInteger();
			else
				m_max = m_min;

			if (data.length() > 4)
				m_shared = data[4].GetBool();

			if (data.length() > 5)
				m_dropAnim = data[5].GetBool();
		}

		int GetItems(PlayerRecord@ looter, array<Item::Item@>@ items) override { return 0; }
		int SpawnLoot(PlayerRecord@ looter, vec3 pos) override
		{
			int amount = randi(m_max - m_min) + m_min;
			if (amount < 0)
				return 0;
			
			Material::DropMaterial(m_type, amount, pos, m_shared, m_dropAnim);
			return 1;
		}

		void GiveLoot(PlayerRecord@ looter) override
		{
			int amount = randi(m_max - m_min) + m_min;
			if (amount > 0)
			{
				looter.GiveMaterial(m_type, amount);
			}				
		}
	}

	class LootTrinket : LootItem
	{
		Quality m_quality;

		LootTrinket(int chance, SValue& params)
		{
			super(chance, false, true);
			auto data = params.GetArray();
			m_quality = Item::ParseQuality(data[1].GetString());
		}

		Item::Item@ GetItem(PlayerRecord@ looter) override
		{
			return Item::GetRandomTrinket(looter, m_quality);
		}

		int SpawnLoot(PlayerRecord@ looter, vec3 pos) override
		{
			if (HoH2Archipelago::TryInterceptChestTrinketDrop(looter))
				return 1;
			if (looter.local)
				Item::DropItem(GetItem(looter), pos, 1, m_dropAnim, looter);
			else
				(Network::Message("LootTrinketGenerate") << int(m_quality) << xy(pos) << m_dropAnim).SendToPeer(looter.peer);
			
			return 1;
		}
	}

	class LootValuable : LootItem
	{
		float m_min;
		float m_max;

		LootValuable(int chance, SValue& params)
		{
			super(chance, true, true);
			auto data = params.GetArray();
			
			m_min = data[1].GetFloat();
			if (data.length() > 2)
				m_max = data[2].GetFloat();
			else
				m_max = m_min;
			m_pickupTrigger = Modifiers::EffectTrigger::PickupGold;
		}

		Item::Item@ GetItem(PlayerRecord@ looter) override
		{
			auto missionGM = cast<MissionGameModeBase>(g_gameMode);
			if (missionGM is null || missionGM.m_missionLevel is null)
				return null;
			
			return missionGM.m_missionLevel.GetValuable(lerp(m_min, m_max, randf()));
		}
	}

	class LootElixir : LootEntry
	{
		string m_unitProducerID;

		LootElixir(int chance, SValue& params)
		{
			super(chance);
			/*
			auto data = params.GetArray();
			m_unitProducerID = data[1].GetString();
			*/
		}

		int SpawnLoot(PlayerRecord@ looter, vec3 pos) override
		{
			if (looter.local)
				Item::NetSpawnElixir(looter, pos, true);
			else
				(Network::Message("SpawnElixir") << xy(pos) << true).SendToPeer(looter.peer);
			
			return 1;
		}
	}

	class LootUnit : LootEntry
	{
		string m_unitProducerID;

		LootUnit(int chance, SValue& params)
		{
			super(chance);

			auto data = params.GetArray();
			m_unitProducerID = data[1].GetString();
		}

		int SpawnLoot(PlayerRecord@ looter, vec3 pos) override
		{
			auto prod = Resources::GetUnitProducer(m_unitProducerID);
			if (prod is null)
			{
				PrintError("Could not create UnitProducer with this ID: \"" + m_unitProducerID + "\"");
				return 0;
			}

			if (!IsNetsyncedExistance(prod.GetNetSyncMode()))
			{
				PrintError("Unit is not netsynced. Not allowed to be spawned as loot: \"" + m_unitProducerID + "\"");
				return 0;
			}

			UnitPtr u = prod.Produce(g_scene, pos);
			auto ownedUnit = cast<IOwnedUnit>(u.GetScriptBehavior());
			if (ownedUnit !is null)
			{
				ownedUnit.Initialize(null, 1.0f, false, 0);
				(Network::Message("SetNullOwnedUnit") << u).SendToAll();
			}

			return -1;
		}

		bool CanBeInstanced() override
		{
			return false;
		}
	}

	class LootPrefab : LootEntry
	{
		string m_prefabName;

		LootPrefab(int chance, SValue& params)
		{
			super(chance);

			auto data = params.GetArray();
			m_prefabName = data[1].GetString();
		}

		int SpawnLoot(PlayerRecord@ looter, vec3 pos) override
		{
			if (!Network::IsServer())
				return 0;
			
			auto pfb = Resources::GetPrefab(m_prefabName);
			if (pfb is null)
			{
				PrintError("Could not create Prefab with ID: \"" + m_prefabName + "\"");
				return 0;
			}

			pfb.Fabricate(g_scene, pos);
			return -1;
		}

		bool CanBeInstanced() override
		{
			return false;
		}
	}

	class LootEffectList : LootEntry
	{
		PlayerEffectList@ m_plrEffectList;
		SValue@ m_params;

		LootEffectList(int chance, SValue& params)
		{
			super(chance);

			UnitPtr u;

			@m_params = params.GetArray()[1];
			@m_plrEffectList = LoadPlayerEffects(u, params.GetArray()[1]);
		}

		int SpawnLoot(PlayerRecord@ looter, vec3 pos) override
		{
			ApplyPlayerEffects(looter, m_plrEffectList);
			(Network::Message("PlayerLootEffectList") << m_params.Copy()).SendToAll();

			return 1;
		}

		bool CanBeInstanced() override
		{
			return false;
		}
	}

}
