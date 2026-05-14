-- core/PhysicsWorld.lua — LÖVE2D Box2D wrapper
local C = require("src.consts")

local PhysicsWorld = {}
PhysicsWorld.__index = PhysicsWorld

function PhysicsWorld.new()
    local self = setmetatable({}, PhysicsWorld)
    self.world = love.physics.newWorld(0, C.PHYS_GRAVITY, true)
    self.world:setVelocityIterations(C.PHYS_ITER)
    self.world:setPositionIterations(C.POSITION_ITER)
    self.dt_accumulator = 0
    self.fixed_dt = C.PHYS_DT
    self.bodies = {}
    self.joints = {}
    self.walls = {}
    self:createBoundaries()
    return self
end

function PhysicsWorld:createBoundaries()
    local W, H = C.WORLD_W, C.WORLD_H
    local T = C.WALL_THICK

    local wall_defs = {
        {x = W/2, y = -T/2,  w = W + T*2, h = T},  -- top
        {x = W/2, y = H+T/2, w = W + T*2, h = T},  -- bottom
        {x = -T/2, y = H/2,  w = T, h = H + T*2}, -- left
        {x = W+T/2, y = H/2, w = T, h = H + T*2}, -- right
    }

    for _, w in ipairs(wall_defs) do
        local body = love.physics.newBody(self.world, w.x, w.y, "static")
        local shape = love.physics.newRectangleShape(w.w, w.h)
        local fix = love.physics.newFixture(body, shape)
        fix:setFriction(0.3)
        table.insert(self.walls, {body = body, shape = shape, fixture = fix})
    end
end

function PhysicsWorld:createBody(btype, x, y, shape_type, ...)
    local body = love.physics.newBody(self.world, x, y, btype)
    local shape
    if shape_type == "rectangle" then
        shape = love.physics.newRectangleShape(...)
    elseif shape_type == "circle" then
        shape = love.physics.newCircleShape(...)
    end
    local fixture = love.physics.newFixture(body, shape)
    return body, shape, fixture
end

function PhysicsWorld:createVoxelBody(voxels, material)
    -- Create a single physics body for a group of voxels
    if #voxels == 0 then return nil end

    -- Compute center of mass
    local cx, cy = 0, 0
    local VS = C.VOXEL_SIZE
    for _, v in ipairs(voxels) do
        cx = cx + v.x
        cy = cy + v.y
    end
    cx = cx / #voxels + VS/2
    cy = cy / #voxels + VS/2

    local body = love.physics.newBody(self.world, cx, cy, "dynamic")
    body:setMass(material.density * #voxels * 0.001)
    body:setLinearDamping(0.1)
    body:setAngularDamping(0.1)

    local shape = love.physics.newCircleShape(VS * #voxels * 0.3)
    local fixture = love.physics.newFixture(body, shape)
    fixture:setFriction(material.friction)
    fixture:setRestitution(material.elasticity)
    fixture:setFilterData(1, 0xFFFF, 0)

    body.voxel_count = #voxels
    return body
end

function PhysicsWorld:update(dt)
    dt = math.min(dt, C.PHYS_MAX_DT)
    self.dt_accumulator = self.dt_accumulator + dt
    while self.dt_accumulator >= self.fixed_dt do
        self.world:update(self.fixed_dt)
        self.dt_accumulator = self.dt_accumulator - self.fixed_dt
    end
end

function PhysicsWorld:applyForce(body, fx, fy)
    body:applyForce(fx, fy)
end

function PhysicsWorld:applyImpulse(body, ix, iy)
    body:applyLinearImpulse(ix, iy)
end

function PhysicsWorld:raycast(x1, y1, x2, y2)
    local results = {}
    self.world:rayCast(x1, y1, x2, y2, function(fixture, x, y, nx, ny, fraction)
        table.insert(results, {fixture=fixture, x=x, y=y, nx=nx, ny=ny, fraction=fraction})
        return 1
    end)
    return results
end

function PhysicsWorld:queryPoint(x, y)
    local results = {}
    self.world:queryRectangleArea(x, y, 1, 1, function(fixture)
        table.insert(results, fixture)
    end)
    return results
end

function PhysicsWorld:destroyBody(body)
    if body and body:isValid() then
        body:destroy()
    end
end

function PhysicsWorld:clear()
    -- Remove all non-wall bodies
    for _, b in ipairs(self.bodies) do
        if b and b:isValid() then b:destroy() end
    end
    self.bodies = {}
    for _, j in ipairs(self.joints) do
        if j and j:isValid() then j:destroy() end
    end
    self.joints = {}
end

return PhysicsWorld