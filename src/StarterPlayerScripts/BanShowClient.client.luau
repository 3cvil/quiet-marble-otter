



local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Client = ReplicatedStorage:WaitForChild("Client")
local BanShow = require(Client:WaitForChild("BanShow"))
local Captive = require(Client.BanShow:WaitForChild("Captive"))
local CameraFeel = require(Client:WaitForChild("CameraFeel"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))

local player = Players.LocalPlayer
local SHAKE = 0.9
local NEAR, FAR = 60, 700
local HELD, DARK = 25, 0.5

local group = Instance.new("SoundGroup")
group.Name = "BanShow"
group.Volume = 1
group.Parent = SoundService

local function Low(): boolean
	local ok, level = pcall(function() return UserSettings():GetService("UserGameSettings").SavedQualityLevel.Value end)
	return UIStyle.Touch() or ok and level >= 1 and level <= 4
end



local shaken = Vector3.zero
local function Shake(quake: number, spot: Vector3)
	local character, camera = player.Character, workspace.CurrentCamera
	if camera.CameraType ~= Enum.CameraType.Custom then
		shaken = Vector3.zero
		return
	end
	local much = 0
	if not (character and character:GetAttribute("GunADS")) then
		local near = 1 - math.clamp(((camera.CFrame.Position - spot).Magnitude - NEAR) / (FAR - NEAR), 0, 1)
		much = math.rad(SHAKE) * quake * near * near * CameraFeel.Share
	end
	local t = workspace:GetServerTimeNow() % 1000
	local now = if much > 0.0002 then Vector3.new(math.noise(t * 13, 1), math.noise(t * 13, 7), math.noise(t * 11, 13) * 0.6) * much else Vector3.zero
	if now == shaken and now == Vector3.zero then return end
	local change = now - shaken
	shaken = now
	camera.CFrame *= CFrame.Angles(change.X, change.Y, now.Z)
end

local on: Folder? = nil
local function Play(folder: Folder)
	while on do task.wait(0.1) end
	on = folder
	local start: number, spot: CFrame = folder:GetAttribute("Start"), folder:GetAttribute("Spot")
	local water: CFrame = folder:GetAttribute("Water") or spot
	local plan = BanShow.Plans[folder:GetAttribute("Kind") :: string]
	local show: any, captive: any = nil, nil
	local last: CFrame?, lastFov = nil, 70
	local own: CFrame?, ownFov = nil, 70
	local failed = false
	local function Now(): number return workspace:GetServerTimeNow() - start end
	local function Count(): number return math.max(folder:GetAttribute("Count") or 1, 1) end
	local function Broke(problem: any)
		failed = true
		warn("[BanShow]", problem)
		if captive then pcall(captive.Destroy, captive) end
		if show then pcall(show.Destroy, show) end
		show, captive = nil, nil
	end
	local function Away(): boolean
		return Lighting:GetAttribute("StudioScene") == true or not player:GetAttribute("IntroDone")
	end
	local function Frame()
		local t = Now()
		if t < -plan.Lead or Away() then return end
		show:Draw(math.min(t, plan.Length), workspace.CurrentCamera.CFrame)
		if not captive then Shake(plan.Quake(t, Count()), if plan.InWater and plan.InWater(t) then water.Position else spot.Position) end
	end
	local function Mine(): boolean
		for _, copy in folder:GetChildren() do
			if copy:GetAttribute("UserId") == player.UserId then return true end
		end
		return false
	end

	local function Own()
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if captive or failed or not root or not Mine() then return end
		local camera = workspace.CurrentCamera
		if root.Position.Y > spot.Y - 40 then
			own, ownFov = camera.CFrame, camera.FieldOfView
		else
			own = own or camera.CFrame + (spot.Position - root.Position)
			camera.CFrame = own :: CFrame
		end
	end

	local function View()
		if not show:Me() then return end
		local t = Now()
		if not captive then captive = Captive.new(own, ownFov, folder) end
		local view, fov, veil, colour, wet = show:View(math.min(t, plan.Length), captive.Own, captive.Fov)
		if not view then return end
		last, lastFov = view, fov
		local s, much = workspace:GetServerTimeNow() % 1000, math.rad(SHAKE) * 0.6 * plan.Quake(t, Count()) * CameraFeel.Share
		captive:Update(view * CFrame.Angles(math.noise(s * 13, 1) * much, math.noise(s * 13, 7) * much, math.noise(s * 11, 13) * much * 0.6), fov, veil, colour, wet)
	end
	local function Try(run: () -> ())
		if not show then return end
		local ok, problem = pcall(run)
		if not ok then Broke(problem) end
	end
	RunService:BindToRenderStep("BanShow", Enum.RenderPriority.Camera.Value + 1, function() Try(Frame) end)
	RunService:BindToRenderStep("BanShowView", Enum.RenderPriority.Last.Value + 1, function() Own() Try(View) end)
	while folder.Parent and Now() < plan.Length and not failed do
		if not (show or Away()) then
			local ok, made = pcall(BanShow.new, folder, group, Low(), player.UserId)
			if ok then show = made else Broke(made) end
		end
		task.wait(0.1)
	end
	RunService:UnbindFromRenderStep("BanShow")
	RunService:UnbindFromRenderStep("BanShowView")

	local ended = workspace:GetServerTimeNow()
	while last and captive and not failed and workspace:GetServerTimeNow() - ended < HELD do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root or root.Position.Y > spot.Y - 40 then break end
		captive:Update(last, lastFov, math.min((workspace:GetServerTimeNow() - ended) / DARK, 1), Color3.new(), 99)
		task.wait()
	end
	if captive then pcall(captive.Destroy, captive) end
	if show then pcall(show.Destroy, show) end
	for _, left in workspace:GetChildren() do
		if left.Name == "BanStage" and left:IsA("Folder") then left:Destroy() end
	end
	on = nil
end

local function Seen(child: Instance)
	if child.Name ~= "BanShow" or not child:IsA("Folder") then return end
	if type(child:GetAttribute("Start")) == "number" and typeof(child:GetAttribute("Spot")) == "CFrame" and BanShow.Plans[child:GetAttribute("Kind") :: any] then task.spawn(Play, child) end
end
workspace.ChildAdded:Connect(Seen)
for _, child in workspace:GetChildren() do Seen(child) end
