


local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GunTiming = require(ReplicatedStorage:WaitForChild("GunTiming"))
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local GunMods = require(ReplicatedStorage:WaitForChild("GunMods"))
local GunSpread = require(ReplicatedStorage:WaitForChild("GunSpread"))
local AmmoTypes = require(ReplicatedStorage:WaitForChild("AmmoTypes"))
local BarrelWear = require(ReplicatedStorage:WaitForChild("BarrelWear"))
local PlayerSettings = require(ReplicatedStorage:WaitForChild("PlayerSettings"))
local K = PlayerSettings.KeyLabel
local MeleeConfig = require(ReplicatedStorage:WaitForChild("MeleeConfig"))
local RailKey = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("RailKey"))
local FoldLayout = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("FoldLayout"))
local HudFold = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("HudFold"))
local HudLayout = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("HudLayout"))
local TvSize = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("TvSize"))
local ItemTips = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("ItemTips"))
local ShoulderSwap = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("ShoulderSwap"))

local function ReloadKey(): string
	local device = UserInputService.PreferredInput
	return if device == Enum.PreferredInput.Touch then "" elseif device == Enum.PreferredInput.Gamepad then "  [X]" else `  [{K("Reload")}]`
end

local LocalPlayer = Players.LocalPlayer
local theme = UIStyle.Current()

local WHITE = Color3.new(1, 1, 1)
local GREY = Color3.fromRGB(170, 170, 170)
local AMBER = Color3.fromRGB(240, 180, 60)
local GREEN, RED = Color3.fromRGB(120, 200, 110), Color3.fromRGB(240, 100, 95)
local CARD_WIDTH = 220
local MAX_PIPS = 40
local LOW_SHARE = 0.25

local function New(class: string, props, children)
	local object = Instance.new(class)
	for k, v in props do if k ~= "Parent" then object[k] = v end end
	for _, child in children or {} do child.Parent = object end
	object.Parent = props.Parent
	return object
end

local gui = New("ScreenGui", { Name = "GunHud", ResetOnSpawn = false, DisplayOrder = 5, Parent = LocalPlayer:WaitForChild("PlayerGui") })
local corner = New("Frame", { Name = "AmmoCard", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -16), Size = UDim2.fromOffset(0, 0),
	AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1, Parent = gui }, {
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Left,
		VerticalAlignment = Enum.VerticalAlignment.Bottom, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }),
})





local cardScale = New("UIScale", { Parent = corner })
local STICK_CLEAR = 96
local function KeepUnderMap(map: GuiObject)
	local inset = gui.AbsolutePosition
	local top = map.AbsolutePosition.Y + map.AbsoluteSize.Y + 8 - inset.Y
	local natural = corner.AbsoluteSize.Y / math.max(cardScale.Scale, 0.01)
	local room = gui.AbsoluteSize.Y - STICK_CLEAR - top
	HudLayout.Put("Ammo", corner, Vector2.zero, UDim2.fromOffset(map.AbsolutePosition.X - inset.X, top), math.clamp(room / math.max(natural, 1), 0.6, 1))
end



local NUMBER_ROOM = 72
local function KeepRightOfMap()
	if HudLayout.Moved("Map") or not HudLayout.On("Map") then
		local touch = UIStyle.Touch()
		HudLayout.Put("Ammo", corner, Vector2.new(0, if touch then 0 else 1), if touch then UDim2.fromOffset(8, 8) else UDim2.new(0, 16, 1, -16), 1)
		return
	end
	local miniGui = LocalPlayer.PlayerGui:FindFirstChild("Minimap")
	local map = miniGui and miniGui:FindFirstChild("Minimap", true)
	if not (map and map:IsA("GuiObject") and map.Visible and miniGui.Enabled and map.AbsoluteSize.X > 0) then
		HudLayout.Put("Ammo", corner, Vector2.one, UDim2.new(1, -16, 1, -16), 1)
		return
	end
	if UIStyle.Touch() then KeepUnderMap(map) return end
	local inset = gui.AbsolutePosition
	local left = map.AbsolutePosition.X + map.AbsoluteSize.X + 10 - inset.X
	local bottom = map.AbsolutePosition.Y + map.AbsoluteSize.Y - inset.Y
	local toolbar = LocalPlayer.PlayerGui:FindFirstChild("Toolbar")
	local bar = toolbar and toolbar:FindFirstChild("Bar")
	local usual = HudLayout.On("Toolbar") and not HudLayout.Moved("Toolbar") and HudLayout.Get("Toolbar").d == 0
	if usual and bar and bar.AbsoluteSize.X > 0 and left + CARD_WIDTH * HudLayout.Size("Ammo") > bar.AbsolutePosition.X - inset.X - NUMBER_ROOM * TvSize.Hud() then
		left, bottom = map.AbsolutePosition.X - inset.X, map.AbsolutePosition.Y - inset.Y - 8
	end
	HudLayout.Put("Ammo", corner, Vector2.new(0, 1), UDim2.fromOffset(left, bottom), 1)
end




local controls = New("Frame", { Name = "Hints", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -16), AutomaticSize = Enum.AutomaticSize.XY,
	Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1, BorderSizePixel = 0, Parent = gui }, {
	New("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Right }),
	New("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }),
})
local function PlaceKeys()
	local _, area = HudLayout.Area()
	HudLayout.Put("Keys", controls, Vector2.one, UDim2.new(1, -16, 1, -16),
		if HudFold.Is("Keys", HudFold.Large) then FoldLayout.Keys(area, HudLayout.Size("Keys")) else 1)
end
PlaceKeys()

local head = New("Frame", { Name = "Head", LayoutOrder = 0, BackgroundTransparency = 1, Size = UDim2.fromOffset(FoldLayout.Room(false), 20), Parent = controls })
local headName = New("TextLabel", { Name = "Name", Size = UDim2.new(1, -FoldLayout.Room(false) / 2, 1, 0), FontFace = theme.Bold, TextSize = 12, TextColor3 = WHITE,
	Text = "Keys", Visible = false, Parent = head })
UIStyle.Dress(headName, theme.HudBox or theme.Small)
UIStyle.Outline(headName)
HudFold.Add("Keys", controls, Vector2.new(0, 18), false)

task.spawn(function()
	while true do
		KeepRightOfMap()
		PlaceKeys()
		task.wait(0.5)
	end
end)
HudLayout.Placed:Connect(function(id: string)
	if id == "Map" or id == "Toolbar" then KeepRightOfMap() end
end)

local KEYS_TAB = 66
local rows = {}
local function PaintRow(row)
	local colour = HudLayout.Colour("Keys", WHITE)
	row.Action.TextColor3, row.Key.TextColor3 = colour, colour
	HudLayout.Fade("Keys", row)
end
local function Row(i: number)
	local row = rows[i]
	if row then return row end
	row = New("Frame", { LayoutOrder = i, BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 20), AutomaticSize = Enum.AutomaticSize.X, Parent = controls }, {
		New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	New("TextLabel", { Name = "Action", LayoutOrder = 1, BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 20),
		FontFace = theme.Bold, TextSize = 14, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Right, Parent = row })
	local key = New("TextLabel", { Name = "Key", LayoutOrder = 2, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(20, 20),
		FontFace = theme.Bold, TextSize = 12, TextColor3 = WHITE, Parent = row }, {
		New("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }),
	})
	UIStyle.Dress(key, theme.HudBox or theme.Small)
	UIStyle.Outline(row.Action)
	UIStyle.Stronger(row.Action)
	UIStyle.Outline(key)
	PaintRow(row)
	rows[i] = row
	return row
end

local shownControls, listed = "", 0

local function ShowKeys()
	local folded = HudFold.Is("Keys", HudFold.Folded)
	for i, row in rows do row.Visible = i <= listed and not folded end
	headName.Visible = folded
	head.Size = UDim2.fromOffset(if folded then KEYS_TAB else FoldLayout.Room(false), 20)
	controls.Visible = shownControls ~= "" and LocalPlayer:GetAttribute("MenuOpen") ~= true and HudLayout.On("Keys")
end
local function ShowControls(list: { { string } })
	local text = ""
	for _, entry in list do text ..= entry[1] .. entry[2] .. "|" end
	if text == shownControls then return end
	shownControls, listed = text, #list
	for i, entry in list do
		local row = Row(i)
		row.Key.Text, row.Action.Text = entry[1], entry[2]
	end
	ShowKeys()
end
LocalPlayer:GetAttributeChangedSignal("MenuOpen"):Connect(ShowKeys)
HudLayout.Watch("Keys", function()
	for _, row in rows do PaintRow(row) end
	headName.TextColor3 = HudLayout.Colour("Keys", WHITE)
	HudLayout.Fade("Keys", headName)
	PlaceKeys()
	ShowKeys()
end)



local card = New("Frame", { LayoutOrder = 0,
	Size = UDim2.fromOffset(CARD_WIDTH, 0), AutomaticSize = Enum.AutomaticSize.Y, Visible = false, Parent = corner }, {
	New("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }),
	New("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 10), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }),
})

local top = New("Frame", { LayoutOrder = 1, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 18), Parent = card })
local gunName = New("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, -60, 1, 0), FontFace = theme.Bold, TextSize = 14,
	TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = top })
local mode = New("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromOffset(0, 18),
	AutomaticSize = Enum.AutomaticSize.X, FontFace = theme.Bold, TextSize = 12, TextColor3 = WHITE, Parent = top }, {
	New("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }),
})
UIStyle.Dress(mode, theme.HudBox or theme.Small)

local counts = New("Frame", { LayoutOrder = 2, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40), Parent = card }, {
	New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Bottom, Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder }),
})
local magLabel = New("TextLabel", { LayoutOrder = 1, BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 40),
	FontFace = theme.Bold, TextSize = 40, TextColor3 = WHITE, TextYAlignment = Enum.TextYAlignment.Bottom, Parent = counts })
local magScale = New("UIScale", { Parent = magLabel })
local reserveLabel = New("TextLabel", { LayoutOrder = 2, BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 30),
	FontFace = theme.Bold, TextSize = 18, TextColor3 = WHITE, TextYAlignment = Enum.TextYAlignment.Bottom, Parent = counts })

local ROUND_COLOURS = { HP = Color3.fromRGB(235, 200, 120), AP = Color3.fromRGB(150, 200, 255), LT = Color3.fromRGB(180, 180, 180),
	INC = Color3.fromRGB(255, 130, 60), EXP = Color3.fromRGB(255, 210, 80), SUB = Color3.fromRGB(170, 220, 170) }

local roundsLabel = New("TextLabel", { LayoutOrder = 3, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 16), RichText = true,
	FontFace = theme.Bold, TextSize = 12, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left,
	TextTruncate = Enum.TextTruncate.AtEnd, Parent = card })

local pips = New("Frame", { LayoutOrder = 4, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 6), Parent = card })
local pipList = {}
local bar = New("Frame", { BackgroundColor3 = WHITE, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Visible = false, Parent = pips },
	{ New("UICorner", { CornerRadius = UDim.new(1, 0) }) })

local status = New("TextLabel", { LayoutOrder = 5, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 16), FontFace = theme.Bold, TextSize = 12,
	TextColor3 = GREY, TextXAlignment = Enum.TextXAlignment.Left, Parent = card })




local barrelRow = New("Frame", { LayoutOrder = 6, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 20), Visible = false, Parent = card })
local barrelTrack = New("Frame", { Position = UDim2.fromOffset(0, 0), Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = WHITE,
	BackgroundTransparency = 0.82, BorderSizePixel = 0, Parent = barrelRow }, { New("UICorner", { CornerRadius = UDim.new(1, 0) }) })
local barrelFill = New("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, Parent = barrelTrack },
	{ New("UICorner", { CornerRadius = UDim.new(1, 0) }) })
local barrelLabel = New("TextLabel", { Position = UDim2.fromOffset(0, 6), Size = UDim2.new(1, 0, 0, 14), BackgroundTransparency = 1,
	FontFace = theme.Bold, TextSize = 12, TextColor3 = GREY, TextXAlignment = Enum.TextXAlignment.Left,
	TextTruncate = Enum.TextTruncate.AtEnd, Parent = barrelRow })
local subtle, white = true, WHITE
local ammoOn, ammoSample = true, false
local function UpdateBarrel(gun, rounds: string)
	local tool = gun.Tool
	local health = BarrelWear.Health(tool)
	local shots = BarrelWear.Shots(tool)
	barrelRow.Visible = health < (if subtle and not shots then 0.5 else 1)
	if not barrelRow.Visible then return end
	barrelFill.Size = UDim2.fromScale(health, 1)
	barrelFill.BackgroundColor3 = if health <= 0 then RED elseif health < 0.25 then AMBER else WHITE
	barrelLabel.TextColor3 = if health <= 0 then RED else GREY
	if health <= 0 then
		barrelLabel.Text = if shots then "Broken" else "Barrel broken"
		return
	end
	if shots then
		local left = math.max(1, math.round(health * shots))
		barrelLabel.Text = ("%d %s left"):format(left, if left == 1 then "shot" else "shots")
		return
	end
	local firemode = tool:FindFirstChild("Firemode")
	local rates = gun.Settings.FireRates or {}
	local rpm = rates[if firemode and firemode.Value ~= "" then firemode.Value else "Semi"] or rates.Semi or 0
	for _, r in rates do rpm = if rpm > 0 then rpm else r end
	local wear = BarrelWear.PerShot(tool, rounds, rpm)
	if wear > 0 then
		local left = math.floor(health / wear)
		barrelLabel.Text = ("Barrel %d%%   %d %s"):format(math.ceil(health * 100), left, if left == 1 then "shot" else "shots")
	else
		barrelLabel.Text = ("Barrel %d%%"):format(math.ceil(health * 100))
	end
end


local function ApplyLook(own)
	subtle, white = own.k ~= 2, HudLayout.Colour("Ammo", WHITE)
	ammoOn, ammoSample = HudLayout.On("Ammo"), HudLayout.Sample("Ammo")
	local base = theme.HudBox or theme.Panel
	local box = HudLayout.Style("Ammo", base)
	box.Color = base.Color
	UIStyle.Dress(card, box)
	local outline = card:FindFirstChild("StyleOutline")
	if outline then outline.Enabled = not subtle end
	if subtle then card.BackgroundTransparency = 1 end
	card.Size = UDim2.fromOffset(if subtle then 150 else CARD_WIDTH, 0)
	local pad, list = card:FindFirstChildOfClass("UIPadding"), card:FindFirstChildOfClass("UIListLayout")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, if subtle then 4 else 12), UDim.new(0, if subtle then 0 else 12)
	pad.PaddingBottom = UDim.new(0, if subtle then 4 else 10)
	list.Padding = UDim.new(0, if subtle then 0 else 4)
	top.Visible = not subtle
	pips.Visible = not subtle
	reserveLabel.Visible, roundsLabel.Visible = own.k ~= 3, own.k ~= 3
	counts.Size = UDim2.new(1, 0, 0, if subtle then 26 else 40)
	magLabel.Size, magLabel.TextSize = UDim2.fromOffset(0, if subtle then 26 else 40), if subtle then 26 else 40
	reserveLabel.Size, reserveLabel.TextSize = UDim2.fromOffset(0, if subtle then 22 else 30), if subtle then 14 else 18
	roundsLabel.TextSize, status.TextSize = if subtle then 14 else 12, if subtle then 14 else 12
	barrelTrack.Visible = not subtle
	barrelLabel.Position = UDim2.fromOffset(0, if subtle then 0 else 6)
	for _, label in { gunName, mode, reserveLabel, roundsLabel } do label.TextColor3 = white end

	for _, part in { top, counts, roundsLabel, bar, status, barrelRow } do HudLayout.Fade("Ammo", part) end
end


for _, label in { gunName, mode, magLabel, reserveLabel, roundsLabel, status, barrelLabel } do UIStyle.Outline(label) end
HudLayout.Watch("Ammo", ApplyLook)



local function LayoutPips()
	local n = #pipList
	if n == 0 then return end
	local width = math.floor(pips.AbsoluteSize.X / math.max(cardScale.Scale, 0.01) + 0.01)
	local gap = if n > 20 then 2 else 3
	local each = math.max(1, math.floor((width - gap * (n - 1)) / n))
	local left = math.floor((width - (each * n + gap * (n - 1))) / 2)
	for i, p in pipList do
		p.Size = UDim2.new(0, each, 1, 0)
		p.Position = UDim2.fromOffset(left + (i - 1) * (each + gap), 0)
	end
end
pips:GetPropertyChangedSignal("AbsoluteSize"):Connect(LayoutPips)

local pipCount = 0
local function BuildPips(n: number)
	if n == pipCount then return end
	pipCount = n
	for _, p in pipList do p:Destroy() end
	table.clear(pipList)
	local useBar = n > MAX_PIPS
	bar.Visible = useBar
	if useBar then return end
	for i = 1, n do
		pipList[i] = New("Frame", { BorderSizePixel = 0, BackgroundColor3 = WHITE, Parent = pips },
			{ New("UICorner", { CornerRadius = UDim.new(0, 1) }) })
	end
	LayoutPips()
end



local current = nil
local lastAmmo = -1

local function GunFor(tool: Tool?)
	if not tool or not tool:HasTag("Gun") then return nil end
	if current and current.Tool == tool then return current end
	local settings = GunMods.For(tool)
	if not settings then return nil end
	local modes = 0
	if settings.FireModes and settings.FireModes.ChangeFiremode then
		for _, m in settings.FireModeOrder or {} do
			if settings.FireModes[m] then modes += 1 end
		end
	end
	current = { Tool = tool, AmmoType = AmmoTypes.Of(tool), MagSize = settings.MagSize or 1, Modes = modes, ReloadTime = settings.ReloadTime or 1.6, Settings = settings }
	lastAmmo = -1
	BuildPips(current.MagSize)
	return current
end

local function Punch()
	magScale.Scale = 1.12
	TweenService:Create(magScale, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end


local function Fill(lit: number, share: number, colour: Color3)
	for i, p in pipList do
		p.BackgroundTransparency = HudLayout.Clear("Ammo", if i <= lit then 0 else 0.82)
		p.BackgroundColor3 = colour
	end
	bar.Size = UDim2.fromScale(math.clamp(share, 0, 1), 1)
	bar.BackgroundColor3 = colour
end


local function DrawSample()
	BuildPips(30)
	Fill(24, 0.8, white)
	gunName.Text, mode.Text = "", "SEMI"
	magLabel.Text, magLabel.TextColor3 = "24", white
	reserveLabel.Text, roundsLabel.Text = "/ 90", "5.56"
	status.Visible, barrelRow.Visible = false, false
end

local function UpdateCard(gun)
	local tool = gun.Tool
	local ammoValue, reserveValue = tool:FindFirstChild("Ammo"), tool:FindFirstChild("ReserveAmmo")
	local ammo = if ammoValue then ammoValue.Value else 0

	local reserve = (if reserveValue then reserveValue.Value else 0)
		+ AmmoTypes.Count(AmmoTypes.Kind(gun.AmmoType, AmmoTypes.Loaded(gun.Tool)), { LocalPlayer:FindFirstChildOfClass("Backpack"), LocalPlayer.Character })
	local firemode = tool:FindFirstChild("Firemode")
	local rounds = AmmoTypes.Loaded(tool)
	gunName.Text = string.upper(tool.Name)
	local calibre = AmmoTypes.Calibre(tool)
	local colour = (ROUND_COLOURS[rounds] or white):ToHex()
	local modeName = if firemode and firemode.Value ~= "" then firemode.Value else "Semi"
	roundsLabel.Text = (if subtle then modeName elseif calibre and calibre ~= "Flare" then calibre else "")
		.. (if rounds ~= "" then ('  <font color="#%s">%s</font>'):format(colour, AmmoTypes.VariantName(rounds, AmmoTypes.Of(tool))) else "")
	mode.Text = string.upper(modeName)
	UpdateBarrel(gun, rounds)
	if ammo ~= lastAmmo then
		if ammo < lastAmmo then Punch() end
		lastAmmo = ammo
	end
	magLabel.Text = tostring(ammo)
	local infinite = AmmoTypes.Infinite(tool)
	reserveLabel.Text = "/ " .. (if infinite then "∞" else reserve)
	local share = ammo / math.max(gun.MagSize, 1)
	local color = if ammo == 0 then RED elseif share <= LOW_SHARE then AMBER else white
	magLabel.TextColor3 = color

	local progress = GunTiming.ReloadProgress(tool, true) or GunTiming.ReloadProgress(tool, false)
	local reloading = progress ~= nil
	if reloading and AmmoTypes.ShellFed(tool) then
		Fill(ammo, share, GREY)
	else
		Fill(if progress then math.floor(progress * #pipList) else ammo, progress or share, if reloading then GREY else color)
	end

	local carrying = LocalPlayer.Character and LocalPlayer.Character:GetAttribute("Carrying")
	if reloading then
		status.Text, status.TextColor3 = "Reloading", white
	elseif ammo == 0 and reserve == 0 and not infinite then
		status.Text, status.TextColor3 = "Empty", RED
	elseif ammo > 0 and (tool:GetAttribute("SlideLocked") or (tool:GetAttribute("Chambered") ~= true and not GunTiming.NoChamber(tool))) then
		status.Text, status.TextColor3 = if carrying then "Drop player" else "Chambering", if carrying then RED else white
	elseif ammo == 0 then
		status.Text, status.TextColor3 = "Reload" .. ReloadKey(), RED
	elseif share <= LOW_SHARE and (reserve > 0 or infinite) then
		status.Text, status.TextColor3 = "Low" .. ReloadKey(), AMBER
	else
		status.Text, status.TextColor3 = if subtle then "" else "Loaded", GREEN
	end
	status.Visible = status.Text ~= ""
end


local function CanChangeRounds(tool: Tool): boolean
	if AmmoTypes.StandardOnly(tool) then return false end
	if AmmoTypes.Infinite(tool) then return #AmmoTypes.Order > 1 and AmmoTypes.Of(tool) ~= "Flare" end
	local loaded, ammo, reserve = AmmoTypes.Loaded(tool), tool:FindFirstChild("Ammo"), tool:FindFirstChild("ReserveAmmo")
	local inGun = (if ammo then ammo.Value else 0) + (if reserve then reserve.Value else 0)
	for _, entry in AmmoTypes.Carried(tool, { LocalPlayer:FindFirstChildOfClass("Backpack"), LocalPlayer.Character }) do
		if entry[1] ~= loaded or inGun == 0 then return true end
	end
	return false
end


local function AddGoggles(list: { { string } }, character: Model)
	local worn = character:GetAttribute("NightVision") == true
	local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
	if worn or (backpack and backpack:FindFirstChild("Night Vision Goggles")) then
		table.insert(list, { K("NightVision"), if worn then "Goggles off" else "Goggles on" })
	end
end


local function AddRail(list: { { string } }, character: Model, tool: Tool)
	local rail = GunMods.FittedBySlot(tool).Rail
	if rail then
		table.insert(list, { (if RailKey.Shared(character) then "Hold " else "") .. K("Rail"),
			(if rail:find("Laser") then "Laser" else "Light") .. (if tool:GetAttribute("RailOff") then " on" else " off") })
	end
end


local function WithAll(list: { { string } }, keyboard: boolean): { { string } }
	table.insert(list, { if keyboard then K("Controls") else "Hold Select", "All controls" })
	return list
end

local function ControlsFor(character: Model?, tool: Tool?, gun): { { string } }
	if not character then return {} end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then return {} end
	if character:GetAttribute("Downed") then
		return if character:GetAttribute("CarriedBy") then {} else WithAll({ { K("Drop"), "Give up" } }, true)
	end
	local dive = character:GetAttribute("Skydive")
	if dive == "Fall" then return WithAll({ { "W", "Dive" }, { "S", "Level out" }, { "A / D", "Steer" }, { "Space", "Parachute" } }, true) end
	if dive == "Chute" then return WithAll({ { "W", "Faster" }, { "S", "Slower" }, { "A / D", "Steer" } }, true) end
	local list = {}
	local carrying = character:GetAttribute("Carrying") ~= nil
	local tip = tool and ItemTips.For(tool)
	local swaps = ShoulderSwap.Works(character)
	if gun then
		table.insert(list, { K("Fire"), "Fire" })
		table.insert(list, { K("Aim"), "Aim" })
		if swaps then table.insert(list, { K("Shoulder"), "Swap shoulder" }) end
		if not carrying then
			table.insert(list, { K("Reload"), "Reload" })
			if tool and CanChangeRounds(tool) then table.insert(list, { "Hold " .. K("Reload"), "Change rounds" }) end
			if gun.Modes > 1 then table.insert(list, { K("FireMode"), "Fire mode" }) end
			table.insert(list, { K("Lower"), "Lower" })
			if tool and MeleeConfig.Of(tool) then table.insert(list, { K("Kick"), "Bash" }) end
			table.insert(list, { K("Unload"), "Unload" })
		end
		if tool then AddRail(list, character, tool) end
	elseif tool and tool:GetAttribute("AmmoType") then
		table.insert(list, { "LMB", "Give" })
	elseif tool and tool:GetAttribute("Melee") then
		table.insert(list, { "LMB", "Swing" })
		table.insert(list, { "Hold LMB", "Heavy swing" })
		table.insert(list, { "Hold RMB", "Block" })
		table.insert(list, { K("Kick"), "Kick" })
		local config = MeleeConfig.Weapons[tool:GetAttribute("Melee")]
		if config and MeleeConfig.Attack(config, "Grab") then table.insert(list, { K("Grab"), "Grab" }) end
		if tip and tip.Held[1] ~= "LMB" then table.insert(list, tip.Held) end
	elseif tip then
		table.insert(list, tip.Held)
	elseif tool and tool.Name == "Car Key" then
		table.insert(list, { "LMB", "Lock" })
	elseif tool and tool.Name == "Amaz1 Scanner" then
		table.insert(list, { "LMB", "Next" })
	elseif tool and tool.Name ~= "Phone" and not tool:GetAttribute("TwoHands") then
		table.insert(list, { "LMB", "Use" })
	end
	if carrying then
		table.insert(list, { K("Drop"), "Put down" })
	elseif not tool and not gun then
		table.insert(list, { K("Sprint"), "Sprint" })
		table.insert(list, { K("Crouch"), "Crouch" })
		table.insert(list, { K("Map"), "Map" })
		table.insert(list, { "Alt", "Look around" })
		if character and character:GetAttribute("Headphones") then table.insert(list, { K("Radio"), "Music" }) end
		table.insert(list, { K("Phone"), "Phone" })
		table.insert(list, { "Tab", "Players" })
	end
	if swaps and not gun then table.insert(list, { K("Shoulder"), "Swap shoulder" }) end
	AddGoggles(list, character)
	return if #list == 0 and tool and tool.Name == "Phone" then list else WithAll(list, true)
end


local CAR_ROWS = { { "HandBrake", "Handbrake" }, { "CycleCameraMode", "Camera" } }
local KEY_NAMES = { LeftShift = "Shift", RightShift = "Shift", LeftControl = "Ctrl", RightControl = "Ctrl", Space = "Space" }
local function DrivingControls(seat: BasePart, keyboard: boolean): { { string } }
	local rig = seat.Parent
	local car = rig and rig.Parent
	if rig and rig:HasTag("WaterCraft") then return { { if keyboard then "E" else "X", "Get off" } } end
	if car and car.Name == "ToyTanks" then
		return if keyboard then { { "LMB", "Fire" }, { "R", "Switch gun" }, { "Wheel", "Zoom" }, { "F", "Get out" } } else { { "R1", "Fire" }, { "X", "Switch gun" }, { "R3", "Zoom" }, { "B", "Get out" } }
	end
	if rig and rig.Name == "PassengerSeats" then
		local whole = car and car.Parent
		local out = { if keyboard then "Space" else "A", if whole and whole:GetAttribute("Bike") then "Get off" else "Get out" }
		local swap = { if keyboard then K("Seat") else "Y", "Change seat" }
		return if seat.Name == "Gunner" then { { if keyboard then "LMB" else "RT", "Fire" }, { K("Reload"), "Reload" }, swap, out } else { swap, out }
	end
	local inputs = rig and rig:FindFirstChild("Inputs")
	if not (car and inputs) then return {} end
	local function Key(action: string): string
		local code = inputs:GetAttribute((if keyboard then "keyboard" else "gamepad") .. action .. "KeyCode")
		if not code then return "?" end
		if KEY_NAMES[code.Name] then return KEY_NAMES[code.Name] end
		local text = if keyboard then UserInputService:GetStringForKeyCode(code) else ""
		return if text ~= "" then text else (code.Name:gsub("^Button", ""))
	end
	local list = {}
	if seat.Name == "DriverSeat" then
		local held = LocalPlayer:GetAttribute("PadDrive") and LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Tool")
		if held and held:HasTag("Gun") then
			table.insert(list, { "RB", "Fire" })
			table.insert(list, { "D-Right", "Reload" })
		end
		for _, row in CAR_ROWS do table.insert(list, { Key(row[1]), row[2] }) end
		if keyboard and not car:GetAttribute("Bicycle") then table.insert(list, { K("IndicateLeft") .. " / " .. K("IndicateRight"), "Indicate" }) end
		if keyboard and not car:GetAttribute("Bike") then table.insert(list, { K("LookBack"), "Look back" }) end
		if keyboard then table.insert(list, { "Scroll", "Zoom" }) end
		if car:GetAttribute("Bike") then table.insert(list, { if keyboard then "Ctrl" else "D-Up", if car:GetAttribute("Bicycle") then "Wheelie, flip" else "Wheelie" }) end
		if car:GetAttribute("Bicycle") then table.insert(list, { if keyboard then "Space" else "A", "Hop" }) end
		table.insert(list, { if keyboard then K("Horn") else "L3", if car:GetAttribute("Bicycle") then "Bell" else "Horn" })
	end
	if not car:GetAttribute("Bicycle") then
		table.insert(list, { if keyboard then K("Radio") else "D-Left", "Radio" })
		if keyboard and (car:GetAttribute("RadioStation") or 0) > 0 then table.insert(list, { K("RadioSkip"), "Skip song" }) end
	end
	local others = rig:FindFirstChild("PassengerSeats")
	if others and #others:GetChildren() > 0 then table.insert(list, { if keyboard then K("Seat") else "Y", "Change seat" }) end
	if keyboard and car:GetAttribute("Owner") == LocalPlayer.UserId then table.insert(list, { K("CarKeys"), "Seats" }) end
	table.insert(list, { Key("Exit"), if car:GetAttribute("Bike") then "Get off" else "Get out" })
	return list
end

local controlsAt, controlsTool, controlsSeat = 0, nil, nil
local cardAt, cardTool = 0, nil
RunService.RenderStepped:Connect(function()
	local character = LocalPlayer.Character
	local tool = character and (GunSpread.Mounted(character) or character:FindFirstChildOfClass("Tool"))
	local gun = GunFor(tool)
	if not gun then current = nil end
	card.Visible = (gun ~= nil or ammoSample) and ammoOn and not LocalPlayer:GetAttribute("HudCovered")


	if gun then
		local ammo = gun.Tool:FindFirstChild("Ammo")
		if gun.Tool ~= cardTool or os.clock() - cardAt > 0.1 or (ammo and ammo.Value ~= lastAmmo)
			or GunTiming.ReloadProgress(gun.Tool, true) or GunTiming.ReloadProgress(gun.Tool, false) then
			cardAt, cardTool = os.clock(), gun.Tool
			UpdateCard(gun)
		end
	elseif ammoSample and os.clock() - cardAt > 0.1 then
		cardAt = os.clock()
		DrawSample()
	end
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart

	if tool == controlsTool and seat == controlsSeat and os.clock() - controlsAt < 0.2 then return end
	controlsAt, controlsTool, controlsSeat = os.clock(), tool, seat
	local touch = UIStyle.Touch()
	local keyboard = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse and not touch
	if LocalPlayer:GetAttribute("HudCovered") then
		ShowControls({})
	elseif keyboard and HudLayout.Sample("Keys") then
		if HudLayout.Editing() == "Hands" then ShowControls(ControlsFor(character, nil, nil))
		else ShowControls(ControlsFor(character, if gun then tool else nil, gun or { Modes = 2 })) end
	elseif seat then
		local list = if touch then {} else DrivingControls(seat, keyboard)
		if keyboard then
			if gun and #list > 0 and seat.Name ~= "Gunner" then
				for i, row in { { K("Fire"), "Fire" }, { K("Aim"), "Aim" }, { K("Reload"), "Reload" } } do table.insert(list, i, row) end
			end
			if gun and ShoulderSwap.Works(character) then table.insert(list, { K("Shoulder"), "Swap shoulder" }) end
			if gun then AddRail(list, character, tool) end
			AddGoggles(list, character)
		end
		ShowControls(if #list > 0 then WithAll(list, keyboard) else list)
	else
		ShowControls(if keyboard then ControlsFor(character, tool, gun) else {})
	end
end)

