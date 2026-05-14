-- ml/NeuralNetwork.lua — Pure Lua MLP, no external deps
-- Xavier init, sigmoid/tanh/relu/leaky_relu, gradient descent training

local NeuralNetwork = {}
NeuralNetwork.__index = NeuralNetwork

local function sigmoid(x) return 1 / (1 + math.exp(-x)) end
local function dsigmoid(y) return y * (1 - y) end
local function tanh(x) return math.tanh(x) end
local function dtanh(y) return 1 - y * y end
local function relu(x) return math.max(0, x) end
local function drelu(x) return x > 0 and 1 or 0 end
local function leaky_relu(x) return x > 0 and x or 0.01 * x end
local function dleaky_relu(x) return x > 0 and 1 or 0.01 end

local function randomWeight(fan_in, fan_out)
    local limit = math.sqrt(6 / (fan_in + fan_out))
    return (math.random() * 2 - 1) * limit
end

function NeuralNetwork.new(input_size, hidden_sizes, output_size, opts)
    local self = setmetatable({}, NeuralNetwork)
    opts = opts or {}
    self.activation = opts.activation or "tanh"
    self.learningRate = opts.learningRate or 0.01
    self.layers = {}
    self.input_size = input_size

    local activations = {
        sigmoid = {f=sigmoid, d=dsigmoid},
        tanh    = {f=tanh,    d=dtanh},
        relu    = {f=relu,    d=drelu},
        leaky_relu = {f=leaky_relu, d=dleaky_relu},
    }
    self.act = activations[self.activation] or activations.tanh

    local sizes = {input_size, unpack(hidden_sizes or {16}), output_size}
    for i = 2, #sizes do
        local prev = sizes[i-1]
        local curr = sizes[i]
        local layer = { weights = {}, biases = {}, activations_in = {}, activations_out = {} }
        for r = 1, curr do
            layer.weights[r] = {}
            for c = 1, prev do
                layer.weights[r][c] = randomWeight(prev, curr)
            end
            layer.biases[r] = 0
        end
        self.layers[i-1] = layer
    end

    return self
end

function NeuralNetwork:forward(input)
    local prev_out = input
    for li, layer in ipairs(self.layers) do
        layer.activations_in = {}
        layer.activations_out = {}
        for neuron = 1, #layer.biases do
            local sum = layer.biases[neuron]
            for i = 1, #prev_out do
                sum = sum + layer.weights[neuron][i] * prev_out[i]
            end
            layer.activations_in[neuron] = sum
            layer.activations_out[neuron] = self.act.f(sum)
        end
        prev_out = layer.activations_out
    end
    return prev_out
end

function NeuralNetwork:train(dataset, epochs, verbose)
    epochs = epochs or 100
    local total_loss = 0
    for epoch = 1, epochs do
        local epoch_loss = 0
        for _, sample in ipairs(dataset) do
            local output = self:forward(sample.inputs)
            epoch_loss = epoch_loss + self:backprop(sample.inputs, output, sample.targets)
        end
        total_loss = total_loss + epoch_loss
        if verbose and epoch % 20 == 0 then
            print(string.format("  Epoch %d loss: %.6f", epoch, epoch_loss / #dataset))
        end
    end
    return total_loss / epochs
end

function NeuralNetwork:backprop(input, output, target)
    local delta_sum = 0
    local deltas = {}  -- deltas per layer

    -- Output layer delta
    local out_layer = self.layers[#self.layers]
    deltas[#self.layers] = {}
    for i = 1, #output do
        local err = target[i] - output[i]
        local deriv = self.act.d(output[i])
        deltas[#self.layers][i] = err * deriv
        delta_sum = delta_sum + math.abs(err)
    end

    -- Hidden layers (backward)
    for li = #self.layers - 1, 1, -1 do
        local layer = self.layers[li]
        local next_layer = self.layers[li + 1]
        deltas[li] = {}
        for i = 1, #layer.activations_out do
            local err = 0
            for j = 1, #next_layer.activations_out do
                err = err + next_layer.weights[j][i] * deltas[li + 1][j]
            end
            local deriv = self.act.d(layer.activations_out[i])
            deltas[li][i] = err * deriv
        end
    end

    -- Update weights
    for li, layer in ipairs(self.layers) do
        local prev_out
        if li == 1 then
            prev_out = input
        else
            prev_out = self.layers[li - 1].activations_out
        end
        for i = 1, #layer.biases do
            for j = 1, #prev_out do
                layer.weights[i][j] = layer.weights[i][j] + self.learningRate * deltas[li][i] * prev_out[j]
            end
            layer.biases[i] = layer.biases[i] + self.learningRate * deltas[li][i]
        end
    end

    return delta_sum
end

function NeuralNetwork:serialize()
    local state = {
        input_size = self.input_size,
        activation = self.activation,
        learningRate = self.learningRate,
        layer_configs = {},
        layers = {},
    }
    for li, layer in ipairs(self.layers) do
        state.layer_configs[li] = {#layer.weights[1], #layer.biases}
        state.layers[li] = {weights = {}, biases = {}}
        for r = 1, #layer.weights do
            state.layers[li].weights[r] = {}
            for c = 1, #layer.weights[r] do
                state.layers[li].weights[r][c] = layer.weights[r][c]
            end
        end
        for b = 1, #layer.biases do
            state.layers[li].biases[b] = layer.biases[b]
        end
    end
    return state
end

function NeuralNetwork.deserialize(state)
    local nn = NeuralNetwork.new(state.input_size, {}, state.layer_configs[#state.layer_configs][2], {
        activation = state.activation,
        learningRate = state.learningRate,
    })
    nn.layers = {}
    for li = 1, #state.layer_configs do
        local cfg = state.layer_configs[li]
        local layer = {weights = {}, biases = {}, activations_in = {}, activations_out = {}}
        for r = 1, cfg[2] do
            layer.weights[r] = {}
            for c = 1, cfg[1] do
                layer.weights[r][c] = state.layers[li].weights[r][c]
            end
        end
        for b = 1, cfg[2] do
            layer.biases[b] = state.layers[li].biases[b]
        end
        nn.layers[li] = layer
    end
    return nn
end

return NeuralNetwork