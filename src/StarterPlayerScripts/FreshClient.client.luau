

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Client = ReplicatedStorage:WaitForChild("Client")
local Fresh = require(ReplicatedStorage:WaitForChild("Fresh"))
local TopStack = require(Client:WaitForChild("TopStack"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local remote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("FreshTest")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local GREEN, RED, MUTED = Color3.fromRGB(120, 200, 110), Color3.fromRGB(240, 100, 95), Color3.fromRGB(190, 190, 196)
local CARD_TIME = 60
local New, Label = UIStyle.Make, UIStyle.Label



local cards = New("ScreenGui", { Name = "FreshInvite", ResetOnSpawn = false, DisplayOrder = 6, Parent = playerGui })
local card = New("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(300, 86), Visible = false, Parent = cards })
TopStack.Track(card, TopStack.Order.Offer)
local from = Label("", 18, { TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -24, 0, 22), Parent = card })
Label("Test server", 15, { TextColor3 = MUTED, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(12, 22), Size = UDim2.new(1, -24, 0, 18), Parent = card })
local shown, server = 0, nil :: string?
for side, text in { [0] = "Join", [1] = "No" } do
	local button = UIStyle.WordButton(text, { TextSize = 18, TextColor3 = if side == 0 then GREEN else RED, AnchorPoint = Vector2.new(side, 1),
		Position = UDim2.fromScale(side, 1), Size = UDim2.new(0.5, 0, 0, 44), Parent = card })
	button.Activated:Connect(function()
		card.Visible = false
		if side == 0 and server then remote:FireServer("Join", server) end
	end)
end



local ShowBuy: ((kind: string, id: number) -> ())? = nil
if Fresh.On() then
	local gui = New("ScreenGui", { Name = "FreshBuy", ResetOnSpawn = false, Enabled = false, IgnoreGuiInset = true, DisplayOrder = 60, Parent = playerGui })
	require(Client:WaitForChild("MenuPrompts"))(gui, "Enabled")
	local window = UIStyle.Window("Test", { Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(320, 150), Parent = gui })
	local what = Label("", 16, { Position = UDim2.fromOffset(16, 44), Size = UDim2.new(1, -32, 0, 40), TextWrapped = true, TextColor3 = MUTED, Parent = window })
	local buy: { any } = {}
	local function Close() gui.Enabled = false end
	local give = UIStyle.TextButton("Give", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 12, 1, -12), Size = UDim2.new(0.5, -18, 0, 44), Parent = window })
	give:SetAttribute("PadFirst", true)
	give.Activated:Connect(function()
		Close()
		remote:FireServer("Give", buy[1], buy[2])
	end)
	UIStyle.TextButton("Cancel", { AnchorPoint = Vector2.one, Position = UDim2.new(1, -12, 1, -12), Size = UDim2.new(0.5, -18, 0, 44), Parent = window }, true)
		.Activated:Connect(Close)
	UIStyle.CloseButton(window, Close, { Position = UDim2.new(1, -6, 0, 1) })
	require(Client:WaitForChild("PadClose"))(gui, "Enabled", Close)

	ShowBuy = function(kind: string, id: number)
		local this = { kind, id }
		buy = this
		what.Text = if kind == "Pass" then Fresh.PassName(id) or "Gamepass" else "Robux"
		gui.Enabled = true
		local ok, info = pcall(MarketplaceService.GetProductInfo, MarketplaceService, id, if kind == "Pass" then Enum.InfoType.GamePass else Enum.InfoType.Product)
		if ok and buy == this then what.Text = ("%s, %s Robux"):format(info.Name, tostring(info.PriceInRobux or "no")) end
	end
	Fresh.Show = ShowBuy
end

remote.OnClientEvent:Connect(function(kind: string, a: any, b: any)
	if kind == "Buy" and ShowBuy then
		ShowBuy(a, b)
	elseif kind == "Ask" then
		from.Text, server = a, b
		card.Visible = true
		shown += 1
		local this = shown
		task.delay(CARD_TIME, function() if shown == this then card.Visible = false end end)
	end
end)
