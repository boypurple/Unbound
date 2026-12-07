if (instance_exists(obj_player)) 
{
    var _player_in_range = place_meeting(x, y, obj_player);
    
    if (_player_in_range) 
    {
        var _key_interact = keyboard_check_pressed(vk_space);
        // Only when nothing else (npc talk, dialog) already used this Space press
        if (_key_interact && obj_player._status == "overworld" && !instance_exists(obj_dialog_box)) 
        {
            if (AddItemToCharacterInventory( global.party[0].name, item_id_pickup, item_stack ))
            {
                var _item_data = GetItemFromDatabase(item_id_pickup);
                var _name = (_item_data != undefined) ? _item_data.name : item_id_pickup;
                open_dialog(item_stack > 1 ? ("You got " + _name + " x" + string(item_stack) + ".") : ("You got a " + _name + "."));
                instance_destroy();
            }
            else
            {
                open_dialog("Your bag is full.");
            }
        }
    }
}