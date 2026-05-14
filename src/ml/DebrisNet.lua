-- ml/DebrisNet.lua — ML debris trajectory prediction
-- Input: voxel pos, material, force → Output: velocity (vx, vy)

local C = require("src.consts")
local NN = require("src.ml.NeuralNetwork")
local Material = require("src.core.Material")

local DebrisNet = {}
DebrisNet.__index = DebrisNet

function DebrisNet.new()
    local self = setmetatable({}, DebrisNet)
    -- Input: x(1) + y(1) + mat(6) + force_x(1) + force_y(1) + force_mag(1) + depth(1) = 12
    self.input_size = 12
    self.nn = NN.new(self.input_size, {C.ML.debris_hidden, 6}, 2,
        {activation = "tanh", learningRate = C.ML.debris_learning_rate})
    self.samples = {}
    self.name = "DebrisNet"
    return self
end

function DebrisNet:extractFeatures(voxel, force_x, force_y)
    local mat_idx = 0
    for i, k in ipairs(C.MATERIAL_ORDER) do
        if k == voxel.material then mat_idx = i break end
    end

    local force_mag = math.sqrt(force_x*force_x + force_y*force_y)
    local force_nx = force_mag > 0 and force_x / force_mag or 0
    local force_ny = force_mag > 0 and force_y / force_mag or 0

    local features = {}
    table.insert(features, voxel.x / C.WORLD_W)
    table.insert(features, voxel.y / C.WORLD_H)
    for i = 1, #C.MATERIAL_ORDER do
        table.insert(features, i == mat_idx and 1.0 or 0.0)
    end
    table.insert(features, force_nx)
    table.insert(features, force_ny)
    table.insert(features, math.min(1.0, force_mag / 5000))
    table.insert(features, (voxel.depth or 0) / 3)

    return features
end

function DebrisNet:addSample(voxel, force_x, force_y, actual_vx, actual_vy)
    local features = self:extractFeatures(voxel, force_x, force_y)
    -- Normalize velocity to reasonable range
    local max_v = 3000
    table.insert(self.samples, {
        inputs = features,
        targets = {
            math.max(-1, math.min(1, actual_vx / max_v)),
            math.max(-1, math.min(1, actual_vy / max_v))
        }
    })
    if #self.samples > C.ML.max_buffer then
        table.remove(self.samples, 1)
    end
end

function DebrisNet:predict(voxel, force_x, force_y)
    local features = self:extractFeatures(voxel, force_x, force_y)
    local out = self.nn:forward(features)
    local max_v = 3000
    return out[1] * max_v, out[2] * max_v
end

function DebrisNet:train()
    if #self.samples < C.ML.train_min_samples then
        return 0
    end
    local loss = self.nn:train(self.samples, C.ML.epochs_per_train, false)
    return loss
end

function DebrisNet:serialize()
    return self.nn:serialize()
end

function DebrisNet.deserialize(data)
    local net = setmetatable({}, DebrisNet)
    net.nn = NN.deserialize(data)
    net.samples = {}
    net.name = "DebrisNet"
    return net
end

function DebrisNet:sampleCount()
    return #self.samples
end

return DebrisNet