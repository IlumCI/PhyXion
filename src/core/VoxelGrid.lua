-- core/VoxelGrid.lua — 2D spatial grid for voxel management

local C = require("src.consts")

local VoxelGrid = {}
VoxelGrid.__index = VoxelGrid

function VoxelGrid.new(cell_size)
    local self = setmetatable({}, VoxelGrid)
    self.cell_size = cell_size or C.VOXEL_SIZE
    self.cells = {}  -- key: "cx,cy", val: {voxels...}
    self.all = {}    -- all voxels by id
    self.next_id = 1
    return self
end

function VoxelGrid:cellKey(cx, cy)
    return cx .. "," .. cy
end

function VoxelGrid:getCellCoords(x, y)
    return math.floor(x / self.cell_size), math.floor(y / self.cell_size)
end

function VoxelGrid:insert(voxel)
    local cx, cy = self:getCellCoords(voxel.x, voxel.y)
    local key = self:cellKey(cx, cy)
    if not self.cells[key] then self.cells[key] = {} end
    table.insert(self.cells[key], voxel)
    voxel.cell_key = key
    voxel.id = self.next_id
    self.next_id = self.next_id + 1
    self.all[voxel.id] = voxel
end

function VoxelGrid:remove(voxel)
    local key = voxel.cell_key
    if key and self.cells[key] then
        for i = #self.cells[key], 1, -1 do
            if self.cells[key][i] == voxel then
                table.remove(self.cells[key], i)
                break
            end
        end
    end
    if voxel.id then
        self.all[voxel.id] = nil
    end
end

function VoxelGrid:getNeighbors(voxel)
    -- Returns voxels adjacent in 4 directions
    local cx, cy = self:getCellCoords(voxel.x + C.VOXEL_SIZE/2, voxel.y + C.VOXEL_SIZE/2)
    local neighbors = {}
    local offsets = {{0,-1},{0,1},{-1,0},{1,0}}
    for _, off in ipairs(offsets) do
        local nkey = self:cellKey(cx + off[1], cy + off[2])
        local cell = self.cells[nkey]
        if cell then
            for _, v in ipairs(cell) do
                if v ~= voxel then
                    local dx = math.abs((v.x + C.VOXEL_SIZE/2) - (voxel.x + C.VOXEL_SIZE/2))
                    local dy = math.abs((v.y + C.VOXEL_SIZE/2) - (voxel.y + C.VOXEL_SIZE/2))
                    if dx <= C.VOXEL_SIZE + 1 and dy <= C.VOXEL_SIZE + 1 then
                        table.insert(neighbors, v)
                    end
                end
            end
        end
    end
    return neighbors
end

function VoxelGrid:queryRect(x, y, w, h)
    local results = {}
    local cx1, cy1 = self:getCellCoords(x, y)
    local cx2, cy2 = self:getCellCoords(x + w, y + h)
    for cx = cx1, cx2 do
        for cy = cy1, cy2 do
            local key = self:cellKey(cx, cy)
            local cell = self.cells[key]
            if cell then
                for _, v in ipairs(cell) do
                    if v.x < x + w and v.x + C.VOXEL_SIZE > x and
                       v.y < y + h and v.y + C.VOXEL_SIZE > y then
                        table.insert(results, v)
                    end
                end
            end
        end
    end
    return results
end

function VoxelGrid:queryPoint(x, y)
    local results = {}
    local cx, cy = self:getCellCoords(x, y)
    local key = self:cellKey(cx, cy)
    local cell = self.cells[key]
    if cell then
        for _, v in ipairs(cell) do
            if x >= v.x and x <= v.x + C.VOXEL_SIZE and
               y >= v.y and y <= v.y + C.VOXEL_SIZE then
                table.insert(results, v)
            end
        end
    end
    return results
end

function VoxelGrid:count()
    local n = 0
    for _, _ in pairs(self.all) do n = n + 1 end
    return n
end

function VoxelGrid:clear()
    self.cells = {}
    self.all = {}
end

return VoxelGrid