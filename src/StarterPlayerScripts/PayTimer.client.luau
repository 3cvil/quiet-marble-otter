--!strict



local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ATMConfig = require(ReplicatedStorage:WaitForChild("ATMConfig"))
local HudLayout = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("HudLayout"))
local ScreenFlow = require(ReplicatedStorage:WaitForChild("ScreenFlow"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))

local player = Players.LocalPlayer
local GREY, GREEN = Color3.fromRGB(190, 192, 196), Color3.fromRGB(120, 215, 130)
local WIDE, HIGH = 112, 24

local theme: any = UIStyle.Current()
local gui = UIStyle.Make("ScreenGui", { Name = "PayTimer", ResetOnSpawn = false, DisplayOrder = 3, ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
	Parent = player:WaitForChild("PlayerGui") })
local box = UIStyle.Make("Frame", { Name = "PayTime", Size = UDim2.fromOffset(WIDE, HIGH), Visible = false, Parent = gui })
UIStyle.Dress(box, theme.HudBox or theme.Small)
local label = UIStyle.Label("", 14, { FontFace = theme.Bold, Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, Parent = box })

local function Draw()
	local due, left = player:GetAttribute("PayDue"), player:GetAttribute("PayIn")
	local sample = HudLayout.Sample("Pay")
	box.Visible = HudLayout.On("Pay") and (sample or type(due) == "number")
	if not box.Visible then return end
	local ready = type(due) == "number" and due > 0
	label.Text = if ready then ("$%d at ATM"):format(due) else ("$%d in %d min"):format(ATMConfig.Pay.Cash, if type(left) == "number" then left else ATMConfig.Pay.Minutes)
	label.TextColor3 = if ready then GREEN else HudLayout.Colour("Pay", GREY)
	HudLayout.Fade("Pay", box)
end


local function Place()
	local mask = player:GetAttribute("MaskUntil") ~= nil and HudLayout.On("Mask") and not HudLayout.Moved("Mask")
	local beside, wide = if mask then "Clock" else "Fps", if mask then 60 else 80
	local taken = if HudLayout.On(beside) and not HudLayout.Moved(beside) then math.ceil(wide * HudLayout.Size(beside)) + 6 else 0
	HudLayout.Put("Pay", box, Vector2.new(1, 0), UDim2.new(1, -12 - taken, 0, if mask then 36 else 8), 1)
end
for _, name in { "PayDue", "PayIn" } do player:GetAttributeChangedSignal(name):Connect(Draw) end
player:GetAttributeChangedSignal("MaskUntil"):Connect(Place)
for _, id in { "Fps", "Clock", "Mask" } do HudLayout.Watch(id, Place) end
HudLayout.Watch("Pay", Draw)

local COVERED = { "MenuOpen", "HudCovered", "BankShown", "InMenu", "InCreator", "TrayOpen" }
local function Show()
	local clear = true
	for _, name in COVERED do
		if player:GetAttribute(name) then clear = false end
	end
	gui.Enabled = clear
end
for _, name in COVERED do player:GetAttributeChangedSignal(name):Connect(Show) end
ScreenFlow.HudBack:Connect(Show)
Show()
