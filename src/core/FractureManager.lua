-- core/FractureManager.lua — Manages fracture propagation across voxel grids

local C = require("src.consts")
local Material = require("src.core.Material")

local FractureManager = {}
FractureManager.__index = FractureManager

function FractureManager.new()
    local self = setmetatable({}, FractureManager)
    self.fracture_queue = {}
    self.debris_queue = {}
    return self
end

function FractureManager:queueFracture(voxel, force_x, force_y, source)
    table.insert(self.fracture_queue, {
        voxel = voxel,
        force_x = force_x or 0,
        force_y = force_y or 0,
        source = source,
    })
end

function FractureManager:processQueue(physics, grid, ml_manager)
    local fractured = {}
    local new_debris = {}

    while #self.fracture_queue > 0 do
        local item = table.remove(self.fracture_queue)
        local voxel = item.voxel

        if voxel and voxel.state == "intact" then
            local mat = Material.get(voxel.material)
            local stress = voxel.stress or 0

            -- ML-assisted fracture check
            if ml_manager and mat.ml_weight > 0 then
                local should_fracture = ml_manager:predictFracture(voxel, stress)
                if not should_fracture then
                    goto continue
                end
            else
                -- Fallback: threshold-based
                if stress < mat.strength * 0.1 then
                    goto continue
                end
            end

            self:fractureVoxel(voxel, grid, physics, item.force_x, item.force_y, fractured, new_debris)
            ::continue::
        end
    end

    return fractured, new_debris
end

function FractureManager:fractureVoxel(voxel, grid, physics, fx, fy, fractured, new_debris)
    local mat = Material.get(voxel.material)

    voxel.state = "fractured"
    table.insert(fractured, voxel)

    -- Remove from grid
    grid:remove(voxel)

    -- Create debris
    if mat.fracture_depth == 0 then
        -- Atomic material — single debris particle
        local debris = self:createDebris(voxel, fx, fy, 1)
        table.insert(new_debris, debris)
    else
        -- Sub-voxels
        local sub_size = C.VOXEL_SIZE / 3
        for r = 0, 2 do
            for c = 0, 2 do
                local sub_vox = {
                    x = voxel.x + c * sub_size,
                    y = voxel.y + r * sub_size,
                    w = sub_size,
                    h = sub_size,
                    material = voxel.material,
                    state = "intact",
                    stress = 0,
                    parent_id = voxel.id,
                    depth = (voxel.depth or 0) + 1,
                    max_depth = mat.fracture_depth,
                }
                local debris = self:createDebris(sub_vox, fx, fy, 0.3)
                table.insert(new_debris, debris)
            end
        end
    end

    -- Propagate stress to neighbors
    local neighbors = grid:getNeighbors(voxel)
    local prop_force = math.sqrt(fx*fx + fy*fy) * 0.5
    for _, n in ipairs(neighbors) do
        if n.state == "intact" then
            n.stress = n.stress + (prop_force / 1000)
            if n.stress > mat.strength * 0.05 then
                -- Cascade: add to queue if stress is significant
                self:queueFracture(n, fx * 0.5, fy * 0.5, "cascade")
            end
        end
    end
end

function FractureManager:createDebris(vox, fx, fy, speed_frac)
    local speed = math.sqrt(fx*fx + fy*fy) * speed_frac
    local angle = math.atan2(fy, fx)
    local spread = (math.random() - 0.5) * math.pi * 0.8

    return {
        x = vox.x + (vox.w or C.VOXEL_SIZE) / 2,
        y = vox.y + (vox.h or C.VOXEL_SIZE) / 2,
        w = vox.w or C.VOXEL_SIZE,
        h = vox.h or C.VOXEL_SIZE,
        material = vox.material,
        vx = math.cos(angle + spread) * speed * (0.5 + math.random()),
        vy = math.sin(angle + spread) * speed * (0.5 + math.random()) - 200,
        rotation = 0,
        omega = (math.random() - 0.5) * 10,
        alpha = 1.0,
        lifetime = 2.0 + math.random() * 2,
        state = "active",
        depth = vox.depth or 0,
    }
end

function FractureManager:queueDebris(debris_item)
    table.insert(self.debris_queue, debris_item)
end

function FractureManager:getDebrisQueue()
    return self.debris_queue
end

function FractureManager:clearQueue()
    self.fracture_queue = {}
    self.debris_queue = {}
end

return FractureManager