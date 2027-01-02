--!strict


local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local OthersAway = {}

local NEAR = 60
local EVERY = 0.2

local link: RBXScriptConnection? = nil
local was: { [any]: number } = {}
local undo: { () -> () } = {}
local looked: { [Model]: number } = {}
local back = 0

local function Hide(character: Model)
	for _, d in character:GetDescendants() do
		local thing = d :: any
		if d:IsA("BasePart") or d:IsA("Decal") then
			was[d] = was[d] or thing.LocalTransparencyModifier
			thing.LocalTransparencyModifier = 1 + (was[d] - 1) * back
		elseif d:IsA("BillboardGui") and d.MaxDistance > 0.02 then
			local far = d.MaxDistance
			d.MaxDistance = 0.01
			table.insert(undo, function() d.MaxDistance = far end)
		elseif d:IsA("Highlight") and d.Enabled or d:IsA("ParticleEmitter") and d.Enabled then
			thing.Enabled = false
			table.insert(undo, function() thing.Enabled = true end)
		elseif d:IsA("ForceField") and d.Visible then
			d.Visible = false
			table.insert(undo, function() d.Visible = true end)
		end
	end
end

function OthersAway.Stop()
	if not link then return end
	link:Disconnect()
	link = nil
	for part, before in was do part.LocalTransparencyModifier = before end
	for i = #undo, 1, -1 do undo[i]() end
	table.clear(was)
	table.clear(undo)
	table.clear(looked)
end


function OthersAway.Start(at: Vector3)
	OthersAway.Stop()
	back = 0
	local function Look()
		local now = os.clock()
		for _, other in Players:GetPlayers() do
			local character = other.Character
			if other == Players.LocalPlayer or not character or now - (looked[character] or 0) < EVERY then continue end
			if not looked[character] and (character:GetPivot().Position - at).Magnitude > NEAR then continue end
			looked[character] = now
			Hide(character)
		end
	end
	link = RunService.PreRender:Connect(Look)
	Look()
end


function OthersAway.Show(share: number)
	back = share
	for part, before in was do part.LocalTransparencyModifier = 1 + (before - 1) * share end
end

return OthersAway
