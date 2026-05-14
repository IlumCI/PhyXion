-- objects/ObjectFactory.lua — Pre-built structures

local Object = require("src.objects.Object")

local ObjectFactory = {}

function ObjectFactory.tower(x, y, material, height)
    height = height or 5
    local obj = Object.new(x, y, material, 3, height)
    return obj
end

function ObjectFactory.wall(x, y, material, length, height)
    length = length or 8
    height = height or 3
    local obj = Object.new(x, y, material, length, height)
    return obj
end

function ObjectFactory.bridge(x, y, material, length)
    length = length or 10
    local obj = Object.new(x, y, material, length, 2)
    return obj
end

function ObjectFactory.cube(x, y, material, size)
    size = size or 5
    local obj = Object.new(x, y, material, size, size)
    return obj
end

function ObjectFactory.pyramid(x, y, material, base_size)
    -- Pyramid: base_size wide, ~base_size/2 tall, but Object is rectangular
    -- Just make a big square pyramid base
    base_size = base_size or 8
    local obj = Object.new(x, y, material, base_size, math.floor(base_size * 0.7))
    return obj
end

function ObjectFactory.house(x, y, material_wall, material_roof)
    material_roof = material_roof or "wood"
    -- Wall
    local wall = Object.new(x, y, material_wall, 8, 5)
    return wall
end

return ObjectFactory