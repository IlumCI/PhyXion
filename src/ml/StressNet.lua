-- ml/StressNet.lua — ML stress prediction
-- Input: flattened voxel features → Output: stress value per voxel

local C = require("src.consts")
local NN = require("src.ml.NeuralNetwork")
local Material = require("src.core.Material")

local StressNet = {}
StressNet.__index = StressNet

function StressNet.new(voxel_feature_count)
    local self = setmetatable({}, StressNet)
    self.input_size = voxel_feature_count  -- e.g. 6: mat_type(6) + stress + neighbor_count + x + y
    self.nn = NN.new(self.input_size, {
        C.ML.stress_hidden1,
        C.ML.stress_hidden2,
    }, 1, {activation = "tanh", learningRate = C.ML.stress_learning_rate})
    self.samples = {}
    self.name = "StressNet"
    return self
end

function StressNet:extractFeatures(voxel, object, force_x, force_y)
    -- One-hot material
    local onehot = Material.oneHotIndex(voxel.material)
    local cx = voxel.x / C.WORLD_W
    local cy = voxel.y / C.WORLD_H
    local force_mag = math.sqrt(force_x*force_x + force_y*force_y) / 3000
    local force_angle = math.atan2(force_y, force_x) / math.pi

    local features = {}
    for i = 1, #C.MATERIAL_ORDER do table.insert(features, onehot[i] or 0) end
    table.insert(features, voxel.stress or 0)
    table.insert(features, cx)
    table.insert(features, cy)
    table.insert(features, force_mag)
    table.insert(features, force_angle)
    return features
end

function StressNet:addSample(input_features, stress_value)
    table.insert(self.samples, {
        inputs = input_features,
        targets = {stress_value}
    })
    if #self.samples > C.ML.max_buffer then
        table.remove(self.samples, 1)
    end
end

function StressNet:predict(voxel, object, force_x, force_y)
    local features = self:extractFeatures(voxel, object, force_x, force_y)
    local output = self.nn:forward(features)
    return math.max(0, math.min(1, output[1]))
end

function StressNet:predictAll(object, force_x, force_y)
    local results = {}
    for row = 0, object.grid_h - 1 do
        for col = 0, object.grid_w - 1 do
            local v = object.voxels[row] and object.voxels[row][col]
            if v and v.state == "intact" then
                local stress = self:predict(v, object, force_x, force_y)
                results[v] = stress
            end
        end
    end
    return results
end

function StressNet:train()
    if #self.samples < C.ML.train_min_samples then
        return 0
    end
    local loss = self.nn:train(self.samples, C.ML.epochs_per_train, false)
    return loss
end

function StressNet:serialize()
    return self.nn:serialize()
end

function StressNet.deserialize(data)
    local net = setmetatable({}, StressNet)
    net.nn = NN.deserialize(data)
    net.samples = {}
    net.name = "StressNet"
    return net
end

function StressNet:sampleCount()
    return #self.samples
end

return StressNet