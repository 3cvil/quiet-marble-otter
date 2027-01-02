
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local HudLayout = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("HudLayout"))
local PlayerSettings = require(ReplicatedStorage:WaitForChild("PlayerSettings"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))

local EVERY = 0.5

local gui = UIStyle.Make("ScreenGui", { Name = "FpsCounter", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 4, Enabled = false,
	Parent = Players.LocalPlayer:WaitForChild("PlayerGui") })
local theme = UIStyle.Current()
local label = UIStyle.Label("", 14, { Name = "Fps", Size = UDim2.fromOffset(80, 20),
	FontFace = theme.Bold, TextXAlignment = Enum.TextXAlignment.Center, Parent = gui })
UIStyle.Dress(label, theme.HudBox or theme.Small)
HudLayout.Put("Fps", label, Vector2.new(1, 0), UDim2.new(1, -12, 0, 66), 1)
HudLayout.Watch("Fps", function()
	label.TextColor3 = HudLayout.Colour("Fps", Color3.new(1, 1, 1))
	HudLayout.Fade("Fps", label)
end)

local counting: RBXScriptConnection? = nil
local function Update()
	local on = PlayerSettings.Get("FpsCounter") == 1
	gui.Enabled = on and not Players.LocalPlayer:GetAttribute("HudCovered")
	if on and not counting then
		local frames, since = 0, os.clock()
		counting = RunService.RenderStepped:Connect(function()
			frames += 1
			local took = os.clock() - since
			if took < EVERY then return end
			label.Text = math.round(frames / took) .. " FPS"
			frames, since = 0, os.clock()
		end)
	elseif not on and counting then
		counting:Disconnect()
		counting = nil
	end
end
PlayerSettings.Changed:Connect(Update)
Players.LocalPlayer:GetAttributeChangedSignal("HudCovered"):Connect(Update)
Update()
