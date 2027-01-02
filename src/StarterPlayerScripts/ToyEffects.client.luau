--!strict


local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Client = ReplicatedStorage:WaitForChild("Client")
local Effects = require(Client:WaitForChild("Effects"))
local Blast = require(Client:WaitForChild("Blast"))
local Wreckage = require(Client:WaitForChild("Wreckage"))
local remote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("ToyFX") :: RemoteEvent

Wreckage.Start()

local loaded: { [string]: any } = {}
local function Draw(name: string): any
	if not loaded[name] then loaded[name] = require(Client:WaitForChild("ToyFX"):WaitForChild(name)) end
	return loaded[name]
end


local SHOWS: { [string]: (...any) -> () } = {
	Flight = function(...) Draw("Rocket").Fly(...) end,
	Landed = function(id) Draw("Rocket").Land(id) end,
	Bang = function(at, look, map)
		Wreckage.Bang(at, map)
		Blast.Play(at, look, if look == "Bomb" then { Burns = 12 } else nil)
	end,
	Burnt = function(...) Draw("Burnt").Smoke(...) end,
	Bolt = function(...) Draw("Bolt").Strike(...) end,
	Swing = function(...) Draw("Slap").Swing(...) end,
	Slapped = function(...)
		Wreckage.Bang((select(2, ...)), "Slap")
		Draw("Slap").Hit(...)
	end,
	Strike = function(...) Draw("Jets").Call(...) end,
	StrikeOff = function() Draw("Jets").Stop() end,
	Laser = function(...) Draw("Laser").Start(...) end,
	LaserAt = function(at)
		Wreckage.Bang(at, "Laser")
		Draw("Laser").Move(at)
	end,
	LaserOff = function() Draw("Laser").Stop() end,
	Nuke = function(...)
		Draw("Sick").Start()
		Draw("Nuke").Count(...)
	end,
	NukeOff = function(home) Draw("Nuke").Off(home) end,
	TankHit = function(model, at, hard)
		if not hard then Wreckage.Bang(at, "Ram") end
		Draw("Tank").Hit(model, at, hard)
	end,
}

local tanks = workspace:WaitForChild("ToyTanks")
local function Tank(model: Instance)
	if model:IsA("Model") then task.spawn(function() Draw("Tank").Add(model) end) end
end
tanks.ChildAdded:Connect(Tank)
for _, model in tanks:GetChildren() do Tank(model) end


for _, tag in { "Gear", "GearLook" } do
	local function Look(body: Instance)
		if body:IsA("Model") then task.spawn(function() Draw("GearLook").Add(body, tag) end) end
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(Look)
	for _, body in CollectionService:GetTagged(tag) do Look(body) end
end


local function Watch(player: Player)
	local function Body(character: Model)
		local function Held(tool: Instance)
			if not tool:IsA("Tool") or tool:GetAttribute("Toy") == nil then return end
			tool:WaitForChild("Handle", 5)
			if tool.Parent == character and not Effects.Replaying() then Draw("Glow").Hold(tool) end
		end
		character.ChildAdded:Connect(Held)
		for _, tool in character:GetChildren() do task.spawn(Held, tool) end
	end
	player.CharacterAdded:Connect(Body)
	if player.Character then Body(player.Character) end
end
local Players = game:GetService("Players")
Players.PlayerAdded:Connect(Watch)
for _, player in Players:GetPlayers() do Watch(player) end

remote.OnClientEvent:Connect(function(kind: any, ...)
	if Effects.Replaying() or type(kind) ~= "string" then return end
	local show = SHOWS[kind] or Draw("Gear")[kind]
	if type(show) ~= "function" then return end
	local ok, problem = pcall(show, ...)
	if not ok then warn("[ToyEffects]", kind, problem) end
end)
