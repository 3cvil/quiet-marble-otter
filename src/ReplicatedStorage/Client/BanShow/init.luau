--!strict



local ContentProvider = game:GetService("ContentProvider")
local Lighting = game:GetService("Lighting")

local SkyOver = require(script.Parent.SkyOver)
local Film = require(script.Film)
local Kit = require(script.Kit)
local Plans = require(script.Plans)
local Sounds = require(script.Sounds)

local sea = { Stage = require(script.Deep.Stage) :: any, Air = require(script.Deep.Air) :: any, Cues = require(script.Deep.Cues) :: any }
local KINDS: { [string]: { Stage: any, Air: any, Cues: any } } = {
	Heaven = { Stage = require(script.Stage), Air = require(script.Air), Cues = Sounds.Cues },
	Zeus = { Stage = require(script.Zeus.Stage), Air = require(script.Zeus.Air), Cues = require(script.Zeus.Cues) },
	Sea = sea, Lake = sea,
}

local BanShow = { Plans = Plans }
BanShow.__index = BanShow

local function Box(name: string, up: number, back: number, down: number, front: number, left: number, right: number): Sky
	local sky = Instance.new("Sky")
	sky.Name = name
	sky.SkyboxUp, sky.SkyboxBk, sky.SkyboxDn = "rbxassetid://" .. up, "rbxassetid://" .. back, "rbxassetid://" .. down
	sky.SkyboxFt, sky.SkyboxLf, sky.SkyboxRt = "rbxassetid://" .. front, "rbxassetid://" .. left, "rbxassetid://" .. right
	sky.CelestialBodiesShown = false
	return sky
end
local boxes: { [string]: Sky } = {}
function BanShow.Boxes(): { [string]: Sky }
	if not boxes.Heaven then
		boxes.Heaven = Box("Heaven", 15670834206, 15670828196, 15670829373, 15670830476, 15670831662, 15670833256)
		boxes.Hell = Box("Hell", 113791960390783, 116859101611800, 122665551561528, 120594113751513, 85647404568198, 101400733885568)
		boxes.Storm = Box("Storm", 3030631241, 3030637176, 3030631606, 3030636397, 3030637524, 3030637746)
	end
	return boxes
end


function BanShow.new(folder: Instance, group: SoundGroup, low: boolean, mine: number)
	local kind = folder:GetAttribute("Kind") :: string
	local of = KINDS[kind]
	local self = setmetatable({ Folder = folder, Kind = kind, Of = of, Plan = Plans[kind], Boxes = BanShow.Boxes(), Mine = mine, Under = false, Wall = nil :: RaycastParams?, Turned = {} :: { [any]: CFrame } }, BanShow)
	self.Spot = folder:GetAttribute("Spot") :: CFrame
	self.Water = (folder:GetAttribute("Water") or self.Spot) :: CFrame
	self.Stage = of.Stage.new(workspace, self.Spot, low, self.Water)
	self.Sounds = Sounds.new(of.Cues, self.Stage.Anchor, group, self.Stage.Other)
	for _, model in folder:GetChildren() do
		if model:IsA("Model") then self.Stage:Take(model) end
	end
	self.Late = folder.ChildAdded:Connect(function(model)
		if model:IsA("Model") and model:WaitForChild("Torso", 5) then self.Stage:Take(model) end
	end)
	task.spawn(function()
		local all: { any } = { self.Stage.Folder }
		for _, box in if kind == "Heaven" then { self.Boxes.Heaven, self.Boxes.Hell } else { self.Boxes.Storm } do table.insert(all, box) end
		for _, picture in of.Stage.Pictures do table.insert(all, Kit.Make("ImageLabel", { Image = picture })) end
		for _, sound in self.Sounds.Playing do table.insert(all, sound) end
		pcall(ContentProvider.PreloadAsync, ContentProvider, all, function(id: string, status: Enum.AssetFetchStatus)
			if status == Enum.AssetFetchStatus.Success then Kit.Got[id] = true end
		end)
	end)
	return self
end


function BanShow.Me(self: any): any
	for _, body in self.Stage.Bodies do
		if body.UserId == self.Mine and body.Model.Parent then return body end
	end
	return nil
end

function BanShow.Draw(self: any, t: number, camera: CFrame)
	local count = math.max(#self.Stage.Bodies, 1)
	local under = if self.Under then 1 else 0
	local look, share, box, quiet = self.Of.Air.At(t, count, under)
	SkyOver.Put(look, share, if box then self.Boxes[box] else nil, quiet)
	local me = self:Me()
	self.Stage:Draw(t, camera, under, if me then me.Torso else nil)
	self.Sounds:Update(t)
end



function BanShow.View(self: any, t: number, own: CFrame, fov: number): (CFrame?, number, number, Color3, number)
	local me = self:Me()
	if not me then return nil, fov, 0, Color3.new(), 99 end
	local spot: CFrame, water: CFrame = me.Spot or self.Spot, self.Water
	if self.Plan.Across then
		local across = CFrame.new(self.Plan.Across(me.Index, math.clamp(#self.Stage.Bodies, 1, self.Plan.MOST)), 0, 0)
		spot, water = spot * across, water * across
	end
	local shift = if self.Kind == "Zeus" then self.Plan.StrikeAt(me.Index) - self.Plan.StrikeAt(1) else 0
	self.Wall = self.Wall or Kit.GroundRays(self.Stage.Folder)
	if self.Kind == "Zeus" then
		local shot = Film.Shot("Zeus", t, shift)
		self.Turned[shot] = self.Turned[shot] or Film.Open(shot, spot, self.Wall)
		spot = self.Turned[shot]
	end
	local view, wide, under, through = Film.At(self.Kind, t, shift, { Own = own, Fov = fov, Home = me.Home or spot, Spot = spot, Water = water, Body = me.Torso.CFrame })
	self.Under = under
	if not through then
		view = Film.Clear(view, me.Torso.CFrame.Position, self.Wall)
	end
	local veil, colour = Film.Veil(self.Kind, t)
	local wet = 99
	for _, one in self.Plan.Breaks or {} do
		if t >= one.At then wet = t - one.At end
	end
	return view, wide, veil, colour, if under then 99 else wet
end

function BanShow.Destroy(self: any)
	self.Late:Disconnect()
	self.Stage:Destroy()
	self.Sounds:Destroy()
	SkyOver.Clear()
	for _, sky in self.Boxes do
		if sky.Parent == Lighting then sky.Parent = nil end
	end
end

return BanShow
