




local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
local Controls = require(LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule")):GetControls()

local noise = math.noise




local function Flail(character: Model, t: number)
	local torso = character:FindFirstChild("Torso")
	if not torso then return end
	local seed = (character:GetAttribute("BurnSeed") or 0) :: number
	local right, left = torso:FindFirstChild("Right Shoulder"), torso:FindFirstChild("Left Shoulder")
	local neck = torso:FindFirstChild("Neck")
	local root = character:FindFirstChild("HumanoidRootPart")
	local rootJoint = root and root:FindFirstChild("RootJoint")


	local clutch = math.clamp(noise(t * 0.6, seed) * 3, 0, 1)


	local beatR = math.sin(t * 9.5 + seed + noise(t * 2, seed) * 2)
	local beatL = math.sin(t * 10.7 + seed + 2.4 + noise(t * 2, seed + 5) * 2)
	local rZ = 1.4 + beatR * 1.25 + noise(t * 4, seed + 1) * 0.5
	local lZ = 1.4 + beatL * 1.25 + noise(t * 4, seed + 2) * 0.5
	local rX = 0.35 + noise(t * 3, seed + 3) * 0.6
	local lX = 0.35 + noise(t * 3, seed + 4) * 0.6

	local shake = math.sin(t * 22) * 0.12
	rZ += (2.7 + shake - rZ) * clutch
	lZ += (2.7 - shake - lZ) * clutch
	rX += (-0.35 - rX) * clutch
	lX += (-0.35 - lX) * clutch
	if right and right:IsA("Motor6D") then right.Transform = CFrame.Angles(rX, 0, rZ) end
	if left and left:IsA("Motor6D") then left.Transform = CFrame.Angles(-lX, 0, -lZ) end


	if rootJoint and rootJoint:IsA("Motor6D") then
		rootJoint.Transform = CFrame.Angles(-0.25 - clutch * 0.15, 0, noise(t * 3, seed + 6) * 0.5)
	end
	if neck and neck:IsA("Motor6D") then
		neck.Transform = CFrame.Angles(noise(t * 6, seed + 7) * 0.45 - 0.15, 0, noise(t * 5, seed + 8) * 0.7 + math.sin(t * 15) * 0.15)
	end
end

local t = 0
RunService.PreSimulation:Connect(function(dt)
	t += dt
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local humanoid = character and character:GetAttribute("OnFire") and character:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.Health > 0 and not character:GetAttribute("Downed") then
			Flail(character, t)
		end
	end
end)


local panicking = false
local function Panic(character: Model)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or panicking then return end
	panicking = true
	character:SetAttribute("BurnSeed", math.random() * 10)
	humanoid:UnequipTools()
	Controls:Disable()
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	params.RespectCanCollide = true

	local heading = math.random() * math.pi * 2
	local spin = 0
	local nextTurn = 0
	local connection
	connection = RunService.Heartbeat:Connect(function(dt)
		if not character:GetAttribute("OnFire") or humanoid.Health <= 0 or character:GetAttribute("Downed") or not character.Parent then
			connection:Disconnect()
			humanoid:Move(Vector3.zero)
			panicking = false


			Controls:Enable()
			return
		end
		local now = os.clock()
		local direction = Vector3.new(math.cos(heading), 0, math.sin(heading))
		local blocked = workspace:Raycast(root.Position, direction * 5, params)
		if now > nextTurn or blocked then
			local roll = math.random()
			if blocked or roll < 0.15 then

				heading += math.pi + (math.random() - 0.5) * 1.2
				spin = 0
			elseif roll < 0.27 then

				spin = (if math.random() < 0.5 then -1 else 1) * (7 + math.random() * 5)
			else

				heading += (if math.random() < 0.5 then -1 else 1) * (0.7 + math.random() * 1.6)
				spin = 0
			end
			if math.random() < 0.2 then humanoid.Jump = true end
			nextTurn = now + (if spin ~= 0 then 0.5 + math.random() * 0.4 else 0.25 + math.random() * 0.55)
		end

		heading += spin * dt + noise(now * 2, 3.3) * dt * 4
		humanoid:Move(Vector3.new(math.cos(heading), 0, math.sin(heading)))
	end)
end

local function Watch(character: Model)
	character:GetAttributeChangedSignal("OnFire"):Connect(function()
		if character:GetAttribute("OnFire") and not character:GetAttribute("Downed") then Panic(character) end
	end)
	if character:GetAttribute("OnFire") then Panic(character) end
end
LocalPlayer.CharacterAdded:Connect(Watch)
if LocalPlayer.Character then Watch(LocalPlayer.Character) end
