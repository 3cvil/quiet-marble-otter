--!strict



local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ScreenFlow = require(ReplicatedStorage:WaitForChild("ScreenFlow"))

local player = Players.LocalPlayer
local BELOW = 100
local LONGEST = 3
local LOADING = 12
local SETTLE = 0.15


local function Busy(): boolean
	return ScreenFlow.Held() or player:GetAttribute("Captive") ~= nil or (workspace.CurrentCamera :: Camera).CameraType ~= Enum.CameraType.Custom
end

local function Root(): BasePart?
	return player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local turn = 0
local function Moved()
	if Busy() then return end
	turn += 1
	local mine, inside = turn, player:GetAttribute("InHouseOf") ~= nil or player:GetAttribute("HouseUntil") ~= nil
	GuiService:SetGameplayPausedNotificationEnabled(false)
	task.spawn(ScreenFlow.Fade, true, 0.1)

	local ends = os.clock() + LONGEST
	local root: BasePart? = nil
	repeat
		task.wait()
		local now, door = Root(), player:GetAttribute("HouseAt")
		if now and typeof(door) == "Vector3" and (door.Y - now.Position.Y > BELOW) == inside then root = now end
	until root or turn ~= mine or os.clock() > ends
	local function Behind()
		local view = if turn == mine and root and root.Parent and not Busy() then ScreenFlow.BehindView(root) else nil
		if view then ScreenFlow.TurnCamera(view) end
	end
	Behind()

	ends = os.clock() + LOADING
	task.wait(SETTLE)
	while turn == mine and player.GameplayPaused and not Busy() and os.clock() < ends do task.wait() end
	if turn ~= mine then return end
	Behind()
	GuiService:SetGameplayPausedNotificationEnabled(true)
	ScreenFlow.Fade(false, 0.25)
end
for _, name in { "InHouseOf", "HouseUntil" } do player:GetAttributeChangedSignal(name):Connect(Moved) end
