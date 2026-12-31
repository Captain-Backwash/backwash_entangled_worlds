-- Risk of Rain style stages. Portals to holy mountains don't teleport on their own, instead everyone
-- who is alive has to stand at one at the same time. Then the whole team moves on together, and the
-- dead are revived on arrival.

local rpc = net.new_rpc_namespace()

local module = {}

local PORTAL_FILES = {
    ["data/entities/buildings/teleport_liquid_powered.xml"] = true,
    ["data/entities/buildings/teleport_boss_arena.xml"] = true,
}
local PORTAL_RADIUS = 48
local PORTAL_SEARCH_RADIUS = 400
-- Several portals can lead to the same holy mountain, and are not placed at exactly the same height.
local SAME_DESTINATION = 256
local CHECK_INTERVAL = 10
local COUNTDOWN = 180
-- Don't trust a player to still be at the portal if we haven't heard from them for this long.
local REPORT_TIMEOUT = 180
local COOLDOWN = 300

-- Portals loaded on our side: entity -> { x, y } destination
local portals = {}
-- peer_id -> { x, y, frame }, where x and y are the destination of the portal that player stands at
local at_portal = {}

local countdown_start
local cooldown_until = 0
local last_sent_x

local gui = GuiCreate()

local function get_saved_destination(portal)
    for _, var in ipairs(EntityGetComponentIncludingDisabled(portal, "VariableStorageComponent") or {}) do
        if ComponentGetValue2(var, "name") == "ew_portal_destination" then
            local x, y = string.match(ComponentGetValue2(var, "value_string"), "(%S+) (%S+)")
            return tonumber(x), tonumber(y)
        end
    end
end

-- Stops a portal from teleporting anyone by itself, and remembers where it leads to.
local function take_over_portal(entity)
    if portals[entity] ~= nil or not PORTAL_FILES[EntityGetFilename(entity)] then
        return
    end
    local tx, ty = get_saved_destination(entity)
    local teleport = EntityGetFirstComponentIncludingDisabled(entity, "TeleportComponent")
    if tx == nil then
        if teleport == nil then
            return
        end
        local x, y = EntityGetTransform(entity)
        tx, ty = ComponentGetValue2(teleport, "target")
        if not ComponentGetValue2(teleport, "target_x_is_absolute_position") then
            tx = tx + x
        end
        if not ComponentGetValue2(teleport, "target_y_is_absolute_position") then
            ty = ty + y
        end
        -- The portal is saved without its teleporter, so it has to keep the destination elsewhere.
        EntityAddComponent2(entity, "VariableStorageComponent", {
            name = "ew_portal_destination",
            value_string = tx .. " " .. ty,
        })
    end
    -- Disabling isn't enough: the portal enables its components again whenever it has teleportatium.
    while teleport ~= nil do
        EntityRemoveComponent(entity, teleport)
        teleport = EntityGetFirstComponentIncludingDisabled(entity, "TeleportComponent")
    end
    portals[entity] = { x = tx, y = ty }
    print("Portal revive: took over portal " .. entity .. " leading to " .. tx .. " " .. ty)
end

function module.on_new_entity(entities)
    for _, entity in ipairs(entities) do
        take_over_portal(entity)
    end
end

-- In case that a portal was missed when it got created.
local function look_for_portals()
    local x, y = EntityGetTransform(ctx.my_player.entity)
    if x ~= nil then
        for _, entity in ipairs(EntityGetInRadius(x, y, PORTAL_SEARCH_RADIUS) or {}) do
            take_over_portal(entity)
        end
    end
end

local function find_portal_near(x, y)
    for entity, destination in pairs(portals) do
        if not EntityGetIsAlive(entity) then
            portals[entity] = nil
        else
            local px, py = EntityGetTransform(entity)
            local dx, dy = px - x, py - y
            -- Hitbox is only enabled while the portal is powered.
            if
                dx * dx + dy * dy < PORTAL_RADIUS * PORTAL_RADIUS
                and EntityGetFirstComponent(entity, "HitboxComponent") ~= nil
            then
                return destination
            end
        end
    end
end

rpc.opts_everywhere()
rpc.opts_reliable()
function rpc.at_portal(x, y)
    if x == nil then
        at_portal[ctx.rpc_peer_id] = nil
    else
        at_portal[ctx.rpc_peer_id] = { x = x, y = y, frame = GameGetFrameNum() }
    end
end

local function report()
    local destination
    if ctx.my_player.status.is_alive and GameGetFrameNum() >= cooldown_until then
        local x, y = EntityGetTransform(ctx.my_player.entity)
        if x ~= nil then
            destination = find_portal_near(x, y)
        end
    end
    if destination ~= nil then
        if destination.x ~= last_sent_x or GameGetFrameNum() % 60 < CHECK_INTERVAL then
            rpc.at_portal(destination.x, destination.y)
        end
        last_sent_x = destination.x
    elseif last_sent_x ~= nil then
        rpc.at_portal(nil)
        last_sent_x = nil
    end
end

-- Returns amount of players ready to go to the same place, amount of living players, and the place.
local function count_ready()
    local best, best_count, alive = nil, 0, 0
    local ready = {}
    for peer_id, player_data in pairs(ctx.players) do
        if not player_data.dc and player_data.status ~= nil and player_data.status.is_alive then
            alive = alive + 1
            local state = at_portal[peer_id]
            if state ~= nil and GameGetFrameNum() - state.frame < REPORT_TIMEOUT then
                table.insert(ready, state)
            end
        end
    end
    for _, a in ipairs(ready) do
        local count = 0
        for _, b in ipairs(ready) do
            if math.abs(a.x - b.x) < SAME_DESTINATION and math.abs(a.y - b.y) < SAME_DESTINATION then
                count = count + 1
            end
        end
        if count > best_count then
            best, best_count = a, count
        end
    end
    return best_count, alive, best
end

local function move_to(x, y)
    ctx.stop_cam = true
    EntitySetTransform(ctx.my_player.entity, x, y)
    local character_data = EntityGetFirstComponentIncludingDisabled(ctx.my_player.entity, "CharacterDataComponent")
    if character_data ~= nil then
        ComponentSetValue2(character_data, "mVelocity", 0, -40)
    end
end

local function arrive_inner(x, y)
    if GameHasFlagRun("ew_flag_notplayer_active") then
        ctx.cap.health.revive_from_statue()
        wait(1)
    end
    move_to(x, y)
    -- The holy mountain might not be loaded yet, make sure that we don't end up elsewhere.
    wait(4)
    move_to(x, y)
    wait(36)
    local px, py = EntityGetTransform(ctx.my_player.entity)
    if px ~= nil and (math.abs(px - x) > 512 or math.abs(py - y) > 256) then
        move_to(x, y)
    end
end

-- Moves us to the holy mountain, reviving us if needed.
local function arrive(x, y)
    async(function()
        -- async hides errors
        util.tpcall(arrive_inner, x, y)
    end)
end

rpc.opts_everywhere()
rpc.opts_reliable()
function rpc.next_stage(x, y)
    print("Portal revive: next stage at " .. x .. " " .. y)
    at_portal = {}
    last_sent_x = nil
    countdown_start = nil
    cooldown_until = GameGetFrameNum() + COOLDOWN
    arrive(x, y)
end

function module.on_world_update_host()
    if GameGetFrameNum() % CHECK_INTERVAL ~= 5 or GameGetFrameNum() < cooldown_until then
        return
    end
    if countdown_start ~= nil and GameGetFrameNum() - countdown_start >= COUNTDOWN then
        local ready, alive, destination = count_ready()
        if alive > 0 and ready == alive then
            rpc.next_stage(destination.x, destination.y)
        end
    end
end

local function draw_status(ready, alive)
    local text
    if countdown_start ~= nil then
        local left = COUNTDOWN - (GameGetFrameNum() - countdown_start)
        text = "Leaving in " .. math.max(1, math.ceil(left / 60))
    elseif ready > 0 then
        text = "Waiting at the portal: " .. ready .. "/" .. alive
    elseif GameHasFlagRun("ew_flag_notplayer_active") then
        text = "You will be revived once everyone alive reaches the portal"
    else
        return
    end
    GuiStartFrame(gui)
    GuiZSet(gui, 11)
    local w = GuiGetScreenDimensions(gui)
    local tw = GuiGetTextDimensions(gui, text)
    GuiText(gui, (w - tw) / 2, 40, text)
end

local death_y

local function is_inside_hm(x, y)
    -- Walls around holy mountains, where the portals are, have the same biome name but not the same file.
    return string.find(DebugBiomeMapGetFilename(x, y) or "", "/temple_altar", 1, true) ~= nil
end

-- Living players can also get to the next holy mountain without using a portal, by digging for example.
-- Returns position of one of them once all of them are in one that is below the place we died at.
local function find_team_in_next_hm()
    local found_x, found_y
    for peer_id, player_data in pairs(ctx.players) do
        if
            peer_id ~= ctx.my_id
            and not player_data.dc
            and player_data.status ~= nil
            and player_data.status.is_alive
        then
            local x, y = EntityGetTransform(player_data.entity)
            if x == nil or y < death_y + 200 or not is_inside_hm(x, y) then
                return nil
            end
            found_x, found_y = x, y
        end
    end
    return found_x, found_y
end

local function catch_up_with_team()
    if not GameHasFlagRun("ew_flag_notplayer_active") then
        death_y = nil
        return
    end
    if death_y == nil then
        local _, y = EntityGetTransform(ctx.my_player.entity)
        death_y = y
        return
    end
    local x, y = find_team_in_next_hm()
    if x ~= nil then
        print("Portal revive: team is in the next holy mountain, catching up")
        arrive(x, y)
    end
end

function module.on_local_player_spawn()
    GamePrint("Portal revive is on: everyone alive has to stand at the portal to move on")
end

local ready, alive = 0, 0

function module.on_world_update()
    if GameHasFlagRun("ending_game_completed") then
        return
    end
    if GameGetFrameNum() % CHECK_INTERVAL == 0 then
        look_for_portals()
        report()
        catch_up_with_team()
        ready, alive = count_ready()
        if alive == 0 or ready < alive then
            countdown_start = nil
        elseif countdown_start == nil then
            countdown_start = GameGetFrameNum()
        end
    end
    draw_status(ready, alive)
end

return module
