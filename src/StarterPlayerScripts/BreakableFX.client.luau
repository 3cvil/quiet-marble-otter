

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Breakables = require(ReplicatedStorage:WaitForChild("Breakables"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local Sparks = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("Sparks"))
local BreakFXRE = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("BreakFX")

local SHARD_LIFE = 4
local folder = Instance.new("Folder")
folder.Name = "BreakDebris"
folder.Parent = workspace

local function PlaySound(id: string, position: Vector3, volume: number, range: number)
	local attachment = Instance.new("Attachment")
	attachment.WorldPosition = position
	attachment.Parent = workspace.Terrain
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.Volume = volume
	sound.PlaybackSpeed = 0.95 + math.random() * 0.1
	sound.RollOffMinDistance = 8
	sound.RollOffMaxDistance = range
	sound.Parent = attachment
	sound:Play()
	Debris:AddItem(attachment, 6)
end

local function Shard(cframe: CFrame, size: Vector3, color: Color3, velocity: Vector3)
	local shard = Instance.new("Part")
	shard.Size = size
	shard.CFrame = cframe
	shard.Material = Enum.Material.Glass
	shard.Color = color
	shard.Transparency = 0.35
	shard.CanTouch, shard.CanQuery = false, false
	shard.CastShadow = false
	shard.AssemblyLinearVelocity = velocity
	shard.AssemblyAngularVelocity = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 20
	shard.Parent = folder
	task.delay(SHARD_LIFE - 1, function()
		if shard.Parent then TweenService:Create(shard, TweenInfo.new(1), { Transparency = 1 }):Play() end
	end)
	Debris:AddItem(shard, SHARD_LIFE)
end

local function Window(cframe: CFrame, size: Vector3, color: Color3, position: Vector3, direction: Vector3)

	local axes = { { cframe.RightVector, size.X }, { cframe.UpVector, size.Y }, { cframe.LookVector, size.Z } }
	table.sort(axes, function(a, b) return a[2] > b[2] end)
	local u, uLength = axes[1][1], axes[1][2]
	local v, vLength = axes[2][1], axes[2][2]
	local hit = cframe:PointToObjectSpace(position)
	local hitU = hit:Dot(cframe:VectorToObjectSpace(u))
	local hitV = hit:Dot(cframe:VectorToObjectSpace(v))
	local reach = math.max(uLength, vLength)
	local count = math.clamp(math.floor(uLength * vLength / 1.2), 8, if UIStyle.Touch() then 10 else 28)
	for _ = 1, count do

		local a = (math.random() - 0.5) * uLength
		local b = (math.random() - 0.5) * vLength
		if math.random() < 0.5 then a, b = hitU + (a - hitU) * 0.4, hitV + (b - hitV) * 0.4 end
		local distance = math.sqrt((a - hitU) ^ 2 + (b - hitV) ^ 2) / reach
		local edge = 0.12 + distance * 0.7 * (0.5 + math.random())
		local point = cframe.Position + u * a + v * b
		local rotation = CFrame.fromMatrix(Vector3.zero, u, v) * CFrame.Angles(0, 0, math.random() * math.pi * 2)
		local speed = 3 + 16 * (1 - distance) * (0.6 + math.random() * 0.4)
		local spray = (u * (a - hitU) + v * (b - hitV)).Unit
		if spray ~= spray then spray = Vector3.zero end
		Shard(CFrame.new(point) * rotation, Vector3.new(edge, edge * (0.5 + math.random()), 0.05), color, direction * speed + spray * 2 + Vector3.new(0, 1, 0))
	end
	local big = uLength * vLength > 30
	PlaySound(if big then Breakables.Sounds.BigWindow else Breakables.Sounds.Window, position, if big then 1.4 else 1.1, 140)
end

local function Lamp(cframe: CFrame, size: Vector3, color: Color3, position: Vector3, direction: Vector3)
	local attachment = Instance.new("Attachment")
	attachment.WorldPosition = position
	attachment.Parent = workspace.Terrain
	Sparks.Short(CFrame.lookAt(position, position + direction), 34, 0.4, 0.5)
	local flash = Instance.new("PointLight")
	flash.Color = color
	flash.Range = 18
	flash.Brightness = 4
	flash.Parent = attachment
	TweenService:Create(flash, TweenInfo.new(0.25), { Brightness = 0 }):Play()
	Debris:AddItem(attachment, 2)
	for _ = 1, 5 do
		local edge = 0.1 + math.random() * 0.2
		Shard(CFrame.new(position) * CFrame.Angles(math.random() * 6, math.random() * 6, 0), Vector3.new(edge, edge, 0.04), Color3.fromRGB(230, 230, 220),
			direction * 6 + Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 6)
	end
	PlaySound(Breakables.Sounds.Bulb, position, 1, 120)
	PlaySound(Breakables.Sounds.Spark, position, 0.8, 90)
end

BreakFXRE.OnClientEvent:Connect(function(kind, cframe, size, color, position, direction)
	if (position - workspace.CurrentCamera.CFrame.Position).Magnitude > 160 then return end
	if kind == "Window" then Window(cframe, size, color, position, direction)
	elseif kind == "Lamp" then Lamp(cframe, size, color, position, direction) end
end)
