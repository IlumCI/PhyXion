-- world/Camera.lua — Pan + zoom, handles input

local C = require("src.consts")

local Camera = {}
Camera.__index = Camera

function Camera.new()
    local self = setmetatable({}, Camera)
    self.x = C.WORLD_W / 2
    self.y = C.WORLD_H / 2
    self.zoom = C.CAM_DEFAULT_ZOOM
    self.min_zoom = C.CAM_MIN_ZOOM
    self.max_zoom = C.CAM_MAX_ZOOM
    self.pan_speed = C.CAM_PAN_SPEED
    -- Gesture state
    self.pinch_dist = nil
    self.last_touches = {}
    self.is_panning = false
    self.drag_start = nil
    return self
end

function Camera:screenToWorld(sx, sy)
    local wx = (sx - C.WIDTH / 2) / self.zoom + self.x
    local wy = (sy - C.HEIGHT / 2) / self.zoom + self.y
    return wx, wy
end

function Camera:worldToScreen(wx, wy)
    local sx = (wx - self.x) * self.zoom + C.WIDTH / 2
    local sy = (wy - self.y) * self.zoom + C.HEIGHT / 2
    return sx, sy
end

function Camera:pan(dx, dy)
    self.x = self.x + dx / self.zoom
    self.y = self.y + dy / self.zoom
end

function Camera:zoomBy(factor, cx, cy)
    local new_zoom = math.max(self.min_zoom, math.min(self.max_zoom, self.zoom * factor))
    local wx, wy = self:screenToWorld(cx or C.WIDTH/2, cy or C.HEIGHT/2)
    self.zoom = new_zoom
    local nx, ny = self:screenToWorld(cx or C.WIDTH/2, cy or C.HEIGHT/2)
    self.x = self.x + (wx - nx)
    self.y = self.y + (wy - ny)
end

function Camera:handleTouch(id, pressed, x, y)
    if pressed then
        self.last_touches[id] = {x=x, y=y}
    else
        self.last_touches[id] = nil
    end
end

function Camera:handlePinch(t1, t2)
    local d = math.sqrt((t2.x-t1.x)^2 + (t2.y-t1.y)^2)
    if self.pinch_dist then
        local factor = d / self.pinch_dist
        local mid_x = (t1.x + t2.x) / 2
        local mid_y = (t1.y + t2.y) / 2
        self:zoomBy(factor, mid_x, mid_y)
    end
    self.pinch_dist = d
end

function Camera:handleDrag(touch_id, x, y, dx, dy)
    self:pan(-dx, -dy)
end

function Camera:update(dt)
    -- Smooth zoom recovery (optional)
end

return Camera