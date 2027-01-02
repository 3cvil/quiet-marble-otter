




local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PlayerSettings = require(ReplicatedStorage:WaitForChild("PlayerSettings"))
local FirstPerson = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("IsFirstPerson"))
local ShoulderSwap = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("ShoulderSwap"))
local WallRoom = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("WallRoom"))
local TopStack = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("TopStack"))
local RiderView = require(script.Parent:WaitForChild("PlayerModule"):WaitForChild("CameraModule"):WaitForChild("RiderView"))

local TAG_FROM, TAG_BACK = 8, 9
local TAG_TOP = Vector3.new(0, 2.2, 0)
local SHIFT_RATE = 14
local IN_RATE, OUT_RATE = 20, 6

local player = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local saved

local function WantsADS(character: Model?): boolean
	local tool = character and character:FindFirstChildOfClass("Tool")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return ShoulderSwap.Aims(tool)
		and humanoid ~= nil and humanoid.Health > 0 and not character:GetAttribute("Downed")
		and not character:GetAttribute("Sprinting")
		and PlayerSettings.Held("Aim")
end

local function ToSights(character: Model): boolean
	return ShoulderSwap.Scoped(character:FindFirstChildOfClass("Tool") :: Tool)
		or (UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter and PlayerSettings.Get("ShiftLockAim") == 1)
end

local function Restore()
	local was = saved
	saved = nil
	player.CameraMaxZoomDistance = was.Max

	local min = player.CameraMinZoomDistance
	player.CameraMinZoomDistance = math.clamp(was.Zoom, min, was.Max)
	RunService.RenderStepped:Wait()
	RunService.RenderStepped:Wait()
	player.CameraMinZoomDistance = min
end

RunService.RenderStepped:Connect(function()
	local character = player.Character
	local wants = WantsADS(character)
	if not saved and wants and ToSights(character :: Model) and not FirstPerson(character :: Model) then
		saved = { Zoom = (Camera.CFrame.Position - Camera.Focus.Position).Magnitude, Max = player.CameraMaxZoomDistance }
		player.CameraMaxZoomDistance = player.CameraMinZoomDistance
	elseif saved and not wants then
		Restore()
	end
end)

UserInputService.InputBegan:Connect(function(input, processed)

	if processed or UserInputService:GetFocusedTextBox() or player:GetAttribute("BindingKey") or player:GetAttribute("HudEditing") then return end
	if PlayerSettings.Is("Fire", input) or PlayerSettings.Is("Aim", input) then return end
	if PlayerSettings.Is("Shoulder", input) and ShoulderSwap.Works(player.Character) then
		PlayerSettings.Set("ShiftLockSide", 1 - PlayerSettings.Get("ShiftLockSide"))
	end
end)


local prompts: { [ProximityPrompt]: boolean } = {}
ProximityPromptService.PromptShown:Connect(function(prompt) prompts[prompt] = true end)
ProximityPromptService.PromptHidden:Connect(function(prompt) prompts[prompt] = nil end)


local room = 1
local depth = WallRoom.BACK
local amount, side = 0, 1
RunService:BindToRenderStep("ShoulderAim", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local character = player.Character
	local aiming = not saved and WantsADS(character) and not FirstPerson(character :: Model)
	amount += ((if aiming then 1 else 0) - amount) * (1 - math.exp(-SHIFT_RATE * dt))
	local want = if player:GetAttribute("ShiftLockSide") == 1 then -1 else 1
	side = if amount < 0.01 then want else side + (want - side) * (1 - math.exp(-SHIFT_RATE * dt))

	local top = character and character:FindFirstChild("Head")
	local tag = top and top:FindFirstChild("NametagGUI") :: BillboardGui?
	if tag then
		local humanoid = (character :: Model):FindFirstChildOfClass("Humanoid")
		local shown = not aiming and not (humanoid and humanoid.SeatPart) and next(prompts) == nil and not player:GetAttribute("Captive")
			and not player:GetAttribute("HudCovered") and not player:GetAttribute("ListOverBar") and (Camera.CFrame.Position - (top :: BasePart).Position).Magnitude > (if tag.Enabled then TAG_FROM else TAG_BACK)
		if shown then
			local at = Camera:WorldToScreenPoint((top :: BasePart).Position + TAG_TOP)
			if TopStack.Low(at.X - 60, at.X + 60) > at.Y - (if tag.Enabled then 0 else 8) then shown = false end
		end
		if tag.Enabled ~= shown then tag.Enabled = shown end
	end
	if amount < 0.01 or not character or FirstPerson(character) then
		depth = WallRoom.BACK
		return
	end
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then return end
	local cf, focus = Camera.CFrame, Camera.Focus.Position


	local already = (focus - root.Position - RiderView.Off):Dot(cf.RightVector)
	local head = focus - cf.RightVector * already
	local ignore = WallRoom.Ignore(character)
	local free = WallRoom.Shoulder(head, cf, want, ignore)
	room += (free - room) * (1 - math.exp(-(if free < room then IN_RATE else OUT_RATE) * dt))

	local back = math.min((cf.Position - focus).Magnitude, depth + (WallRoom.BACK - depth) * (1 - math.exp(-OUT_RATE * dt)))
	local at
	at, depth = WallRoom.Place(head, cf, WallRoom.SIDE * room * side, WallRoom.Rise(room), back, ignore)
	local shift = (at - cf.Position) * amount
	Camera.CFrame = cf + shift
	Camera.Focus += shift
end)
