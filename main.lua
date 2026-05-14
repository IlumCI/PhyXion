-- main.lua — PhyX entry point for LÖVE2D

local C = require("src.consts")
local Haptics = require("lib.Haptics")
local PhysicsWorld = require("src.core.PhysicsWorld")
local World = require("src.world.World")
local Camera = require("src.world.Camera")
local Toolbar = require("src.ui.Toolbar")
local HUD = require("src.ui.HUD")
local PauseMenu = require("src.ui.PauseMenu")
local Renderer = require("src.render.Renderer")
local MLManager = require("src.ml.MLManager")

-- Global game state
local game = nil

--------------------------------------------------
-- Coordinate conversion (handles letterboxing)
--------------------------------------------------
local function screenToGame(x, y)
    local sw, sh = love.window.getMode()
    local scale = math.min(sw / C.WIDTH, sh / C.HEIGHT)
    local ox = (sw - C.WIDTH * scale) / 2
    local oy = (sh - C.HEIGHT * scale) / 2
    return (x - ox) / scale, (y - oy) / scale
end

--------------------------------------------------
-- Game class
--------------------------------------------------
local Game = {}
Game.__index = Game

function Game.new()
    local self = setmetatable({}, Game)

    self.physics = PhysicsWorld.new()
    self.world = World.new(self.physics)
    self.camera = Camera.new()
    self.toolbar = Toolbar.new()
    self.hud = HUD.new()
    self.pauseMenu = PauseMenu.new()
    self.renderer = Renderer.new()
    self.ml = MLManager.new()

    self.paused = false
    self.tool = "place"
    self.material = "wood"
    self.object_size = C.DEFAULT_GRID

    -- Interaction state
    self.dragging = false
    self.drag_start_x = 0
    self.drag_start_y = 0
    self.drag_start_wx = 0
    self.drag_start_wy = 0
    self.drag_current_x = 0
    self.drag_current_y = 0
    self.is_panning = false
    self.long_press_timer = 0
    self.long_press_threshold = 0.5  -- seconds
    self.is_delete_gesture = false

    -- Press highlight
    self.pressedButton = nil
    self.pressHighlightAlpha = 0

    -- Touch tracking for multi-touch
    self.active_touches = {}

    return self
end

function Game:onPress(gx, gy, is_long)
    -- UI hit test first (toolbar + HUD)
    local in_toolbar = gx < C.TOOLBAR_W

    if not in_toolbar then
        -- World interaction
        if self.tool == "place" and not is_long then
            local wx, wy = self.camera:screenToWorld(gx, gy)
            -- Snap to voxel grid
            local snapped_x = math.floor(wx / C.VOXEL_SIZE) * C.VOXEL_SIZE
            local snapped_y = math.floor(wy / C.VOXEL_SIZE) * C.VOXEL_SIZE
            self.world:addObject(snapped_x, snapped_y, self.material, self.object_size, self.object_size)
            Haptics.press()

        elseif self.tool == "delete" or is_long then
            local wx, wy = self.camera:screenToWorld(gx, gy)
            local obj = self.world:getObjectAt(wx, wy)
            if obj then
                self.world:removeObject(obj)
                Haptics.warn()
            end

        elseif self.tool == "push" or self.tool == "grab" then
            self.dragging = true
            self.drag_start_x = gx
            self.drag_start_y = gy
            local wx, wy = self.camera:screenToWorld(gx, gy)
            self.drag_start_wx = wx
            self.drag_start_wy = wy

        elseif self.tool == "explode" then
            local wx, wy = self.camera:screenToWorld(gx, gy)
            self.world:triggerExplosion(wx, wy, C.EXPLODE_RADIUS, C.EXPLODE_POWER)
            Haptics.heavy()
        end
    end

    -- Toolbar interaction
    local result = self.toolbar:onPress(gx, gy)
    if result then
        self.pressedButton = result
        self.pressHighlightAlpha = 1.0
        if result.key then
            self.material = result.key
        end
        if result.label then
            self.tool = result.label:lower()
            -- Convert label to tool key
            for _, t in ipairs(C.TOOL_ORDER) do
                if C.TOOLS[t].label == result.label then
                    self.tool = t
                    break
                end
            end
        end
        Haptics.press()
    end

    -- HUD interaction
    local hud_action = self.hud:onPress(gx, gy)
    if hud_action == "pause" then
        self:togglePause()
        Haptics.press()
    end

    -- Pause menu
    local menu_action = self.pauseMenu:onPress(gx, gy)
    if menu_action then
        if menu_action == "resume" then
            self:resume()
        elseif menu_action == "reset" then
            self:reset()
        end
        Haptics.press()
    end

    return true
end

function Game:onDrag(gx, gy, dx, dy)
    if self.dragging then
        self.drag_current_x = gx
        self.drag_current_y = gy

        -- Pan if more than 2-finger drag or middle button
        -- For now, single finger drag = force application
        if self.tool == "push" then
            local wx, wy = self.camera:screenToWorld(gx, gy)
            local force_mag = math.sqrt(dx*dx + dy*dy) * C.FORCE_SCALE
            local nx, ny = dx / math.max(1, math.sqrt(dx*dx + dy*dy)), dy / math.max(1, math.sqrt(dx*dx + dy*dy))
            self.world:applyForceToPoint(wx, wy, nx, ny, 50)
        end
    end
end

function Game:onRelease(gx, gy)
    if self.dragging and self.tool == "grab" then
        local wx, wy = self.camera:screenToWorld(gx, gy)
        local obj = self.world:getObjectAt(wx, wy)
        if obj then
            local dx = wx - self.drag_start_wx
            local dy = wy - self.drag_start_wy
            obj:applyForce(dx * 500, dy * 500)
        end
    end

    self.dragging = false
    self.long_press_timer = 0
    self.is_delete_gesture = false
end

function Game:onBack()
    self:togglePause()
end

function Game:onPauseTap()
    self:togglePause()
end

function Game:togglePause()
    self.paused = not self.paused
    if self.paused then
        self.world:pause()
        self.pauseMenu:show()
    else
        self.world:resume()
        self.pauseMenu:hide()
    end
end

function Game:resume()
    self.paused = false
    self.world:resume()
    self.pauseMenu:hide()
end

function Game:reset()
    self.world:clear()
    self.physics:clear()
    self.paused = false
    self.world:resume()
    self.pauseMenu:hide()
    self.ml:reset()
end

function Game:update(dt)
    -- Long press detection
    if self.dragging and self.tool == "delete" then
        self.long_press_timer = self.long_press_timer + dt
    end

    if not self.paused then
        -- Physics update
        self.physics:update(dt)

        -- World update
        self.world:update(dt, self.ml)

        -- ML update
        self.ml:update(dt)
    end

    -- Press highlight fade
    if self.pressedButton and self.pressHighlightAlpha > 0 then
        self.pressHighlightAlpha = self.pressHighlightAlpha - dt * 4
        if self.pressHighlightAlpha <= 0 then
            self.pressedButton = nil
        end
    end

    -- HUD update
    self.hud:update(dt)

    -- Pause menu update
    self.pauseMenu:update(dt)
end

function Game:draw()
    -- Clear screen
    love.graphics.clear(C.COLORS.BG[1], C.COLORS.BG[2], C.COLORS.BG[3])

    local cam = self.camera
    local cam_x, cam_y, cam_zoom = cam.x, cam.y, cam.zoom

    -- Calculate screen offset for world rendering
    local offset_x = C.WIDTH / 2 - cam_x * cam_zoom
    local offset_y = C.HEIGHT / 2 - cam_y * cam_zoom

    love.graphics.push()

    -- Background (world grid)
    self.renderer:drawBackground(cam_x, cam_y, cam_zoom)

    -- World (objects, debris, particles)
    self.world:draw(cam_x, cam_y, cam_zoom)

    -- Force line (drag visualization)
    if self.dragging and (self.tool == "push" or self.tool == "grab") then
        self.renderer:drawForceLine(self.drag_start_x, self.drag_start_y, self.drag_current_x, self.drag_current_y, cam_x, cam_y, cam_zoom)
    end

    love.graphics.pop()

    -- UI (no camera transform)
    self.toolbar:draw(cam_zoom)
    self.hud:draw()

    -- Pause menu overlay
    self.pauseMenu:draw()

    -- Press highlight overlay
    if self.pressedButton then
        local b = self.pressedButton
        local a = math.max(0, self.pressHighlightAlpha)
        love.graphics.setColor(b.color[1], b.color[2], b.color[3], 0.4 * a)
        love.graphics.rectangle("fill", b.x, b.y, b.w, b.h, 8, 8)
        love.graphics.setColor(b.color[1], b.color[2], b.color[3], 0.7 * a)
        love.graphics.setLineWidth(3)
        love.graphics.rectangle("line", b.x, b.y, b.w, b.h, 8, 8)
        love.graphics.setLineWidth(1)
    end

    -- Vignette + scanlines
    self.renderer:drawVignette()
    self.renderer:drawScanlines()

    -- Update HUD data
    self.hud:setVoxelCount(self.world.grid:count())
    local ml_status, ml_counts = self.ml:getStatus()
    self.hud:setMLStatus(ml_status)
end

--------------------------------------------------
-- LÖVE2D lifecycle
--------------------------------------------------
function love.load()
    Haptics.init()
    math.randomseed(os.time())

    game = Game.new()

    -- Center camera on world center
    game.camera.x = C.WORLD_W / 2
    game.camera.y = C.WORLD_H / 2
end

function love.update(dt)
    if game then game:update(dt) end
end

function love.draw()
    if game then game:draw() end
end

-- Mouse (desktop)
function love.mousepressed(x, y, button, istouch, presses)
    local gx, gy = screenToGame(x, y)
    if game and gx >= 0 and gx <= C.WIDTH and gy >= 0 and gy <= C.HEIGHT then
        game:onPress(gx, gy)
    end
end

function love.mousereleased(x, y, button)
    if game then
        local gx, gy = screenToGame(x, y)
        game:onRelease(gx, gy)
    end
end

function love.mousemoved(x, y, dx, dy, istouch)
    if game then
        local gx, gy = screenToGame(x, y)
        -- Pan with middle button or right button
        if love.mouse.isDown(2) or love.mouse.isDown(3) then
            game.camera:pan(-dx, -dy)
        else
            game:onDrag(gx, gy, dx, dy)
        end
    end
end

function love.wheelmoved(x, y)
    if game then
        if y > 0 then
            game.camera:zoomBy(1.2)
        else
            game.camera:zoomBy(0.8)
        end
    end
end

-- Touch (mobile)
function love.touchpressed(id, x, y, dx, dy, pressure)
    local gx, gy = screenToGame(x, y)
    if game then
        Haptics.press()
        game.camera:handleTouch(id, true, x, y)
        game:onPress(gx, gy)
    end
end

function love.touchreleased(id, x, y, dx, dy, pressure)
    if game then
        game.camera:handleTouch(id, false, x, y)
        local gx, gy = screenToGame(x, y)
        game:onRelease(gx, gy)
    end
end

function love.touchmoved(id, x, y, dx, dy, pressure)
    if game then
        local gx, gy = screenToGame(x, y)
        game.camera:handleTouch(id, true, x, y)
        game:onDrag(gx, gy, dx, dy)
    end
end

-- Keyboard
function love.keypressed(key)
    if not game then return end

    if key == "escape" or key == "back" or key == "backspace" then
        game:onBack()
    end

    if key == "p" or key == "pause" or key == "space" then
        game:onPauseTap()
    end

    if key == "r" then
        game:reset()
    end

    -- Tool shortcuts
    if key == "1" then game.tool = "place" end
    if key == "2" then game.tool = "delete" end
    if key == "3" then game.tool = "push" end
    if key == "4" then game.tool = "explode" end
    if key == "5" then game.tool = "grab" end

    -- Material shortcuts
    local materials = {"w", "m", "g", "r", "c", "e"}
    for i, k in ipairs(materials) do
        if key == k then
            game.material = C.MATERIAL_ORDER[i]
        end
    end
end

function love.quit()
    if game and game.ml then
        game.ml:save()
    end
end