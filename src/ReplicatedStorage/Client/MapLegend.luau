

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local MapLegend = {}

MapLegend.GROUPS = {
	{ Name = "Money", Kinds = { "ATM", "Laundromat", "Lockers" } },
	{ Name = "Shops", Kinds = { "Guns", "Shop", "Pawn", "Barber", "Surgery", "Food", "Supplies", "Market" } },
	{ Name = "Cars", Kinds = { "Cars", "Bikes", "Tuning", "Race", "Meet" } },
	{ Name = "Jobs", Kinds = { "Delivery", "Job", "CarWash", "Nails", "Wok", "Ironing" } },
	{ Name = "Stealing", Kinds = { "Scrap", "Tony", "Van", "CardSeller", "Homeless", "Safe" } },
	{ Name = "Places", Kinds = { "Home", "Housing", "Ober", "Subway", "Gym", "Club", "Boats", "Skydive", "Fun" } },
}

MapLegend.START = { ATM = true, Laundromat = true, Guns = true, Cars = true, Tuning = true, Delivery = true, Job = true, Scrap = true, CardSeller = true, Home = true, Ober = true }

export type State = {
	Shown: { [string]: boolean },
	Before: { [string]: boolean }?,
	Save: () -> (),
	Changed: (alone: boolean, all: boolean?) -> (),
	All: (on: boolean) -> (),
	Toggle: (kinds: { string }) -> (),
	Alone: (kinds: { string }) -> (),
	Only: () -> string?,
	Any: (kinds: { string }) -> boolean,
}

function MapLegend.State(): State
	local state = { Shown = table.clone(MapLegend.START), Changed = function() end, Save = function() end } :: any
	function state.Any(kinds)
		for _, kind in kinds do if state.Shown[kind] then return true end end
		return false
	end
	function state.Toggle(kinds)
		local on = not state.Any(kinds)
		for _, kind in kinds do state.Shown[kind] = on or nil end
		state.Before = nil
		state.Changed(false)
	end
	function state.Alone(kinds)
		local others = table.clone(state.Shown)
		local all = true
		for _, kind in kinds do
			all = all and others[kind]
			others[kind] = nil
		end
		if state.Before and all and next(others) == nil then
			state.Shown, state.Before = state.Before, nil
			state.Changed(false)
			return
		end
		state.Before = state.Before or state.Shown
		state.Shown = {}
		for _, kind in kinds do state.Shown[kind] = true end
		state.Changed(true)
	end

	function state.All(on)
		state.Shown, state.Before = {}, nil
		if on then
			for _, group in MapLegend.GROUPS do
				for _, kind in group.Kinds do state.Shown[kind] = true end
			end
		end
		state.Changed(false, true)
	end

	function state.Only()
		local first = next(state.Shown)
		return if first and next(state.Shown, first) == nil then first else nil
	end
	return state
end

local function Shift(): boolean
	return UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
end



function MapLegend.Build(list: Instance, state: State, kinds: { [string]: any }, badge: (any) -> GuiObject, resized: () -> (), switches: { GuiObject }): (boolean) -> ()
	local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
	local PressOrHold = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("PressOrHold"))
	local theme = UIStyle.Current()
	local draws = {}

	local function Row(order: number, visible: boolean): TextButton
		local row = Instance.new("TextButton")
		row.Text, row.AutoButtonColor, row.BackgroundTransparency = "", false, 1
		row.Size, row.LayoutOrder, row.ZIndex, row.Visible = UDim2.new(1, -14, 0, 24), order, 201, visible
		row.Parent = list
		return row
	end
	local function Press(row: GuiButton, these: { string })
		PressOrHold(row, function()
			if Shift() then state.Alone(these) else state.Toggle(these) end
		end, function()
			state.Alone(these)
			return true
		end)
	end
	local function Head(name: string, order: number, rows: { GuiObject }, these: { string }?)
		local head = Row(order, true)
		head.Name = name
		local sign = UIStyle.Label("+", 18, { FontFace = theme.Bold, Size = UDim2.new(0, 20, 1, 0), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 202, Parent = head })
		UIStyle.Label(name, 15, { FontFace = theme.Bold, Position = UDim2.fromOffset(28, 0), Size = UDim2.new(1, -78, 1, 0), ZIndex = 202, Parent = head })
		local open = false
		local function Fold()
			open = not open
			sign.Text = if open then "–" else "+"
			for _, row in rows do row.Visible = open end
			resized()
		end
		if not these then
			head.Activated:Connect(Fold)
			return
		end
		PressOrHold(head, function()
			if Shift() then state.Alone(these) else Fold() end
		end, function()
			state.Alone(these)
			return true
		end)
		local all = Instance.new("TextButton")
		all.Name, all.BackgroundTransparency, all.AutoButtonColor = "All", 1, false
		all.AnchorPoint, all.Position, all.Size, all.ZIndex = Vector2.new(1, 0), UDim2.fromScale(1, 0), UDim2.new(0, 50, 1, 0), 203
		all.FontFace, all.TextSize, all.TextXAlignment = theme.Bold, 14, Enum.TextXAlignment.Right
		all.Parent = head
		Press(all, these)
		table.insert(draws, function()
			local any = state.Any(these)
			all.Text = if any then "Hide" else "Show"
			all.TextColor3 = if any then Color3.new(1, 1, 1) else Color3.fromRGB(170, 170, 170)
		end)
	end

	local both = Instance.new("Frame")
	both.Name, both.BackgroundTransparency, both.LayoutOrder, both.ZIndex, both.Parent = "Both", 1, 1, 201, list
	for i, word in { "Show all", "Hide all" } do
		local button = UIStyle.TextButton(word, { Name = word, TextSize = 14, AnchorPoint = Vector2.new(i - 1, 0), Position = UDim2.fromScale(i - 1, 0),
			Size = UDim2.new(0.5, -2, 1, 0), ZIndex = 202, Parent = both }, true)
		button.Activated:Connect(function() state.All(i == 1) end)
	end

	local tip = UIStyle.Label("", 13, { Name = "Tip", LayoutOrder = 0, ZIndex = 201, TextColor3 = Color3.fromRGB(170, 170, 170), Parent = list })
	for g, group in MapLegend.GROUPS do
		local rows = {}
		for i, kind in group.Kinds do
			local info = kinds[kind]
			local row = Row(g * 100 + i, false)
			row.Name = kind
			local icon = badge(info)
			icon:SetAttribute("KeepColour", true)
			icon.Position = UDim2.new(0, 24, 0.5, 0)
			icon.Parent = row
			local label = UIStyle.Label(info.Label, 15, { Position = UDim2.fromOffset(42, 0), Size = UDim2.new(1, -42, 1, 0), ZIndex = 202, Parent = row })
			Press(row, { kind })
			table.insert(rows, row)
			table.insert(draws, function()
				local on = state.Shown[kind]
				local fade = if on then 0 else 0.7
				label.TextTransparency = if on then 0 else 0.6
				if icon:IsA("ImageLabel") then icon.ImageTransparency = fade
				elseif icon:IsA("TextLabel") then icon.TextTransparency = fade
				else
					local middle = icon:FindFirstChild("Glyph") :: any
					icon.BackgroundTransparency, (icon :: any).UIStroke.Transparency = fade, fade
					if info.Drawn then require(script.Parent.BikeGlyph).Fade(middle, fade)
					else middle[if info.Glyph then "ImageTransparency" else "TextTransparency"] = fade end
				end
			end)
		end
		Head(group.Name, g * 100, rows, group.Kinds)
	end
	for i, row in switches do row.LayoutOrder, row.Visible = 1000 + i, false end
	Head("Map", 1000, switches)

	local was = state.Changed
	state.Changed = function(alone, all)
		was(alone, all)
		for _, draw in draws do draw() end
	end
	for _, draw in draws do draw() end
	return function(hold: boolean) tip.Text = if hold then "Hold to show only that" else "Shift+click: only that" end
end


function MapLegend.Room(window: GuiObject, side: GuiObject): Vector2
	local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle")) :: any
	local size = window.AbsoluteSize
	return if UIStyle.Touch() then Vector2.new(math.max(size.X - side.AbsoluteSize.X - 24, 80), math.max(size.Y - 66, 80)) else size
end

return MapLegend
