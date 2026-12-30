namespace UnitHandler
{
	void NetSendUnitDamaged(UnitPtr unit, int dmg, vec2 pos, vec2 dir, Actor@ attacker)
	{
		if (!unit.IsValid() || dmg == 0)
			return;
		
		auto localPlayer = cast<Player>(attacker);
		if (localPlayer is null)
		{
			auto huskPlayer = cast<PlayerHusk>(attacker);
			if (huskPlayer !is null)
				(Network::Message("UnitDamagedByPlayer") << huskPlayer.m_record.peer << unit << dmg << pos << dir).SendToAll();
			else
				(Network::Message("UnitDamaged") << unit << dmg << pos << dir).SendToAll();
		}
		else
		{
			(Network::Message("UnitDamagedByMe") << unit << dmg << pos << dir).SendToAll();
		}
	}

	void NetSendUnitUseSkill(UnitPtr unit, int skillId, int stage = 0, SValue@ param = null)
	{
		if (stage == 0)
		{
			if (param !is null)
				(Network::Message("UnitUseSkillParam") << unit << skillId << xy(unit.GetPosition()) << param).SendToAll();
			else
				(Network::Message("UnitUseSkill") << unit << skillId << xy(unit.GetPosition())).SendToAll();
		}
		else
		{
			if (param !is null)
				(Network::Message("UnitUseSSkillParam") << unit << skillId << stage << xy(unit.GetPosition()) << param).SendToAll();
			else
				(Network::Message("UnitUseSSkill") << unit << skillId << stage << xy(unit.GetPosition())).SendToAll();
		}
	}
	
	void NetSendMovementActions(UnitPtr unit, vec2 pos, vec2 dir, int stage = 0, SValue@ param = null)
	{
		if (param !is null)
			(Network::Message("UnitMovementSyncActionsParam") << unit << pos << dir << stage << param).SendToAll();
		else
			(Network::Message("UnitMovementSyncActions") << unit << pos << dir << stage).SendToAll();
	}
	
	Actor@ GetActor(int unitId)
	{
		if (unitId <= 0)
			return null;
	
		UnitPtr unit = g_scene.GetUnit(unitId);
		if (!unit.IsValid())
		{
			PrintError("Couldn't find unit " + unitId);
			return null;
		}
		
		if (unit.IsDestroyed())
			return null;
	
		ref@ behavior = unit.GetScriptBehavior();
		if (behavior is null)
		{
			PrintError("Unit " + unitId + " (" + unit.GetDebugName() + ") has no behavior");
			return null;
		}
		
		Actor@ actor = cast<Actor>(behavior);
		if (actor is null)
		{
			PrintError("Unit " + unitId + " (" + unit.GetDebugName() + ") is not an actor");
			return null;
		}
	
		return actor;
	}


	Actor@ GetActor(UnitPtr unit)
	{
		if (unit.IsDestroyed())
			return null;
	
		ref@ behavior = unit.GetScriptBehavior();
		if (behavior is null)
		{
			PrintError("Unit " + unit.GetId() + " (" + unit.GetDebugName() + ") has no behavior");
			return null;
		}
		
		Actor@ actor = cast<Actor>(behavior);
		if (actor is null)
		{
			PrintError("Unit " + unit.GetId() + " (" + unit.GetDebugName() + ") is not an actor");
			return null;
		}
	
		return actor;
	}

	IDamageTaker@ GetDamageTaker(UnitPtr unit)
	{
		if (unit.IsDestroyed())
			return null;
	
		ref@ behavior = unit.GetScriptBehavior();
		if (behavior is null)
		{
			PrintError("Unit " + unit.GetId() + " (" + unit.GetDebugName() + ") has no behavior");
			return null;
		}
		
		auto dmgTaker = cast<IDamageTaker>(behavior);
		if (dmgTaker is null)
		{
			PrintError("Unit " + unit.GetId() + " (" + unit.GetDebugName() + ") is not an IDamageTaker");
			return null;
		}
	
		return dmgTaker;
	}
	

	Pickup@ GetPickup(UnitPtr unit)
	{	
		ref@ behavior = unit.GetScriptBehavior();
		if (behavior is null)
		{
			PrintError("Unit " + unit.GetId() + " (" + unit.GetDebugName() + ") has no behavior");
			return null;
		}

		Pickup@ pickup = cast<Pickup>(behavior);
		if (pickup is null)
		{
			PrintError("Unit " + unit.GetId() + " (" + unit.GetDebugName() + ") is not a pickup");
			return null;
		}

		return pickup;
	}

	void UnitTeleported(UnitPtr unit, vec2 pos)
	{
		unit.SetPosition(xyz(pos));
	}

	void UnitDestroyed(UnitPtr unit)
	{
		unit.Destroy();
	}
	
	void UnitHealed(UnitPtr unit, int amount)
	{
		Actor@ actor = GetActor(unit);
		if (actor is null)
			return;

		actor.NetHeal(amount);
	}
	
	void UnitKilled(UnitPtr unit, UnitPtr attacker, int dmg, vec2 dir, uint weapon)
	{
		Actor@ actor = GetActor(unit);
		if (actor is null)
			return;
		
		if (attacker.IsValid())
		{
			Actor@ actorAttacker = GetActor(attacker);
			actor.NetKill(actorAttacker, dmg, dir, weapon);
		}
		else
			actor.NetKill(null, dmg, dir, weapon);
	}
	
	void UnitTarget(UnitPtr unit, UnitPtr target)
	{
		Actor@ actor = GetActor(unit);
		if (actor is null)
			return;
			
		if (target.IsValid())
		{
			Actor@ t = GetActor(target);
			//print("Target set to: " + t.m_unit.GetDebugName() + " (" + unit.GetId() + " -> " + target.GetId() + ")");
			actor.NetSetTarget(t);
		}
		else
		{
			actor.NetSetTarget(null);
			//print("Target set to: null (" + unit.GetId() + " -> 0)");
		}
	}
	
	void SetUnitSkillTarget(UnitPtr unit, int skillId, UnitPtr target)
	{
		Actor@ actor = GetActor(unit);
		if (actor is null)
			return;
		
		auto beh = cast<CompositeActorBehavior>(actor);
		if (beh is null)
			return;
		
		if (skillId >= 0 && uint(skillId) < beh.m_skills.length())
		{
			auto skill = cast<CompositeActorFriendlySkill>(beh.m_skills[skillId]);
			if (skill !is null)
				@skill.m_target = GetActor(target);
		}
	}
	
	void UnitUseSSkillParam(UnitPtr unit, int skillId, int stage, vec2 pos, SValue@ param)
	{
		Actor@ actor = GetActor(unit);
		if (actor is null)
			return;
			
		actor.NetUseSkill(skillId, stage, pos, param);
	}
	
	void UnitUseSSkill(UnitPtr unit, int skillId, int stage, vec2 pos)
	{
		UnitUseSSkillParam(unit, skillId, stage, pos, null);
	}
	
	void UnitUseSkillParam(UnitPtr unit, int skillId, vec2 pos, SValue@ param)
	{
		UnitUseSSkillParam(unit, skillId, 0, pos, param);
	}
	
	void UnitUseSkill(UnitPtr unit, int skillId, vec2 pos)
	{
		UnitUseSSkillParam(unit, skillId, 0, pos, null);
	}

	void SpawnUnit(int unitId, uint producerHash, vec2 pos)
	{
		UnitProducer@ prod = Resources::GetUnitProducer(producerHash);
		if (prod is null)
		{
			PrintError("Unknown unit producer '" + producerHash + "'");
			return;
		}

		prod.Produce(g_scene, xyz(pos), unitId);
	}


	void UnitDamaged(UnitPtr unit, int damage, vec2 pos, vec2 dir)
	{
		auto b = GetDamageTaker(unit);
		if (b is null)
			return;
			
		if (damage == 0)
			PrintError("Damage to unit " + unit.GetId() + " is 0 damage? (" + unit.GetDebugName() + ")");

		DamageInfo di;
		di.Damage = damage;
		b.NetDamage(di, pos, dir);
	}

	void UnitDamagedByMe(uint8 peer, UnitPtr unit, int damage, vec2 pos, vec2 dir)
	{
		auto b = GetDamageTaker(unit);
		if (b is null)
			return;
	
		if (damage == 0)
			PrintError("Damage to unit " + unit.GetId() + " is 0 damage? (" + unit.GetDebugName() + ")");

		DamageInfo di;
		@di.Attacker = PlayerHandler::GetPlayer(peer);
		di.Damage = damage;
		b.NetDamage(di, pos, dir);
	}

	void UnitDamagedByPlayer(uint8 peer, uint8 damager, UnitPtr unit, int damage, vec2 pos, vec2 dir)
	{
		auto b = GetDamageTaker(unit);
		if (b is null)
			return;
	
		if (damage == 0)
			PrintError("Damage to unit " + unit.GetId() + " is 0 damage? (" + unit.GetDebugName() + ")");

		DamageInfo di;
		@di.Attacker = PlayerHandler::GetPlayer(damager);
		di.Damage = damage;
		b.NetDamage(di, pos, dir);
	}

	void UnitStacksUpdated(uint8 peer, uint8 mode, UnitPtr actorUnit, UnitPtr ownerUnit, uint stacksHash, int stacks, uint weapon)
	{
		Actor@ actor = GetActor(actorUnit);
		if (actor is null)
			return;
		
		auto buffList = actor.GetBuffList();
		if (buffList is null)
			return;
		
		auto aStackDef = ActorBuffStackDef::Get(stacksHash);
		if (aStackDef is null)
			return;
		
		Actor@ owner = null;
		if (ownerUnit.IsValid())
			@owner = GetActor(ownerUnit);
		
		buffList.NetSyncStacks(aStackDef, owner, stacks, mode, weapon);
	}
	
	void UnitBuffed(UnitPtr unit, UnitPtr ownerUnit, uint buffHash, float intensity, uint weapon, int duration)
	{
		Actor@ actor = GetActor(unit);
		if (actor is null)
			return;

		Actor@ owner = null;
		if (ownerUnit.IsValid())
			@owner = GetActor(ownerUnit);
	
		auto aBuffDef = LoadActorBuff(buffHash);
		if (aBuffDef is null)
			return;
		
		auto newBuff = ActorBuff(owner, aBuffDef, intensity, true, weapon);
		newBuff.m_duration = duration;
		actor.ApplyBuff(newBuff);
	}


	void UnitsBuffed(UnitPtr ownerUnit, uint buffHash, float intensity, uint weapon, int duration, array<int>@ units)
	{
		Actor@ owner = null;
		if (ownerUnit.IsValid())
			@owner = GetActor(ownerUnit);
		
		auto aBuffDef = LoadActorBuff(buffHash);
		if (aBuffDef is null)
			return;
		
		for (uint i = 0; i < units.length(); i++)
		{
			auto actor = GetActor(g_scene.GetUnit(units[i]));
			if (actor is null)
				continue;
			
			auto newBuff = ActorBuff(owner, aBuffDef, intensity, true, weapon);
			newBuff.m_duration = duration;
			actor.ApplyBuff(newBuff);
		}
	}

	void UnitPicked(UnitPtr unit, UnitPtr picker)
	{
		auto pickup = GetPickup(unit);
		if (pickup is null)
			return;

		pickup.NetPicked(picker);
	}
	
	void UnitPickSecure(UnitPtr unit, UnitPtr picker)
	{
		if (!Network::IsServer())
			return;

		auto pickup = GetPickup(unit);
		if (pickup is null)
			return;

		if (pickup.m_visible || !Network::IsServer())
			(Network::Message("UnitPicked") << unit << picker).SendToAll();

		pickup.NetPicked(picker);
	}
	
	void UnitPickCallback(UnitPtr unit, UnitPtr picker)
	{
		auto pickup = GetPickup(unit);
		if (pickup is null)
			return;

		pickup.CallbackPicked(picker);
	}

	void UnitMovementBossWormSwitch(UnitPtr unit, bool underground)
	{
		auto boss = cast<CompositeActorBehavior>(unit.GetScriptBehavior());
		if (boss is null)
		{
			PrintError("Unit " + unit.GetId() + " (" + unit.GetDebugName() + ") is not of type CompositeActorBehavior");
			return;
		}

		auto movement = cast<BossWormMovement>(boss.m_movement);
		if (movement is null)
		{
			PrintError("Unit " + unit.GetId() + " (" + unit.GetDebugName() + ") does not have a movement of type BossWormMovement");
			return;
		}

		movement.NetSwitch(underground);
	}

	void UnitMovementBossWormTarget(UnitPtr unit, vec2 targetPos, float dir)
	{
		auto boss = cast<CompositeActorBehavior>(unit.GetScriptBehavior());
		if (boss is null)
		{
			PrintError("Unit " + unit.GetId() + " (" + unit.GetDebugName() + ") is not of type CompositeActorBehavior");
			return;
		}

		auto movement = cast<BossWormMovement>(boss.m_movement);
		if (movement is null)
		{
			PrintError("Unit " + unit.GetId() + " (" + unit.GetDebugName() + ") does not have a movement of type BossWormMovement");
			return;
		}

		movement.m_targetPos = targetPos;
		movement.m_dir = dir;
	}
	
	void UnitBombExploded(UnitPtr unit, SValue@ param)
	{
		auto bomb = cast<BombBehavior>(unit.GetScriptBehavior());
		if (bomb is null)
		{
			PrintError("Unit " + unit.GetId() + " (" + unit.GetDebugName() + ") is not of type BombBehavior");
			return;
		}

		bomb.NetDoExplode(param);
	}


	void PerformFloatingAction(uint action, uint weaponInfo, UnitPtr owner, vec2 pos, vec2 dir, SValue@ param)
	{
		auto fAction = FloatingAction::Get(action);
		if (fAction is null)
		{
			PrintError("FloatingAction failed, hash wasn't a FloatingAction");
			return;
		}
		
		auto aOwner = cast<Actor>(owner.GetScriptBehavior());
		if (aOwner is null)
		{
			PrintError("Unit " + owner.GetId() + " (" + owner.GetDebugName() + ") is not of type Actor");
			return;
		}
		
		fAction.m_actions.PropagateWeaponInformation(weaponInfo);
		NetDoActions(fAction.m_actions, param, aOwner, pos, dir);
	}

	void SpawnLoot(SValue@ param)
	{
		LootDef::NetSpawnLoot(param);
	}

	void SetOwnedUnit(UnitPtr ownedUnit, UnitPtr ownerUnit, float intensity, uint weapon)
	{
		Actor@ owner = GetActor(ownerUnit);
		if (owner is null)
			return;

		auto owned = cast<IOwnedUnit>(ownedUnit.GetScriptBehavior());
		if (owned is null)
		{
			PrintError("Unit " + ownedUnit.GetId() + " (" + ownedUnit.GetDebugName() + ") is not of type IOwnedUnit");
			return;
		}

		owned.Initialize(owner, intensity, true, weapon);
	}

	void SetNullOwnedUnit(UnitPtr ownedUnit)
	{
		auto owned = cast<IOwnedUnit>(ownedUnit.GetScriptBehavior());
		if (owned is null)
		{
			PrintError("Unit " + ownedUnit.GetId() + " (" + ownedUnit.GetDebugName() + ") is not of type IOwnedUnit");
			return;
		}

		owned.Initialize(null, 1.0f, true);
	}


	void PlayEffect(uint eHash, vec2 pos)
	{
		::PlayEffect(Resources::GetEffect(eHash), pos);
	}

	void PlayEffectAngle(uint eHash, vec2 pos, float angle)
	{
		dictionary ePs = {
			{ 'angle', angle }
		};

		::PlayEffect(Resources::GetEffect(eHash), pos, ePs);
	}

	void AttachEffect(uint eHash, UnitPtr unit)
	{
		::PlayEffect(Resources::GetEffect(eHash), unit);
	}

	void ShowDialogResult(UnitPtr unit, string _result)
	{
		auto script = cast<WorldScript::ShowDialog>(unit.GetScriptBehavior());
		if (script is null)
		{
			PrintError("Unit \"" + unit.GetDebugName() + "\" is not a ShowDialog!");
			return;
		}
		script.OnResult(_result);
	}
	
	
	void DropMaterial(vec2 pos, int type, int amount, bool shared, bool dropAnim)
	{
		Material::DropMaterial(MaterialType(type), amount, xyz(pos), shared, dropAnim);
	}
	
	void DroppedMaterial(UnitPtr unit, int amount, bool shared, bool dropAnim)
	{
		ref@ behavior = unit.GetScriptBehavior();
		if (behavior is null)
		{
			PrintError("Unit " + unit.GetId() + " (" + unit.GetDebugName() + ") has no behavior");
			return;
		}

		auto mat = cast<Material::MaterialPickup>(behavior);
		if (mat is null)
		{
			PrintError("Unit " + unit.GetId() + " (" + unit.GetDebugName() + ") is not a material pickup");
			return;
		}
		
		mat.Initialize(amount, shared, dropAnim);
	}

	void LootTrinketGenerate(int quality, vec2 pos, bool dropAnim)
	{
		auto plr = GetLocalPlayerRecord();
		if (HoH2Archipelago::TryInterceptChestTrinketDrop(plr))
			return;
		auto trinket = Item::GetRandomTrinket(plr, Item::Quality(quality));
		Item::DropItem(trinket, xyz(pos, 0), 1, dropAnim, plr);
	}

	void SpawnElixir(vec2 pos, bool dropAnim)
	{
		auto plr = GetLocalPlayerRecord();
		Item::NetSpawnElixir(plr, xyz(pos, 0), dropAnim);
	}

	void DropItem(vec2 pos, SValue@ itemData, int count, bool dropAnim, uint peerOwner)
	{
		auto item = Item::LoadItem(itemData);
		if (item is null)
		{
			PrintError("Invalid item");
			return;
		}
		
		Item::DropItem(item, xyz(pos), count, dropAnim, PlayerHandler::GetPlayerRecord(peerOwner));
	}
	
	void DroppedItem(UnitPtr unit, SValue@ itemData, int count, bool dropAnim, string _ownerGuid)
	{
		auto item = Item::LoadItem(itemData);
		if (item is null)
		{
			PrintError("Invalid item");
			return;
		}	
	
		ref@ behavior = unit.GetScriptBehavior();
		if (behavior is null)
		{
			PrintError("Unit " + unit.GetId() + " (" + unit.GetDebugName() + ") has no behavior");
			return;
		}

		auto itemUnit = cast<Item::UnitBehavior>(behavior);
		if (itemUnit is null)
		{
			PrintError("Unit " + unit.GetId() + " (" + unit.GetDebugName() + ") is not an item unit");
			return;
		}
		
		itemUnit.Initialize(item, count, dropAnim, Guid(_ownerGuid));
	}
	
	void SetActorState(UnitPtr unit, uint state)
	{
		auto actor = GetActor(unit);
		if (actor is null)
		{
			PrintError("Not an actor (" + unit.GetDebugName() + ")");
			return;
		}
		
		auto stateActor = cast<StateActorBehavior>(actor);
		if (stateActor is null)
		{
			PrintError("Not a state actor (" + unit.GetDebugName() + ")");
			return;
		}
	
		stateActor.SetState(state);
	}
	
	void UnitMovementSyncActionsParam(UnitPtr unit, vec2 pos, vec2 dir, int stage, SValue@ param)
	{
		Actor@ actor = GetActor(unit);
		if (actor is null)
			return;
		
		auto beh = cast<CompositeActorBehavior>(actor);
		if (beh is null)
			return;
		
		beh.m_movement.NetSyncActions(pos, dir, stage, param);
	}
	
	void UnitMovementSyncActions(UnitPtr unit, vec2 pos, vec2 dir, int stage)
	{
		UnitMovementSyncActionsParam(unit, pos, dir, stage, null);
	}
	
	
	void UnitMovementScheduleTarget(UnitPtr unit, UnitPtr scriptTarget, vec2 posTarget)
	{
		Actor@ actor = GetActor(unit);
		if (actor is null)
			return;
		
		auto beh = cast<CompositeActorBehavior>(actor);
		if (beh is null)
			return;
		
		auto schedMovement = cast<ScheduleMovement>(beh.m_movement);
		if (schedMovement is null)
			return;
		
		schedMovement.NetSyncTarget(scriptTarget, posTarget);
	}
	
	
	void UnitEventActionsParam(UnitPtr unit, vec2 pos, vec2 dir, SValue@ param, uint stateId, int actionIndex)
	{
		Actor@ actor = GetActor(unit);
		if (actor is null)
			return;
		
		auto beh = cast<CompositeActorBehavior>(actor);
		if (beh is null)
			return;
		
		beh.NetUseEventActions(pos, dir, param, stateId, actionIndex);
	}
	
	void UnitEventActions(UnitPtr unit, vec2 pos, vec2 dir, uint stateId, int actionIndex)
	{
		UnitEventActionsParam(unit, pos, dir, null, stateId, actionIndex);
	}

	void UnitSetEffectParamsAngle(UnitPtr unit, float angle)
	{
		EffectParams@ effectParams = unit.CreateEffectParams();
		effectParams.Set("angle", angle);
	}

	void TeleportBeaconActivate(UnitPtr unit)
	{
		if (unit.IsDestroyed())
			return;
		
		auto behavior = cast<TeleportBeacon>(unit.GetScriptBehavior());
		if (behavior is null)
			return;
		
		behavior.NetActivate();
	}

	void AddDynamicTag(UnitPtr unit, int newTag)
	{
		Actor@ newActor = cast<Actor>(unit.GetScriptBehavior());
		if(newActor is null)
			return;
		
		newActor.Tags = ApplyTag(newActor.Tags, newTag);
	}

}

Exit code: 0
