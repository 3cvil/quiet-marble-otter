--!strict




local HellFX = {}
HellFX.__index = HellFX

local Air = require(script.Air)
local Far = require(script.Far)
local Ground = require(script.Ground)
local Plan = require(script.Plan)
local Sky = require(script.Sky)
local Sounds = require(script.Sounds)
local Surface = require(script.Surface)
local Water = require(script.Water)

HellFX.Plan = Plan


function HellFX.new(parent: Instance, low: boolean)
	local self = setmetatable({ On = true, Open = true, Floor = 0, Since = 1, Params = Surface.Rays() }, HellFX)
	local budget = if low then Plan.Low else Plan.Full
	self.Folder = Instance.new("Folder")
	self.Folder.Name = "HellFX"
	self.Sky = Sky.new(self.Folder, budget)
	self.Air = Air.new(self.Folder, budget)
	self.Ground = Ground.new(self.Folder, budget)
	self.Far = Far.new(self.Folder, budget)
	self.Water = Water.new(self.Folder, budget)
	self.Folder.Parent = parent
	self.Sounds = Sounds.new(workspace.Terrain)
	return self
end

function HellFX.Show(self: any, on: boolean)
	if on == self.On then return end
	self.On = on
	self.Sky:Show(on)
	self.Folder.Parent = if on then workspace else nil
	if not on then self.Sounds:Quiet() end
end


function HellFX.Step(self: any, t: number, dt: number, camera: CFrame, share: number, dim: number)
	if not self.On then return end
	local eye = camera.Position
	self.Since += dt
	if self.Since >= 0.4 then
		self.Since = 0
		self.Open = Surface.Outside(eye, self.Params)
		local under = workspace:Raycast(eye, Vector3.new(0, -60, 0), self.Params)
		self.Floor = if under then under.Position.Y else eye.Y - 8
	end
	local flash = self.Sky:Step(t, dt, eye, dim)
	self.Air:Step(t, dt, camera, self.Floor, self.Open, share, dim)
	self.Ground:Step(t, dt, eye, dim, Plan.Quake(t))
	self.Far:Step(t, dt, eye, dim)
	self.Water:Step(t, dt, camera, dim)
	self.Sounds:Step(t, dt, eye, self.Ground:Nearest(eye), self.Open, flash)
end

function HellFX.Destroy(self: any)
	self.Sky:Destroy()
	self.Ground:Destroy()
	self.Water:Destroy()
	self.Sounds:Destroy()
	self.Folder:Destroy()
end

return HellFX
