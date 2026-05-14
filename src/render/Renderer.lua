-- render/Renderer.lua — Main draw loop: background, objects, UI, effects

local C = require("src.consts")
local Font = require("lib.Font")

local Renderer = {}
Renderer.__index = Renderer

function Renderer.new()
    local self = setmetatable({}, Renderer)
    self.bg_canvas = nil
    self:buildBackground()
    return self
end

function Renderer:buildBackground()
    -- Pre-render the grid background to a canvas
    self.bg_canvas = love.graphics.newCanvas(C.WORLD_W, C.WORLD_H, {format = "rgba8"})
    love.graphics.setCanvas(self.bg_canvas)

    -- Base color
    love.graphics.clear(C.COLORS.BG[1], C.COLORS.BG[2], C.COLORS.BG[3])

    -- Grid lines
    love.graphics.setColor(C.COLORS.GRID[1], C.COLORS.GRID[2], C.COLORS.GRID[3], 0.3)
    love.graphics.setLineWidth(1)

    local gs = C.GRID_SIZE
    for x = 0, C.WORLD_W, gs do
        love.graphics.line(x, 0, x, C.WORLD_H)
    end
    for y = 0, C.WORLD_H, gs do
        love.graphics.line(0, y, C.WORLD_W, y)
    end

    love.graphics.setCanvas()
end

function Renderer:drawBackground(cam_x, cam_y, cam_zoom)
    -- Draw visible portion of background
    local sx = math.max(0, (-cam_x) * cam_zoom)
    local sy = math.max(0, (-cam_y) * cam_zoom)
    local sw = C.WORLD_W * cam_zoom
    local sh = C.WORLD_H * cam_zoom

    local offset_x = C.WIDTH / 2 - cam_x * cam_zoom
    local offset_y = C.HEIGHT / 2 - cam_y * cam_zoom

    love.graphics.draw(self.bg_canvas, offset_x, offset_y, 0, cam_zoom, cam_zoom)
end

function Renderer:drawForceLine(x1, y1, x2, y2, cam_x, cam_y, cam_zoom)
    -- Draw a force application line
    local sx1 = (x1 - cam_x) * cam_zoom + C.WIDTH / 2
    local sy1 = (y1 - cam_y) * cam_zoom + C.HEIGHT / 2
    local sx2 = (x2 - cam_x) * cam_zoom + C.WIDTH / 2
    local sy2 = (y2 - cam_y) * cam_zoom + C.HEIGHT / 2

    love.graphics.setColor(0.2, 0.8, 1.0, 0.7)
    love.graphics.setLineWidth(3)
    love.graphics.line(sx1, sy1, sx2, sy2)

    -- Arrow head
    local angle = math.atan2(sy2 - sy1, sx2 - sx1)
    local arrow_len = 20
    love.graphics.setColor(0.4, 1.0, 1.0, 0.9)
    love.graphics.setLineWidth(2)
    love.graphics.line(sx2, sy2,
        sx2 - math.cos(angle - 0.4) * arrow_len,
        sy2 - math.sin(angle - 0.4) * arrow_len)
    love.graphics.line(sx2, sy2,
        sx2 - math.cos(angle + 0.4) * arrow_len,
        sy2 - math.sin(angle + 0.4) * arrow_len)

    love.graphics.setLineWidth(1)
end

function Renderer:drawVignette()
    local strength = C.VIGNETTE_STRENGTH
    local cx, cy = C.WIDTH / 2, C.HEIGHT / 2
    local r = math.max(C.WIDTH, C.HEIGHT) * 0.8

    love.graphics.setColor(0, 0, 0, strength)
    love.graphics.setBlendMode("multiply")
    -- Radial gradient via multiple rectangles
    for i = 1, 10 do
        local frac = i / 10
        local alpha = strength * frac
        -- Draw a circle approximation
        love.graphics.setColor(0, 0, 0, alpha * 0.3)
        local rr = r * (1 - frac * 0.5)
        love.graphics.rectangle("fill", cx - rr, cy - rr, rr*2, rr*2)
    end
    love.graphics.setBlendMode("alpha")
    love.graphics.setColor(0, 0, 0, 0)
end

function Renderer:drawScanlines()
    -- Subtle scanline effect
    love.graphics.setColor(0, 0, 0, 0.05)
    for y = 0, C.HEIGHT, 4 do
        love.graphics.rectangle("fill", 0, y, C.WIDTH, 2)
    end
end

return Renderer