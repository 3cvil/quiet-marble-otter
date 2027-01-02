

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local remotes = ReplicatedStorage:WaitForChild("RemoteEvents")
local wardrobeRF = remotes:WaitForChild("Wardrobe")
local openRE = remotes:WaitForChild("WardrobeOpen")

local player = Players.LocalPlayer
local GREY = Color3.fromRGB(190, 190, 196)
local REACH = 14

local New, Label, Button = UIStyle.Make, UIStyle.Label, UIStyle.TextButton

local gui = New("ScreenGui", { Name = "Wardrobe", ResetOnSpawn = false, DisplayOrder = 9, Enabled = false, Parent = player:WaitForChild("PlayerGui") })
require(ReplicatedStorage.Client.MenuPrompts)(gui, "Enabled")
local panel = UIStyle.Window("Wardrobe", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(340, 310), Parent = gui })

local list = New("ScrollingFrame", { Name = "Outfits", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(12, 56), Size = UDim2.new(1, -16, 1, -106),
	CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ScrollingDirection = Enum.ScrollingDirection.Y, Parent = panel },
	{ New("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })
local rows = {}
local busy = false
local AddRow: (number) -> ()
local function Show(summary: { number })
	for i = #rows + 1, #summary do AddRow(i) end
	for i, row in rows do
		row.Frame.Visible = i <= #summary
		local count = summary[i] or 0
		row.Info.Text = if count > 0 then ("%d pieces"):format(count) else "Empty"
		row.Wear.Visible = count > 0
		row.Clear.Visible = count > 0
	end
end
local function Ask(action: string, index: number)
	if busy then return end
	busy = true
	local ok, summary = pcall(wardrobeRF.InvokeServer, wardrobeRF, action, index)
	busy = false
	if ok and summary then Show(summary) end
end
function AddRow(i: number)
	local row = UIStyle.Row("Frame", { Name = "Outfit" .. i, LayoutOrder = i, Size = UDim2.new(1, -8, 0, 46), Parent = list })
	Label("Outfit " .. i, 16, { Position = UDim2.fromOffset(12, 6), Size = UDim2.fromOffset(100, 20), Parent = row })
	local info = Label("", 12, { TextColor3 = GREY, Position = UDim2.fromOffset(12, 25), Size = UDim2.fromOffset(100, 16), Parent = row })
	local wear = Button("Wear", { TextSize = 14, Position = UDim2.new(1, -186, 0.5, -22), Size = UDim2.fromOffset(56, 44), Parent = row })
	local save = Button("Save", { TextSize = 14, Position = UDim2.new(1, -124, 0.5, -22), Size = UDim2.fromOffset(56, 44), Parent = row }, true)
	local clear = Button("Clear", { TextSize = 14, Position = UDim2.new(1, -62, 0.5, -22), Size = UDim2.fromOffset(54, 44), Parent = row }, true)
	wear.Activated:Connect(function() Ask("Wear", i) end)
	save.Activated:Connect(function() Ask("Save", i) end)
	clear.Activated:Connect(function() Ask("Clear", i) end)
	rows[i] = { Frame = row, Info = info, Wear = wear, Clear = clear }
end
local done = Button("Done", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12),
	Size = UDim2.fromOffset(110, 32), Parent = panel }, true)

local spot: BasePart? = nil
local function SetOpen(part: BasePart?)
	spot = part
	gui.Enabled = part ~= nil
end
done.Activated:Connect(function() SetOpen(nil) end)
UIStyle.CloseButton(panel, function() SetOpen(nil) end)
require(ReplicatedStorage.Client:WaitForChild("PadClose"))(gui, "Enabled", function() SetOpen(nil) end)
openRE.OnClientEvent:Connect(function(summary: { number }, part: BasePart)
	Show(summary)
	SetOpen(part)
end)
RunService.Heartbeat:Connect(function()
	if not spot then return end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root or not spot.Parent or player.Character:GetAttribute("Downed") or (root.Position - spot.Position).Magnitude > REACH then SetOpen(nil) end
end)
