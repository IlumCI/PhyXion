-- ui/Toolbar.lua — Left-side material + tool selection

local C = require("src.consts")
local Font = require("lib.Font")
local Material = require("src.core.Material")

local Toolbar = {}
Toolbar.__index = Toolbar

function Toolbar.new()
    local self = setmetatable({}, Toolbar)
    self.x = 0
    self.y = 0
    self.w = C.TOOLBAR_W
    self.h = C.HEIGHT

    self.selected_material = "wood"
    self.selected_tool = "place"
    self.material_buttons = {}
    self.tool_buttons = {}

    self:buildButtons()
    return self
end

function Toolbar:buildButtons()
    -- Materials
    local y_off = 20
    for i, mat_key in ipairs(C.MATERIAL_ORDER) do
        local mat = C.MATERIALS[mat_key]
        table.insert(self.material_buttons, {
            key = mat_key,
            x = 10,
            y = y_off,
            w = self.w - 20,
            h = C.TOOLBAR_ITEM_H - 10,
            color = mat.color,
            glow = mat.glow,
        })
        y_off = y_off + C.TOOLBAR_ITEM_H
    end

    -- Divider
    y_off = y_off + 20

    -- Tools
    for i, tool_key in ipairs(C.TOOL_ORDER) do
        local tool = C.TOOLS[tool_key]
        table.insert(self.tool_buttons, {
            key = tool_key,
            label = tool.label,
            x = 10,
            y = y_off,
            w = self.w - 20,
            h = 60,
            color = C.COLORS.UI_BORDER,
        })
        y_off = y_off + 65
    end
end

function Toolbar:onPress(gx, gy)
    -- Check materials
    for _, btn in ipairs(self.material_buttons) do
        if gx >= btn.x and gx <= btn.x + btn.w and gy >= btn.y and gy <= btn.y + btn.h then
            self.selected_material = btn.key
            return btn
        end
    end

    -- Check tools
    for _, btn in ipairs(self.tool_buttons) do
        if gx >= btn.x and gx <= btn.x + btn.w and gy >= btn.y and gy <= btn.y + btn.h then
            self.selected_tool = btn.key
            return btn
        end
    end

    return nil
end

function Toolbar:draw(cam_zoom)
    -- Background
    love.graphics.setColor(C.COLORS.UI_BG[1], C.COLORS.UI_BG[2], C.COLORS.UI_BG[3], 0.9)
    love.graphics.rectangle("fill", 0, 0, self.w, self.h)
    love.graphics.setColor(C.COLORS.UI_BORDER[1], C.COLORS.UI_BORDER[2], C.COLORS.UI_BORDER[3], 0.5)
    love.graphics.setLineWidth(2)
    love.graphics.line(self.w, 0, self.w, self.h)
    love.graphics.setLineWidth(1)

    -- Material buttons
    for _, btn in ipairs(self.material_buttons) do
        local selected = (btn.key == self.selected_material)
        local scale = selected and 1.05 or 1.0
        local alpha = selected and 1.0 or 0.7

        -- Background
        love.graphics.setColor(btn.color[1], btn.color[2], btn.color[3], alpha * 0.3)
        love.graphics.rectangle("fill", btn.x, btn.y, btn.w, btn.h, 8, 8)
        love.graphics.setColor(btn.color[1], btn.color[2], btn.color[3], alpha)
        love.graphics.setLineWidth(selected and 3 or 1)
        love.graphics.rectangle("line", btn.x, btn.y, btn.w, btn.h, 8, 8)
        love.graphics.setLineWidth(1)

        -- Icon
        self:drawIcon(btn.key, btn.x + btn.w/2, btn.y + 20, btn.color, 16)

        -- Label
        local name = C.MATERIALS[btn.key].name
        Font.drawCentered(name, btn.x + btn.w/2, btn.y + 45, 1, 1, 1, "SMALL")
    end

    -- Divider
    local y_div = self.material_buttons[#self.material_buttons].y + self.material_buttons[#self.material_buttons].h + 10
    love.graphics.setColor(C.COLORS.UI_BORDER[1], C.COLORS.UI_BORDER[2], C.COLORS.UI_BORDER[3], 0.5)
    love.graphics.line(15, y_div, self.w - 15, y_div)

    -- Tool buttons
    for _, btn in ipairs(self.tool_buttons) do
        local selected = (btn.key == self.selected_tool)
        local alpha = selected and 1.0 or 0.6

        love.graphics.setColor(C.COLORS.UI_BG[1], C.COLORS.UI_BG[2], C.COLORS.UI_BG[3], alpha * 0.5)
        love.graphics.rectangle("fill", btn.x, btn.y, btn.w, btn.h, 6, 6)
        love.graphics.setColor(C.COLORS.SELECTED[1], C.COLORS.SELECTED[2], C.COLORS.SELECTED[3], alpha)
        love.graphics.setLineWidth(selected and 3 or 1)
        love.graphics.rectangle("line", btn.x, btn.y, btn.w, btn.h, 6, 6)
        love.graphics.setLineWidth(1)

        Font.drawCentered(btn.label, btn.x + btn.w/2, btn.y + 20, 1, 1, 1, "SMALL")
    end
end

function Toolbar:drawIcon(mat_key, cx, cy, color, size)
    love.graphics.setColor(color[1], color[2], color[3], 1)
    love.graphics.setLineWidth(2)

    if mat_key == "wood" then
        -- Rectangle with grain
        love.graphics.rectangle("fill", cx - size, cy - size*0.7, size*2, size*1.4, 3, 3)
        love.graphics.setColor(color[1], color[2], color[3], 0.6)
        love.graphics.line(cx - size*0.5, cy - size*0.5, cx - size*0.5, cy + size*0.5)
        love.graphics.line(cx + size*0.5, cy - size*0.3, cx + size*0.5, cy + size*0.6)
    elseif mat_key == "metal" then
        -- Hexagon-ish
        love.graphics.polygon("fill",
            cx, cy - size,
            cx + size*0.87, cy - size*0.5,
            cx + size*0.87, cy + size*0.5,
            cx, cy + size,
            cx - size*0.87, cy + size*0.5,
            cx - size*0.87, cy - size*0.5
        )
    elseif mat_key == "glass" then
        -- Diamond
        love.graphics.setColor(color[1], color[2], color[3], 0.4)
        love.graphics.polygon("fill", cx, cy - size, cx + size*0.7, cy, cx, cy + size, cx - size*0.7, cy)
        love.graphics.setColor(color[1], color[2], color[3], 0.8)
        love.graphics.setLineWidth(1.5)
        love.graphics.polygon("line", cx, cy - size, cx + size*0.7, cy, cx, cy + size, cx - size*0.7, cy)
    elseif mat_key == "rubber" then
        -- Circle
        love.graphics.circle("fill", cx, cy, size, 32)
        love.graphics.setColor(color[1] * 1.5, color[2] * 1.5, color[3] * 1.5, 0.5)
        love.graphics.circle("line", cx, cy, size * 0.5, 16)
    elseif mat_key == "concrete" then
        -- Square
        love.graphics.rectangle("fill", cx - size, cy - size, size*2, size*2, 2, 2)
        love.graphics.setColor(0.2, 0.2, 0.2, 0.5)
        love.graphics.line(cx - size, cy, cx + size, cy)
        love.graphics.line(cx, cy - size, cx, cy + size)
    elseif mat_key == "explosive" then
        -- Triangle (warning)
        love.graphics.setColor(color[1], color[2], color[3], 0.8)
        love.graphics.polygon("fill", cx, cy - size, cx + size*0.8, cy + size*0.6, cx - size*0.8, cy + size*0.6)
        love.graphics.setColor(1, 1, 0.5, 1)
        love.graphics.circle("fill", cx, cy - size*0.1, size*0.2)
    end

    love.graphics.setLineWidth(1)
end

return Toolbar