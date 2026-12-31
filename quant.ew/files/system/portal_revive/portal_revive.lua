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

function module.on_new_entity(entities)
    for _, entity in ipairs(entities) do
        if PORTAL_FILES[EntityGetFilename(entity)] then
            local teleport = EntityGetFirstComponentIncludingDisabled(entity, "TeleportComponent")
            if teleport ~= nil then
                local x, y = EntityGetTransform(entity)
                local tx, ty = ComponentGetValue2(teleport, "target")
                if not ComponentGetValue2(teleport, "target_x_is_absolute_position") then
                    tx = tx + x
                end
                if not ComponentGetValue2(teleport, "target_y_is_absolute_position") then
                    ty = ty + y
                end
                portals[entity] = { x = tx, y = ty }
                -- The portal turns components with this tag back on whenever it has teleportatium.
                ComponentRemoveTag(teleport, "enabled_by_liquid")
                EntitySetComponentIsEnabled(entity, teleport, false)
            end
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

rpc.opts_everywhere()
rpc.opts_reliable()
function rpc.next_stage(x, y)
    at_portal = {}
    last_sent_x = nil
    countdown_start = nil
    cooldown_until = GameGetFrameNum() + COOLDOWN
    async(function()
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
    end)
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

local ready, alive = 0, 0

function module.on_world_update()
    if GameHasFlagRun("ending_game_completed") then
        return
    end
    if GameGetFrameNum() % CHECK_INTERVAL == 0 then
        report()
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
