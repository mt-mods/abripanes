local S = core.get_translator(core.get_current_modname())

abripanes.panes_list = {
	{ "white", S("White"), "ffffff" },
	{ "blue", S("Blue"), "0000FF" },
	{ "cyan", S("Cyan"), "00FFFF" },
	{ "green", S("Green"), "00FF00" },
	{ "magenta", S("Magenta"), "FF00FF" },
	{ "orange", S("Orange"), "FF6103" },
	{ "violet", S("Purple"), "800080" },
	{ "red", S("Red"), "FF0000" },
	{ "yellow", S("Yellow"), "FFFF00" },
}

local FLAT = "abripanes:pane_hardware_flat"
local CONNECTED = "abripanes:pane_hardware"
local META_KEY = "abripanes_color"

local function tint(hex)
	local ratio = 122 / 255
	local out = ""
	for i = 1, 5, 2 do
		local c = tonumber(hex:sub(i, i + 1), 16)
		out = out .. string.format("%02X", math.floor(255 * (1 - ratio) + c * ratio + 0.5))
	end
	return out
end

for _, v in ipairs(abripanes.panes_list) do
	v.tint = tint(v[3])
end

local function make_palette(size)
	local palette = "[combine:" .. size .. "x" .. size
	for k, v in ipairs(abripanes.panes_list) do
		local x, y = (k - 1) % size, math.floor((k - 1) / size)
		palette = palette .. ":" .. x .. "," .. y .. "=[combine\\:1x1\\^[noalpha\\^[colorize\\:#" .. v.tint .. "\\:255"
	end
	return palette
end

local palette_flat = make_palette(8) -- 64 pixels
local palette_connected = make_palette(16) -- 256 pixels

local function get_description(color)
	local info = abripanes.panes_list[color + 1]
	if info then
		return S("@1 Glass Pane", info[2])
	end
	return S("Hardware Glass Pane")
end

function abripanes.get_pane_item(color, count)
	local stack = ItemStack(FLAT)
	stack:set_count(count or 1)
	local meta = stack:get_meta()
	meta:set_int("palette_index", color * 4)
	meta:set_string("description", get_description(color))
	return stack
end

local function get_color(name, param2)
	if name == FLAT then
		return math.floor(param2 / 4)
	end
	return param2
end

local function on_construct(pos)
	local meta = core.get_meta(pos)
	if meta:get_string(META_KEY) == "" then
		local node = core.get_node(pos)
		meta:set_int(META_KEY, get_color(node.name, node.param2))
	end
end

local function preserve_metadata(_pos, oldnode, oldmeta, drops)
	local color = tonumber(oldmeta[META_KEY] or "") or get_color(oldnode.name, oldnode.param2)
	for k, stack in ipairs(drops) do
		if stack:get_name() == FLAT then
			drops[k] = abripanes.get_pane_item(color, stack:get_count())
		end
	end
end

local tiles = { "abriglass_plainglass.png" }
local flat_box = { -1 / 2, -1 / 2, -1 / 32, 1 / 2, 1 / 2, 1 / 32 }

core.register_node(FLAT, {
	description = S("Hardware Glass Pane"),
	drawtype = "nodebox",
	paramtype = "light",
	is_ground_content = false,
	sunlight_propagates = true,
	inventory_image = "abriglass_plainglass.png",
	wield_image = "abriglass_plainglass.png",
	paramtype2 = "color4dir",
	palette = palette_flat,
	use_texture_alpha = "blend",
	light_source = 4,
	tiles = tiles,
	groups = { cracky = 3, pane = 1 },
	sounds = default.node_sound_glass_defaults(),
	node_box = {
		type = "fixed",
		fixed = { flat_box },
	},
	selection_box = {
		type = "fixed",
		fixed = { flat_box },
	},
	connect_sides = { "left", "right" },
	on_construct = on_construct,
	preserve_metadata = preserve_metadata,
})

core.register_node(CONNECTED, {
	description = S("Hardware Glass Pane"),
	drawtype = "nodebox",
	paramtype = "light",
	is_ground_content = false,
	sunlight_propagates = true,
	paramtype2 = "color",
	palette = palette_connected,
	use_texture_alpha = "blend",
	light_source = 4,
	tiles = tiles,
	groups = { cracky = 3, pane = 1, not_in_creative_inventory = 1 },
	drop = FLAT,
	sounds = default.node_sound_glass_defaults(),
	node_box = {
		type = "connected",
		fixed = { { -1 / 32, -1 / 2, -1 / 32, 1 / 32, 1 / 2, 1 / 32 } },
		connect_front = { { -1 / 32, -1 / 2, -1 / 2, 1 / 32, 1 / 2, -1 / 32 } },
		connect_left = { { -1 / 2, -1 / 2, -1 / 32, -1 / 32, 1 / 2, 1 / 32 } },
		connect_back = { { -1 / 32, -1 / 2, 1 / 32, 1 / 32, 1 / 2, 1 / 2 } },
		connect_right = { { 1 / 32, -1 / 2, -1 / 32, 1 / 2, 1 / 2, 1 / 32 } },
	},
	connects_to = { "group:pane", "group:stone", "group:glass", "group:wood", "group:tree" },
	on_construct = on_construct,
	preserve_metadata = preserve_metadata,
})

local function restore_color(pos)
	local node = core.get_node(pos)
	if node.name ~= FLAT and node.name ~= CONNECTED then
		return
	end

	local color = tonumber(core.get_meta(pos):get_string(META_KEY))
	if not color then
		return
	end

	local param2 = color
	if node.name == FLAT then
		param2 = color * 4 + node.param2 % 4
	end

	if node.param2 ~= param2 then
		core.swap_node(pos, { name = node.name, param2 = param2 })
	end
end

local function restore_around(pos)
	restore_color(pos)
	for i = 0, 3 do
		restore_color(vector.add(pos, core.fourdir_to_dir(i)))
	end
end

core.register_on_placenode(restore_around)
core.register_on_dignode(restore_around)

for k, v in ipairs(abripanes.panes_list) do
	core.register_craft({
		output = abripanes.get_pane_item(k - 1, 16):to_string(),
		recipe = {
			{ "default:glass", "default:glass", "default:glass" },
			{ "default:glass", "default:glass", "default:glass" },
			{ "", "dye:" .. v[1], "" },
		},
	})
end
