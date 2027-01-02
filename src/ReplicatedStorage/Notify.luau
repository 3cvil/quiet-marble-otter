








local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TopStack = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("TopStack"))
local UISound = require(ReplicatedStorage.Client:WaitForChild("UISound"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local THEME = UIStyle.Current()

local Notify = { Reserve = TopStack.Reserve }

type Line = { Text: string, Size: number?, Color: Color3? }

local MAX_SHOWN = 4
local WIDTH = 340
local WHITE, RED = Color3.new(1, 1, 1), Color3.fromRGB(240, 100, 95)


local REFUSALS = { "^Not ", "^No ", "^Can't", "^You can't", "^You need", "^You don't", "^You already", "^You're already", "^Already", "^Too ", "^That's not", "^Full", "^It's full", "^Wait " }

local gui: ScreenGui?
local shown = {}

local function Gui(): ScreenGui
	gui = gui or UIStyle.Make("ScreenGui", { Name = "Notifications", ResetOnSpawn = false, DisplayOrder = 300,
		Parent = Players.LocalPlayer:WaitForChild("PlayerGui") })
	return gui :: ScreenGui
end

local function Duration(text: string): number
	return math.clamp(3.5 + #text * 0.035, 3.5, 8)
end

local function Forget(entry)
	entry.Token += 1
	local i = table.find(shown, entry)
	if i then table.remove(shown, i) end
end

local function Remove(entry)
	Forget(entry)
	entry.Close()
end

Notify.Remove = Remove

local function Expire(entry, seconds: number)
	entry.Token += 1
	local token = entry.Token
	task.delay(seconds, function()
		if entry.Token == token then Remove(entry) end
	end)
end

function Notify.Card(lines: { Line }, seconds: number)
	local card = UIStyle.Make("Frame", { Name = "Card", AutomaticSize = Enum.AutomaticSize.XY }, {
		UIStyle.Make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }),
		UIStyle.Make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 1) }),
	})
	local width = math.min(WIDTH, workspace.CurrentCamera.ViewportSize.X - 60)
	local label
	local limits: { UISizeConstraint } = {}
	for i, line in lines do
		label = UIStyle.Label(line.Text, line.Size or 16, { LayoutOrder = i, FontFace = THEME.Bold,
			TextColor3 = line.Color or WHITE, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center,
			AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.new(), Parent = card })
		table.insert(limits, UIStyle.Make("UISizeConstraint", { MaxSize = Vector2.new(width, math.huge), Parent = label }))
	end

	local entry = { Key = nil :: string?, Body = label, Count = 1, Token = 0, Close = nil :: any }
	entry.Close = TopStack.Slot(card, Gui(), TopStack.Order.Message, function() Forget(entry) end, function(wide: number)
		for _, limit in limits do limit.MaxSize = Vector2.new(math.min(width, wide - 16), math.huge) end
	end)
	table.insert(shown, 1, entry)
	if #shown > MAX_SHOWN then Remove(shown[#shown]) end
	Expire(entry, seconds)
	return entry
end

local function IsRefusal(text: string): boolean
	if not Players.LocalPlayer:GetAttribute("PromptsCovered") then return false end
	for _, start in REFUSALS do
		if string.find(text, start) then return true end
	end
	return false
end

function Notify.Show(title: string?, text: string?)
	text = tostring(text or "")
	if text == "" then title, text = nil, tostring(title or "") end
	if title == "" then title = nil end
	if text == "" then return end
	local isError = title ~= nil and title:lower() == "error"
	if isError or IsRefusal(text) then UISound.Play("Error") end
	local key = (title or "") .. "\0" .. text


	for _, entry in shown do
		if entry.Key == key then
			entry.Count += 1
			entry.Body.Text = ("%s  x%d"):format(text, entry.Count)
			Expire(entry, Duration(text) + 1)
			return
		end
	end

	local lines: { Line } = { { Text = text, Color = if isError then RED else nil } }
	if title and not isError then table.insert(lines, 1, { Text = title, Size = 18 }) end
	Notify.Card(lines, Duration(text)).Key = key
end

return Notify
