/// @desc Using inventory items in battle

// Items usable in battle, keyed by ItemID from items_db.csv.
// Each entry is an action struct like the ones in global.actionLibrary. Consumable items are used up
// inside func, so cancelling the target cursor costs nothing.
// Optional `users`: names of the characters allowed to use it (omitted = everyone).
// Optional `targetRow: true`: the target cursor picks a whole row of enemies (see oBattle Step).
global.item_use_library =
{
	healing_potion:
	{
		name: "Healing Potion",
		itemId: "healing_potion",
		description: "{0} uses a Healing Potion!",
		subMenu: "Items",
		targetRequired: true,
		targetEnemyByDefault: false,
		targetAll: MODE.NEVER,
		userAnimation: "attack",
		effectSprite: sAttack,
		effectOnTarget: MODE.ALWAYS,
		healAmount: 6,
		func: function(_user, _targets)
		{
			RemoveItemFromCharacterInventory(_user.name, itemId, 1)
			if(_targets[0].hp > 0) BattleChangeHP(_targets[0], healAmount)
		}
	}
	,
	flamethrower:
	{
		name: "Flamethrower",
		itemId: "flamethrower",
		users: [GADGET_OWNER],
		tags: [TAG_FIRE],
		description: "{0} fires the Flamethrower!",
		subMenu: "Items",
		targetRequired: true,
		targetEnemyByDefault: true,
		targetAll: MODE.NEVER,
		targetRow: true,
		userAnimation: "attack",
		func: function(_user, _targets)
		{
			//Reusable: the flamethrower is never used up. Every enemy in the row rolls its own hit.
			var _m = CalcHitModifiers(_user)
			var _b = _m.b
			var _blind = _m.blind
			var _nut = _m.nut
			
			for(var i = 0; i < array_length(_targets); i++)
			{
				var _target = _targets[i]
				if(_target.hp <= 0) continue
				
				var _originalDef = _target.def
				_target.def = (_target.def - (_target.def * _nut))
				
				if(_target.def + _b + _blind >= irandom(100))
				{
					BattleFloatText(_target, "Missed!", c_yellow)
				}
				else
				{
					instance_create_depth(_target.x, _target.y, _target.depth - 1, oBattleEffect, {sprite_index: sAttack1})
					BattleDealDamage(_user, _target, irandom_range(40, 50), tags)
				}
				
				_target.def = _originalDef
			}
		}
	}
}

/// @func BattleItemMenuOptions(unit)
/// Menu entries for every usable item the unit carries, one line per item with the total count.
function BattleItemMenuOptions(_unit)
{
	var _slots = GetCharacterInventory(_unit.name).items
	var _ids = []
	var _counts = {}
	for(var i = 0; i < array_length(_slots); i++)
	{
		var _id = _slots[i].id
		if(!variable_struct_exists(global.item_use_library, _id)) continue
		if(!variable_struct_exists(_counts, _id))
		{
			_counts[$ _id] = 0
			array_push(_ids, _id)
		}
		_counts[$ _id] += _slots[i].stack
	}
	
	var _options = []
	for(var i = 0; i < array_length(_ids); i++)
	{
		var _action = global.item_use_library[$ _ids[i]]
		//Items limited to certain characters stay in the list but are grayed out for everyone else
		var _usable = is_undefined(_action[$ "users"]) || array_contains(_action.users, _unit.name)
		array_push(_options, [_action.name + " x" + string(_counts[$ _ids[i]]), MenuSelectAction, [_unit, _action], _usable])
	}
	return _options
}

// ---- Broccoli Kid: fixing "trash" items ----
// "Trash X" item -> the fixed item it becomes. Only the character named in GADGET_OWNER receives fixed items.
// A new trash item = one items_db.csv row + one line here + one global.item_use_library entry.
#macro GADGET_OWNER "Michael"
global.trash_recipes =
{
	trash_hairdryer: "flamethrower"
}

/// @func FindTrashInParty()
/// First trash item carried by any party member: { owner: "Name", id: "item_id" }, or undefined.
function FindTrashInParty()
{
	for(var p = 0; p < array_length(global.party); p++)
	{
		var _slots = GetCharacterInventory(global.party[p].name).items
		for(var i = 0; i < array_length(_slots); i++)
		{
			if(variable_struct_exists(global.trash_recipes, _slots[i].id)) return { owner: global.party[p].name, id: _slots[i].id }
		}
	}
	return undefined
}

function HasTrashInParty()
{
	return !is_undefined(FindTrashInParty())
}

function GadgetOwnerInParty()
{
	for(var p = 0; p < array_length(global.party); p++)
	{
		if(global.party[p].name == GADGET_OWNER) return true
	}
	return false
}

/// True when the gadget owner can take the fixed item (the trash may free its own slot if they carry it).
function GadgetOwnerHasRoom()
{
	if(GetCharacterInventorySpaceRemaining(GADGET_OWNER) > 0) return true
	var _trash = FindTrashInParty()
	return !is_undefined(_trash) && _trash.owner == GADGET_OWNER
}

/// @func FixTrashInParty()
/// Takes the trash from whoever carries it and gives the fixed item to the gadget owner only.
/// Returns true when it worked; on failure nothing is lost.
function FixTrashInParty()
{
	var _trash = FindTrashInParty()
	if(is_undefined(_trash)) || (!GadgetOwnerInParty()) return false
	
	var _fixed = global.trash_recipes[$ _trash.id]
	RemoveItemFromCharacterInventory(_trash.owner, _trash.id, 1)
	if(!AddItemToCharacterInventory(GADGET_OWNER, _fixed, 1))
	{
		AddItemToCharacterInventory(_trash.owner, _trash.id, 1) //No room: give the trash back
		return false
	}
	return true
}
