local S = core.get_translator(core.get_current_modname())

local old_flat_to_new = {}
local old_connected_to_new = {}
local oldnodes = {}

for k, v in ipairs(abripanes.panes_list) do
	local flat = "xpanes:abriglass_pane_" .. v[1] .. "_flat"
	local connected = "xpanes:abriglass_pane_" .. v[1]

	old_flat_to_new[flat] = k - 1
	old_connected_to_new[connected] = k - 1
	table.insert(oldnodes, flat)
	table.insert(oldnodes, connected)

	for i = 1, 15 do
		core.register_alias(connected .. "_" .. i, flat)
	end
end

--convert old panes to hardware colored
core.register_lbm({
	label = "abripanes: convert old panes",
	name = "abripanes:pane_convert",
	nodenames = oldnodes,
	run_at_every_load = false,
	action = function(pos, node)
		local color = old_flat_to_new[node.name]
		if color then
			core.set_node(pos, { name = "abripanes:pane_hardware_flat", param2 = color * 4 + node.param2 % 4 })
		else
			core.set_node(pos, { name = "abripanes:pane_hardware", param2 = old_connected_to_new[node.name] })
		end
	end,
})

local function register_old_item(nodename, color)
	local info = abripanes.panes_list[color + 1]

	core.register_craftitem(":" .. nodename, {
		description = S("@1 Glass Pane", info[2]),
		inventory_image = "abriglass_plainglass.png^[multiply:#" .. info.tint,
		wield_image = "abriglass_plainglass.png^[multiply:#" .. info.tint,
		groups = { not_in_creative_inventory = 1 },
		on_place = function(itemstack, placer, pointed_thing)
			local newstack = abripanes.get_pane_item(color, itemstack:get_count())

			return core.item_place(newstack, placer, pointed_thing)
		end,
	})
end

for nodename, color in pairs(old_flat_to_new) do
	register_old_item(nodename, color)
end
for nodename, color in pairs(old_connected_to_new) do
	register_old_item(nodename, color)
end
