-- objects/Object.lua — Collection of voxels + unified physics body

local C = require("src.consts")
local Voxel = require("src.objects.Voxel")
local Material = require("src.core.Material")

local Object = {}
Object.__index = Object

function Object.new(x, y, material, grid_w, grid_h)
    local self = setmetatable({}, Object)
    self.material = material or "wood"
    self.grid_w = grid_w or C.DEFAULT_GRID
    self.grid_h = grid_h or C.DEFAULT_GRID
    self.voxels = {}
    self.group = love.graphics.newCanvas(
        self.grid_w * C.VOXEL_SIZE,
        self.grid_h * C.VOXEL_SIZE,
        {format = "rgba8", type = "canvas"}
    )
    self.body = nil
    self.physics = nil
    self.stress = 0
    self.dead = false
    self.flash_alpha = 0

    self:buildGrid(x, y)
    return self
end

function Object:buildGrid(x, y)
    local VS = C.VOXEL_SIZE
    self.origin_x = x
    self.origin_y = y
    self.voxels = {}

    for row = 0, self.grid_h - 1 do
        self.voxels[row] = {}
        for col = 0, self.grid_w - 1 do
            local vx = x + col * VS
            local vy = y + row * VS
            local voxel = Voxel.new(vx, vy, self.material)
            self.voxels[row][col] = voxel
        end
    end

    self:buildCanvas()
end

function Object:buildCanvas()
    local mat = Material.get(self.material)
    local w = self.grid_w * C.VOXEL_SIZE
    local h = self.grid_h * C.VOXEL_SIZE

    self.group:clear(0, 0, 0, 0)
    love.graphics.setCanvas(self.group)
    love.graphics.setBlendMode("alpha")

    for row = 0, self.grid_h - 1 do
        for col = 0, self.grid_w - 1 do
            local v = self.voxels[row][col]
            if v and v.state == "intact" then
                self:drawVoxelOnCanvas(v, mat)
            end
        end
    end

    love.graphics.setCanvas()
end

function Object:drawVoxelOnCanvas(v, mat)
    local VS = C.VOXEL_SIZE

    -- Outer glow
    love.graphics.setColor(mat.glow[1], mat.glow[2], mat.glow[3], 0.2)
    love.graphics.setLineWidth(2)
    love.graphics.rectangle("line", v.x - self.origin_x + 1, v.y - self.origin_y + 1, VS-2, VS-2)

    -- Main fill with stress tint
    local sr, sg, sb = mat.color[1], mat.color[2], mat.color[3]
    if v.stress > 0 then
        sr, sg, sb = Material.stressColor(v.stress)
    end
    love.graphics.setColor(sr, sg, sb, 1)
    love.graphics.rectangle("fill", v.x - self.origin_x, v.y - self.origin_y, VS, VS)

    -- Inner detail
    love.graphics.setColor(mat.glow[1], mat.glow[2], mat.glow[3], 0.5)
    love.graphics.setLineWidth(1)

    if self.material == "metal" then
        -- Crosshatch pattern
        love.graphics.line(
            v.x - self.origin_x + 2, v.y - self.origin_y + 2,
            v.x - self.origin_x + VS - 2, v.y - self.origin_y + VS - 2
        )
        love.graphics.line(
            v.x - self.origin_x + VS - 2, v.y - self.origin_y + 2,
            v.x - self.origin_x + 2, v.y - self.origin_y + VS - 2
        )
    elseif self.material == "wood" then
        -- Grain lines
        love.graphics.line(
            v.x - self.origin_x + VS/2, v.y - self.origin_y + 1,
            v.x - self.origin_x + VS/2, v.y - self.origin_y + VS - 1
        )
    elseif self.material == "glass" then
        -- Diagonal shine
        love.graphics.line(
            v.x - self.origin_x + 2, v.y - self.origin_y + 2,
            v.x - self.origin_x + VS/2, v.y - self.origin_y + VS/2
        )
    elseif self.material == "rubber" then
        -- Dots
        love.graphics.circle("fill",
            v.x - self.origin_x + VS/2,
            v.y - self.origin_y + VS/2,
            1.5
        )
    elseif self.material == "concrete" then
        -- Small cracks
        love.graphics.line(
            v.x - self.origin_x + 1, v.y - self.origin_y + VS/2,
            v.x - self.origin_x + VS - 1, v.y - self.origin_y + VS/2
        )
    end

    -- Outline
    love.graphics.setColor(0, 0, 0, 0.3)
    love.graphics.setLineWidth(0.5)
    love.graphics.rectangle("line", v.x - self.origin_x, v.y - self.origin_y, VS, VS)
end

function Object:attachPhysics(physics)
    -- Build voxel list from grid
    local vox_list = {}
    for row = 0, self.grid_h - 1 do
        for col = 0, self.grid_w - 1 do
            local v = self.voxels[row][col]
            if v and v.state == "intact" then
                table.insert(vox_list, v)
            end
        end
    end

    local mat = Material.get(self.material)
    local body = physics:createVoxelBody(vox_list, mat)
    self.body = body
    return body
end

function Object:getCenter()
    local cx, cy = 0, 0
    local count = 0
    for row = 0, self.grid_h - 1 do
        for col = 0, self.grid_w - 1 do
            local v = self.voxels[row][col]
            if v and v.state == "intact" then
                cx = cx + v.x + C.VOXEL_SIZE/2
                cy = cy + v.y + C.VOXEL_SIZE/2
                count = count + 1
            end
        end
    end
    if count > 0 then
        return cx / count, cy / count
    end
    return self.origin_x, self.origin_y
end

function Object:applyForce(fx, fy)
    if self.body and self.body:isValid() then
        self.body:applyForce(fx, fy)
    end
end

function Object:update(dt)
    if self.flash_alpha > 0 then
        self.flash_alpha = math.max(0, self.flash_alpha - dt * 5)
    end
end

function Object:draw(cam_x, cam_y, cam_zoom)
    local sx = (self.origin_x - cam_x) * cam_zoom
    local sy = (self.origin_y - cam_y) * cam_zoom
    local sw = self.grid_w * C.VOXEL_SIZE * cam_zoom
    local sh = self.grid_h * C.VOXEL_SIZE * cam_zoom

    love.graphics.draw(self.group, sx, sy, 0, cam_zoom, cam_zoom)

    -- Flash overlay
    if self.flash_alpha > 0 then
        love.graphics.setColor(1, 1, 1, self.flash_alpha * 0.5)
        love.graphics.rectangle("fill", sx, sy, sw, sh)
        love.graphics.setColor(1, 1, 1, 1)
    end
end

function Object:flash()
    self.flash_alpha = 1.0
end

function Object:removeVoxel(row, col)
    if self.voxels[row] and self.voxels[row][col] then
        self.voxels[row][col].state = "removed"
        -- Rebuild canvas with new position offsets in case voxels shifted
        self:buildCanvas()
        -- Reattach physics with updated voxel list
        if self.body and self.body:isValid() then
            self.body:destroy()
            self.body = nil
        end
        self:attachPhysics(self.physics)
    end
end

function Object:countIntact()
    local count = 0
    for row = 0, self.grid_h - 1 do
        for col = 0, self.grid_w - 1 do
            local v = self.voxels[row][col]
            if v and v.state == "intact" then count = count + 1 end
        end
    end
    return count
end

function Object:getVoxelList()
    local list = {}
    for row = 0, self.grid_h - 1 do
        for col = 0, self.grid_w - 1 do
            local v = self.voxels[row][col]
            if v and v.state == "intact" then
                table.insert(list, v)
            end
        end
    end
    return list
end

function Object:destroy()
    if self.body and self.body:isValid() then
        self.body:destroy()
    end
    self.dead = true
    self.voxels = {}
    self.group:release()
end

return Object