--!strict




local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Client = ReplicatedStorage:WaitForChild("Client")
local Calm = require(Client:WaitForChild("Calm"))
local DoubleClock = require(Client:WaitForChild("DoubleClock"))
local DoubleGlow = require(Client:WaitForChild("DoubleGlow"))
local HudLayout = require(Client:WaitForChild("HudLayout"))
local ScreenFlow = require(ReplicatedStorage:WaitForChild("ScreenFlow"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local GREY, GOLD = Color3.fromRGB(190, 192, 196), Color3.fromRGB(255, 205, 90)
local WIDE, HIGH, GAP = 96, 24, 6
local LINE = 18
local PAY_WIDE, SCANNER_WIDE, CLOCK_WIDE, FPS_WIDE = 112, 226, 60, 80
local COMPASS = 0.725
local SAMPLE = 1390
local LASTS = 300

local theme: any = UIStyle.Current()
local gui = UIStyle.Make("ScreenGui", { Name = "DoubleTimer", ResetOnSpawn = false, DisplayOrder = 3, ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
	Parent = playerGui })
local box = UIStyle.Make("Frame", { Name = "DoubleTime", Size = UDim2.fromOffset(WIDE, HIGH), Visible = false, Parent = gui })
UIStyle.Dress(box, theme.HudBox or theme.Small)
local label = UIStyle.Label("", 14, { FontFace = theme.Bold, Size = UDim2.new(1, 0, 0, HIGH), TextXAlignment = Enum.TextXAlignment.Center, Parent = box })
local lines: { TextLabel } = {}
for i = 1, 3 do
	lines[i] = UIStyle.Label("", 13, { Name = "Boost" .. i, FontFace = theme.Bold, Size = UDim2.new(1, 0, 0, LINE), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = GOLD, Visible = false, Parent = box })
end
local high = HIGH
local Light = DoubleGlow.Box(box)

local lights = UIStyle.Make("ScreenGui", { Name = "DoubleLights", ResetOnSpawn = false, DisplayOrder = -5, ScreenInsets = Enum.ScreenInsets.None, Parent = playerGui })


local function Taken(id: string, wide: number): number
	return if HudLayout.On(id) and not HudLayout.Moved(id) then math.ceil(wide * HudLayout.Size(id)) + GAP else 0
end



local function Place()
	local mask = player:GetAttribute("MaskUntil") ~= nil and Taken("Mask", 1) > 0
	local right, top = 12 + (if mask then Taken("Clock", CLOCK_WIDE) else Taken("Fps", FPS_WIDE)), if mask then 36 else 8
	local pay = Taken("Pay", PAY_WIDE)
	local function Fits(from: number): boolean return from + WIDE * HudLayout.Size("Double") <= gui.AbsoluteSize.X * (1 - COMPASS) end
	if pay > 0 then
		if Fits(right + pay) then
			right += pay
		else
			local clock = if mask then 0 else Taken("Clock", CLOCK_WIDE)
			top += math.ceil(HIGH * HudLayout.Size("Pay")) + 4
			right = 12 + clock
			if clock > 0 and not Fits(right) then right, top = 12, top + 28 end
		end
	end
	local scanner, _, scanning = HudLayout.Rect("Scanner")
	local beside = scanning and scanner and scanner.X > gui.AbsolutePosition.X + gui.AbsoluteSize.X / 2
	if top > 8 and beside and HudLayout.Device() == "Phone" and not HudLayout.Moved("Scanner") then
		right, top = 8 + math.ceil(SCANNER_WIDE * HudLayout.Size("Scanner")) + GAP, 58
	end

	local seats, horn = playerGui:FindFirstChild("SeatSwap"), nil
	for _, pedals in playerGui:GetChildren() do
		if pedals.Name == "TouchGui" and pedals.Enabled then horn = pedals:FindFirstChild("HornButton", true) or horn end
	end
	for _, button: any in { seats and seats.Enabled and seats:FindFirstChild("Swap") or false, horn or false } do
		if not button or button.AbsoluteSize.X <= 0 then continue end
		local corner, size, scale = button.AbsolutePosition - gui.AbsolutePosition, button.AbsoluteSize, HudLayout.Size("Double")
		local edge = gui.AbsoluteSize.X - right
		if corner.Y < top + high * scale and corner.Y + size.Y > top and corner.X < edge and corner.X + size.X > edge - WIDE * scale then
			if pay > 0 and top > 8 and not mask then
				right, top = 12 + Taken("Fps", FPS_WIDE) + pay, 8
				break
			end
			right = math.ceil(gui.AbsoluteSize.X - corner.X) + GAP
		end
	end
	HudLayout.Put("Double", box, Vector2.new(1, 0), UDim2.new(1, -right, 0, top), 1)
end

local said = false
local Draw: () -> ()
local function Glow(mode: string?, seconds: number)
	if mode ~= "On" then said = false end
	local on = mode == "On" and gui.Enabled
	if on and not said and seconds > 3 and Calm.Fighting() then
		Calm.After("DoubleTime", Draw)
	elseif on and not said and seconds > 3 then
		said = true
		local whole = math.ceil(seconds)
		local fresh = math.round(whole / LASTS) * LASTS
		DoubleGlow.Say(lights, if fresh > 0 and math.abs(fresh - whole) <= 5 then ("Cash and XP, %d min"):format(fresh // 60) else ("Cash and XP, %d:%02d left"):format(whole // 60, whole % 60))
	end
	Light(mode == "On", math.clamp(seconds / LASTS, 0, 1))
end

local waiting: thread? = nil
function Draw()
	if waiting then task.cancel(waiting) end
	waiting = nil
	local mode, seconds, runs = DoubleClock.Read(player:GetAttribute("DoubleTime"), workspace:GetServerTimeNow())
	Glow(mode, seconds)
	local boosts, soonest = DoubleClock.Boosts(player, workspace:GetServerTimeNow())
	box.Visible = HudLayout.On("Double") and (mode ~= nil or #boosts > 0 or HudLayout.Sample("Double"))
	if not box.Visible then return end
	label.Visible = mode ~= nil or #boosts == 0
	local top = if label.Visible then HIGH - 3 else 3
	for i, line in lines do
		line.Visible = boosts[i] ~= nil
		if boosts[i] then line.Text, line.Position = boosts[i], UDim2.fromOffset(0, top + (i - 1) * LINE) end
	end
	high = if #boosts > 0 then top + #boosts * LINE + 3 else HIGH
	box.Size = UDim2.fromOffset(WIDE, high)
	label.Text = DoubleClock.Text(mode, if mode then seconds else SAMPLE)
	label.TextColor3 = if mode == "On" then GOLD else HudLayout.Colour("Double", GREY)
	HudLayout.Fade("Double", box)
	Place()
	local again = if runs and seconds > 0 then math.min(seconds % 1, soonest) else soonest
	if again < math.huge then waiting = task.delay(again + 0.05, function() waiting = nil Draw() end) end
end
player:GetAttributeChangedSignal("DoubleTime"):Connect(Draw)
for _, kind in { "DoubleXP", "DoubleJobMoney", "DoubleRobMoney" } do player:GetAttributeChangedSignal("Boost" .. kind):Connect(Draw) end
player:GetAttributeChangedSignal("MaskUntil"):Connect(Place)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(Place)
for _, id in { "Fps", "Clock", "Mask", "Pay", "Scanner" } do HudLayout.Watch(id, Place) end
HudLayout.Watch("Double", Draw)
task.spawn(function()
	local scanner = playerGui:WaitForChild("Amaz1", math.huge) :: ScreenGui
	scanner:GetPropertyChangedSignal("Enabled"):Connect(function()
		Place()
		task.delay(0.1, Place)
	end)
end)
task.spawn(function()
	local seats = playerGui:WaitForChild("SeatSwap", math.huge) :: ScreenGui
	seats:GetPropertyChangedSignal("Enabled"):Connect(function()
		Place()
		task.delay(0.1, Place)
	end)
end)
playerGui.ChildAdded:Connect(function(child)
	if child.Name == "TouchGui" then task.delay(0.5, Place) end
end)

local COVERED = { "MenuOpen", "HudCovered", "BankShown", "InMenu", "InCreator", "TrayOpen" }
local function Show()
	local clear = true
	for _, name in COVERED do
		if player:GetAttribute(name) then clear = false end
	end
	gui.Enabled = clear
	lights.Enabled = clear
	Draw()
end
for _, name in COVERED do player:GetAttributeChangedSignal(name):Connect(Show) end
ScreenFlow.HudBack:Connect(Show)
Show()
