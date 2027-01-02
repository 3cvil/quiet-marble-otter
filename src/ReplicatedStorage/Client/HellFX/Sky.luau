--!strict


local Lighting = game:GetService("Lighting")

local Make = require(script.Parent.Make)
local Plan = require(script.Parent.Plan)

local Sky = {}
Sky.__index = Sky

local rgb = Color3.fromRGB
local BOX = { Up = 113791960390783, Bk = 116859101611800, Dn = 122665551561528, Ft = 120594113751513, Lf = 85647404568198, Rt = 101400733885568 }
local CLOUD, LIT = rgb(170, 28, 14), rgb(255, 84, 44)
local COVER, THICK = 0.68, 0.85
local WIND = Vector3.new(26, 0, 11)
local FLASH_UP = 470

function Sky.new(parent: Instance, budget: Plan.Budget)
	local self = setmetatable({ Since = 1, On = false, Alone = true }, Sky)
	self.Box = Make.New("Sky", { Name = "Hell", CelestialBodiesShown = false, StarCount = 0 })
	for side, id in BOX do (self.Box :: any)["Skybox" .. side] = "rbxassetid://" .. id end
	self.Clouds = Make.New("Clouds", { Name = "HellClouds", Cover = COVER, Density = THICK, Color = CLOUD })
	self.Hub = Make.Part("Flash", Vector3.one, parent)
	local a, b = Make.New("Attachment", {}, self.Hub), Make.New("Attachment", {}, self.Hub)
	self.Ends = { a, b }
	self.Glow = Make.Flat(self.Hub, a, b, Make.SOFT, rgb(255, 66, 26), 1, 1, 0)
	if budget.Forks then self.Fork = Make.Flat(self.Hub, a, b, Make.FORK, rgb(255, 150, 110), 1, 2, 0) end
	self:Show(true)
	return self
end

function Sky.Show(self: any, on: boolean)
	if on == self.On then return end
	self.On = on
	if on then
		self.City = Lighting:FindFirstChildOfClass("Sky")
		if self.City then self.City.Parent = nil end
		self.Wind, workspace.GlobalWind = workspace.GlobalWind, WIND
		self.Box.Parent, self.Clouds.Parent = Lighting, workspace.Terrain
	else
		self.Box.Parent, self.Clouds.Parent = nil, nil
		workspace.GlobalWind = self.Wind
		if self.City then self.City.Parent = Lighting end
	end
end


function Sky.Step(self: any, t: number, dt: number, eye: Vector3, dim: number): Plan.Flash?
	self.Since += dt
	if self.Since < 1 / 30 then return self.Flash end
	self.Since = 0

	self.Looked = (self.Looked or 0) + 1
	if self.Looked >= 6 then
		self.Looked = 0
		local alone = true
		for _, other in workspace.Terrain:GetChildren() do
			if other ~= self.Clouds and other:IsA("Clouds") and other.Enabled then alone = false end
		end
		self.Alone, self.Clouds.Enabled = alone, alone

		local shown = Lighting:FindFirstChildOfClass("Sky")
		if alone and self.On and shown ~= self.Box then
			if shown then self.City, shown.Parent = shown, nil end
			self.Box.Parent = Lighting
		end
	end
	local flash = if self.Alone then Plan.Flash(t) else nil
	self.Flash = flash
	local level = if flash then flash.Level else 0
	if level > 0 or self.Bright then
		self.Bright = level > 0
		self.Clouds.Color = CLOUD:Lerp(LIT, 0.22 * level * dim)
	end
	self.Glow.Enabled = level > 0.01
	if self.Fork then self.Fork.Enabled = level > 0.35 end
	if not flash then return nil end
	if self.Last ~= flash.Index then
		self.Last = flash.Index
		local at = CFrame.new(eye.X + math.cos(flash.Angle) * flash.Far, FLASH_UP, eye.Z + math.sin(flash.Angle) * flash.Far) * CFrame.Angles(0, math.rad(flash.Turn), 0)
		self.Ends[1].WorldCFrame, self.Ends[2].WorldCFrame = at * CFrame.new(-flash.Size / 2, 0, 0) * CFrame.Angles(math.pi / 2, 0, 0), at * CFrame.new(flash.Size / 2, 0, 0) * CFrame.Angles(math.pi / 2, 0, 0)
		self.Glow.Width0, self.Glow.Width1 = flash.Size, flash.Size
		if self.Fork then self.Fork.Width0, self.Fork.Width1 = flash.Size * 0.8, flash.Size * 0.8 end
	end
	self.Glow.Brightness, self.Glow.Transparency = 1.4 * dim, NumberSequence.new(1 - level)
	if self.Fork then self.Fork.Transparency = NumberSequence.new(1 - 0.6 * math.max(level - 0.35, 0)) end
	return flash
end

function Sky.Destroy(self: any)
	self:Show(false)
	self.Box:Destroy()
	self.Clouds:Destroy()
end

return Sky
