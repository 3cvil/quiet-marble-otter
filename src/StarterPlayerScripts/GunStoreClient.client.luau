






local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Hell = require(ReplicatedStorage:WaitForChild("Hell"))
local DragCursor = require(ReplicatedStorage:WaitForChild("DragCursor"))

local ShopCatalog = require(ReplicatedStorage:WaitForChild("ShopCatalog"))
local GunMods = require(ReplicatedStorage:WaitForChild("GunMods"))
local GunSounds = require(ReplicatedStorage:WaitForChild("GunSounds"))
local GunSpread = require(ReplicatedStorage:WaitForChild("GunSpread"))
local AmmoTypes = require(ReplicatedStorage:WaitForChild("AmmoTypes"))
local GunWords = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("GunWords"))
local GunUnlocks = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("GunUnlocks"))
local GunModVisuals = require(ReplicatedStorage:WaitForChild("GunModVisuals"))
local ThrowArc = require(ReplicatedStorage:WaitForChild("ThrowArc"))
local HeavyArmour = require(ReplicatedStorage:WaitForChild("HeavyArmour"))

local Worn = ReplicatedStorage:WaitForChild("ShopPreviews")
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local TvSize = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("TvSize"))
local THEME = UIStyle.Current()
local RemoteEvents = ReplicatedStorage:WaitForChild("RemoteEvents")
local Afford = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("Afford"))
local StarterGun = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("StarterGun"))
local PadPick = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("PadPick"))
local UISound = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("UISound"))
local OpenStoreRE = RemoteEvents:WaitForChild("OpenGUI"):WaitForChild("GunStore")
local PurchaseRE = RemoteEvents:WaitForChild("GunStorePurchase")
local AmmoRefillRE = RemoteEvents:WaitForChild("GunStoreAmmoRefill")
local SellRE = RemoteEvents:WaitForChild("GunStoreSell")
local RepairRE = RemoteEvents:WaitForChild("GunStoreRepair")
local BarrelWear = require(ReplicatedStorage:WaitForChild("BarrelWear"))
local ModPurchaseRE = RemoteEvents:WaitForChild("GunStoreModPurchase")
local FavouriteRE = RemoteEvents:WaitForChild("GunStoreFavourite")
local FavouriteOrderRE = RemoteEvents:WaitForChild("GunStoreFavouriteOrder")
local BankRE = RemoteEvents:WaitForChild("UpdateGUI"):WaitForChild("Money"):WaitForChild("UpdateBankDisplay")
local Player = Players.LocalPlayer

local FONT, FONT_BOLD = THEME.Font, THEME.Bold
local BLACK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
local GREY = Color3.fromRGB(170, 170, 170)
local GOLD = Color3.fromRGB(232, 186, 72)
local LOCKED_TRANSPARENCY = 0.2
local MAX_QUANTITY = 5
local function StoreCategories(key)
	local store = ShopCatalog.Stores[key]
	local list = table.clone(store.Categories)
	if store.Legal then table.insert(list, 1, "Favourites") end
	table.insert(list, "Upgrade")
	table.insert(list, "Repair")
	if store.BuysBack then table.insert(list, "Sell") end
	return list
end

local function New(class, props, children)
	local instance = Instance.new(class)
	for key, value in props do
		if key ~= "Parent" then instance[key] = value end
	end
	for _, child in children or {} do child.Parent = instance end
	instance.Parent = props.Parent
	return instance
end
local function Stroke() return New("UIStroke", { Name = "SelectedOutline", Color = WHITE, Thickness = 1.5, Enabled = false, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) end
local function Text(text, size, props)
	local label = New("TextLabel", {
		BackgroundTransparency = 1, Text = text, TextColor3 = WHITE, FontFace = if size >= 16 then FONT_BOLD else FONT, TextSize = size,
		TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
	})
	for key, value in props do label[key] = value end
	if label.TextScaled then New("UITextSizeConstraint", { MaxTextSize = size, MinTextSize = 11, Parent = label }) end
	UIStyle.Outline(label)
	return label
end
local function Panel(props)
	local frame = New("Frame", {})
	UIStyle.Dress(frame, THEME.Panel)
	for key, value in props do frame[key] = value end
	return frame
end
local function Row(parent, order, height)
	local row = New("TextButton", {
		Text = "", AutoButtonColor = false,
		Size = UDim2.new(1, -8, 0, height or 44), LayoutOrder = order, Parent = parent,
	}, { Stroke() })
	UIStyle.Dress(row, THEME.Row)
	return row
end
local function Mark(button, selected)
	if not button:FindFirstChild("SelectedOutline") then return end
	button.BackgroundTransparency = if selected then THEME.Row.Selected else THEME.Row.Transparency
	button.SelectedOutline.Enabled = selected
end
local function SmallButton(text, props)
	local button = New("TextButton", { Text = text, FontFace = FONT_BOLD, TextSize = 22, TextColor3 = WHITE, Size = UDim2.fromOffset(44, 44) })
	UIStyle.Dress(button, THEME.Small)
	UIStyle.Outline(button)
	for key, value in props do button[key] = value end
	return button
end
local function List(parent)
	local frame = New("ScrollingFrame", {
		BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4, ScrollBarImageColor3 = WHITE,
		AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = parent,
	})
	New("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = frame })
	New("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), Parent = frame })
	return frame
end
local function WhiteButton(text, parent, props)
	local button = New("TextButton", {
		Text = text, FontFace = FONT_BOLD, TextSize = 20, TextColor3 = THEME.Button.TextColor,
		AutoButtonColor = true, Parent = parent,
	})
	UIStyle.Dress(button, THEME.Button)
	if THEME.Button.TextColor == WHITE then UIStyle.Outline(button) end
	for key, value in props do button[key] = value end
	return button
end


local gui = New("ScreenGui", { Name = "GunStore", ResetOnSpawn = false, Enabled = false, IgnoreGuiInset = true, DisplayOrder = 5, Parent = Player:WaitForChild("PlayerGui") })
require(ReplicatedStorage.Client.MenuPrompts)(gui, "Enabled")
local window = New("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.86, 0.88), Parent = gui },
	{ New("UISizeConstraint", { MaxSize = Vector2.new(1000, 620) }) })
TvSize.Grow(window)
local header = Panel({ Size = UDim2.new(1, 0, 0, 56), Parent = window })
local title = Text("", 24, { FontFace = FONT_BOLD, TextScaled = true, Position = UDim2.fromOffset(18, 0), Size = UDim2.new(0.6, 0, 1, 0), Parent = header })
local balance = Text("", 18, { TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.new(0.4, 0, 0, 0), Size = UDim2.new(0.6, -70, 1, 0), Parent = header })
local close = SmallButton("X", { TextSize = 20, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Parent = header })

local body = New("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 66), Size = UDim2.new(1, 0, 1, -66), Parent = window })
local categoryPanel = Panel({ Size = UDim2.new(0.18, -7, 1, 0), Parent = body })
local itemPanel = Panel({ Position = UDim2.new(0.18, 3, 0, 0), Size = UDim2.new(0.34, -6, 1, 0), Parent = body })
local detailPanel = Panel({ Position = UDim2.new(0.52, 3, 0, 0), Size = UDim2.new(0.48, -3, 1, 0), Parent = body })
New("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 6), PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10), Parent = categoryPanel })
New("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 6), PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10), Parent = itemPanel })
New("UIPadding", { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16), PaddingTop = UDim.new(0, 14), PaddingBottom = UDim.new(0, 16), Parent = detailPanel })
local categoryList = List(categoryPanel)
categoryList.Size = UDim2.fromScale(1, 1)
local itemList = List(itemPanel)
itemList.Size = UDim2.fromScale(1, 1)



local detailScroll = List(detailPanel)
detailScroll.Position = UDim2.fromOffset(-4, -8)
detailScroll.UIListLayout.Padding = UDim.new(0, 4)
local block = New("Frame", { BackgroundTransparency = 1, LayoutOrder = 5, Parent = detailScroll })
local previewBox = New("Frame", { ClipsDescendants = true, Parent = block })
UIStyle.Dress(previewBox, THEME.Small)

local PREVIEW_BACK = Color3.fromRGB(18, 18, 20)
previewBox.BackgroundColor3 = PREVIEW_BACK
previewBox.BackgroundTransparency = 0
local preview = New("ViewportFrame", { BackgroundColor3 = PREVIEW_BACK, BackgroundTransparency = 0, Size = UDim2.fromScale(1, 1),
	Ambient = Color3.fromRGB(150, 150, 155), LightColor = Color3.new(1, 1, 1), LightDirection = Vector3.new(-1, -1, -0.6), Parent = previewBox })
local previewCamera = New("Camera", { FieldOfView = 30, Parent = preview })
preview.CurrentCamera = previewCamera


local glow = New("ViewportFrame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 2, Visible = false,
	Ambient = WHITE, LightColor = BLACK, ImageColor3 = GOLD, Parent = previewBox })
glow.CurrentCamera = previewCamera

while workspace.CurrentCamera.ViewportSize.X < 2 do task.wait() end
local small = workspace.CurrentCamera.ViewportSize.X < 720
local GREEN, RED = Color3.fromRGB(120, 200, 110), Color3.fromRGB(240, 100, 95)

local function Short(text: string): string
	return (text:gsub(" studs/s", "/s"):gsub(" a shot", ""):gsub(" studs", ""):gsub(" rounds?", ""))
end


local function StatTable(parent, props)
	local holder = New("Frame", { BackgroundTransparency = 1, Parent = parent })
	for key, value in props do holder[key] = value end
	New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Parent = holder })
	local labels = {}
	for i, stat in GunMods.StatList do
		local row = New("Frame", { BackgroundTransparency = if i % 2 == 0 then 1 else 0.94, BackgroundColor3 = WHITE, BorderSizePixel = 0,
			Size = UDim2.fromScale(1, 1 / #GunMods.StatList), LayoutOrder = i, Parent = holder })
		Text(if small then (stat.Label:gsub(" per ", "/")) else stat.Label, 13, { TextColor3 = GREY, Position = UDim2.fromOffset(6, 0), Size = UDim2.new(if small then 0.62 else 0.5, -6, 1, 0), Parent = row })
		labels[stat] = Text("", 13, { FontFace = FONT_BOLD, RichText = true, TextXAlignment = Enum.TextXAlignment.Right,
			Position = UDim2.fromScale(0.3, 0), Size = UDim2.new(0.7, -6, 1, 0), Parent = row })
	end
	return function(numbers: any, against: any?)
		for stat, label in labels do
			if numbers[stat.Key] == nil then
				label.Text, label.TextColor3 = if small then "Too far" else "Out of range", GREY
				continue
			end
			local value = numbers[stat.Key]
			local before = if against then against[stat.Key] or value else value
			local diff = value - before
			local same = math.abs(diff) < 1e-3
			local better = (diff > 0) == (stat.Better == "higher")
			local now = if stat.Key == "MagSize" and value == 1 then "1 round" else string.format(stat.Format, value)
			if small then now = Short(now) end

			local change = if same or before == 0 then "" elseif stat.Steps then string.format("%+d", math.round(diff))
				else string.format("%+d%%", math.round(diff / before * 100))
			label.Text = if change == "" then now else `<font size="12">{change}</font>{if small then " " else "   "}{now}`
			label.TextColor3 = if same then WHITE elseif better then GREEN else RED
		end
	end
end

local function Numbers(tool, base, fitted)
	local settings = GunMods.Settings(base, tool, fitted)
	local numbers = GunMods.Stats(settings)
	numbers.Settings = settings
	if numbers.Range >= 300 then numbers.Drop = GunSpread.Drop(GunSpread.Fall(settings, ""), 300) end
	numbers.Loudness = GunSounds.Decibels(tool, numbers.Loudness / 100)
	numbers.Damage = math.round(numbers.Damage)
	if AmmoTypes.ShellFed(tool) or AmmoTypes.BreakOpen(tool) then numbers.Reload = AmmoTypes.SHELL_TIME * numbers.MagSize end
	numbers.Weight = tool:GetAttribute("Weight") or 0
	for id in fitted or GunMods.Fitted(tool) do numbers.Weight += GunMods.ById[id].Weight or 0 end
	return numbers
end




local CURVES = {
	{ Variant = "", Short = "STD", Colour = WHITE },
	{ Variant = "HP", Short = "HP", Colour = Color3.fromRGB(232, 160, 70) },
	{ Variant = "AP", Short = "AP", Colour = Color3.fromRGB(120, 170, 230) },
}
local GRAPH_SPAN = 300
local PIECES = 18
local function DropCurves(tool)
	local shown = {}
	for _, curve in CURVES do
		if curve.Variant == "" or AmmoTypes.Fits(tool, curve.Variant) then table.insert(shown, curve) end
	end
	return shown
end

local hiddenRounds = {}
local LINE = 3
local GUTTER = 34
local function DropGraph(parent, props)
	local holder = New("Frame", { BackgroundTransparency = 1, Parent = parent })
	for key, value in props do holder[key] = value end
	Text("Damage", 13, { TextColor3 = GREY, Position = UDim2.fromOffset(4, 0), Size = UDim2.new(1, -130, 0, 26), Parent = holder })
	local chipRow = New("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromOffset(124, 26), Parent = holder },
		{ New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right,
			SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4) }) })
	local area = New("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 30), Size = UDim2.new(1, 0, 1, -46), Parent = holder })
	local canvas = New("Frame", { BackgroundColor3 = WHITE, BackgroundTransparency = 0.94, BorderSizePixel = 0, ClipsDescendants = true,
		Position = UDim2.fromOffset(GUTTER, 0), Size = UDim2.new(1, -2 * GUTTER, 1, 0), Parent = area })
	local numbers = New("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = area })
	local ticks = New("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, GUTTER, 1, 0), Size = UDim2.new(1, -2 * GUTTER, 0, 14), Parent = holder })
	local last
	local Draw
	local chips = {}
	for i, curve in CURVES do
		local chip = SmallButton(curve.Short, { Name = curve.Short, TextSize = 13, Size = UDim2.fromOffset(38, 26), LayoutOrder = i, Parent = chipRow })
		chip.Activated:Connect(function()
			hiddenRounds[curve.Variant] = if hiddenRounds[curve.Variant] then nil else true
			Draw()
		end)
		chips[curve] = chip
	end

	local function Values(list, x, align)
		table.sort(list, function(a, b) return a.Y < b.Y end)
		local height = numbers.AbsoluteSize.Y / TvSize.Inside(numbers)
		local function Half(entry) return if entry.Change ~= 0 then 12 else 6 end
		for i, entry in list do
			entry.Y = math.max(entry.Y, if i > 1 then list[i - 1].Y + Half(list[i - 1]) + Half(entry) + 1 else Half(entry))
		end
		local over = if #list > 0 then list[#list].Y - (height - Half(list[#list])) else 0
		for i = #list, 1, -1 do
			local entry = list[i]
			if over > 0 then entry.Y = math.min(entry.Y, if i == #list then height - Half(entry) else list[i + 1].Y - Half(list[i + 1]) - Half(entry) - 1) end
			local change = if entry.Change == 0 then "" else ('\n<font size="11" color="#%s">%+d</font>'):format((if entry.Change > 0 then GREEN else RED):ToHex(), entry.Change)
			Text(entry.Value .. change, 13, { RichText = true, FontFace = FONT_BOLD, TextColor3 = entry.Colour, TextXAlignment = align, AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(x, if x == 0 then 0 else -GUTTER + 5, 0, math.round(entry.Y)), Size = UDim2.fromOffset(GUTTER - 5, Half(entry) * 2 + 2), Parent = numbers })
		end
	end
	function Draw()
		canvas:ClearAllChildren()
		numbers:ClearAllChildren()
		ticks:ClearAllChildren()
		if not last then return end
		local damage, range, tool, settings, before = last[1], last[2], last[3], last[4], last[5]
		local box = AmmoTypes.Of(tool)
		local function Scale(of, variant, d) return AmmoTypes.RangeScale(variant, d, box, of) * GunSpread.PelletScale(of, d) end
		local function Damage(variant, d) return damage * Scale(settings, variant, d) end

		local function Before(variant, d) return if not before then Damage(variant, d) elseif d > before.Range then 0 else before.Damage * Scale(before.Settings, variant, d) end
		local longer = if before then math.round(range - before.Range) else 0
		local changed = before ~= nil and (math.round(damage) ~= math.round(before.Damage) or longer ~= 0 or settings.Carry ~= before.Settings.Carry)
		local span = math.min(range, GRAPH_SPAN)
		local fits, shown = DropCurves(tool), {}
		for _, curve in fits do if not hiddenRounds[curve.Variant] then table.insert(shown, curve) end end
		for curve, chip in chips do
			chip.Visible = table.find(fits, curve) ~= nil
			local on = not hiddenRounds[curve.Variant]
			chip.TextColor3 = if on then curve.Colour else GREY
			chip.TextTransparency = if on then 0 else 0.5
			chip.BackgroundTransparency = if on then THEME.Row.Selected else THEME.Small.Transparency
		end
		local size = canvas.AbsoluteSize / TvSize.Inside(canvas)
		if size.X < 10 or size.Y < 10 or span <= 0 then return end
		local step = if span > 200 or (size.X < 200 and span >= 100) then 100 else 50
		for d = 0, span, step do
			local final = d + step > span
			local crowded = (longer ~= 0 or size.X * step / span < 44) and not final and d + step * 2 > span and d > 0
			local more = if final and longer ~= 0 then (' <font color="#%s">%+d</font>'):format((if longer > 0 then GREEN else RED):ToHex(), longer) else ""
			Text(if crowded then "" else (if final then d .. (if range > span then "+" else "") .. " studs" else tostring(d)) .. more, 11, { RichText = true, TextColor3 = GREY, TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.None,
				AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(d / span, 0), Size = UDim2.fromOffset(66, 14), Parent = ticks })
			New("Frame", { BackgroundColor3 = WHITE, BackgroundTransparency = 0.88, BorderSizePixel = 0, Position = UDim2.fromScale(d / span, 0), Size = UDim2.new(0, 1, 1, 0), Parent = canvas })
		end
		if #shown == 0 then return end
		local top, bottom = 0, math.huge
		for _, curve in shown do
			for _, d in { 0, span } do
				local v, was = Damage(curve.Variant, d), if before then before.Damage * Scale(before.Settings, curve.Variant, d) else 0
				top, bottom = math.max(top, v, was), math.min(bottom, v, if before then was else v)
			end
		end

		local pad = math.max((top - bottom) * 0.2, damage * 0.1)
		top, bottom = top + pad, math.max(bottom - pad, 0)
		local near, far = {}, {}
		for n, curve in shown do
			local function Y(value) return size.Y - (value - bottom) / (top - bottom) * size.Y end
			local function Height(d) return Y(Damage(curve.Variant, d)) end

			if changed and n == 1 then
				for i = 1, PIECES do
					local d = (i - 0.5) / PIECES * span
					local now, was = Height(d), math.min(Y(Before(curve.Variant, d)), size.Y)
					if math.abs(now - was) < 1 then continue end
					New("Frame", { Name = "Change", BackgroundColor3 = if now < was then GREEN else RED, BackgroundTransparency = 0.6, BorderSizePixel = 0,
						Position = UDim2.new((i - 1) / PIECES, 0, 0, math.min(now, was)), Size = UDim2.new(1 / PIECES, 0, 0, math.abs(now - was)), Parent = canvas })
				end
			end
			for i = 1, PIECES do
				local from, to = (i - 1) / PIECES, i / PIECES
				local a, b = Vector2.new(from * size.X, Height(from * span)), Vector2.new(to * size.X, Height(to * span))
				local mid, gap = (a + b) / 2, b - a

				New("Frame", { BackgroundColor3 = curve.Colour, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(mid.X / size.X, mid.Y / size.Y), Size = UDim2.fromOffset(math.ceil(gap.Magnitude) + LINE, LINE),
					Rotation = math.deg(math.atan2(gap.Y, gap.X)), Parent = canvas }, { New("UICorner", { CornerRadius = UDim.new(1, 0) }) })
			end
			for _, at in { { near, 0 }, { far, span } } do
				local value = math.round(Damage(curve.Variant, at[2]))
				table.insert(at[1], { Y = Height(at[2]), Value = value, Change = value - math.round(Before(curve.Variant, at[2])), Colour = curve.Colour })
			end
		end
		Values(near, 0, Enum.TextXAlignment.Right)
		Values(far, 1, Enum.TextXAlignment.Left)
	end
	canvas:GetPropertyChangedSignal("AbsoluteSize"):Connect(Draw)

	return function(damage, range, tool, settings, before)
		last = if damage and tool then { damage, range, tool, settings, before } else nil
		holder.Visible = last ~= nil
		Draw()
	end
end

local GRAPH = 126
local ShowDrop = DropGraph(block, if small then { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, GRAPH - 6) }
	else { Position = UDim2.new(0, 0, 0.5, 6), Size = UDim2.new(0.48, 0, 0.5, -6) })
local statHolder = New("Frame", { BackgroundTransparency = 1, Position = UDim2.fromScale(if small then 0.4 else 0.5, 0),
	Size = if small then UDim2.new(0.6, 0, 1, -GRAPH) else UDim2.fromScale(0.5, 1), Parent = block })
local ShowTable = StatTable(statHolder, { Size = UDim2.fromScale(1, 1) })

local factHolder = New("Frame", { BackgroundTransparency = 1, Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromScale(0.5, 1), Visible = false, Parent = block },
	{ New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }) })
local function Percent(share) return string.format("%+d%%", math.round(share * 100)) end
local function Facts(tool)
	if tool.Name == "Heavy Armour" then
		return {
			{ Label = "Body and head", Value = Percent(-HeavyArmour.PROTECTION) .. " damage" },
			{ Label = "Arms and legs", Value = Percent(-HeavyArmour.PROTECTION / 2) .. " damage" },
			{ Label = "Walking", Value = Percent(HeavyArmour.WALK - 1) },
			{ Label = "Sprinting", Value = Percent(HeavyArmour.SPRINT - 1) },
			{ Label = "Jump", Value = Percent(HeavyArmour.JUMP - 1) },
			{ Label = "Reload time", Value = Percent(HeavyArmour.RELOAD - 1) },
		}
	elseif tool.Name == "Night Vision Goggles" then
		return { { Label = "In the dark", Value = "See" }, { Label = "Infrared lasers", Value = "See" } }
	end
	return ThrowArc.Stats(tool:GetAttribute("Throwable") or "")
end
local hasFacts = false
local function ShowFacts(tool)
	for _, row in factHolder:GetChildren() do if row:IsA("Frame") then row:Destroy() end end
	local facts = if tool then Facts(tool) else {}
	hasFacts = #facts > 0
	factHolder.Visible = hasFacts
	local weight = tool and tool:GetAttribute("Weight")
	if hasFacts and weight and weight > 0 then table.insert(facts, { Label = "Weight", Value = string.format("%.1f kg", weight) }) end
	for i, fact in facts do
		local row = New("Frame", { BackgroundTransparency = if i % 2 == 0 then 1 else 0.94, BackgroundColor3 = WHITE, BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 0, 26), LayoutOrder = i, Parent = factHolder })
		Text(fact.Label, 13, { TextColor3 = GREY, Position = UDim2.fromOffset(6, 0), Size = UDim2.new(0.55, -6, 1, 0), Parent = row })
		Text(fact.Value, 13, { FontFace = FONT_BOLD, TextXAlignment = Enum.TextXAlignment.Right,
			Position = UDim2.fromScale(0.45, 0), Size = UDim2.new(0.55, -6, 1, 0), Parent = row })
	end
end

local isGun = false
local function PlacePreview()
	previewBox.Size = if isGun and small then UDim2.new(0.38, 0, 0, 90) elseif isGun then UDim2.new(0.48, 0, 0.5, 0) elseif hasFacts then UDim2.fromScale(0.48, 1) else UDim2.fromScale(1, 1)
end
local function ShowStats(tool, standard)
	local base = tool and GunMods.Base(tool)
	isGun = base ~= nil
	statHolder.Visible = isGun
	PlacePreview()
	if not base then ShowDrop(nil) return end
	local numbers = Numbers(tool, base)
	local plain = if standard and standard ~= tool then GunMods.Base(standard) else nil
	local against = if plain then Numbers(standard, plain) else nil
	ShowTable(numbers, against)
	ShowDrop(numbers.Damage, numbers.Range, tool, numbers.Settings, against)
end
local nameRow = New("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -8, 0, 28), LayoutOrder = 1, Parent = detailScroll })
local itemName = Text("", 22, { FontFace = FONT_BOLD, Size = UDim2.new(0.62, 0, 1, 0), Parent = nameRow })
local itemPrice = Text("", 20, { FontFace = FONT_BOLD, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.fromScale(0.62, 0), Size = UDim2.fromScale(0.38, 1), Parent = nameRow })
local itemStats = Text("", 15, { TextColor3 = GREY, Size = UDim2.new(1, -8, 0, 22), LayoutOrder = 2,
	TextYAlignment = Enum.TextYAlignment.Top, Parent = detailScroll })
local variantRow = New("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -8, 0, 34), LayoutOrder = 3, Parent = detailScroll },
	{ New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6) }) })

local function FitBlock()
	local taken = detailScroll.UIListLayout.AbsoluteContentSize.Y - block.AbsoluteSize.Y
	local room = (detailScroll.AbsoluteSize.Y - taken) / TvSize.Inside(detailScroll) - 8
	local height = math.floor(math.clamp(room, if isGun then #GunMods.StatList * 15 + (if small then GRAPH else 0) else 110, 340))
	if math.abs(height - block.Size.Y.Offset) > 1 then block.Size = UDim2.new(1, -8, 0, height) end
end
detailScroll.UIListLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(FitBlock)
detailScroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(FitBlock)

local quantityRow = New("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromOffset(140, 44), Parent = detailPanel })
local minus = SmallButton("-", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Parent = quantityRow })
local quantityLabel = Text("1", 20, { FontFace = FONT_BOLD, TextXAlignment = Enum.TextXAlignment.Center, AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(46, 40), Parent = quantityRow })
local plus = SmallButton("+", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(1, 0.5), Parent = quantityRow })
local buy = WhiteButton("Buy", detailPanel, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1), Size = UDim2.new(1, -152, 0, 44) })

local upgradeButton = SmallButton("Upgrade", { TextSize = 16, Visible = false, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 144, 1, 0),
	Size = UDim2.new(0.5, -75, 0, 44), Parent = detailPanel })

local ammoRow = New("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -50),
	Size = UDim2.new(1, 0, 0, 44), Visible = false, Parent = detailPanel })
local ammoType = SmallButton("", { TextSize = 13, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromScale(0, 0),
	Size = UDim2.new(0.3, -4, 1, 0), Parent = ammoRow })

local ammoLess = SmallButton("-", { Position = UDim2.fromScale(0.3, 0), Size = UDim2.new(0, 44, 1, 0), Parent = ammoRow })
local ammoAmount = New("TextBox", { Text = "", PlaceholderText = "Rounds", ClearTextOnFocus = false, FontFace = FONT_BOLD, TextSize = 17,
	TextColor3 = WHITE, PlaceholderColor3 = GREY, Position = UDim2.new(0.3, 48, 0, 0), Size = UDim2.new(0.36, -100, 1, 0), Parent = ammoRow })
local ammoMore = SmallButton("+", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(0.66, -4, 0, 0), Size = UDim2.new(0, 44, 1, 0), Parent = ammoRow })
UIStyle.Dress(ammoAmount, THEME.Small)

local ammoBuy = SmallButton("", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.34, 0, 1, 0), TextSize = 15, Parent = ammoRow })
local empty = Text("", 17, { TextColor3 = GREY, TextWrapped = true, Size = UDim2.fromScale(1, 1),
	TextXAlignment = Enum.TextXAlignment.Center, Parent = detailPanel })

if small then
	window.Size = UDim2.fromScale(0.96, 0.95)
	quantityRow.Size = UDim2.fromOffset(112, 44)
	minus.Size, plus.Size = UDim2.fromOffset(36, 44), UDim2.fromOffset(36, 44)
	upgradeButton.TextSize, ammoBuy.TextSize = 15, 14
	ammoType.Size = UDim2.new(0.3, -4, 1, 0)
	ammoLess.Size = UDim2.new(0, 32, 1, 0)
	ammoAmount.Position, ammoAmount.Size = UDim2.new(0.3, 34, 0, 0), UDim2.new(0.38, -70, 1, 0)
	ammoMore.Position, ammoMore.Size = UDim2.new(0.68, -2, 0, 0), UDim2.new(0, 32, 1, 0)
	ammoBuy.Size = UDim2.new(0.32, -2, 1, 0)
end


local CarriedGun
local category = ShopCatalog.Categories[1]
local selected = nil
local storePosition, storeRange = nil, 15
local storeKey = "Mo"
local quantity = 1
local categoryButtons, itemButtons, variantButtons = {}, {}, {}
local ShowCategory

local search = require(ReplicatedStorage.Client:WaitForChild("SearchBox")).New({ Parent = header, Right = UDim2.new(1, -60, 0.5, 0), Width = 200, Fold = "Narrow", Lists = { itemList },
	Changed = function() ShowCategory(category) end,
	Laid = function(wide)
		title.Size = UDim2.new(1, -258 - wide, 1, 0)
		balance.Size = UDim2.new(0.6, -70 - wide, 1, 0)
	end,
	Over = function(over) title.Visible, balance.Visible = not over, not over end,
})


CarriedGun = function(name)
	for _, container in { Player.Character, Player:FindFirstChildOfClass("Backpack") } do
		local tool = container and container:FindFirstChild(name)
		if tool and tool:IsA("Tool") then return tool end
	end
	return nil
end


local function Upgradable()
	local guns = {}
	for _, container in { Player.Character, Player:FindFirstChildOfClass("Backpack") } do
		for _, tool in if container then container:GetChildren() else {} do
			local item = tool:IsA("Tool") and tool:HasTag("Gun") and ShopCatalog.Get(tool.Name)

			if item and (not item.BlackMarket or storeKey == "Jeoffrey") then table.insert(guns, tool) end
		end
	end
	table.sort(guns, function(a, b) return a.Name < b.Name end)
	return guns
end


local function Copies(name)
	local copies = {}
	for _, tool in Upgradable() do
		if tool.Name == name then table.insert(copies, if tool.Parent == Player.Character then 1 else #copies + 1, tool) end
	end
	return copies
end


local function Repairable()
	local guns = {}
	for _, container in { Player.Character, Player:FindFirstChildOfClass("Backpack") } do
		for _, tool in if container then container:GetChildren() else {} do
			if tool:IsA("Tool") and tool:HasTag("Gun") and BarrelWear.RepairPrice(tool) then table.insert(guns, tool) end
		end
	end
	table.sort(guns, function(a, b) return BarrelWear.Health(a) < BarrelWear.Health(b) end)
	return guns
end


local function Sellable()
	local tools = {}
	for _, container in { Player.Character, Player:FindFirstChildOfClass("Backpack") } do
		for _, tool in if container then container:GetChildren() else {} do
			if tool:IsA("Tool") and ShopCatalog.SellPrice(storeKey, tool) then table.insert(tools, tool) end
		end
	end
	table.sort(tools, function(a, b) return a.Name < b.Name end)
	return tools
end


local previewModel, previewCentre, previewAxis, previewUp = nil, Vector3.zero, Vector3.zAxis, Vector3.yAxis
local previewWidth, previewHeight, previewDepth = 1, 1, 1

local function Glow(tool, mods, slot)
	glow:ClearAllChildren()
	local model = Instance.new("Model")
	for _, part in if mods then mods:GetChildren() else {} do
		local id = part:GetAttribute("Mod")
		if id and GunMods.ById[id].Slot == slot then part:Clone().Parent = model end
	end
	if #model:GetChildren() == 0 then model = GunModVisuals.Spot(tool, slot) end
	glow.Visible = model ~= nil
	if not model then return end
	for _, thing in model:GetDescendants() do
		if thing:IsA("BasePart") then
			thing.Material, thing.Color, thing.Transparency, thing.Reflectance = Enum.Material.SmoothPlastic, WHITE, 0, 0
			if thing:IsA("MeshPart") then thing.TextureID = "" end
		elseif thing:IsA("SpecialMesh") then thing.TextureId, thing.VertexColor = "", Vector3.one
		elseif thing:IsA("SurfaceAppearance") or thing:IsA("Decal") then thing:Destroy() end
	end
	model.Parent = glow
end

local function ShowPreview(tool, fitted, slot)
	if previewModel then previewModel:Destroy() previewModel = nil end
	glow.Visible = false
	if not tool then return end
	local worn = Worn:FindFirstChild(tool.Name)
	tool = worn or tool
	local model = Instance.new("Model")
	for _, part in tool:GetDescendants() do
		if part:IsA("BasePart") and (part.Transparency < 1 or part:GetAttribute("MagTransparency")) and not part:FindFirstAncestor("Mods") then
			local copy = part:Clone()
			for _, child in copy:GetChildren() do
				if not (child:IsA("DataModelMesh") or child:IsA("Decal") or child:IsA("Texture") or child:IsA("SurfaceAppearance")) then child:Destroy() end
			end
			copy.Anchored = true
			copy.Parent = model
		end
	end
	if not model:FindFirstChildWhichIsA("BasePart") then model:Destroy() return end
	model.Parent = preview
	previewModel = model
	local handle = tool:FindFirstChild("Handle")
	if handle and tool:FindFirstChild("Settings") then

		model.WorldPivot = handle.CFrame
		previewAxis, previewUp = handle.CFrame.UpVector, -handle.CFrame.RightVector
	elseif worn then
		previewAxis, previewUp = Vector3.new(-0.45, 0, -1).Unit, Vector3.yAxis
	else
		model.WorldPivot = model:GetBoundingBox()
		local frame, size = model:GetBoundingBox()
		previewAxis = if size.X >= size.Z then frame.LookVector else frame.RightVector
		if math.abs(previewAxis.Y) > 0.7 then previewAxis = frame.UpVector end
		previewUp = Vector3.yAxis
	end
	local frame, size = model:GetBoundingBox()
	previewCentre = frame.Position

	local right = previewAxis:Cross(previewUp).Unit
	local function Extent(direction)
		local local_ = frame:VectorToObjectSpace(direction)
		return math.abs(local_.X) * size.X + math.abs(local_.Y) * size.Y + math.abs(local_.Z) * size.Z
	end
	local zoom = tool:GetAttribute("PreviewZoom") or 1
	previewWidth, previewHeight, previewDepth = Extent(right) / zoom, Extent(previewUp) / zoom, Extent(previewAxis) / zoom
	if not tool:IsA("Tool") then return end

	local mods = GunModVisuals.Build(tool, fitted or GunMods.Fitted(tool))
	if slot then Glow(tool, mods, slot) end
	if mods then
		for _, part in mods:GetChildren() do part.Parent = model end
		mods:Destroy()
	end
	GunModVisuals.Paint(model, fitted or GunMods.Fitted(tool))
end


local DRAG_SPEED = 0.012
local dragYaw, dragPitch, shownYaw, shownPitch = 0, 0, 0, 0
local dragging, lastDrag, lastPointer = false, -math.huge, nil
local grabArea = New("TextButton", { Text = "", Selectable = false, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 5, Parent = preview })
DragCursor.Watch(grabArea)
grabArea.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging, lastPointer = true, input.Position
		DragCursor.Grab("StorePreview", true)
	end
end)
UserInputService.InputChanged:Connect(function(input)
	if not dragging then return end
	if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
		local delta = input.Position - lastPointer
		lastPointer = input.Position
		dragYaw -= delta.X * DRAG_SPEED
		dragPitch = math.clamp(dragPitch + delta.Y * DRAG_SPEED, -0.7, 0.7)
		lastDrag = os.clock()
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
		dragging = false
		lastDrag = os.clock()
		DragCursor.Grab("StorePreview", false)
	end
end)

RunService.RenderStepped:Connect(function(dt)
	if not previewModel or not gui.Enabled then return end
	if glow.Visible then glow.ImageTransparency = 0.45 + 0.25 * math.sin(os.clock() * 5) end
	local idle = not dragging and os.clock() - lastDrag > 3
	if idle then

		dragYaw *= math.exp(-dt * 1.5)
		dragPitch *= math.exp(-dt * 1.5)
	end
	local sway = if idle then math.sin(os.clock() * 0.8) * math.rad(28) * math.min((os.clock() - lastDrag - 3) / 2, 1) else 0
	shownYaw += (dragYaw + sway - shownYaw) * math.min(dt * 14, 1)
	shownPitch += (dragPitch - shownPitch) * math.min(dt * 14, 1)
	local yaw = shownYaw

	local aspect = preview.AbsoluteSize.X / math.max(preview.AbsoluteSize.Y, 1)
	local halfV = math.tan(math.rad(previewCamera.FieldOfView / 2))
	local previewDistance = math.max(previewWidth / 2 / (halfV * aspect) * 1.06, previewHeight / 2 / halfV * 1.24) + previewDepth / 2
	local direction = CFrame.fromAxisAngle(previewUp, yaw):VectorToWorldSpace(previewAxis)
	local side = direction:Cross(previewUp).Unit
	direction = CFrame.fromAxisAngle(side, shownPitch + 0.08):VectorToWorldSpace(direction)
	previewCamera.CFrame = CFrame.lookAt(previewCentre + direction * previewDistance, previewCentre, previewUp)
end)


local function LevelLocked(item) return not ShopCatalog.Unlocked(Player, item) and not (item.Unlock and GunUnlocks.Opens(item.Unlock)) end

local function ListPrice(entry): string
	local cheapest = entry.Variants[1]
	if LevelLocked(cheapest) then return "Level " .. cheapest.Level end
	return (if #entry.Variants > 1 then "from " else "") .. ShopCatalog.Cost(ShopCatalog.PriceFor(Player, cheapest))
end
local function Locked(item) return GunUnlocks.ForSale(item.Unlock) and LevelLocked(item) end


local function PassColour(label, item)
	if not item.Pass then return end
	label.TextColor3 = GOLD
	label.TextTransparency = if Locked(item) then LOCKED_TRANSPARENCY else 0
end


local function FavouriteList()
	local list = {}
	for name in string.gmatch(Player:GetAttribute("FavouriteGuns") or "", "[^|]+") do table.insert(list, name) end
	return list
end

local function Favourites()
	local places = {}
	for i, name in FavouriteList() do places[name] = i end
	return places
end

local function CarriedRounds(kind)
	return AmmoTypes.Count(kind, { Player:FindFirstChildOfClass("Backpack"), Player.Character })
end


local function AmmoOptions(tool)
	if not tool then return {} end
	local base = AmmoTypes.Of(tool)
	local options, seen = {}, {}
	for _, product in ShopCatalog.Ammo do
		if product.Stores[storeKey] and AmmoTypes.Split(product.Kind) == base and not seen[product.Kind] then
			seen[product.Kind] = true
			table.insert(options, product)
		end
	end
	local rank = {}
	for i, variant in AmmoTypes.Order do rank[variant] = i end
	table.sort(options, function(a, b)
		local _, va = AmmoTypes.Split(a.Kind)
		local _, vb = AmmoTypes.Split(b.Kind)
		return (rank[va] or 99) < (rank[vb] or 99)
	end)
	return options
end
local ammoPick = {}
local ammoRounds
local ammoShown
local function AmmoKindName(product)
	local calibre, variant = AmmoTypes.Split(product.Kind)
	return AmmoTypes.VariantName(variant, calibre)
end
local function ShowAmmoRow(item, options)
	local index = math.clamp(ammoPick[item.Base] or 1, 1, #options)
	local product = options[index]
	ammoShown = { Item = item, Product = product, Options = options }
	local rounds = ammoRounds or product.Rounds
	ammoType.Text = if #options > 1 then ("‹\u{A0}%s\u{A0}›"):format(AmmoKindName(product)) else AmmoKindName(product)
	if not ammoAmount:IsFocused() then ammoAmount.Text = tostring(rounds) end
	local level = ShopCatalog.AmmoLevel(product)
	local locked = ShopCatalog.PlayerLevel(Player) < level
	ammoBuy.Text = if locked then "Level " .. level else "Buy ammo\n" .. ShopCatalog.Cost(ShopCatalog.AmmoCost(product, rounds, Player))
	ammoBuy.AutoButtonColor = not locked
	ammoBuy.TextTransparency = if locked then 0.4 else 0
	ammoType.TextColor3 = if locked then GREY else WHITE
end


local function Calibres(kind)
	local base = AmmoTypes.Split(kind)
	local calibres, seen = {}, {}
	local weapons = ReplicatedStorage:FindFirstChild("Tools") and ReplicatedStorage.Tools:FindFirstChild("Weapons")
	for _, tool in (weapons and weapons:GetChildren() or {}) do
		local calibre = AmmoTypes.Calibre(tool)
		if calibre and calibre ~= "Flare" and AmmoTypes.Of(tool) == base and not seen[calibre] then
			seen[calibre] = true
			table.insert(calibres, calibre)
		end
	end
	table.sort(calibres)
	return "- " .. table.concat(calibres, "\n- ")
end


local function About(tool)
	local text = GunWords.Line(tool)
	if text == "" then return end
	local label = Text(text, 14, { Name = "About", TextWrapped = true, TextTruncate = Enum.TextTruncate.None,
		TextYAlignment = Enum.TextYAlignment.Top, LayoutOrder = 4,
		AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, -8, 0, 18), Parent = detailScroll })
	table.insert(variantButtons, label)
end

local SPECIAL_COLOURS = { INC = Color3.fromRGB(235, 130, 60), EXP = Color3.fromRGB(220, 75, 65) }
local function Describe(item)
	local tool = item.Tool
	local parts = {}
	local weight = tool:GetAttribute("Weight")
	if weight and weight > 0 then table.insert(parts, string.format("%.1f kg", weight)) end
	if hasFacts then return "" end
	return table.concat(parts, "    ")
end

local Refresh




local TweenService = game:GetService("TweenService")
local FADE = TweenInfo.new(0.2, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
local upgradeView = New("CanvasGroup", { BackgroundTransparency = 1, Position = UDim2.new(0.18, 3, 0, 0), Size = UDim2.new(0.82, -3, 1, 0),
	GroupTransparency = 1, Visible = false, Parent = body })
local slotPanel = Panel({ Size = UDim2.new(0.5, -3, 1, 0), Parent = upgradeView })
New("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 6), PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10), Parent = slotPanel })
local backButton = SmallButton("<", { Parent = slotPanel })
local upgradeTitle = Text("", 20, { FontFace = FONT_BOLD, Position = UDim2.fromOffset(54, 0), Size = UDim2.new(1, -54, 0, 44), Parent = slotPanel })
local partsNote = Text("", 13, { TextColor3 = GREY, TextWrapped = true, Position = UDim2.fromOffset(0, 48), Size = UDim2.new(1, 0, 0, 32), Parent = slotPanel })

local copyRow = New("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 48), Size = UDim2.new(1, 0, 0, 32), Visible = false, Parent = slotPanel },
	{ New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4) }) })
local slotList = List(slotPanel)
slotList.Position = UDim2.fromOffset(-4, 84)
slotList.Size = UDim2.new(1, 4, 1, -84)
local infoPanel = Panel({ Position = UDim2.new(0.5, 3, 0, 0), Size = UDim2.new(0.5, -3, 1, 0), Parent = upgradeView })
New("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14), PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 12), Parent = infoPanel })
local previewHolder = New("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 38), Size = UDim2.new(0.48, 0, 0.5, -19), Parent = infoPanel })
local statHint = Text("", 14, { TextColor3 = GREY, TextWrapped = true, Size = UDim2.new(1, 0, 0, 32), Parent = infoPanel })
local ShowUpgradeDrop = if small then function() end else DropGraph(infoPanel, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(0.48, 0, 0.5, -25) })
local ShowUpgradeTable = StatTable(infoPanel, { Position = UDim2.new(if small then 0.4 else 0.5, 0, 0, 38), Size = UDim2.new(if small then 0.6 else 0.5, 0, 1, -38) })

if small then
	slotPanel.Size = UDim2.new(0.45, -3, 1, 0)
	infoPanel.Position, infoPanel.Size = UDim2.new(0.45, 3, 0, 0), UDim2.new(0.55, -3, 1, 0)
	infoPanel.UIPadding.PaddingLeft, infoPanel.UIPadding.PaddingRight = UDim.new(0, 8), UDim.new(0, 8)
	previewHolder.Size, previewHolder.Position = UDim2.new(0.37, 0, 1, -38), UDim2.fromOffset(0, 38)
end

local upgradeTool, upgradeBase, upgradeOpen = nil, nil, nil
local modsWatch = nil
local upgradeFrom = nil
local upgradeCopies = {}
local slotRows = {}
local ShowUpgradeStats, BuildSlots


ShowUpgradeStats = function(tryId)
	if not upgradeTool or not upgradeBase then return end
	local fitted = GunMods.Fitted(upgradeTool)
	local now = Numbers(upgradeTool, upgradeBase, fitted)
	local compare, against
	local slot = upgradeOpen
	if tryId then
		slot = if GunMods.ById[tryId] then GunMods.ById[tryId].Slot else string.sub(tryId, 2)
		local trial = table.clone(fitted)
		if string.sub(tryId, 1, 1) == "-" then
			local current = GunMods.FittedBySlot(upgradeTool)[string.sub(tryId, 2)]
			if current then trial[current] = nil end
		else
			local old = GunMods.FittedBySlot(upgradeTool)[GunMods.ById[tryId].Slot]
			if old then trial[old] = nil end
			trial[tryId] = true
		end
		compare, against = Numbers(upgradeTool, upgradeBase, trial), now
		ShowPreview(upgradeTool, trial, slot)
		local mod = GunMods.ById[tryId]
		statHint.Text = if mod then GunWords.PartLine(mod.Id) else "Without this part"
	else
		compare, against = now, Numbers(upgradeTool, upgradeBase, {})
		ShowPreview(upgradeTool, nil, slot)
		statHint.Text = if next(fitted) then "Change from a stock gun" else "Stock gun"
	end
	ShowUpgradeDrop(compare.Damage, compare.Range, upgradeTool, compare.Settings, against)
	ShowUpgradeTable(compare, against)
end

local function Fit(id)
	if not upgradeTool then return end
	ModPurchaseRE:FireServer(upgradeTool, id)
end



local function OptionRow(slot, order, id, name, blurb, right, canFit, press)
	local row = Row(slotList, order, 0)
	row.ClipsDescendants = true
	row.BackgroundTransparency = math.min(1, THEME.Row.Transparency + 0.25)
	local left, key = if small then 12 else 26, if small then 78 else 96
	Text(name, 15, { FontFace = FONT_BOLD, Position = UDim2.fromOffset(left, 3), Size = UDim2.new(1, -left - key - 8, 0, 20), Parent = row })
	Text(blurb, 13, { RichText = true, TextColor3 = GREY, Position = UDim2.fromOffset(left, 22), Size = UDim2.new(1, -left - key - 8, 0, 16), Parent = row })
	if canFit then
		local fit = WhiteButton(right, row, { TextSize = 15, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(key, if small then 36 else 30) })
		fit.Activated:Connect(press or function() Fit(id) end)
	else
		Text(right, 15, { TextColor3 = if right == "Fitted" then GREEN else GREY, TextXAlignment = Enum.TextXAlignment.Right,
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(key, if small then 36 else 30), Parent = row })
	end
	row.MouseEnter:Connect(function() ShowUpgradeStats(id) end)
	row.MouseLeave:Connect(function() ShowUpgradeStats(nil) end)
	row.Activated:Connect(function() ShowUpgradeStats(id) end)
	TweenService:Create(row, FADE, { Size = UDim2.new(1, -8, 0, 42) }):Play()
	table.insert(slotRows, row)
end

BuildSlots = function()
	for _, row in slotRows do row:Destroy() end
	slotRows = {}
	local tool = upgradeTool
	if not tool then return end
	local item = ShopCatalog.Get(tool.Name)
	local gunPrice = if item then item.Price else 0
	local bySlot = GunMods.FittedBySlot(tool)
	for s, slot in GunMods.Slots do
		local parts = {}
		for _, mod in GunMods.BySlot[slot.Id] or {} do

			if not mod.BlackMarket or storeKey == "Jeoffrey" or bySlot[slot.Id] == mod.Id then table.insert(parts, mod) end
		end
		local any = false
		for _, mod in parts do if GunMods.Allowed(tool, mod.Id) then any = true end end
		local current = bySlot[slot.Id] and GunMods.ById[bySlot[slot.Id]]
		local header = Row(slotList, s * 100, 48)
		Text(slot.Name, 13, { TextColor3 = GREY, Position = UDim2.fromOffset(12, 4), Size = UDim2.new(1, -50, 0, 16), Parent = header })
		Text(if current then current.Name elseif any then "Stock" else "No parts", 16, {
			FontFace = FONT_BOLD, TextColor3 = if current then GREEN elseif any then WHITE else GREY,
			Position = UDim2.fromOffset(12, 21), Size = UDim2.new(1, -50, 0, 22), Parent = header })
		local open = upgradeOpen == slot.Id
		header.MouseEnter:Connect(function() ShowPreview(tool, nil, slot.Id) end)
		header.MouseLeave:Connect(function() if upgradeTool == tool then ShowPreview(tool, nil, upgradeOpen) end end)
		if any then
			Text(if open then "–" else "+", 22, { FontFace = FONT_BOLD, TextXAlignment = Enum.TextXAlignment.Center, AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(30, 30), Parent = header })
			header.Activated:Connect(function()
				upgradeOpen = if open then nil else slot.Id
				BuildSlots()
				ShowUpgradeStats(nil)
			end)
		end
		Mark(header, open)
		table.insert(slotRows, header)
		if open then
			for n, mod in parts do
				local allowed = GunMods.Allowed(tool, mod.Id)
				local isFitted = current == mod
				local owned = ShopCatalog.OwnsPart(Player, tool, mod.Id)
				local key = ShopCatalog.PartKey(tool, mod.Id)
				local locked = not owned and ShopCatalog.PlayerLevel(Player) < GunMods.Level(mod.Id) and not GunUnlocks.Opens(key)
				local forSale = locked and allowed and not isFitted and GunUnlocks.ForSale(key)
				local right = if isFitted then "Fitted" elseif not allowed then "Doesn't fit"
					elseif owned then "Fit (owned)" elseif forSale then GunUnlocks.Word(key) elseif locked then "Level " .. GunMods.Level(mod.Id)
					else ShopCatalog.Cost(GunMods.Price(gunPrice, mod.Id))
				OptionRow(slot, s * 100 + n, mod.Id, mod.Name, if forSale then "Unlocks at level " .. GunMods.Level(mod.Id) else mod.Blurb, right,
					if forSale then not GunUnlocks.Paid(key) else allowed and not isFitted and not locked,
					if forSale then function() if not GunUnlocks.Buy(key) then UISound.Play("Error") end end else nil)
				if isFitted and mod.Id == "RedLaser" then
					local colours = Row(slotList, s * 100 + n, 58)
					colours.BackgroundTransparency = math.min(1, THEME.Row.Transparency + 0.25)
					require(ReplicatedStorage.Client.LaserColour).Build(colours, slotList, tool, RemoteEvents:WaitForChild("GunStoreLaser"), 26, 64)
					table.insert(slotRows, colours)
				end
			end
			if current then

				local owned = ShopCatalog.OwnsPart(Player, tool, current.Id)
				OptionRow(slot, s * 100 + 99, "-" .. slot.Id, "Take out",
					if owned then "Back to stock. You keep the part." else "Taking this out loses it",
					"Take out", true)
			end
		end
	end
end

local function CloseUpgrade()
	if not upgradeView.Visible then return end
	if modsWatch then modsWatch:Disconnect() modsWatch = nil end
	upgradeTool, upgradeBase, upgradeOpen, upgradeFrom, upgradeCopies = nil, nil, nil, nil, {}
	previewBox.Parent = block
	PlacePreview()
	upgradeView.Visible = false
	upgradeView.GroupTransparency = 1
	itemPanel.Visible, detailPanel.Visible = true, true
end

local OpenUpgrade
local function ShowCopies(tool)

	if not table.find(upgradeCopies, tool) then upgradeCopies = Copies(tool.Name) end
	for _, chip in copyRow:GetChildren() do if chip:IsA("GuiObject") then chip:Destroy() end end
	copyRow.Visible = #upgradeCopies > 1
	partsNote.Visible = not copyRow.Visible
	if not copyRow.Visible then return end
	for i, copy in upgradeCopies do
		local fitted = 0
		for _ in GunMods.Fitted(copy) do fitted += 1 end
		local chip = SmallButton(i .. (if fitted > 0 then ("  (%d fitted)"):format(fitted) else ""), { TextSize = 14, LayoutOrder = i,
			Size = UDim2.new(1 / #upgradeCopies, -4, 1, 0), Parent = copyRow })
		Stroke().Parent = chip
		Mark(chip, copy == tool)
		chip.Activated:Connect(function() if copy ~= upgradeTool then OpenUpgrade(copy) end end)
	end
end

OpenUpgrade = function(tool)
	local base = GunMods.Base(tool)
	if not base then return end
	if modsWatch then modsWatch:Disconnect() end
	upgradeTool, upgradeBase = tool, base
	modsWatch = tool:GetAttributeChangedSignal("Mods"):Connect(function()
		ShowCopies(tool)
		BuildSlots()
		ShowUpgradeStats(nil)
	end)
	ShowCopies(tool)
	upgradeTitle.Text = tool.Name
	local item = ShopCatalog.Get(tool.Name)
	partsNote.Text = "Parts fit any " .. (if item then item.Base else tool.Name) .. "."
	ShowPreview(tool)
	previewBox.Parent = previewHolder
	previewBox.Size = UDim2.fromScale(1, 1)
	BuildSlots()
	ShowUpgradeStats(nil)
	if not upgradeView.Visible then
		itemPanel.Visible, detailPanel.Visible = false, false
		upgradeView.Visible = true
		upgradeView.Position = UDim2.new(0.18, 27, 0, 0)
		TweenService:Create(upgradeView, FADE, { GroupTransparency = 0, Position = UDim2.new(0.18, 3, 0, 0) }):Play()
	end
end
local function LeaveUpgrade()
	local from = upgradeFrom
	CloseUpgrade()
	selected = from
	Refresh()
end
backButton.Activated:Connect(LeaveUpgrade)
upgradeButton.Activated:Connect(function()
	local from = selected
	local copies = if from and from.Item then Copies(from.Item.Name) else {}
	if not copies[1] then return end
	OpenUpgrade(copies[1])
	upgradeFrom = from
end)

Refresh = function()
	for _, button in itemButtons do
		if button.Name ~= "GroupHeader" then Mark(button, false) end
	end
	for _, button in variantButtons do button:Destroy() end
	variantButtons = {}
	local visible = selected ~= nil
	empty.Visible = not visible
	empty.Text = if category == "Upgrade" and not search.On() then "Pick a gun" else ""
	for _, child in { detailScroll, quantityRow, buy } do child.Visible = visible end
	variantRow.Visible = false
	local shownTool = if not selected then nil elseif selected.Item then selected.Item.Tool else selected.Tool
	ShowPreview(shownTool)
	block.Visible = shownTool ~= nil
	local standard = nil
	if selected and selected.Item then
		for _, entry in ShopCatalog.List(selected.Item.Category) do
			if entry.Base == selected.Item.Base then
				for _, variant in entry.Variants do if variant.Variant == "Standard" then standard = variant.Tool end end
			end
		end
	end
	ShowFacts(if selected and selected.Item and selected.Item.Kind ~= "Gun" then shownTool else nil)
	ShowStats(if shownTool and shownTool:IsA("Tool") and (not selected.Item or selected.Item.Kind == "Gun") then shownTool else nil, standard)
	buy.Size = UDim2.new(1, 0, 0, 44)
	Afford.Show(buy, true)
	ammoRow.Visible, upgradeButton.Visible = false, false
	itemStats.Size, itemStats.TextWrapped, itemStats.Visible = UDim2.new(1, -8, 0, 22), false, true
	detailScroll.Size = UDim2.new(1, 12, 1, -42)
	detailScroll.CanvasPosition = Vector2.zero
	if not selected then return end
	if selected.Kind == "Ammo" then
		local product = selected.Product
		if itemButtons[product.Id] then Mark(itemButtons[product.Id], true) end
		itemName.Text = product.Name

		quantity = math.clamp(quantity, 1, math.max(1, math.floor(ShopCatalog.MAX_AMMO_BUY / product.Rounds)))
		local rounds = product.Rounds * quantity
		quantityLabel.Text = tostring(quantity)
		local off = math.round(ShopCatalog.AmmoOff(product, rounds, Player) * 100)
		itemPrice.Text = (if off > 0 then ("-%d%%  "):format(off) else "") .. ShopCatalog.Cost(ShopCatalog.AmmoCost(product, rounds, Player))
		local calibre, variant = AmmoTypes.Split(product.Kind)
		itemStats.Text = (if variant ~= ""
			then ("- %s\n- %d carried\n- Hold R to load"):format(AmmoTypes.VariantBlurb(variant, calibre), CarriedRounds(product.Kind))
			else "- " .. CarriedRounds(product.Kind) .. " carried")
			.. "\n" .. Calibres(product.Kind)
		local _, breaks = itemStats.Text:gsub("\n", "")
		itemStats.Size, itemStats.TextWrapped = UDim2.new(1, -8, 0, (breaks + 2) * 18), true
		quantityRow.Visible = true
		buy.Size = UDim2.new(1, -4 - quantityRow.Size.X.Offset, 0, 44)
		local level = ShopCatalog.AmmoLevel(product)
		buy.Text = if ShopCatalog.PlayerLevel(Player) < level then "Unlocks at level " .. level else "Buy " .. rounds .. " rounds"
		Afford.Show(buy, ShopCatalog.PlayerLevel(Player) >= level and Afford.Can(Hell.Price(ShopCatalog.AmmoCost(product, rounds, Player))))
		return
	end
	if selected.Kind == "Upgrade" then
		OpenUpgrade(selected.Tool)
		return
	end
	if selected.Kind == "Repair" then
		local tool = selected.Tool
		if itemButtons[tool] then Mark(itemButtons[tool], true) end
		local health = BarrelWear.Health(tool)
		itemName.Text = tool.Name
		itemPrice.Text = ShopCatalog.Cost(BarrelWear.RepairPrice(tool) or 0)
		itemStats.Text = (if health <= 0 then "Barrel broken." else ("Barrel at %d%%."):format(math.floor(health * 100)))
		quantityRow.Visible = false
		buy.Text = "Barrel repair"
		return
	end
	if selected.Kind == "Sell" then
		local tool = selected.Tool
		if itemButtons[tool] then Mark(itemButtons[tool], true) end
		itemName.Text = tool.Name
		itemPrice.Text = "You get " .. ShopCatalog.Format(ShopCatalog.SellPrice(storeKey, tool) or 0)
		itemStats.Text = if ShopCatalog.Stores[storeKey].Legal then "You paid " .. ShopCatalog.Cost(tool:GetAttribute("Paid") or 0)
			elseif tool:GetAttribute("Paid") then "20% of the new price."
			else "Not bought: 5% of the new price."
		quantityRow.Visible = false
		buy.Text = "Sell"
		return
	end
	local item = selected.Item
	upgradeButton.Visible = item.Kind == "Gun" and #Copies(item.Name) > 0
	local wide = quantityRow.Size.X.Offset
	upgradeButton.Position = UDim2.new(0, wide + 4, 1, 0)
	upgradeButton.Size = UDim2.new(0.5, -wide / 2 - 5 + (if small then 6 else 0), 0, 44)
	buy.Size = if upgradeButton.Visible then UDim2.new(0.5, -wide / 2 - 5 - (if small then 6 else 0), 0, 44) else UDim2.new(1, -4 - wide, 0, 44)
	local options = if item.Kind == "Gun" then AmmoOptions(item.Tool) else {}
	ammoRow.Visible = #options > 0
	detailScroll.Size = UDim2.new(1, 12, 1, if #options > 0 then -92 else -42)
	if #options > 0 then ShowAmmoRow(item, options) end
	if itemButtons[item.Base] then Mark(itemButtons[item.Base], true) end
	itemName.Text = item.Base
	itemName.TextColor3, itemName.TextTransparency = WHITE, 0
	PassColour(itemName, item)
	local each = ShopCatalog.PriceFor(Player, item)
	if each < item.Price then quantity = 1 end
	itemPrice.Text = ShopCatalog.Cost(each * quantity)
	itemStats.Text = Describe(item)
	itemStats.Visible = itemStats.Text ~= ""
	quantityLabel.Text = tostring(quantity)
	buy.Text = if Locked(item) then GunUnlocks.Word(item.Unlock)
		elseif LevelLocked(item) then "Unlocks at level " .. item.Level
		elseif item.Kind == "Gun" and not (small and upgradeButton.Visible) then (if quantity > 1 then "Buy " .. quantity .. " guns" else "Buy gun")
		elseif quantity > 1 then "Buy " .. quantity else "Buy"
	Afford.Show(buy, Locked(item) and not GunUnlocks.Paid(item.Unlock) or not LevelLocked(item) and Afford.Can(Hell.Price(each * quantity)))
	if LevelLocked(item) then
		itemStats.Visible = true
		itemStats.Text = if Locked(item) then ("Unlocks at level %d. You're level %d."):format(item.Level, ShopCatalog.PlayerLevel(Player))
			else "You're level " .. ShopCatalog.PlayerLevel(Player) .. "."
	end
	if item.Kind == "Gun" and not LevelLocked(item) then itemStats.Visible = false end
	About(item.Tool)
	local entry
	for _, e in ShopCatalog.List(item.Category) do if e.Base == item.Base then entry = e end end
	local listed = entry and itemButtons[item.Base] and itemButtons[item.Base]:FindFirstChild("Price")
	if listed then listed.Text = ListPrice(entry) end
	if entry and #entry.Variants > 1 then
		variantRow.Visible = true
		local count = #entry.Variants
		for i, variant in entry.Variants do
			local button = Row(variantRow, i, 34)
			button.Size = UDim2.new(1 / count, math.floor(-6 * (count - 1) / count), 1, 0)
			local centre = { TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.fromOffset(3, 2), Size = UDim2.new(1, -6, 0, 16), Parent = button }
			PassColour(Text((string.gsub(variant.Variant, " Magazine$", "")), 14, centre), variant)
			Text(ShopCatalog.Cost(ShopCatalog.PriceFor(Player, variant)), 12, { TextColor3 = GREY, TextXAlignment = Enum.TextXAlignment.Center,
				Position = UDim2.fromOffset(3, 17), Size = UDim2.new(1, -6, 0, 15), Parent = button })
			Mark(button, variant == item)
			button.Activated:Connect(function()
				selected = { Kind = "Item", Item = variant }
				Refresh()
			end)
			table.insert(variantButtons, button)
		end
	end
end

local function Select(choice)
	selected = choice
	quantity = 1
	Refresh()
end

local function Same(a, b): boolean
	return a ~= nil and a.Kind == b.Kind and a.Product == b.Product and a.Tool == b.Tool
		and (a.Item == b.Item or (a.Item ~= nil and b.Item ~= nil and a.Item.Base == b.Item.Base))
end

local function Picks(button: GuiButton, choice)
	button.Activated:Connect(function() Select(table.clone(choice)) end)
	PadPick(button, buy, function() if not Same(selected, choice) then Select(table.clone(choice)) end end, 0.2)
end


local drag


local function PointerY(input)
	if input.UserInputType == Enum.UserInputType.Touch then return input.Position.Y end
	return UserInputService:GetMouseLocation().Y
end

local function StartDrag(base, order, buttons, input)
	local row = buttons[base]
	drag = { Base = base, Order = table.clone(order), Buttons = buttons, StartPointer = PointerY(input),
		StartCentre = row.AbsolutePosition.Y + row.AbsoluteSize.Y / 2 }
	itemList.ScrollingEnabled = false
	DragCursor.Grab("StoreFavourites", true)
	row.BackgroundTransparency = THEME.Row.Selected
	row.SelectedOutline.Enabled = true
end

UserInputService.InputChanged:Connect(function(input)
	if not drag then return end
	if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then return end
	local y = drag.StartCentre + PointerY(input) - drag.StartPointer
	local above = 0
	for _, other in drag.Order do
		local row = drag.Buttons[other]
		if other ~= drag.Base and row.AbsolutePosition.Y + row.AbsoluteSize.Y / 2 < y then above += 1 end
	end
	table.remove(drag.Order, table.find(drag.Order, drag.Base))
	table.insert(drag.Order, above + 1, drag.Base)
	for i, other in drag.Order do drag.Buttons[other].LayoutOrder = i * 2 end
end)

UserInputService.InputEnded:Connect(function(input)
	if not drag then return end
	if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end

	local full, nextShown = FavouriteList(), 1
	local shown = {}
	for _, other in drag.Order do shown[other] = true end
	for i, other in full do
		if shown[other] then
			full[i] = drag.Order[nextShown]
			nextShown += 1
		end
	end
	drag = nil
	itemList.ScrollingEnabled = true
	DragCursor.Grab("StoreFavourites", false)
	if table.concat(full, "|") ~= (Player:GetAttribute("FavouriteGuns") or "") then FavouriteOrderRE:FireServer(full) end
	local keep = selected
	ShowCategory(category)
	if keep then Select(keep) end
end)


local function Grip(parent)
	local grip = New("TextButton", { Text = "", AutoButtonColor = false, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 4, 0.5, 0), Size = UDim2.fromOffset(18, 30), Parent = parent })
	for column = 0, 1 do
		for line = 0, 2 do
			New("Frame", { BackgroundColor3 = GREY, BorderSizePixel = 0, Size = UDim2.fromOffset(4, 4),
				Position = UDim2.fromOffset(3 + column * 7, 6 + line * 7), Parent = grip }, { New("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		end
	end
	DragCursor.Watch(grip)
	return grip
end

local AMMO_GROUPS = { { Kind = "Pistol", Label = "Pistol rounds" }, { Kind = "Rifle", Label = "Rifle rounds" },
	{ Kind = "Shells", Label = "Shotgun shells" }, { Kind = "Flare", Label = "Flares" } }
local ammoFolded = {}


local function AmmoRow(product, order: number, whole: boolean?)
	local button = Row(itemList, order)
	local carried = CarriedRounds(product.Kind)
	local calibre, variant = AmmoTypes.Split(product.Kind)
	Text((if whole then product.Name else AmmoTypes.VariantName(variant, calibre)) .. " x" .. product.Rounds .. (if carried > 0 then ("  (%d)"):format(carried) else ""), 17,
		{ Position = UDim2.fromOffset(28, 0), Size = UDim2.new(0.65, -28, 1, 0), TextScaled = true, Parent = button })
	Text(ShopCatalog.Cost(ShopCatalog.AmmoCost(product, product.Rounds, Player)), 17, { TextColor3 = GREY, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.new(0.65, 0, 0, 0), Size = UDim2.new(0.35, -14, 1, 0), Parent = button })
	Picks(button, { Kind = "Ammo", Product = product })
	itemButtons[product.Id] = button
	if not selected then selected = { Kind = "Ammo", Product = product } end
	return button
end


function ShowCategory(name)
	CloseUpgrade()
	category = name
	local searching, before = search.On(), selected
	for key, button in categoryButtons do
		Mark(button, key == name and not searching)
		button:SetAttribute("PadStart", key == name or nil)
	end
	for _, button in itemButtons do button:Destroy() end
	itemButtons = {}
	selected = nil
	if name == "Ammo" and not searching then

		local i = 0
		for _, group in AMMO_GROUPS do
			local count = 0
			for _, product in ShopCatalog.Ammo do
				if product.Stores[storeKey] and string.match(product.Kind, "^%a+") == group.Kind then count += 1 end
			end
			if count > 0 then
				i += 1
				local header = Row(itemList, i, 32)
				header.Name = "GroupHeader"
				header.BackgroundTransparency = math.min(1, header.BackgroundTransparency + 0.4)
				local label = Text("", 16, { TextColor3 = GOLD, Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -28, 1, 0), Parent = header })
				local rows = {}
				local function Show()
					label.Text = (if ammoFolded[group.Kind] then "+  " else "-  ") .. group.Label .. "  (" .. count .. ")"
					for _, row in rows do row.Visible = not ammoFolded[group.Kind] end
				end
				header.Activated:Connect(function()
					ammoFolded[group.Kind] = not ammoFolded[group.Kind] or nil
					Show()
				end)
				itemButtons["Group" .. group.Kind] = header
				for _, product in ShopCatalog.Ammo do
					if product.Stores[storeKey] and string.match(product.Kind, "^%a+") == group.Kind then
						i += 1
						table.insert(rows, AmmoRow(product, i))
					end
				end
				Show()
			end
		end
	elseif name == "Upgrade" and not searching then
		local guns = Upgradable()
		for i, tool in guns do
			local button = Row(itemList, i)
			Text(tool.Name, 17, { TextScaled = true, Position = UDim2.fromOffset(14, 0), Size = UDim2.new(0.7, -14, 1, 0), Parent = button })
			local count = 0
			for _ in GunMods.Fitted(tool) do count += 1 end
			Text(if count > 0 then count .. " fitted" else "", 15, { TextColor3 = GREY, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.new(0.7, 0, 0, 0), Size = UDim2.new(0.3, -14, 1, 0), Parent = button })
			Picks(button, { Kind = "Upgrade", Tool = tool })
			itemButtons[tool] = button
		end
		if #guns == 0 then
			itemButtons.None = Text("No guns on you", 17, { TextColor3 = GREY, Size = UDim2.new(1, -8, 0, 44), Parent = itemList })
		end
	elseif name == "Repair" and not searching then
		local guns = Repairable()
		for i, tool in guns do
			local button = Row(itemList, i)
			Text(tool.Name, 17, { TextScaled = true, Position = UDim2.fromOffset(14, 0), Size = UDim2.new(0.6, -14, 1, 0), Parent = button })
			local health = BarrelWear.Health(tool)
			Text(if health <= 0 then "Broken" else math.floor(health * 100) .. "%", 15, { TextColor3 = GREY, TextXAlignment = Enum.TextXAlignment.Right,
				Position = UDim2.new(0.6, 0, 0, 0), Size = UDim2.new(0.4, -14, 1, 0), Parent = button })
			Picks(button, { Kind = "Repair", Tool = tool })
			itemButtons[tool] = button
		end
		if guns[1] then selected = { Kind = "Repair", Tool = guns[1] } end
		if #guns == 0 then
			itemButtons.None = Text("Nothing to fix", 17, { TextColor3 = GREY, TextWrapped = true, Size = UDim2.new(1, -8, 0, 60), Parent = itemList })
		end
	elseif name == "Sell" and not searching then
		local tools = Sellable()
		for i, tool in tools do
			local button = Row(itemList, i)
			Text(tool.Name, 17, { TextScaled = true, Position = UDim2.fromOffset(14, 0), Size = UDim2.new(0.62, -14, 1, 0), Parent = button })
			Text(ShopCatalog.Format(ShopCatalog.SellPrice(storeKey, tool) or 0), 17, { TextColor3 = GREY, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.new(0.62, 0, 0, 0), Size = UDim2.new(0.38, -14, 1, 0), Parent = button })
			Picks(button, { Kind = "Sell", Tool = tool })
			itemButtons[tool] = button
		end
		if tools[1] then selected = { Kind = "Sell", Tool = tools[1] } end
		if #tools == 0 then
			itemButtons.None = Text("Nothing to sell", 17, { TextColor3 = GREY, Size = UDim2.new(1, -8, 0, 44), Parent = itemList })
		end
	else

		local favourites = Favourites()
		local entries = {}
		for _, categoryName in if searching or name == "Favourites" then ShopCatalog.Stores[storeKey].Categories else { name } do
			for _, entry in ShopCatalog.List(categoryName) do
				local wanted = name ~= "Favourites" or favourites[entry.Base]
				if searching then
					local names = { entry.Base, categoryName, entry.Variants[1].Kind }
					for _, variant in entry.Variants do table.insert(names, variant.Name) end
					wanted = search.Has(table.unpack(names))
				end
				if wanted then table.insert(entries, entry) end
			end
		end
		table.sort(entries, function(a, b)
			local aFav, bFav = favourites[a.Base], favourites[b.Base]
			if aFav and bFav then return aFav < bFav end
			if (aFav ~= nil) ~= (bFav ~= nil) then return aFav ~= nil end
			return a.Variants[1].Price < b.Variants[1].Price
		end)
		if entries[1] then selected = { Kind = "Item", Item = entries[1].Variants[1] } end
		for i, product in if searching then ShopCatalog.Ammo else {} do
			if product.Stores[storeKey] and search.Has(product.Name, "Ammo", (AmmoTypes.Split(product.Kind))) then AmmoRow(product, #entries * 2 + i, true) end
		end
		if #entries == 0 and not next(itemButtons) then
			itemButtons.None = Text(if searching then "Nothing found" else "Star a gun", 17, { TextColor3 = GREY, TextXAlignment = Enum.TextXAlignment.Center,
				Size = UDim2.new(1, -8, 0, 44), Parent = itemList })
		end

		local starredCount = 0
		for _, entry in entries do if favourites[entry.Base] then starredCount += 1 end end
		if starredCount > 0 and starredCount < #entries then
			itemButtons.Divider = New("Frame", { BackgroundColor3 = GOLD, BackgroundTransparency = 0.55, BorderSizePixel = 0,
				Size = UDim2.new(1, -24, 0, 2), LayoutOrder = starredCount * 2 + 1, Parent = itemList })
		end
		local starredOrder, starredButtons = {}, {}
		for i, entry in entries do
			local cheapest = entry.Variants[1]
			local button = Row(itemList, i * 2)
			local starred = favourites[entry.Base] ~= nil
			if starred then
				table.insert(starredOrder, entry.Base)
				starredButtons[entry.Base] = button
				Grip(button).InputBegan:Connect(function(input)
					if input.UserInputState ~= Enum.UserInputState.Begin then return end
					if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
						StartDrag(entry.Base, starredOrder, starredButtons, input)
					end
				end)
			end
			local star = New("TextButton", { Text = if starred then "★" else "☆", TextSize = 20, FontFace = FONT_BOLD,
				TextColor3 = if starred then GOLD else GREY, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 24, 0.5, 0), Size = UDim2.fromOffset(28, 28), Parent = button })
			star.Activated:Connect(function()
				FavouriteRE:FireServer(entry.Base, not starred)
			end)

			star.NextSelectionLeft, star.NextSelectionRight = categoryButtons[category], button
			button.NextSelectionLeft, button.NextSelectionRight = star, buy
			local narrow = workspace.CurrentCamera.ViewportSize.X < 1000
			local nameLabel = Text(entry.Base, 17, { TextScaled = true, Position = UDim2.fromOffset(56, 0), Size = UDim2.new(0.62, -56, 1, 0), Parent = button })
			if narrow then nameLabel.Position, nameLabel.Size = UDim2.fromOffset(56, 4), UDim2.new(1, -62, 0, 20) end
			PassColour(nameLabel, cheapest)

			local special = cheapest.Kind == "Gun" and AmmoTypes.SpecialCapable(cheapest.Tool) or {}
			if #special > 0 then
				local tags = {}
				for _, variant in special do
					table.insert(tags, ('<font color="#%s">%s</font>'):format(SPECIAL_COLOURS[variant]:ToHex(), variant))
				end
				if not narrow then nameLabel.Position, nameLabel.Size = UDim2.fromOffset(56, 5), UDim2.new(0.62, -56, 0, 20) end
				New("TextLabel", { BackgroundTransparency = 1, RichText = true, Text = table.concat(tags, " "), FontFace = FONT_BOLD, TextSize = 12,
					TextXAlignment = Enum.TextXAlignment.Left, Position = if narrow then UDim2.new(1, -62, 0, 25) else UDim2.fromOffset(56, 25),
					Size = UDim2.fromOffset(56, 14), Parent = button })
			end
			local price = ListPrice(entry)
			if LevelLocked(cheapest) then button.BackgroundTransparency = math.min(1, button.BackgroundTransparency + 0.3) end
			local priceLabel = if narrow then Text(price, 14, { TextColor3 = GREY, Position = UDim2.fromOffset(56, 23), Size = UDim2.new(1, -62, 0, 17), Parent = button })
				else Text(price, 15, { TextColor3 = GREY, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.new(0.62, 0, 0, 0), Size = UDim2.new(0.38, -14, 1, 0), Parent = button })
			priceLabel.Name = "Price"
			Picks(button, { Kind = "Item", Item = cheapest })
			itemButtons[entry.Base] = button
		end
		if searching and before then
			local key = if before.Item then before.Item.Base elseif before.Product then before.Product.Id else nil
			if key and itemButtons[key] then selected = before end
		end
	end
	Refresh()
end

local function BuildCategories()
	for _, button in categoryButtons do button:Destroy() end
	categoryButtons = {}
	for i, name in StoreCategories(storeKey) do
		local button = Row(categoryList, i, 38)
		Text(name, 17, { Position = UDim2.fromOffset(if small then 8 else 14, 0), Size = UDim2.new(1, if small then -10 else -20, 1, 0), TextWrapped = true, TextScaled = true, Parent = button })
		button.Activated:Connect(function()
			search.Clear()
			ShowCategory(name)
		end)
		categoryButtons[name] = button
	end
end
BuildCategories()


local AMMO_STEPS = { 1, 2, 3, 5, 10, 20, 30, 50, 100 }
local function StepQuantity(direction: number)
	if selected and selected.Kind == "Ammo" then
		local most = math.max(1, math.floor(ShopCatalog.MAX_AMMO_BUY / selected.Product.Rounds))
		local at = 1
		for i, step in AMMO_STEPS do if quantity >= step then at = i end end
		local to = if direction < 0 and quantity > AMMO_STEPS[at] then at else at + direction
		quantity = math.min(most, AMMO_STEPS[math.clamp(to, 1, #AMMO_STEPS)])
	else
		quantity = math.clamp(quantity + direction, 1, MAX_QUANTITY)
	end
	Refresh()
end
minus.Activated:Connect(function() StepQuantity(-1) end)
plus.Activated:Connect(function() StepQuantity(1) end)

ammoType.Activated:Connect(function(input)
	if not ammoShown then return end
	local count = #ammoShown.Options
	local base = ammoShown.Item.Base
	local step = 1
	if input and input.UserInputType == Enum.UserInputType.MouseButton1 then
		local x = UserInputService:GetMouseLocation().X
		if x < ammoType.AbsolutePosition.X + ammoType.AbsoluteSize.X / 2 then step = -1 end
	end
	ammoPick[base] = ((ammoPick[base] or 1) - 1 + step) % count + 1
	ammoRounds = nil
	Refresh()
end)
ammoAmount:GetPropertyChangedSignal("Text"):Connect(function()
	local digits = string.gsub(ammoAmount.Text, "%D", "")
	if digits ~= ammoAmount.Text then ammoAmount.Text = digits return end
	local value = tonumber(digits)
	ammoRounds = if value then math.clamp(value, 1, ShopCatalog.MAX_AMMO_BUY) else nil
	if ammoShown and ammoAmount:IsFocused() then ShowAmmoRow(ammoShown.Item, ammoShown.Options) end
end)
local function StepAmmo(direction)
	if not ammoShown then return end
	local box = ammoShown.Product.Rounds
	local now = ammoRounds or box

	local nextValue = if direction > 0 then (math.floor(now / box) + 1) * box else (math.ceil(now / box) - 1) * box
	ammoRounds = math.clamp(nextValue, box, math.max(box, math.floor(ShopCatalog.MAX_AMMO_BUY / box) * box))
	ShowAmmoRow(ammoShown.Item, ammoShown.Options)
end
ammoLess.Activated:Connect(function() StepAmmo(-1) end)
ammoMore.Activated:Connect(function() StepAmmo(1) end)
ammoAmount.FocusLost:Connect(function()
	if ammoShown then ShowAmmoRow(ammoShown.Item, ammoShown.Options) end
end)
ammoBuy.Activated:Connect(function()
	if not ammoShown or not ammoRow.Visible then return end
	local product = ammoShown.Product
	if ShopCatalog.PlayerLevel(Player) < ShopCatalog.AmmoLevel(product) then UISound.Play("Error") return end
	AmmoRefillRE:FireServer(product.Id, ammoRounds or product.Rounds)
	task.delay(0.4, Refresh)
end)

local boughtAt = 0
PurchaseRE.OnClientEvent:Connect(function()
	if not gui.Enabled or upgradeView.Visible or not (selected and selected.Item) then return end
	local at = os.clock()
	boughtAt = at
	Refresh()
	buy.Text = "Bought"
	task.delay(1, function()
		if boughtAt == at and gui.Enabled and not upgradeView.Visible then Refresh() end
	end)
end)
buy.Activated:Connect(function()
	if not selected then return end
	if selected.Kind == "Ammo" then
		if ShopCatalog.PlayerLevel(Player) < ShopCatalog.AmmoLevel(selected.Product) then UISound.Play("Error") return end
		AmmoRefillRE:FireServer(selected.Product.Id, selected.Product.Rounds * quantity)
		task.delay(0.4, Refresh)
	elseif selected.Item and LevelLocked(selected.Item) and not Locked(selected.Item) then
		UISound.Play("Error")
	elseif selected.Kind == "Repair" then
		RepairRE:FireServer(selected.Tool)
		task.delay(0.4, function() ShowCategory("Repair") end)
	elseif selected.Kind == "Sell" then
		SellRE:FireServer(selected.Tool)
		task.delay(0.4, function() ShowCategory("Sell") end)
	elseif Locked(selected.Item) then
		if not GunUnlocks.Buy(selected.Item.Unlock) then UISound.Play("Error") end
	else
		PurchaseRE:FireServer(selected.Item.Name, quantity)
		task.delay(0.4, function() if category == "Ammo" then ShowCategory("Ammo") end end)
	end
end)

local function Close()
	if not gui.Enabled then return end
	CloseUpgrade()
	gui.Enabled = false
	OpenStoreRE:FireServer()
end
close.Activated:Connect(Close)
require(ReplicatedStorage.Client:WaitForChild("PadClose"))(gui, "Enabled", function() if upgradeView.Visible then LeaveUpgrade() else Close() end end)

BankRE.OnClientEvent:Connect(function(amount)
	if type(amount) == "number" then balance.Text = "Bank " .. ShopCatalog.Format(amount) end
end)

OpenStoreRE.OnClientEvent:Connect(function(open, name, position, range, key)
	if not open then
		gui.Enabled = false
		return
	end
	storePosition, storeRange = position, range or storeRange
	key = if ShopCatalog.Stores[key] then key else "Mo"
	if key ~= storeKey then
		storeKey = key
		category = ShopCatalog.Stores[key].Categories[1]
		BuildCategories()
	end
	title.Text = name or "Gun Store"
	local starter = StarterGun.For(storeKey)
	buy:SetAttribute("PadFirst", starter ~= nil or nil)
	if starter then category = starter.Category end
	gui:SetAttribute("Wanted", true)
	gui.Enabled = true
	ShowCategory(category)
	if starter then Select({ Kind = "Item", Item = starter }) end
end)

GunUnlocks.Changed(function()
	if not gui.Enabled then return end
	if upgradeView.Visible then BuildSlots() return end
	local keep = selected
	ShowCategory(category)
	if keep then Select(keep) end
end)


do
	local function Again()
		if not gui.Enabled then return end
		local keep = selected
		ShowCategory(category)
		if keep then Select(keep) end
	end
	Player:GetAttributeChangedSignal("FavouriteGuns"):Connect(Again)
	local level = ShopCatalog.PlayerLevel(Player)
	Player:GetAttributeChangedSignal("XP"):Connect(function()
		local now = ShopCatalog.PlayerLevel(Player)
		if now == level then return end
		level = now
		if upgradeView.Visible then
			if gui.Enabled then BuildSlots() end
		else Again() end
	end)
end


Player.CharacterAdded:Connect(function()
	gui.Enabled = false
	gui:SetAttribute("Wanted", false)
end)
task.spawn(function()
	while true do
		task.wait(0.25)
		if gui.Enabled and storePosition then
			local character = Player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if not root or (root.Position - storePosition).Magnitude > storeRange then Close() end
		end
		local item = gui.Enabled and not upgradeView.Visible and selected and selected.Item
		StarterGun.Ring(buy, if item then item.Kind == "Gun" and not LevelLocked(item) and StarterGun.For(storeKey) ~= nil else false)
	end
end)
