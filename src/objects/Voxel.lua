-- objects/Voxel.lua — Single voxel state

local C = require("src.consts")

local Voxel = {}
Voxel.__index = Voxel

function Voxel.new(x, y, material)
    local self = setmetatable({}, Voxel)
    self.x = x
    self.y = y
    self.w = C.VOXEL_SIZE
    self.h = C.VOXEL_SIZE
    self.material = material or "wood"
    self.state = "intact"  -- intact | fractured | removed
    self.stress = 0        -- 0..1
    self.id = nil           -- assigned by grid
    self.depth = 0          -- subdivision depth
    self.max_depth = 0
    self.neighbors = {}     -- references to adjacent voxels
    return self
end

function Voxel:addStress(amount)
    self.stress = math.min(1.0, self.stress + amount)
end

function Voxel:resetStress()
    self.stress = 0
end

function Voxel:isStressed()
    return self.stress > 0.1
end

function Voxel:getColor(mat)
    local m = mat or require("src.core.Material").get(self.material)
    if self.state == "fractured" then
        return m.color[1] * 0.6, m.color[2] * 0.6, m.color[3] * 0.6
    elseif self.state == "removed" then
        return 0, 0, 0, 0
    end
    return m.color[1], m.color[2], m.color[3]
end

return Voxel