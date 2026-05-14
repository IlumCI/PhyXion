-- ui/PauseMenu.lua — Overlay when paused

local C = require("src.consts")
local Font = require("lib.Font")

local PauseMenu = {}
PauseMenu.__index = PauseMenu

function PauseMenu.new()
    local self = setmetatable({}, PauseMenu)
    self.visible = false
    self.buttons = {
        {label="RESUME", x = C.WIDTH/2 - 150, y = C.HEIGHT/2 - 80, w = 300, h = 70, action = "resume"},
        {label="RESET",  x = C.WIDTH/2 - 150, y = C.HEIGHT/2 + 10,  w = 300, h = 70, action = "reset"},
    }
    self.pressed_btn = nil
    self.press_alpha = 0
    return self
end

function PauseMenu:show()
    self.visible = true
end

function PauseMenu:hide()
    self.visible = false
end

function PauseMenu:toggle()
    self.visible = not self.visible
end

function PauseMenu:onPress(gx, gy)
    if not self.visible then return nil end
    for _, btn in ipairs(self.buttons) do
        if gx >= btn.x and gx <= btn.x + btn.w and gy >= btn.y and gy <= btn.y + btn.h then
            self.pressed_btn = btn
            self.press_alpha = 1.0
            return btn.action
        end
    end
    return nil
end

function PauseMenu:update(dt)
    if self.pressed_btn and self.press_alpha > 0 then
        self.press_alpha = self.press_alpha - dt * 5
        if self.press_alpha <= 0 then
            self.pressed_btn = nil
        end
    end
end

function PauseMenu:draw()
    if not self.visible then return end

    -- Dark overlay
    love.graphics.setColor(0, 0, 0, 0.7)
    love.graphics.rectangle("fill", 0, 0, C.WIDTH, C.HEIGHT)

    -- Title
    Font.drawCentered("PAUSED", C.WIDTH/2, C.HEIGHT/2 - 180, 1, 1, 1, "TITLE")

    -- Buttons
    for _, btn in ipairs(self.buttons) do
        local is_pressed = (self.pressed_btn == btn)
        local alpha = is_pressed and self.press_alpha or 0.8

        love.graphics.setColor(C.COLORS.SELECTED[1], C.COLORS.SELECTED[2], C.COLORS.SELECTED[3], alpha * 0.3)
        love.graphics.rectangle("fill", btn.x, btn.y, btn.w, btn.h, 12, 12)
        love.graphics.setColor(C.COLORS.SELECTED[1], C.COLORS.SELECTED[2], C.COLORS.SELECTED[3], alpha)
        love.graphics.setLineWidth(is_pressed and 4 or 2)
        love.graphics.rectangle("line", btn.x, btn.y, btn.w, btn.h, 12, 12)
        love.graphics.setLineWidth(1)

        Font.drawCentered(btn.label, btn.x + btn.w/2, btn.y + 22, 1, 1, 1, "HEADING")
    end

    -- Press highlight
    if self.pressed_btn then
        local btn = self.pressed_btn
        love.graphics.setColor(1, 1, 1, self.press_alpha * 0.4)
        love.graphics.rectangle("fill", btn.x, btn.y, btn.w, btn.h, 12, 12)
    end
end

return PauseMenu