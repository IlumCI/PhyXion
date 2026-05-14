-- ui/HUD.lua — Top bar: FPS, voxel count, ML status, pause button

local C = require("src.consts")
local Font = require("lib.Font")

local HUD = {}
HUD.__index = HUD

function HUD.new()
    local self = setmetatable({}, HUD)
    self.fps = 0
    self.fps_smooth = 60
    self.voxel_count = 0
    self.ml_status = "INIT"
    self.pause_btn = {x = C.WIDTH - 80, y = 10, w = 60, h = 40}
    self.fps_frames = 0
    self.fps_time = 0
    return self
end

function HUD:update(dt)
    self.fps_frames = self.fps_frames + 1
    self.fps_time = self.fps_time + dt
    if self.fps_time >= 0.5 then
        self.fps_smooth = self.fps_frames / self.fps_time
        self.fps_frames = 0
        self.fps_time = 0
    end
end

function HUD:onPress(gx, gy)
    local b = self.pause_btn
    if gx >= b.x and gx <= b.x + b.w and gy >= b.y and gy <= b.y + b.h then
        return "pause"
    end
    return nil
end

function HUD:setVoxelCount(n)
    self.voxel_count = n
end

function HUD:setMLStatus(s)
    self.ml_status = s
end

function HUD:draw()
    -- Top bar background
    love.graphics.setColor(C.COLORS.UI_BG[1], C.COLORS.UI_BG[2], C.COLORS.UI_BG[3], 0.85)
    love.graphics.rectangle("fill", 0, 0, C.WIDTH, C.HUD_H)
    love.graphics.setColor(C.COLORS.UI_BORDER[1], C.COLORS.UI_BORDER[2], C.COLORS.UI_BORDER[3], 0.4)
    love.graphics.setLineWidth(2)
    love.graphics.line(0, C.HUD_H, C.WIDTH, C.HUD_H)
    love.graphics.setLineWidth(1)

    -- FPS
    local fps_color = self.fps_smooth >= 55 and {0.3, 1.0, 0.4} or
                      self.fps_smooth >= 30 and {1.0, 0.7, 0.0} or
                      {1.0, 0.2, 0.1}
    love.graphics.setColor(fps_color[1], fps_color[2], fps_color[3], 0.9)
    Font.draw(string.format("FPS:%.0f", self.fps_smooth), 20, 18, fps_color[1], fps_color[2], fps_color[3], "SMALL")

    -- Voxel count
    love.graphics.setColor(0.6, 0.8, 1.0, 0.9)
    Font.draw(string.format("VOX:%d", self.voxel_count), 180, 18, 0.6, 0.8, 1.0, "SMALL")

    -- ML status
    local ml_color
    if self.ml_status == "LOADED" or self.ml_status == "SAVED" then
        ml_color = {0.3, 1.0, 0.4}
    elseif self.ml_status == "TRAINING" then
        ml_color = {1.0, 0.7, 0.0}
    else
        ml_color = {0.5, 0.5, 0.6}
    end
    love.graphics.setColor(ml_color[1], ml_color[2], ml_color[3], 0.9)
    Font.draw("ML:" .. self.ml_status, 350, 18, ml_color[1], ml_color[2], ml_color[3], "SMALL")

    -- Pause button
    local b = self.pause_btn
    love.graphics.setColor(C.COLORS.UI_BG[1], C.COLORS.UI_BG[2], C.COLORS.UI_BG[3], 0.7)
    love.graphics.rectangle("fill", b.x, b.y, b.w, b.h, 8, 8)
    love.graphics.setColor(C.COLORS.SELECTED[1], C.COLORS.SELECTED[2], C.COLORS.SELECTED[3], 0.8)
    love.graphics.setLineWidth(2)
    love.graphics.rectangle("line", b.x, b.y, b.w, b.h, 8, 8)
    love.graphics.setLineWidth(1)

    -- Pause icon (two bars)
    love.graphics.setColor(1, 1, 1, 0.9)
    love.graphics.rectangle("fill", b.x + 18, b.y + 10, 8, 20, 2, 2)
    love.graphics.rectangle("fill", b.x + 34, b.y + 10, 8, 20, 2, 2)
end

return HUD