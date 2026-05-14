-- PhyX: Physics Sandbox for LÖVE2D
-- conf.lua — Window and module configuration

function love.conf(t)
    t.window.title = "PhyX"
    t.window.width = 1080
    t.window.height = 1920
    t.window.resizable = true
    t.window.fullscreen = false
    t.window.vsync = true
    t.window.minwidth = 540
    t.window.minheight = 960
    t.window.highdpi = true
    t.modules.physics = true
    t.modules.joystick = false
end