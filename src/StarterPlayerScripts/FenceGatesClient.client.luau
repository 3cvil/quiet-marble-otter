

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FenceGate = require(ReplicatedStorage:WaitForChild("FenceGate"))

local swinging = {}
local watched = {}


local RATTLE = "rbxassetid://9113758601"
task.spawn(function()
	local preload = Instance.new("Sound")
	preload.SoundId = RATTLE
	pcall(game:GetService("ContentProvider").PreloadAsync, game:GetService("ContentProvider"), { preload })
	preload:Destroy()
end)
local function Rattle(gate: Model, open: boolean)
	local hinge = gate:FindFirstChild("Hinge")
	if not hinge then return end
	local sound = Instance.new("Sound")
	sound.SoundId = RATTLE
	sound.Volume = 0.7
	sound.PlaybackSpeed = if open then 1.05 else 0.95
	sound.RollOffMinDistance, sound.RollOffMaxDistance = 6, 60
	sound.Parent = hinge
	sound:Play()
	task.delay(1.1, function()
		game:GetService("TweenService"):Create(sound, TweenInfo.new(0.25), { Volume = 0 }):Play()
	end)
	game:GetService("Debris"):AddItem(sound, 1.5)
end

local function Watch(gate: Instance)
	if not gate:IsA("Model") then return end
	if not (gate:FindFirstChild("Hinge") and gate:FindFirstChild("Leaf")) then return end
	local parts = FenceGate.Capture(gate)
	local angle = FenceGate.Angle(gate, gate:GetAttribute("Open") == true)
	if watched[gate] then watched[gate]:Disconnect() end
	watched[gate] = gate:GetAttributeChangedSignal("Open"):Connect(function()
		local target = FenceGate.Angle(gate, gate:GetAttribute("Open") == true)
		local current = swinging[gate]
		local from = angle
		if current then

			local t = math.clamp((os.clock() - current.Start) / FenceGate.TIME, 0, 1)
			from = current.From + (current.To - current.From) * (1 - (1 - t) ^ 2)
		end
		angle = target
		Rattle(gate, gate:GetAttribute("Open") == true)
		swinging[gate] = { Parts = parts, From = from, To = target, Start = os.clock() }
	end)
end

RunService.RenderStepped:Connect(function()
	for gate, swing in swinging do
		local t = math.clamp((os.clock() - swing.Start) / FenceGate.TIME, 0, 1)
		if not gate.Parent then swinging[gate] = nil continue end
		FenceGate.Place(gate, swing.Parts, swing.From + (swing.To - swing.From) * (1 - (1 - t) ^ 2))
		if t >= 1 then swinging[gate] = nil end
	end
end)

for _, gate in CollectionService:GetTagged("FenceGate") do Watch(gate) end
CollectionService:GetInstanceAddedSignal("FenceGate"):Connect(Watch)

CollectionService:GetInstanceRemovedSignal("FenceGate"):Connect(function(gate)
	if watched[gate] then watched[gate]:Disconnect() end
	watched[gate], swinging[gate] = nil, nil
end)
