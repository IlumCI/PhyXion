-- ml/FractureNet.lua — ML fracture propagation prediction
-- Input: voxel features + neighbor stress → Output: fracture probability

local C = require("src.consts")
local NN = require("src.ml.NeuralNetwork")
local Material = require("src.core.Material")

local FractureNet = {}
FractureNet.__index = FractureNet

function FractureNet.new()
    local self = setmetatable({}, FractureNet)
    -- Input: voxel mat(6) + stress(1) + neighbor stress(4) + force mag(1) + depth(1) + max_depth(1)
    self.input_size = 14
    self.nn = NN.new(self.input_size, {C.ML.fracture_hidden, 8}, 1,
        {activation = "leaky_relu", learningRate = C.ML.fracture_learning_rate})
    self.samples = {}
    self.name = "FractureNet"
    return self
end

function FractureNet:extractFeatures(voxel, neighbors, force_mag)
    local mat_idx = 0
    for i, k in ipairs(C.MATERIAL_ORDER) do
        if k == voxel.material then mat_idx = i break end
    end

    local features = {}
    -- One-hot material
    for i = 1, #C.MATERIAL_ORDER do
        table.insert(features, i == mat_idx and 1.0 or 0.0)
    end
    -- Self stress
    table.insert(features, voxel.stress or 0)
    -- Neighbor stresses
    for i = 1, 4 do
        table.insert(features, neighbors[i] and (neighbors[i].stress or 0) or 0)
    end
    -- Force magnitude
    table.insert(features, math.min(1.0, force_mag / 3000))
    -- Depth / max_depth
    table.insert(features, (voxel.depth or 0) / 3)
    table.insert(features, (voxel.max_depth or 0) / 3)

    return features
end

function FractureNet:addSample(voxel, neighbors, force_mag, fractured)
    local features = self:extractFeatures(voxel, neighbors, force_mag)
    table.insert(self.samples, {
        inputs = features,
        targets = {fractured and 1.0 or 0.0}
    })
    if #self.samples > C.ML.max_buffer then
        table.remove(self.samples, 1)
    end
end

function FractureNet:predict(voxel, neighbors, force_mag)
    local features = self:extractFeatures(voxel, neighbors, force_mag)
    local out = self.nn:forward(features)
    return out[1] > 0.5
end

function FractureNet:predictProb(voxel, neighbors, force_mag)
    local features = self:extractFeatures(voxel, neighbors, force_mag)
    local out = self.nn:forward(features)
    return out[1]
end

function FractureNet:train()
    if #self.samples < C.ML.train_min_samples then
        return 0
    end
    local loss = self.nn:train(self.samples, C.ML.epochs_per_train, false)
    return loss
end

function FractureNet:serialize()
    return self.nn:serialize()
end

function FractureNet.deserialize(data)
    local net = setmetatable({}, FractureNet)
    net.nn = NN.deserialize(data)
    net.samples = {}
    net.name = "FractureNet"
    return net
end

function FractureNet:sampleCount()
    return #self.samples
end

return FractureNet