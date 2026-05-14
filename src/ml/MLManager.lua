-- ml/MLManager.lua — Owns all ML subsystems, trains on simulation data, prediction interface

local C = require("src.consts")
local Serializer = require("lib.Serializer")

local MLManager = {}
MLManager.__index = MLManager

function MLManager.new()
    local self = setmetatable({}, MLManager)

    self.stressNet = require("src.ml.StressNet").new(11)
    self.fractureNet = require("src.ml.FractureNet").new()
    self.debrisNet = require("src.ml.DebrisNet").new()

    self.frame_count = 0
    self.training_interval = C.ML.train_interval
    self.last_train_loss = {stress=0, fracture=0, debris=0}
    self.loaded = self:load()
    self.status = self.loaded and "LOADED" or "TRAINING"

    return self
end

function MLManager:load()
    local path = love.filesystem.getSaveDirectory() and
        (love.filesystem.getSaveDirectory() .. "/ml_weights.json") or nil
    if not path then return false end
    -- Try app data path
    local success, err = pcall(function()
        local data = Serializer.loadJSON(path)
        if data then
            self.stressNet = require("src.ml.StressNet").deserialize(data.stress)
            self.fractureNet = require("src.ml.FractureNet").deserialize(data.fracture)
            self.debrisNet = require("src.ml.DebrisNet").deserialize(data.debris)
        end
    end)
    return success
end

function MLManager:save()
    local save_dir = love.filesystem.getSaveDirectory() or "."
    local path = save_dir .. "/ml_weights.json"
    local data = {
        stress = self.stressNet:serialize(),
        fracture = self.fractureNet:serialize(),
        debris = self.debrisNet:serialize(),
    }
    pcall(function() Serializer.saveJSON(path, data) end)
end

-- Public prediction API (called by game systems)

function MLManager:predictFracture(voxel, stress)
    -- Predict if a voxel should fracture given its current stress
    return self.fractureNet:predict(voxel, {}, 0)
end

function MLManager:predictDebrisTrajectory(voxel, fx, fy)
    -- ML-predicted velocity for debris
    return self.debrisNet:predict(voxel, fx, fy)
end

function MLManager:predictStress(voxel, object, force_x, force_y)
    return self.stressNet:predict(voxel, object, force_x, force_y)
end

-- Training hooks (called from game systems when events occur)

function MLManager:onStressSample(voxel, object, force_x, force_y, actual_stress)
    local features = self.stressNet:extractFeatures(voxel, object, force_x, force_y)
    self.stressNet:addSample(features, actual_stress)
end

function MLManager:onFractureSample(voxel, neighbors, force_mag, fractured)
    self.fractureNet:addSample(voxel, neighbors, force_mag, fractured)
end

function MLManager:onDebrisSample(voxel, fx, fy, actual_vx, actual_vy)
    self.debrisNet:addSample(voxel, fx, fy, actual_vx, actual_vy)
end

-- Periodic training
function MLManager:update(dt)
    self.frame_count = self.frame_count + 1
    if self.frame_count % self.training_interval == 0 then
        self:train()
    end
end

function MLManager:train()
    if self.status == "LOADED" and self.stressNet:sampleCount() < 50 then
        return  -- No new training needed yet
    end

    local s_loss = self.stressNet:train()
    local f_loss = self.fractureNet:train()
    local d_loss = self.debrisNet:train()

    self.last_train_loss = {stress = s_loss, fracture = f_loss, debris = d_loss}
    self.status = "TRAINING"

    if self.frame_count % (self.training_interval * 10) == 0 then
        self:save()
        self.status = "SAVED"
    end

    -- Status cycling for HUD
    if self.status == "SAVED" then
        self.status = "ACTIVE"
    end
end

function MLManager:getStatus()
    local s = self.status
    local counts = {
        stress = self.stressNet:sampleCount(),
        fracture = self.fractureNet:sampleCount(),
        debris = self.debrisNet:sampleCount(),
    }
    return s, counts
end

function MLManager:reset()
    self.stressNet = require("src.ml.StressNet").new(11)
    self.fractureNet = require("src.ml.FractureNet").new()
    self.debrisNet = require("src.ml.DebrisNet").new()
    self.frame_count = 0
    self.status = "TRAINING"
end

return MLManager