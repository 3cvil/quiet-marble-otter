

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local SPEED, FAST = 50, 160

local connection, velocity, align, attachment

local function Stop()
	if connection then connection:Disconnect() connection = nil end
	for _, thing in { velocity, align, attachment } do if thing then thing:Destroy() end end
	velocity, align, attachment = nil, nil, nil
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")

	if humanoid and humanoid.Health > 0 and not player.Character:GetAttribute("Downed") then
		humanoid.PlatformStand = false
		humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
	end
end

local function Start()
	Stop()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not (root and humanoid) or humanoid.Health <= 0 or character:GetAttribute("Downed") then return end
	humanoid.Died:Once(Stop)
	attachment = Instance.new("Attachment")
	attachment.Name = "AdminFly"
	attachment.Parent = root
	velocity = Instance.new("LinearVelocity")
	velocity.Attachment0 = attachment
	velocity.MaxForce = math.huge
	velocity.VectorVelocity = Vector3.zero
	velocity.Parent = root
	align = Instance.new("AlignOrientation")
	align.Mode = Enum.OrientationAlignmentMode.OneAttachment
	align.Attachment0 = attachment
	align.MaxTorque = math.huge
	align.Responsiveness = 30
	align.Parent = root
	humanoid.PlatformStand = true
	connection = RunService.RenderStepped:Connect(function()
		local camera = workspace.CurrentCamera
		local move = humanoid.MoveDirection
		local look = camera.CFrame.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)

		if flat.Magnitude > 0.01 and move.Magnitude > 0 then
			local forward = move:Dot(flat.Unit)
			move += Vector3.new(0, look.Y * forward / math.max(flat.Magnitude, 0.2), 0)
		end
		if UserInputService:IsKeyDown(Enum.KeyCode.Space) or humanoid.Jump then move += Vector3.yAxis end
		if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then move -= Vector3.yAxis end
		local speed = if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then FAST else SPEED
		velocity.VectorVelocity = if move.Magnitude > 0 then move.Unit * speed else Vector3.zero
		if flat.Magnitude > 0.01 then align.CFrame = CFrame.lookAt(Vector3.zero, flat) end
	end)
end

local function Update()
	if player:GetAttribute("AdminFly") then Start() else Stop() end
end

player:GetAttributeChangedSignal("AdminFly"):Connect(Update)
local function Added(character: Model)
	character:WaitForChild("HumanoidRootPart")
	character:GetAttributeChangedSignal("Downed"):Connect(Update)
	Update()
end
player.CharacterAdded:Connect(Added)
if player.Character then task.spawn(Added, player.Character) end
