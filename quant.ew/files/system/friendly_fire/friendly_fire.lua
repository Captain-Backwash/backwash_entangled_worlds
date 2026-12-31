-- Lets the host tune friendly fire: how much damage players do to each other, with what, and where.
-- Every player filters the damage they are about to take themselves.

local module = {}

local DAMAGE_MELEE = 1
local DAMAGE_PROJECTILE = 2
local DAMAGE_EXPLOSION = 4

-- Set of projectile files that belong to spells on the list.
local listed_projectiles = {}

function module.on_late_init()
    local list = ctx.proxy_opt.friendly_fire_spell_list
    if not ctx.proxy_opt.friendly_fire_custom or list == nil or list == "" then
        return
    end
    dofile_once("data/scripts/gun/gun_enums.lua")
    dofile_once("data/scripts/gun/gun_actions.lua")
    local by_id = {}
    for _, action in ipairs(actions) do
        by_id[action.id] = action
    end
    for id in string.gmatch(string.upper(list), "[^,%s]+") do
        local action = by_id[id]
        if action == nil then
            print("Friendly fire spell list: no spell called " .. id)
        elseif action.related_projectiles == nil then
            print("Friendly fire spell list: spell has no projectile of its own: " .. id)
        else
            -- The list can also contain the amount of projectiles.
            for _, file in ipairs(action.related_projectiles) do
                if type(file) == "string" then
                    listed_projectiles[file] = true
                end
            end
        end
    end
end

local function category_enabled(damage_types)
    local opt = ctx.proxy_opt
    if bit.band(damage_types, DAMAGE_EXPLOSION) ~= 0 then
        return opt.friendly_fire_explosions
    elseif bit.band(damage_types, DAMAGE_PROJECTILE) ~= 0 then
        return opt.friendly_fire_projectiles
    elseif bit.band(damage_types, DAMAGE_MELEE) ~= 0 then
        return opt.friendly_fire_melee
    end
    return opt.friendly_fire_other
end

local function damage_mult(responsible, damage_types, projectile, x, y)
    local opt = ctx.proxy_opt
    if not opt.friendly_fire_custom or responsible == nil or responsible == 0 then
        return 1
    end
    local attacker = player_fns.get_player_data_by_local_entity_id(responsible)
    if attacker == nil or attacker.peer_id == ctx.my_id then
        return 1
    end
    -- Dead players that came back as enemies, and the fight after the ending, are supposed to hurt.
    if EntityHasTag(responsible, "ew_notplayer") or GameHasFlagRun("ending_game_completed") then
        return 1
    end
    if not opt.friendly_fire_in_hm and BiomeMapGetName(x, y) == "$biome_holymountain" then
        return 0
    end
    if not category_enabled(damage_types) then
        return 0
    end
    if next(listed_projectiles) ~= nil and projectile ~= nil and projectile ~= 0 then
        local listed = listed_projectiles[EntityGetFilename(projectile)] == true
        if listed ~= opt.friendly_fire_only_listed_spells then
            return 0
        end
    end
    return opt.friendly_fire_damage / 100
end

-- Always present, as the component below is saved together with the player.
util.add_cross_call("ew_friendly_fire_mult", damage_mult)

local function add_filter(entity)
    util.ensure_component_present(entity, "LuaComponent", "ew_friendly_fire", {
        script_damage_about_to_be_received = "mods/quant.ew/files/system/friendly_fire/damage_about_to_be_received.lua",
    }, "ew_friendly_fire,ew_remove_on_send")
end

function module.on_local_player_spawn(my_player)
    if ctx.proxy_opt.friendly_fire_custom then
        add_filter(my_player.entity)
    end
end

function module.on_local_player_polymorphed()
    if ctx.proxy_opt.friendly_fire_custom then
        add_filter(ctx.my_player.entity)
    end
end

return module
