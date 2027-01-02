


local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
local TURNS_PER_SECOND = 7
local SPIN_DOWN = 1.2

local spins = require(game:GetService("ReplicatedStorage"):WaitForChild("Client"):WaitForChild("Kept")).New()

local function Data(tool: Tool)
	local data = spins[tool]
	if data then return data end
	local weld = tool:FindFirstChild("BarrelSpin", true)
	if not (weld and weld:IsA("Weld")) then return nil end
	local sounds = tool:FindFirstChild("Sounds")


	local base = weld:GetAttribute("SpinBaseC0")
	if typeof(base) ~= "CFrame" then
		base = weld.C0
		weld:SetAttribute("SpinBaseC0", base)
	end

	local handle = tool:FindFirstChild("Handle")
	local motor = handle and handle:FindFirstChild("SpinMotor")
	local template = sounds and sounds:FindFirstChild("Spin")
	if handle and template and not motor then
		motor = template:Clone()
		motor.Name = "SpinMotor"
		motor.RollOffMode = Enum.RollOffMode.InverseTapered
		motor.RollOffMinDistance, motor.RollOffMaxDistance = 12, 110
		motor.Parent = handle
	end
	data = { Speed = 0, Angle = 0, Base = base, Weld = weld, Sound = motor }
	spins[tool] = data
	return data
end

RunService.PreRender:Connect(function(dt)
	local seen = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local tool = character and character:FindFirstChildOfClass("Tool")
		local spinUp = tool and tool:GetAttribute("SpinUp")
		local data = spinUp and Data(tool)
		if data then
			seen[tool] = true
			if player == LocalPlayer then
				data.Speed = character:GetAttribute("GunSpinAmount") or 0
			else
				local want = character:GetAttribute("GunSpin") == true
				data.Speed = math.clamp(data.Speed + (if want then dt / spinUp else -dt / SPIN_DOWN), 0, 1)
			end
			data.Angle = (data.Angle + data.Speed * TURNS_PER_SECOND * math.pi * 2 * dt) % (math.pi * 2)
			data.Weld.C0 = data.Base * CFrame.Angles(data.Angle, 0, 0)
			local sound = data.Sound
			if sound then
				sound.Volume = 0.7 * data.Speed
				sound.PlaybackSpeed = 0.6 + 0.7 * data.Speed
				if data.Speed > 0.02 and not sound.IsPlaying then
					sound:Play()
				elseif data.Speed <= 0.02 and sound.IsPlaying then
					sound:Stop()
				end
			end
		end
	end

	for tool, data in spins do
		if not seen[tool] and data.Speed > 0 then
			data.Speed = 0
			if data.Sound then data.Sound:Stop() end
		end
	end
end)
