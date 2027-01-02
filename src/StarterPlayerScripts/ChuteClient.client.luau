

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local ShopCatalog = require(ReplicatedStorage:WaitForChild("ShopCatalog"))
local CHUTES = require(ReplicatedStorage:WaitForChild("ActivityConfig")).Skydive.Chutes
local remotes = ReplicatedStorage:WaitForChild("RemoteEvents")
local openRE = remotes:WaitForChild("ChuteShopOpen")
local shopRF = remotes:WaitForChild("ChuteShop")

local player = Players.LocalPlayer
local Make, Label = UIStyle.Make, UIStyle.Label
local WHITE, GREY = Color3.new(1, 1, 1), Color3.fromRGB(190, 190, 196)
local GREEN, RED = Color3.fromRGB(110, 210, 130), Color3.fromRGB(230, 90, 90)
local REACH = 20
local HINT = "Owned forever"

local gui = Make("ScreenGui", { Name = "ChuteShop", ResetOnSpawn = false, DisplayOrder = 9, Enabled = false, Parent = player:WaitForChild("PlayerGui") })
require(ReplicatedStorage.Client.MenuPrompts)(gui, "Enabled")
local UISound = require(ReplicatedStorage.Client.UISound)
local panel = UIStyle.Window("Select Parachute", { Name = "Panel", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -112, 0.5, 0), Size = UDim2.new(0, 330, 0.8, 0), Parent = gui })
Make("UISizeConstraint", { MaxSize = Vector2.new(330, 440), Parent = panel })
local status = Label(HINT, 13, { Position = UDim2.fromOffset(16, 38), Size = UDim2.new(1, -76, 0, 18), TextColor3 = GREY, Parent = panel })
local list = Make("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(10, 62), Size = UDim2.new(1, -20, 1, -112),
	CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, Parent = panel },
	{ Make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }) })
local done = UIStyle.TextButton("Done", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.fromOffset(110, 32), Parent = panel }, true)

local state, at, busy = { Owned = {}, Worn = "" }, nil, false
local Draw

local function Pick(key: string)
	if busy then return end
	busy = true
	local ok, success, message, now = pcall(shopRF.InvokeServer, shopRF, key)
	busy = false
	status.Text = if ok then message else "Try again."
	status.TextColor3 = if ok and success then GREEN else RED
	if not (ok and success) then UISound.Play("Error") end
	if ok and success then
		state = now
		Draw()
	end
end

function Draw()
	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") then child:Destroy() end
	end
	local level = ShopCatalog.PlayerLevel(player)
	for i, look in CHUTES do
		local swatch = look.Swatch or look.Colours
		local worn = look.Key == state.Worn
		local has = look.Price == 0 or state.Owned[look.Key]
		local locked = not has and level < look.Level
		local row = UIStyle.Row("TextButton", { Name = look.Key, LayoutOrder = i, AutoButtonColor = not worn, Size = UDim2.new(1, -6, 0, 44), Parent = list })

		for cell = -4, 4 do
			local strip = Make("Frame", { BackgroundColor3 = swatch[1 + math.abs(cell) % #swatch], BorderSizePixel = 0,
				Position = UDim2.fromOffset(12 + (cell + 4) * 8, 13 + math.abs(cell)), Size = UDim2.fromOffset(8, 14) })
			strip:SetAttribute("KeepColour", true)
			strip.Parent = row
		end
		Label(look.Name, 14, { Position = UDim2.fromOffset(96, 0), Size = UDim2.new(1, -186, 1, 0), FontFace = UIStyle.Current().Bold,
			TextColor3 = if locked then GREY else WHITE, Parent = row })
		Label(if worn then "Equipped" elseif has then "Equip" elseif locked then "Level " .. look.Level else ShopCatalog.Cost(look.Price), 14, {
			Position = UDim2.new(1, -100, 0, 0), Size = UDim2.new(0, 90, 1, 0), TextXAlignment = Enum.TextXAlignment.Right,
			TextColor3 = if worn or locked then GREY elseif has then WHITE else GREEN, Parent = row })
		if not worn then
			row.Activated:Connect(function() Pick(look.Key) end)
		end
	end
end

local function SetOpen(on: boolean)
	gui.Enabled = on
	if not on then at = nil end
end
done.Activated:Connect(function() SetOpen(false) end)
UIStyle.CloseButton(panel, function() SetOpen(false) end)
require(ReplicatedStorage.Client:WaitForChild("PadClose"))(gui, "Enabled", function() SetOpen(false) end)
openRE.OnClientEvent:Connect(function(now, part: BasePart)
	state, at = now, part
	status.Text, status.TextColor3 = HINT, GREY
	Draw()
	SetOpen(true)
end)
RunService.Heartbeat:Connect(function()
	if not at then return end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root or not at.Parent or player:GetAttribute("Skydiving") or (root.Position - at.Position).Magnitude > REACH then SetOpen(false) end
end)
