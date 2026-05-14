-- consts.lua — All magic numbers for PhyX

local C = {}

-- Display
C.WIDTH  = 1080
C.HEIGHT = 1920
C.CENTER_X = C.WIDTH / 2
C.CENTER_Y = C.HEIGHT / 2

-- World
C.WORLD_W      = 4000
C.WORLD_H      = 3000
C.WALL_THICK   = 50
C.GRID_SIZE    = 40          -- pixels between grid lines
C.GRID_COLOR   = {0.12, 0.23, 0.37}  -- #1E3A5F

-- Voxel
C.VOXEL_SIZE   = 8           -- pixels per voxel
C.DEFAULT_GRID = 5           -- default object size (NxN voxels)

-- Camera
C.CAM_MIN_ZOOM = 0.2
C.CAM_MAX_ZOOM = 3.0
C.CAM_DEFAULT_ZOOM = 0.7
C.CAM_PAN_SPEED  = 800

-- Physics
C.PHYS_GRAVITY   = 980       -- pixels/s² downward
C.PHYS_DT        = 1/120    -- fixed timestep
C.PHYS_MAX_DT    = 1/30     -- cap for slow frames
C.PHYS_ITER      = 8        -- velocity iterations
C.POSITION_ITER  = 4        -- position iterations

-- Materials
C.MATERIALS = {
    wood = {
        name = "Wood",
        color = {0.65, 0.42, 0.22},
        glow = {0.45, 0.28, 0.12},
        density = 600,
        strength = 15,
        fracture_depth = 1,
        elasticity = 0.3,
        friction = 0.5,
        ml_weight = 1.0,
    },
    metal = {
        name = "Metal",
        color = {0.72, 0.72, 0.8},
        glow = {0.5, 0.5, 0.6},
        density = 1500,
        strength = 40,
        fracture_depth = 3,
        elasticity = 0.1,
        friction = 0.4,
        ml_weight = 2.0,
    },
    glass = {
        name = "Glass",
        color = {0.4, 0.82, 1.0},
        glow = {0.25, 0.6, 0.9},
        density = 400,
        strength = 5,
        fracture_depth = 1,
        elasticity = 0.05,
        friction = 0.2,
        ml_weight = 0.5,
    },
    rubber = {
        name = "Rubber",
        color = {0.22, 0.22, 0.22},
        glow = {0.15, 0.15, 0.15},
        density = 300,
        strength = 30,
        fracture_depth = 0,
        elasticity = 0.9,
        friction = 0.8,
        ml_weight = 1.5,
    },
    concrete = {
        name = "Concrete",
        color = {0.5, 0.5, 0.52},
        glow = {0.35, 0.35, 0.38},
        density = 1200,
        strength = 25,
        fracture_depth = 2,
        elasticity = 0.05,
        friction = 0.7,
        ml_weight = 1.2,
    },
    explosive = {
        name = "Explosive",
        color = {1.0, 0.22, 0.1},
        glow = {0.9, 0.1, 0.05},
        density = 500,
        strength = 1,
        fracture_depth = 0,
        elasticity = 0.0,
        friction = 0.3,
        ml_weight = 0.0,  -- instant detonation, no stress prediction
        explosive_power = 2000,
    },
}

C.MATERIAL_ORDER = {"wood", "metal", "glass", "rubber", "concrete", "explosive"}

-- Tools
C.TOOLS = {
    place  = {id = "place",  label = "PLACE"},
    delete = {id = "delete", label = "DEL"},
    push   = {id = "push",   label = "PUSH"},
    explode= {id = "explode",label = "BOOM"},
    grab   = {id = "grab",   label = "GRAB"},
}
C.TOOL_ORDER = {"place", "delete", "push", "explode", "grab"}

-- ML
C.ML = {
    stress_hidden1 = 64,
    stress_hidden2 = 32,
    fracture_hidden = 16,
    debris_hidden = 8,
    train_interval = 120,   -- frames between training
    train_min_samples = 100,
    max_buffer = 1000,
    stress_learning_rate = 0.01,
    fracture_learning_rate = 0.05,
    debris_learning_rate = 0.02,
    epochs_per_train = 50,
}

-- Forces
C.FORCE_SCALE   = 4.0       -- drag pixels → force multiplier
C.EXPLODE_RADIUS = 200
C.EXPLODE_POWER  = 3000

-- UI
C.TOOLBAR_W     = 100
C.TOOLBAR_ITEM_H = 90
C.HUD_H         = 60

-- Colors
C.COLORS = {
    BG           = {0.05, 0.07, 0.09},  -- #0D1117
    GRID         = {0.12, 0.23, 0.37},
    STRESS_LOW   = {0.0, 0.8, 0.3},
    STRESS_MED   = {1.0, 0.7, 0.0},
    STRESS_HIGH  = {1.0, 0.2, 0.1},
    UI_BG        = {0.08, 0.10, 0.14},
    UI_BORDER    = {0.2, 0.3, 0.45},
    SELECTED     = {0.0, 0.7, 1.0},
    DEBRIS       = {0.8, 0.5, 0.2},
}

-- Haptics (ms)
C.HAPTIC = {
    LIGHT   = 10,
    MEDIUM  = 25,
    HEAVY   = 50,
}

-- Font sizes
C.FONT_SIZE = {
    HUD   = 24,
    LABEL = 20,
    TITLE = 48,
}

-- Effects
C.PARTICLE_COUNT = 200
C.VIGNETTE_STRENGTH = 0.4

return C