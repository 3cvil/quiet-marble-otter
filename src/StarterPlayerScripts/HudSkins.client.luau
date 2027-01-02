

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local RollingNumber = require(ReplicatedStorage:WaitForChild("RollingNumber"))
local CarriedMoney = require(ReplicatedStorage:WaitForChild("CarriedMoney"))
local LevelUnlocks = require(ReplicatedStorage:WaitForChild("LevelUnlocks"))
local ShopCatalog = require(ReplicatedStorage:WaitForChild("ShopCatalog"))
local HudActions = require(ReplicatedStorage:WaitForChild("HudActions"))
local HudLayout = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("HudLayout"))
local TvSize = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("TvSize"))
local HudMenu = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("HudMenu"))
local CombatIcon = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("CombatIcon"))
local MoneyChange = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("MoneyChange"))
local HudMeter = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("HudMeter"))
local UISound = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("UISound"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local TopbarIcons = require(script.Parent:WaitForChild("TopbarIcons"))



local state = { Health = 100, MaxHealth = 100, Stamina = 200, MaxStamina = 200, Money = 0, Level = 0, LevelFrac = 0 }
local changed = Instance.new("BindableEvent")

local function NeededFor(level: number): number return 1000 * (0.5 * level * level + 0.5 * level) end
local function ReadLevel()
	local xp = player:GetAttribute("XP") or 0
	local level = 0
	while xp >= NeededFor(level + 1) and level < 500 do level += 1 end
	local low, high = NeededFor(level), NeededFor(level + 1)
	state.Level, state.LevelFrac = level, math.clamp((xp - low) / (high - low), 0, 1)
end
local function Money(n: number): string
	local s = tostring(math.floor(n))
	while true do
		local k
		s, k = s:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
		if k == 0 then break end
	end
	return "$" .. s
end

local function WatchCharacter(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	if humanoid then
		local function Hp() state.Health, state.MaxHealth = humanoid.Health, math.max(humanoid.MaxHealth, 1) changed:Fire() end
		humanoid.HealthChanged:Connect(Hp)
		humanoid:GetPropertyChangedSignal("MaxHealth"):Connect(Hp)
		Hp()
	end
	local stamina = character:WaitForChild("StaminaValue", 10) :: NumberValue?
	if stamina then
		local function St()
			state.Stamina = stamina.Value
			state.MaxStamina = math.max(state.MaxStamina, stamina.Value, 1)
			changed:Fire()
		end
		stamina.Changed:Connect(St)
		St()
	end
end
player.CharacterAdded:Connect(WatchCharacter)
if player.Character then task.spawn(WatchCharacter, player.Character) end

local function ReadMoney() state.Money = player:GetAttribute("BankBalance") or 0 changed:Fire() end
player:GetAttributeChangedSignal("BankBalance"):Connect(ReadMoney)
player:GetAttributeChangedSignal("HealTo"):Connect(function() changed:Fire() end)
player:GetAttributeChangedSignal("XP"):Connect(function() ReadLevel() changed:Fire() end)
ReadMoney()
ReadLevel()




local bankSound = Instance.new("Sound")
bankSound.SoundId = "rbxassetid://359623376"
local heard: number? = nil
task.spawn(function()
	local bank = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("UpdateGUI"):WaitForChild("Money"):WaitForChild("UpdateBankDisplay") :: RemoteEvent
	bank.OnClientEvent:Connect(function(balance: number, quiet: boolean?)
		local before = heard
		heard = balance
		if quiet or before == nil then return end
		local atm = playerGui:FindFirstChild("ATMMenu") :: ScreenGui?
		if balance <= before and not (atm and atm.Enabled) then
			UISound.Play("Buy")
			return
		end
		local sound = bankSound:Clone()
		sound.Parent = SoundService
		sound:Play()
		sound.Ended:Once(function() sound:Destroy() end)
	end)
end)



local function New(class: string, props: { [string]: any }, children: { Instance }?): any
	local object = Instance.new(class)
	for k, v in props do if k ~= "Parent" then object[k] = v end end
	for _, child in children or {} do child.Parent = object end
	if props.Parent then object.Parent = props.Parent end
	return object
end
local THEME = UIStyle.Current()
local function Label(size: number, colour: Color3, props: { [string]: any }): TextLabel
	props.FontFace, props.TextColor3 = THEME.Bold, colour
	return UIStyle.Label("", size, props)
end
local Stronger = UIStyle.Stronger
local WHITE = Color3.new(1, 1, 1)
local function Hex(s: string) return Color3.fromHex(s) end







local SIDE_WIDTH = 60
local TOP_BAR = 58


local overChange = Label(15, WHITE, { Name = "Change", Size = UDim2.fromOffset(0, 26), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 4),
	AutomaticSize = Enum.AutomaticSize.X, TextXAlignment = Enum.TextXAlignment.Right, Visible = false })
UIStyle.Dress(overChange, THEME.Panel)
New("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), Parent = overChange })
TvSize.Grow(overChange, TvSize.Hud)
overChange.Parent = New("ScreenGui", { Name = "MoneyOver", ResetOnSpawn = false, DisplayOrder = 60, ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets, Parent = playerGui })

local LEVEL_WORDS = { "Level %d", "%d", "Lv %d" }
local function Subtle(root: ScreenGui)
	local RED, GREEN = Color3.fromRGB(240, 100, 95), Color3.fromRGB(120, 200, 110)
	local links: { RBXScriptConnection }, stops: { () -> () } = {}, {}
	root.Destroying:Connect(function()
		for _, link in links do link:Disconnect() end
		for _, stop in stops do stop() end
	end)
	local function On(signal: RBXScriptSignal, fn: (...any) -> ()) table.insert(links, signal:Connect(fn)) end

	local vitals = New("Frame", { Name = "Vitals", BackgroundTransparency = 1, Parent = root })
	local side = New("Frame", { Name = "Number", AnchorPoint = Vector2.new(1, 0.5), Size = UDim2.fromOffset(SIDE_WIDTH, 22), BackgroundTransparency = 1, Visible = false, Parent = root })
	local sideScale = New("UIScale", { Parent = side })
	local meter: HudMeter.Meter, meterFor
	local function DrawHealth(instant: boolean?)
		local stamina = if HudLayout.Sample("Health") then 0.7 else math.clamp(state.Stamina / state.MaxStamina, 0, 1)
		meter.Draw(math.clamp(state.Health / state.MaxHealth, 0, 1), stamina, state.Health, instant, math.clamp((player:GetAttribute("HealTo") or 0) / state.MaxHealth, 0, 1))
	end


	local combat, beside = CombatIcon.New(root), false
	table.insert(stops, combat.Destroy)
	local function PlaceCombat()
		local edge, tall = CombatIcon.EDGE, CombatIcon.SIZE * HudLayout.Size("Combat")
		local corner, area = HudLayout.Area()
		corner -= root.AbsolutePosition
		local function Put(x: number, y: number, anchor: Vector2)
			HudLayout.Put("Combat", combat.Object, anchor, UDim2.fromOffset(math.round(x), math.round(y)), 1)
		end
		if beside then
			local x, y, right = side.Position.X.Offset, side.Position.Y.Offset, side.AnchorPoint.X
			if HudLayout.Get("Health").n ~= 1 then return Put(x + (if right == 1 then edge else -edge), y, Vector2.new(right, 0.5)) end
			local left, half = x - right * SIDE_WIDTH * sideScale.Scale - edge, 11 * sideScale.Scale - 1
			if y - half - tall >= corner.Y then return Put(left, y - half, Vector2.new(0, 1)) end
			return Put(left, y + half, Vector2.zero)
		end
		local at, size = vitals.AbsolutePosition - root.AbsolutePosition, vitals.AbsoluteSize
		if at.X - tall >= corner.X then return Put(at.X, at.Y + size.Y / 2, Vector2.new(1, 0.5)) end

		if HudLayout.Moved("Health") and at.X + size.X + tall <= corner.X + area.X then return Put(at.X + size.X, at.Y + size.Y / 2, Vector2.new(0, 0.5)) end
		if at.Y - tall >= corner.Y then return Put(at.X, at.Y, Vector2.new(0, 1)) end
		return Put(at.X, at.Y + size.Y, Vector2.zero)
	end


	local toolbar: GuiObject? = nil
	local function Dock()
		local own, size, bar = HudLayout.Get("Health"), HudLayout.Size("Health"), toolbar
		local noBar = not HudLayout.On("Toolbar") or HudLayout.Get("Toolbar").d == 1
		local line = own.k == 1 and not HudLayout.Moved("Health") and not noBar
		local look = table.concat({ own.k, own.o, own.c or "", own.n, own.t, tostring(line) }, " ")
		if look ~= meterFor then
			if meter then meter.Destroy() end
			meterFor, meter = look, HudMeter.New(own.k, vitals, if line then side else nil)
			vitals.Size = UDim2.fromOffset(meter.Size.X, meter.Size.Y)
			DrawHealth(true)
		end

		local covered = player:GetAttribute("BarCovered") == true or player:GetAttribute("ListOverBar") == true
		local showing = HudLayout.On("Health") and not covered
		combat.Cover(covered)
		vitals.Visible = showing and not (line and player:GetAttribute("ScopeUp"))
		if noBar or not (bar and bar.AbsoluteSize.X > 0) then
			HudLayout.Put("Health", vitals, Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -90), 1)
			side.Visible, beside = false, false
			PlaceCombat()
			return
		end
		local at = bar.AbsolutePosition - root.AbsolutePosition
		if line then vitals.Size = UDim2.fromOffset(bar.AbsoluteSize.X / size, meter.Size.Y) end
		if bar.AbsolutePosition.Y - HudLayout.Area().Y < math.max(40, meter.Size.Y * size + 3) then
			HudLayout.Put("Health", vitals, Vector2.zero, UDim2.fromOffset(at.X, at.Y + bar.AbsoluteSize.Y + 3), 1)
		else
			HudLayout.Put("Health", vitals, Vector2.new(0, 1), UDim2.fromOffset(at.X, at.Y - 3), 1)
		end

		local swapped, right = HudLayout.Mirrored(), at.X + bar.AbsoluteSize.X
		local room = if swapped then root.AbsoluteSize.X - right else at.X
		beside = line and room > (SIDE_WIDTH + 12) * size
		side.Visible = showing and beside
		side.AnchorPoint = Vector2.new(if swapped then 0 else 1, 0.5)
		side.Position = UDim2.fromOffset(if swapped then right + 8 else at.X - 8, at.Y + bar.AbsoluteSize.Y / 2)
		sideScale.Scale = size
		PlaceCombat()
	end
	table.insert(stops, HudLayout.Watch("Health", function() Dock() DrawHealth(true) end))
	table.insert(stops, HudLayout.Watch("Toolbar", Dock))
	table.insert(stops, HudLayout.Watch("Combat", PlaceCombat))
	On(HudLayout.Placed, function(id: string) if id == "Health" then PlaceCombat() end end)
	for _, name in { "BarCovered", "ListOverBar", "ScopeUp" } do On(player:GetAttributeChangedSignal(name), Dock) end
	for _, name in { "AbsolutePosition", "AbsoluteSize" } do On(root:GetPropertyChangedSignal(name), Dock) end
	task.spawn(function()
		local bar = playerGui:WaitForChild("Toolbar"):WaitForChild("Bar")
		if not root.Parent then return end
		toolbar = bar
		for _, name in { "AbsolutePosition", "AbsoluteSize" } do On(bar:GetPropertyChangedSignal(name), Dock) end
		Dock()
	end)


	local moneyGroup = New("CanvasGroup", { Name = "Money", BackgroundTransparency = 1, Parent = root })
	local levelGroup = New("CanvasGroup", { Name = "Level", BackgroundTransparency = 1, Parent = root })

	local carried = Stronger(Label(15, WHITE, { Name = "Cash", Size = UDim2.fromOffset(0, 24),
		AutomaticSize = Enum.AutomaticSize.X, RichText = true, TextXAlignment = Enum.TextXAlignment.Right, Parent = root }))

	local infoRoom = New("UIPadding", { Parent = carried })
	local info = New("TextButton", { Name = "DirtyInfo", Text = "", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, 13, 0.5, 0),
		Size = if UIStyle.Touch() then UDim2.fromOffset(24, 40) else UDim2.fromOffset(24, 24), Visible = false, Parent = carried })
	local infoRing = New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(16, 16),
		BackgroundColor3 = Hex("E0A64B"), Parent = info }, { New("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
	New("TextLabel", { Text = "i", FontFace = THEME.Bold, TextSize = 13, TextColor3 = Color3.new(), BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = infoRing })
	On(info.Activated, function() if not HudLayout.Editing() then require(ReplicatedStorage.Client.WikiMenu).Open("launder") end end)
	local moneyBox = New("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -2, 0, 2), Parent = moneyGroup })
	UIStyle.Dress(moneyBox, THEME.HudBox or THEME.Small)
	local money = Label(21, WHITE, { AnchorPoint = Vector2.new(1, 0), Size = UDim2.fromOffset(166, 24),
		TextXAlignment = Enum.TextXAlignment.Right, Parent = moneyGroup })
	local rolling = RollingNumber.new(money, Money, 1.8)

	local change = Label(15, GREEN, { Name = "Change", Size = UDim2.fromOffset(0, 24), AnchorPoint = Vector2.new(1, 0), AutomaticSize = Enum.AutomaticSize.X,
		TextXAlignment = Enum.TextXAlignment.Right, Visible = false, Parent = root })
	local changeScale = New("UIScale", { Parent = change })
	local cashChange, dirtyChange = 0, 0
	local short = false
	local squeezed = false
	local lowered = false
	local ShowTop: () -> (), DrawCarried: () -> ()


	local function LeftEnd(y: number, tall: number): number
		local edge = HudLayout.Area().X
		local inset = GuiService:GetGuiInset().Y
		if y < 0 and inset > 0 then edge = math.max(edge, GuiService.TopbarInset.Min.X) end
		local at, size, there = HudLayout.Rect("Icons")
		if there and at and size and at.Y < y + tall and at.Y + size.Y > y and at.X < moneyGroup.AbsolutePosition.X then edge = math.max(edge, at.X + size.X) end
		return edge + 8
	end


	local function PlaceTop()
		local boxed, size = HudLayout.Get("Money").k == 2, HudLayout.Size("Money")
		local gap, high = if boxed then 10 else 4, if boxed then 28 else 24
		local edge = TvSize.Edge()
		local right, top = (if boxed then -10 else -12) - edge, if boxed then -TOP_BAR + 2 else -TOP_BAR + 6
		moneyGroup.Size = UDim2.fromOffset(if boxed then 174 else 170, high)
		local number = rolling.Layout.AbsoluteContentSize.X
		moneyBox.Visible = boxed and number > 0

		money.Parent = if moneyBox.Visible then moneyBox else moneyGroup
		money.Position = UDim2.new(1, if moneyBox.Visible then -8 else -gap, 0, 0)
		moneyBox.Size = UDim2.fromOffset(math.min(number / size + 16, 170), 24)
		HudLayout.Put("Money", moneyGroup, Vector2.new(1, 0), UDim2.new(1, right, 0, top), 1)

		local usual, there = not HudLayout.Moved("Money"), HudLayout.On("Money")
		HudLayout.Put("Level", levelGroup, Vector2.new(1, 0),
			UDim2.new(1, -12 - edge, 0, if usual and there then math.round(top + high * size) - 1 else -TOP_BAR + 29), 1)

		local taken, tall = number + (if boxed then 18 else 4) * size + 14, 24 * HudLayout.Size("Cash")
		local x, y = right - taken, top + (high * size - tall) / 2
		local gain = if there and change.Visible then change.AbsoluteSize.X + 14 else 0
		local cashWide = if HudLayout.On("Cash") and not HudLayout.Moved("Cash") then carried.AbsoluteSize.X else 0
		if not there then x, y = -16 - edge, -TOP_BAR + 6
		elseif not usual then
			local at, block = moneyGroup.AbsolutePosition - root.AbsolutePosition, moneyGroup.AbsoluteSize
			local corner, area = HudLayout.Area()
			corner -= root.AbsolutePosition
			x, y = at.X + block.X - taken, at.Y + (block.Y - tall) / 2
			if x - gain - cashWide < corner.X then
				x = math.max(at.X + block.X - gap * size, corner.X + gain + cashWide)
				y = if at.Y + block.Y + 2 + tall > corner.Y + area.Y then at.Y - 2 - tall else at.Y + block.Y + 2
			end
			x -= root.AbsoluteSize.X
		end
		changeScale.Scale = size
		local low = usual and gain > 0 and root.AbsolutePosition.X + root.AbsoluteSize.X + x - gain < LeftEnd(root.AbsolutePosition.Y + y, tall)
		change.Position = if low then UDim2.new(1, right - gap * size, 0, top + high * size) else UDim2.new(1, x, 0, y + (tall - 24 * size) / 2)
		if low then gain = 0 end
		if low ~= lowered then
			lowered = low
			ShowTop()
		end
		x -= gain
		HudLayout.Put("Cash", carried, Vector2.new(1, 0), UDim2.new(1, x, 0, y), 1)


		local over = usual and cashWide > 0 and (gain > 0 or cashChange ~= 0 or dirtyChange ~= 0)
			and root.AbsolutePosition.X + root.AbsoluteSize.X + x - cashWide < LeftEnd(root.AbsolutePosition.Y + y, tall)
		if over and not short and (cashChange ~= 0 or dirtyChange ~= 0) then
			short = true
			DrawCarried()
		elseif (over and gain > 0) ~= squeezed then
			squeezed = not squeezed
			ShowTop()
		end
	end
	On(rolling.Layout:GetPropertyChangedSignal("AbsoluteContentSize"), PlaceTop)
	On(carried:GetPropertyChangedSignal("AbsoluteSize"), PlaceTop)
	On(change:GetPropertyChangedSignal("AbsoluteSize"), PlaceTop)
	On(HudLayout.Placed, function(id: string) if id == "Money" then PlaceTop() end end)

	local fees = 0
	local BankChanged = MoneyChange.New(function(sum: number)
		if sum == 0 then fees = 0 end
		overChange.Visible = false
		if not moneyGroup.Parent then return end
		change.Visible = sum ~= 0
		if sum ~= 0 then
			local spent = fees > 0 and sum + fees < 0
			change.Text = if spent then ("%s + %d%% bank fee"):format(MoneyChange.Text(sum + fees, Money(-sum - fees)), ShopCatalog.BANK_FEE)
				else MoneyChange.Text(sum, Money(math.abs(sum)))
			change.TextColor3 = if sum > 0 then GREEN else RED
			HudLayout.Fade("Money", change)
			overChange.Position = UDim2.new(1, if UIStyle.Touch() then -96 else -12 - TvSize.Edge(), 0, 4)
			overChange.Text, overChange.TextColor3, overChange.Visible = change.Text, change.TextColor3, player:GetAttribute("HudCovered") == true
		end
		ShowTop()
		PlaceTop()
	end)
	local shownMoney: number? = nil
	local function DrawMoney()
		if state.Money == shownMoney then return end
		local before = shownMoney
		shownMoney = state.Money
		rolling:Set(state.Money, before == nil)
		if not before then return end
		if not player:GetAttribute("InMenu") then
			local fee, with = string.match(player:GetAttribute("BankFee") or "", "^(%d+)|(%-?%d+)$")
			if tonumber(with) == state.Money then fees += tonumber(fee) :: number end
			BankChanged(state.Money - before)
		end

		money.TextColor3 = if state.Money > before then GREEN else RED
		local now = state.Money
		task.delay(1.1, function()
			if shownMoney == now and money.Parent then TweenService:Create(money, TweenInfo.new(0.7), { TextColor3 = HudLayout.Colour("Money", WHITE) }):Play() end
		end)
	end
	local function Changed(by: number, words: string): string
		return if by == 0 then "" else (' <font color="#%s">%s</font>'):format((if by > 0 then GREEN else RED):ToHex(), MoneyChange.Text(by, words))
	end
	function DrawCarried()
		local cash, _, dirty = CarriedMoney.Of(player)
		if cash <= 0 and dirty <= 0 and HudLayout.Sample("Cash") then cash, dirty = 420, 500 end
		local parts = {}
		if cashChange ~= 0 or (cash > 0 and not short) then
			table.insert(parts, "Cash" .. (if short or cash == 0 then "" else " " .. Money(cash)) .. Changed(cashChange, Money(math.abs(cashChange))))
		end
		if dirtyChange ~= 0 or (dirty > 0 and not short) then
			table.insert(parts, ('<font color="#E0A64B">Dirty Cash%s</font>'):format(if short or dirty == 0 then "" else ": " .. Money(dirty))
				.. Changed(dirtyChange, Money(math.abs(dirtyChange))))
		end
		info.Visible = dirty > 0 and not short
		infoRoom.PaddingRight = UDim.new(0, if info.Visible then 24 else 0)
		carried.Text = table.concat(parts, "   ")
	end
	local function CarriedChange(set: (number) -> ()): (number) -> ()
		return MoneyChange.New(function(sum: number)
			set(sum)
			if cashChange == 0 and dirtyChange == 0 then short = false end
			DrawCarried()
			PlaceTop()
		end)
	end
	local CashChanged = CarriedChange(function(sum) cashChange = sum end)
	local DirtyChanged = CarriedChange(function(sum) dirtyChange = sum end)

	local hadCash: number?, hadDirty = nil, 0
	local since = os.clock()
	On(player.CharacterAdded, function() since = os.clock() end)
	local function CountCarried()
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if not humanoid or humanoid.Health <= 0 or not player:GetAttribute("ToolsLoaded") or player:GetAttribute("InMenu") or os.clock() - since < 4 then
			hadCash = nil
			return
		end
		local cash, _, dirty = CarriedMoney.Of(player)
		local before, beforeDirty = hadCash, hadDirty
		hadCash, hadDirty = cash, dirty
		if not before then return end
		CashChanged(cash - before)
		DirtyChanged(dirty - beforeDirty)
	end
	task.spawn(function()
		while carried.Parent do
			CountCarried()
			DrawCarried()
			task.wait(0.5)
		end
	end)

	local level = Stronger(Label(13, WHITE, { TextXAlignment = Enum.TextXAlignment.Right, Parent = levelGroup }))

	local xpTrack = New("Frame", { AnchorPoint = Vector2.new(1, 0), BackgroundColor3 = WHITE, BackgroundTransparency = 0.75, BorderSizePixel = 0, Parent = levelGroup }, { New("UICorner", {}) })
	local xp = New("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, Parent = xpTrack }, { New("UICorner", {}) })

	local unlock = Stronger(Label(12, Hex("E8C05C"), { Size = UDim2.new(1, -4, 0, 14),
		TextXAlignment = Enum.TextXAlignment.Right, TextTruncate = Enum.TextTruncate.AtEnd, Parent = levelGroup }))
	local unlockFor: number? = nil
	local function DrawLevel()
		level.Text = LEVEL_WORDS[HudLayout.Get("Level").k]:format(state.Level)
		xp.Size = UDim2.fromScale(state.LevelFrac, 1)
		if unlockFor == state.Level then return end
		unlockFor = state.Level
		local name, at = LevelUnlocks.Next(state.Level)
		unlock.Text = if name then string.format("Lv %d unlocks %s", at :: number, (name:gsub("^the ", ""))) else ""
	end
	local function DressLevel()
		local own = HudLayout.Get("Level")
		local bar, number = own.k == 2, own.k == 3
		local top = if number then 22 elseif bar then 14 else 19
		unlock.Visible = own.u == 1 and not number
		unlock.Position = UDim2.fromOffset(0, if bar then 18 else 20)
		levelGroup.Size = UDim2.fromOffset(if number then 64 else 200, if unlock.Visible then unlock.Position.Y.Offset + 14 else top)
		level.Size = UDim2.new(1, if bar then -120 else -4, 0, if number then 22 else 14)
		level.TextSize = if number then 18 elseif bar then 14 else 13
		level.TextColor3 = HudLayout.Colour("Level", WHITE)
		xpTrack.Visible = not number
		xpTrack.Position = UDim2.new(1, -4, 0, if bar then 4 else 16)
		xpTrack.Size = if bar then UDim2.fromOffset(110, 6) else UDim2.fromOffset(64, 2)
		xp.BackgroundColor3 = HudLayout.Colour("Level", WHITE)
		for _, part in { xpTrack, xp } do part.UICorner.CornerRadius = UDim.new(0, if bar then 3 else 0) end
		DrawLevel()
	end


	local function Clear()
		for id, group in { Money = moneyGroup, Level = levelGroup } do group.GroupTransparency = HudLayout.Clear(id, 0) end
	end
	On(HudLayout.EditChanged, Clear)
	function ShowTop()
		local bank = player:GetAttribute("BankShown") == true
		moneyGroup.Visible = not bank and HudLayout.On("Money")
		levelGroup.Visible = not bank and HudLayout.On("Level") and not (lowered and not HudLayout.Moved("Level"))
		carried.Visible = not bank and HudLayout.On("Cash") and not squeezed
		if bank or not HudLayout.On("Money") then change.Visible = false end
	end
	On(player:GetAttributeChangedSignal("BankShown"), ShowTop)
	local function DressTop()
		ShowTop()
		HudLayout.Keep("Money", money)
		money.TextColor3 = HudLayout.Colour("Money", WHITE)
		carried.TextColor3 = HudLayout.Colour("Cash", WHITE)
		HudLayout.Fade("Cash", carried)
		DrawCarried()
		DressLevel()
		PlaceTop()
		Clear()
	end
	for _, id in { "Money", "Cash", "Level" } do table.insert(stops, HudLayout.Watch(id, DressTop)) end


	local menuIcon
	local function ToggleMenu()
		if root.Enabled then HudMenu.Toggle(root, menuIcon) end
	end
	menuIcon = TopbarIcons.Add("Interaction Menu", TopbarIcons.DrawMenu, 0, ToggleMenu, "Menu")
	HudActions.Register("Interaction Menu", 18, ToggleMenu)
	root.Destroying:Connect(function() TopbarIcons.Remove("Interaction Menu") end)

	return { Menu = ToggleMenu, Update = function()
		DrawHealth()
		if player:GetAttribute("BankBalance") then DrawMoney() end
		DrawLevel()
	end }
end



local root: ScreenGui? = nil
local active = nil
local function Apply()
	HudMenu.Close()
	if root then root:Destroy() root, active = nil, nil end
	root = New("ScreenGui", { Name = "HudSkin", ResetOnSpawn = false, DisplayOrder = 3, ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = playerGui })
	active = Subtle(root)
	root.Enabled = player:GetAttribute("HudCovered") ~= true
	changed:Fire()
end

changed.Event:Connect(function()
	if active then active.Update() end
end)
player:GetAttributeChangedSignal("HudCovered"):Connect(function()
	if root then root.Enabled = player:GetAttribute("HudCovered") ~= true end
end)
for _, name in { "MenuOpen", "WindowOpen" } do
	player:GetAttributeChangedSignal(name):Connect(function() if player:GetAttribute(name) then HudMenu.Close() end end)
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(Apply)

local selectAt = 0
UserInputService.InputBegan:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.ButtonSelect then selectAt = os.clock() end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode ~= Enum.KeyCode.ButtonSelect or os.clock() - selectAt >= 0.4 or not (active and active.Menu) then return end
	if player:GetAttribute("MenuOpen") or player:GetAttribute("PadMenu") then return end
	active.Menu()
	task.defer(function() GuiService.SelectedObject = nil end)
end)
player:SetAttribute("HudSkin", 1)
Apply()
