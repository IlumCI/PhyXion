-- lib/Haptics.lua — Mobile vibration feedback
local C = require("src.consts")
local Haptics = { enabled = false }

function Haptics.init()
    local os = love.system.getOS()
    Haptics.enabled = (os == "Android" or os == "iOS")
end

function Haptics.press()   Haptics.vibrate(C.HAPTIC.LIGHT) end
function Haptics.success() Haptics.vibrate(C.HAPTIC.MEDIUM) end
function Haptics.warn()    Haptics.vibrate(C.HAPTIC.HEAVY) end
function Haptics.light()   Haptics.vibrate(C.HAPTIC.LIGHT) end
function Haptics.medium()  Haptics.vibrate(C.HAPTIC.MEDIUM) end
function Haptics.heavy()   Haptics.vibrate(C.HAPTIC.HEAVY) end

function Haptics.vibrate(duration)
    if not Haptics.enabled then return end
    love.system.vibrate(duration / 1000)
end

return Haptics