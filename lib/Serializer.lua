-- lib/Serializer.lua — JSON save/load + ML model serialization

local Serializer = {}

function Serializer.saveJSON(path, data)
    local str = love.json.encode(data)
    local file = io.open(path, "w")
    if file then
        file:write(str)
        file:close()
        return true
    end
    return false
end

function Serializer.loadJSON(path)
    local file = io.open(path, "r")
    if not file then return nil end
    local content = file:read("*a")
    file:close()
    if content == "" then return nil end
    return love.json.decode(content)
end

function Serializer.serializeNN(nn)
    -- Serialize NeuralNetwork weights and structure
    local state = {
        layers = {},
        activation = nn.activation or "tanh",
        learningRate = nn.learningRate,
    }
    for i, layer in ipairs(nn.layers) do
        state.layers[i] = {
            weights = {},
            biases = {}
        }
        for r = 1, #layer.weights do
            state.layers[i].weights[r] = {}
            for c = 1, #layer.weights[r] do
                state.layers[i].weights[r][c] = layer.weights[r][c]
            end
        end
        for b = 1, #layer.biases do
            state.layers[i].biases[b] = layer.biases[b]
        end
    end
    return state
end

function Serializer.deserializeNN(state)
    local NN = require("src.ml.NeuralNetwork")
    local nn = NN.new()
    nn.activation = state.activation or "tanh"
    nn.learningRate = state.learningRate or 0.01
    nn.layers = {}
    for i, layerState in ipairs(state.layers) do
        local layer = { weights = {}, biases = {} }
        for r = 1, #layerState.weights do
            layer.weights[r] = {}
            for c = 1, #layerState.weights[r] do
                layer.weights[r][c] = layerState.weights[r][c]
            end
        end
        for b = 1, #layerState.biases do
            layer.biases[b] = layerState.biases[b]
        end
        nn.layers[i] = layer
    end
    return nn
end

function Serializer.getSavePath(filename)
    return love.filesystem.getSaveDirectory() .. "/" .. filename
end

return Serializer