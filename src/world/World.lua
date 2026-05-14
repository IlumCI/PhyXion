-- world/World.lua — World state: objects, boundaries, particles

local C = require("src.consts")
local Object = require("src.objects.Object")
local VoxelGrid = require("src.core.VoxelGrid")
local FractureManager = require("src.core.FractureManager")

local World = {}
World.__index = World

function World.new(physics)
    local self = setmetatable({}, World)
    self.physics = physics
    self.objects = {}         -- array of Object
    self.grid = VoxelGrid.new(C.VOXEL_SIZE)
    self.fractureMgr = FractureManager.new()
    self.debris = {}          -- array of debris particles
    self.particles = {}       -- visual particles (dust, sparks)
    self.paused = false
    self.object_count = 0
    self.next_object_id = 1
    return self
end

function World:addObject(x, y, material, grid_w, grid_h)
    -- Snap to voxel grid
    local snapped_x = math.floor(x / C.VOXEL_SIZE) * C.VOXEL_SIZE
    local snapped_y = math.floor(y / C.VOXEL_SIZE) * C.VOXEL_SIZE

    local obj = Object.new(snapped_x, snapped_y, material, grid_w, grid_h)
    obj.id = self.next_object_id
    self.next_object_id = self.next_object_id + 1
    table.insert(self.objects, obj)
    self.object_count = #self.objects

    -- Register voxels in spatial grid
    for row = 0, obj.grid_h - 1 do
        for col = 0, obj.grid_w - 1 do
            local v = obj.voxels[row] and obj.voxels[row][col]
            if v then
                self.grid:insert(v)
            end
        end
    end

    -- Attach physics body
    obj:attachPhysics(self.physics)

    return obj
end

function World:removeObject(obj)
    for i = #self.objects, 1, -1 do
        if self.objects[i] == obj then
            -- Remove intact voxels from spatial grid
            for row = 0, obj.grid_h - 1 do
                if not obj.voxels[row] then goto continue_row end
                for col = 0, obj.grid_w - 1 do
                    local v = obj.voxels[row][col]
                    if v then
                        self.grid:remove(v)
                    end
                end
                ::continue_row::
            end
            obj:destroy()
            table.remove(self.objects, i)
            self.object_count = #self.objects
            break
        end
    end
end

function World:getObjectAt(x, y)
    -- Check objects in point
    local hits = self.grid:queryPoint(x, y)
    if #hits > 0 then
        -- Find parent object
        for _, obj in ipairs(self.objects) do
            local cx, cy = obj:getCenter()
            local dx = x - cx
            local dy = y - cy
            local half_w = obj.grid_w * C.VOXEL_SIZE / 2
            local half_h = obj.grid_h * C.VOXEL_SIZE / 2
            if math.abs(dx) <= half_w and math.abs(dy) <= half_h then
                return obj
            end
        end
        return nil
    end
    return nil
end

function World:applyForceToPoint(x, y, fx, fy, radius)
    radius = radius or 50
    local affected = self.grid:queryRect(x - radius, y - radius, radius*2, radius*2)
    for _, voxel in ipairs(affected) do
        -- Find parent object
        for _, obj in ipairs(self.objects) do
            for row = 0, obj.grid_h - 1 do
                for col = 0, obj.grid_w - 1 do
                    local v = obj.voxels[row] and obj.voxels[row][col]
                    if v == voxel then
                        local dist = math.sqrt((voxel.x + C.VOXEL_SIZE/2 - x)^2 + (voxel.y + C.VOXEL_SIZE/2 - y)^2)
                        local strength = math.max(0, 1 - dist / radius)
                        local mat = require("src.core.Material").get(voxel.material)
                        voxel:addStress(strength * 0.5 / mat.strength)

                        -- Apply physics force to body
                        if obj.body and obj.body:isValid() then
                            local fmag = strength * 5000
                            obj.body:applyForce(fx * fmag, fy * fmag)
                        end
                    end
                end
            end
        end
    end
end

function World:triggerExplosion(x, y, radius, power)
    local affected = self.grid:queryRect(x - radius, y - radius, radius*2, radius*2)
    for _, voxel in ipairs(affected) do
        local dist = math.sqrt((voxel.x + C.VOXEL_SIZE/2 - x)^2 + (voxel.y + C.VOXEL_SIZE/2 - y)^2)
        if dist < radius then
            local strength = (1 - dist / radius) ^ 2
            local mat = require("src.core.Material").get(voxel.material)
            voxel:addStress(strength * 5 / mat.strength)
            self.fractureMgr:queueFracture(voxel, (x - voxel.x) * strength * power * 0.01, (y - voxel.y) * strength * power * 0.01, "explosion")

            -- Apply physics impulse
            for _, obj in ipairs(self.objects) do
                for row = 0, obj.grid_h - 1 do
                    for col = 0, obj.grid_w - 1 do
                        local v = obj.voxels[row] and obj.voxels[row][col]
                        if v == voxel and obj.body and obj.body:isValid() then
                            local angle = math.atan2(v.y - y, v.x - x)
                            local imp = strength * power * 0.5
                            obj.body:applyLinearImpulse(math.cos(angle) * imp, math.sin(angle) * imp)
                        end
                    end
                end
            end
        end
    end
end

function World:addDebris(debris_list)
    for _, d in ipairs(debris_list) do
        table.insert(self.debris, d)
    end
end

function World:addVisualParticle(x, y, color, size, vx, vy, lifetime)
    table.insert(self.particles, {
        x=x, y=y,
        color=color,
        size=size or 3,
        vx=vx or 0, vy=vy or 0,
        lifetime=lifetime or 1,
        age=0,
        alpha=1,
    })
end

function World:update(dt, ml_manager)
    if self.paused then return end

    -- Update objects
    for _, obj in ipairs(self.objects) do
        obj:update(dt)

        -- Sync canvas position to physics body
        if obj.body and obj.body:isValid() then
            local px, py = obj.body:getPosition()
            local cx, cy = obj:getCenter()
            local dx = px - cx
            local dy = py - cy

            -- Move all voxels in object
            for row = 0, obj.grid_h - 1 do
                for col = 0, obj.grid_w - 1 do
                    local v = obj.voxels[row] and obj.voxels[row][col]
                    if v then
                        v.x = v.x + dx
                        v.y = v.y + dy
                    end
                end
            end
            obj.origin_x = obj.origin_x + dx
            obj.origin_y = obj.origin_y + dy
        end
    end

    -- Process fractures
    local fractured, new_debris = self.fractureMgr:processQueue(self.physics, self.grid, ml_manager)
    for _, v in ipairs(fractured) do
        -- Add visual particles
        self:addVisualParticle(v.x + C.VOXEL_SIZE/2, v.y + C.VOXEL_SIZE/2,
            {0.8, 0.5, 0.2}, 4, (math.random()-0.5)*200, (math.random()-0.5)*200, 0.8)
    end

    -- Add debris
    self:addDebris(new_debris)

    -- Update debris physics
    local gravity = C.PHYS_GRAVITY
    for i = #self.debris, 1, -1 do
        local d = self.debris[i]
        d.vy = d.vy + gravity * dt
        d.x = d.x + d.vx * dt
        d.y = d.y + d.vy * dt
        d.rotation = d.rotation + d.omega * dt
        d.age = d.age + dt
        d.alpha = math.max(0, 1 - d.age / d.lifetime)

        if d.age >= d.lifetime then
            table.remove(self.debris, i)
        elseif d.y > C.WORLD_H + 100 then
            table.remove(self.debris, i)
        end
    end

    -- Update visual particles
    for i = #self.particles, 1, -1 do
        local p = self.particles[i]
        p.x = p.x + p.vx * dt
        p.y = p.y + p.vy * dt
        p.vy = p.vy + gravity * 0.3 * dt
        p.age = p.age + dt
        p.alpha = math.max(0, 1 - p.age / p.lifetime)
        if p.age >= p.lifetime then
            table.remove(self.particles, i)
        end
    end
end

function World:draw(cam_x, cam_y, cam_zoom)
    -- Draw objects
    for _, obj in ipairs(self.objects) do
        obj:draw(cam_x, cam_y, cam_zoom)
    end

    -- Draw debris
    for _, d in ipairs(self.debris) do
        local sx = (d.x - cam_x) * cam_zoom
        local sy = (d.y - cam_y) * cam_zoom
        local sw = d.w * cam_zoom
        local sh = d.h * cam_zoom
        local mat = require("src.core.Material").get(d.material)
        love.graphics.setColor(mat.color[1], mat.color[2], mat.color[3], d.alpha)
        love.graphics.push()
        love.graphics.translate(sx + sw/2, sy + sh/2)
        love.graphics.rotate(d.rotation)
        love.graphics.rectangle("fill", -sw/2, -sh/2, sw, sh)
        love.graphics.pop()
    end

    -- Draw particles
    for _, p in ipairs(self.particles) do
        local sx = (p.x - cam_x) * cam_zoom
        local sy = (p.y - cam_y) * cam_zoom
        love.graphics.setColor(p.color[1], p.color[2], p.color[3], p.alpha)
        love.graphics.circle("fill", sx, sy, p.size * cam_zoom)
    end
    love.graphics.setColor(1, 1, 1, 1)
end

function World:clear()
    for _, obj in ipairs(self.objects) do
        obj:destroy()
    end
    self.objects = {}
    self.grid:clear()
    self.debris = {}
    self.particles = {}
    self.fractureMgr:clearQueue()
    self.object_count = 0
end

function World:pause() self.paused = true end
function World:resume() self.paused = false end
function World:isPaused() return self.paused end

return World