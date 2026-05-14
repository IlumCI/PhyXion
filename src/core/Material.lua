-- core/Material.lua — Material definitions + voxel creation helpers

local C = require("src.consts")
local Material = {}

function Material.get(name)
    return C.MATERIALS[name] or C.MATERIALS.wood
end

function Material.getByIndex(idx)
    local key = C.MATERIAL_ORDER[idx]
    return key and C.MATERIALS[key] or C.MATERIALS.wood
end

function Material.getIndex(name)
    for i, k in ipairs(C.MATERIAL_ORDER) do
        if k == name then return i end
    end
    return 1
end

function Material.stressColor(stress)
    if stress < 0.33 then
        -- green → yellow
        local t = stress / 0.33
        return 0.3 + t * 0.7, 0.7 - t * 0.2, 0.2
    elseif stress < 0.66 then
        -- yellow → orange
        local t = (stress - 0.33) / 0.33
        return 1.0, 0.5 - t * 0.3, 0.0
    else
        -- orange → red
        local t = (stress - 0.66) / 0.34
        return 1.0, 0.2 * (1-t), 0.1 * (1-t)
    end
end

function Material.oneHotIndex(name)
    local oneHot = {}
    for i, k in ipairs(C.MATERIAL_ORDER) do
        oneHot[i] = (k == name) and 1.0 or 0.0
    end
    return oneHot
end

return Material