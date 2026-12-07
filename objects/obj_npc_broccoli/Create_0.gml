event_inherited();
_npc_id = "broccoli";

// The imported Broccoli Kid art is much bigger than the other characters: shrink it to 48px tall
image_xscale = 48 / sprite_get_height(sprite_index);
image_yscale = image_xscale;

_event = {
    type:      "chatterbox",
    _function: function(_args) {
        open_chatterbox(["BroccoliStart", "broccoli"]);
    },
    _value:    [],
};
