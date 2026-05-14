-- lib/Font.lua — Geometric font, no external files needed
-- Characters drawn from lines, arcs, and geometric shapes

local C = require("src.consts")
local Font = { cache = {}, scale = 1 }

local GEOMETRIC_CHARS = {
    -- Each character is a list of draw commands:
    -- {type, params}
    -- types: "line" (x1,y1,x2,y2), "arc" (cx,cy,r,start,end), "dot" (cx,cy,r)
    -- coordinates are in a 5x7 grid cell, origin at top-left

    ["A"] = {
        {type="line", args={2,7,0,2}}, {type="line", args={4,7,6,2}},
        {type="line", args={1,4,5,4}},
    },
    ["B"] = {
        {type="line", args={0,0,0,7}}, {type="line", args={0,0,4,0}},
        {type="line", args={0,3.5,3,3.5}}, {type="line", args={0,7,4,7}},
        {type="arc",  args={3,2,2, math.pi*0.5, math.pi*2}},
        {type="arc",  args={3,5,2, math.pi, math.pi*2.5}},
    },
    ["C"] = {
        {type="line", args={5,1,3,0}}, {type="line", args={6,2,6,6}},
        {type="line", args={5,7,3,7}}, {type="arc",  args={3,3.5,3, math.pi*0.3, math.pi*1.7}},
    },
    ["D"] = {
        {type="line", args={0,0,0,7}}, {type="line", args={0,0,4,0}},
        {type="line", args={0,7,4,7}}, {type="arc",  args={0,3.5,3.5, math.pi*0.5, math.pi*1.5}},
    },
    ["E"] = {
        {type="line", args={0,0,0,7}}, {type="line", args={0,0,5,0}},
        {type="line", args={0,3.5,4,3.5}}, {type="line", args={0,7,5,7}},
    },
    ["F"] = {
        {type="line", args={0,0,0,7}}, {type="line", args={0,0,5,0}},
        {type="line", args={0,3.5,4,3.5}},
    },
    ["G"] = {
        {type="line", args={5,1,3,0}}, {type="line", args={6,2,6,6}},
        {type="line", args={5,7,3,7}}, {type="arc",  args={3,3.5,3, math.pi*0.3, math.pi*1.7}},
        {type="line", args={4,3.5,6,3.5}},
    },
    ["H"] = {
        {type="line", args={0,0,0,7}}, {type="line", args={6,0,6,7}},
        {type="line", args={0,3.5,6,3.5}},
    },
    ["I"] = {
        {type="line", args={1,0,5,0}}, {type="line", args={3,0,3,7}},
        {type="line", args={1,7,5,7}},
    },
    ["J"] = {
        {type="line", args={1,0,5,0}}, {type="line", args={3,0,3,5}},
        {type="arc",  args={3,6.5,2, math.pi, math.pi*1.6}},
    },
    ["K"] = {
        {type="line", args={0,0,0,7}}, {type="line", args={6,0,0,4}},
        {type="line", args={2,3.5,6,7}},
    },
    ["L"] = {
        {type="line", args={0,0,0,7}}, {type="line", args={0,7,5,7}},
    },
    ["M"] = {
        {type="line", args={0,7,0,0}}, {type="line", args={6,7,6,0}},
        {type="line", args={0,0,3,4}}, {type="line", args={6,0,3,4}},
    },
    ["N"] = {
        {type="line", args={0,7,0,0}}, {type="line", args={6,7,6,0}},
        {type="line", args={0,0,6,7}},
    },
    ["O"] = {
        {type="arc",  args={3,3.5,3, 0, math.pi*2}},
    },
    ["P"] = {
        {type="line", args={0,0,0,7}}, {type="arc",  args={3,2,2.5, math.pi*0.5, math.pi*2}},
    },
    ["Q"] = {
        {type="arc",  args={3,3.5,3, 0, math.pi*2}}, {type="line", args={4,5,6,7}},
    },
    ["R"] = {
        {type="line", args={0,0,0,7}}, {type="arc",  args={3,2,2.5, math.pi*0.5, math.pi*2}},
        {type="line", args={3,3.5,6,7}},
    },
    ["S"] = {
        {type="arc",  args={3,1.5,2.5, math.pi*0.4, math.pi*1.7}},
        {type="arc",  args={3,5.5,2.5, math.pi*1.3, math.pi*2.6}},
    },
    ["T"] = {
        {type="line", args={0,0,6,0}}, {type="line", args={3,0,3,7}},
    },
    ["U"] = {
        {type="line", args={0,0,0,5}}, {type="arc",  args={3,6,3, math.pi, math.pi*2}},
        {type="line", args={6,0,6,5}},
    },
    ["V"] = {
        {type="line", args={0,0,3,7}}, {type="line", args={6,0,3,7}},
    },
    ["W"] = {
        {type="line", args={0,0,2,7}}, {type="line", args={4,7,6,0}},
        {type="line", args={0,0,3,7}}, {type="line", args={6,0,4,7}},
    },
    ["X"] = {
        {type="line", args={0,0,6,7}}, {type="line", args={6,0,0,7}},
    },
    ["Y"] = {
        {type="line", args={0,0,3,3.5}}, {type="line", args={6,0,3,3.5}},
        {type="line", args={3,3.5,3,7}},
    },
    ["Z"] = {
        {type="line", args={0,0,6,0}}, {type="line", args={6,7,0,7}},
        {type="line", args={0,7,6,0}},
    },
    ["0"] = {
        {type="arc",  args={3,3.5,3, 0, math.pi*2}}, {type="line", args={2,1,4,6}},
    },
    ["1"] = {
        {type="line", args={2,1,3,0}}, {type="line", args={3,0,3,7}},
        {type="line", args={1,7,5,7}},
    },
    ["2"] = {
        {type="arc",  args={3,2,2.5, math.pi*0.2, math.pi}},
        {type="line", args={0,7,6,7}}, {type="line", args={0,5,6,0}},
    },
    ["3"] = {
        {type="arc",  args={3,2,2.5, math.pi*0.5, math.pi*2}},
        {type="arc",  args={3,5,2.5, math.pi, math.pi*2.5}},
    },
    ["4"] = {
        {type="line", args={5,0,0,4}}, {type="line", args={0,4,6,4}},
        {type="line", args={4,0,4,7}},
    },
    ["5"] = {
        {type="line", args={6,0,0,0}}, {type="line", args={0,0,0,4}},
        {type="arc",  args={3,5,2.5, math.pi, math.pi*2.5}},
    },
    ["6"] = {
        {type="arc",  args={3,5,3, math.pi, math.pi*2}},
        {type="arc",  args={3,2,2, math.pi*0.5, math.pi*2}},
    },
    ["7"] = {
        {type="line", args={0,0,6,0}}, {type="line", args={5,1,1,7}},
    },
    ["8"] = {
        {type="arc",  args={3,2,2.5, 0, math.pi*2}},
        {type="arc",  args={3,5,2.5, 0, math.pi*2}},
    },
    ["9"] = {
        {type="arc",  args={3,2,2.5, 0, math.pi*1.5}},
        {type="arc",  args={3,5,3, math.pi*1.5, math.pi*2}},
        {type="line", args={5,1,5,7}},
    },
    [" "] = {},
    ["."] = {{type="dot", args={3,6.5,0.5}}},
    [","] = {{type="dot", args={3,6.5,0.5}}, {type="line", args={2.5,7,2,7.5}}},
    [":"] = {{type="dot", args={3,2,0.5}}, {type="dot", args={3,5,0.5}}},
    [";"] = {{type="dot", args={3,2,0.5}}, {type="dot", args={3,5.5,0.5}}, {type="line", args={2.5,7,2,7.5}}},
    ["-"] = {{type="line", args={1,3.5,5,3.5}}},
    ["+"] = {{type="line", args={3,1,3,6}}, {type="line", args={0,3.5,6,3.5}}},
    ["("] = {{type="arc", args={2.5,3.5,2, math.pi*0.7, math.pi*1.3}}},
    [")"] = {{type="arc", args={3.5,3.5,2, math.pi*1.7, math.pi*2.3}}},
    ["["] = {{type="line", args={4,0,1,0}}, {type="line", args={1,0,1,7}}, {type="line", args={1,7,4,7}}},
    ["]"] = {{type="line", args={2,0,5,0}}, {type="line", args={5,0,5,7}}, {type="line", args={5,7,2,7}}},
    ["/"] = {{type="line", args={6,0,0,7}}},
    ["!"] = {{type="line", args={3,0,3,5}}, {type="dot", args={3,6.5,0.5}}},
    ["?"] = {
        {type="arc",  args={3,2,2.5, math.pi*0.2, math.pi}},
        {type="line", args={0,7,6,7}},
        {type="dot", args={3,6.5,0.5}},
    },
    ["%"] = {
        {type="line", args={0,0,6,7}},
        {type="arc", args={1.5,1.5,1.2, 0, math.pi*2}},
        {type="arc", args={4.5,5.5,1.2, 0, math.pi*2}},
    },
    ["#"] = {
        {type="line", args={1,1,5,6}}, {type="line", args={5,1,1,6}},
        {type="line", args={0,2.5,6,2.5}}, {type="line", args={0,5,6,5}},
    },
    ["*"] = {
        {type="line", args={3,0,3,7}}, {type="line", args={0,3.5,6,3.5}},
        {type="line", args={1,1,5,6}}, {type="line", args={5,1,1,6}},
    },
    ["_"] = {{type="line", args={0,7,6,7}}},
}

-- Fallback: draw a simple box for unknown chars
local function charAsBox(c)
    return {
        {type="rect", args={0, 0, 5, 7}},
    }
end

local function getChar(c)
    return GEOMETRIC_CHARS[c] or charAsBox(c)
end

function Font.draw(text, x, y, r, g, b, size_name)
    local scale = Font.scale
    local pixel_size = C.FONT_SIZE[size_name] or 28
    local px = pixel_size / 7  -- pixels per grid unit

    love.graphics.setColor(r or 1, g or 1, b or 1, 1)
    love.graphics.setLineWidth(math.max(1, px * 0.25))
    love.graphics.setLineStyle("smooth")

    local cx, cy = x, y
    for i = 1, #text do
        local c = text:sub(i, i)
        local commands = getChar(c)
        for _, cmd in ipairs(commands) do
            if cmd.type == "line" then
                local args = cmd.args
                love.graphics.line(
                    cx + args[1] * px,
                    cy + args[2] * px,
                    cx + args[3] * px,
                    cy + args[4] * px
                )
            elseif cmd.type == "arc" then
                local args = cmd.args
                love.graphics.setColor(r or 1, g or 1, b or 1, 1)
                love.graphics.arc("line",
                    cx + args[1] * px,
                    cy + args[2] * px,
                    args[3] * px,
                    args[4], args[5]
                )
            elseif cmd.type == "dot" then
                local args = cmd.args
                love.graphics.circle("fill",
                    cx + args[1] * px,
                    cy + args[2] * px,
                    args[3] * px
                )
            elseif cmd.type == "rect" then
                local args = cmd.args
                love.graphics.rectangle("line",
                    cx + args[1] * px,
                    cy + args[2] * px,
                    (args[3] - args[1]) * px,
                    (args[4] - args[2]) * px
                )
            end
        end
        cx = cx + (pixel_size * 0.65)
    end
    love.graphics.setLineWidth(1)
end

function Font.drawCentered(text, cx, y, r, g, b, size_name)
    local pixel_size = C.FONT_SIZE[size_name] or 28
    local w = #text * (pixel_size * 0.65)
    Font.draw(text, cx - w / 2, y, r, g, b, size_name)
end

function Font.setScale(s)
    Font.scale = s or 1
end

return Font