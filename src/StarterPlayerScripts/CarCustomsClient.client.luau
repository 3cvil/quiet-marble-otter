




local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")

local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local Afford = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("Afford"))
local CarHealth = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("CarHealth"))
local CarMended = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("CarMended"))
local CarMods = require(ReplicatedStorage:WaitForChild("CarMods"))
local CarStatus = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("CarStatus"))
local Hell = require(ReplicatedStorage:WaitForChild("Hell"))
local Notify = require(ReplicatedStorage:WaitForChild("Notify"))
local PadWay = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("PadWay"))
local PadPick = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("PadPick"))
local TuneCamera = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("TuneCamera"))
local UISound = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("UISound"))
local ShopFormat = require(ReplicatedStorage:WaitForChild("ShopCatalog")).Cost
local remotes = ReplicatedStorage:WaitForChild("RemoteEvents")
local openRE = remotes:WaitForChild("CarCustomsOpen")
local buyRF = remotes:WaitForChild("CarCustomsBuy")
local repairRF = remotes:WaitForChild("CarCustomsRepair")

local player = Players.LocalPlayer
local WHITE, GREY = Color3.new(1, 1, 1), Color3.fromRGB(190, 190, 196)
local GREEN, RED, AMBER = Color3.fromRGB(120, 200, 110), Color3.fromRGB(240, 100, 95), Color3.fromRGB(232, 186, 72)

local New, Label = UIStyle.Make, UIStyle.Label

local gui = New("ScreenGui", { Name = "CarCustoms", ResetOnSpawn = false, DisplayOrder = 9, Enabled = false, Parent = player:WaitForChild("PlayerGui") })
require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("MenuPrompts"))(gui, "Enabled")
local panel = UIStyle.Window("Southside Customs", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -112, 0.5, 0), Size = UDim2.fromOffset(340, 470), Parent = gui })
local status = Label("", 13, { Position = UDim2.fromOffset(16, 38), Size = UDim2.new(1, -76, 0, 18), TextColor3 = GREY, TextTruncate = Enum.TextTruncate.AtEnd, Parent = panel })
local list = New("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(10, 62), Size = UDim2.new(1, -20, 1, -116),
	CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, Parent = panel },
	{ New("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }) })
local buy = UIStyle.TextButton("Pick one", { TextTruncate = Enum.TextTruncate.AtEnd, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 12, 1, -12), Size = UDim2.new(1, -134, 0, 34), Parent = panel })
local done = UIStyle.TextButton("Done", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, -12), Size = UDim2.fromOffset(100, 34), Parent = panel }, true)

local car: Model? = nil
local pad: Vector3? = nil
local reach = 22
local current: { [string]: string } = {}
local owned: { [string]: boolean } = {}
local picked: { cat: string, opt: string }? = nil
local open = {}
local busy = false
local hurt = false
local bill = 0
local broken = {}
local mended = 0
local Draw

local function Preview()
	if not car then return end
	local mods = table.clone(current)
	if picked then mods[picked.cat] = picked.opt end
	CarMods.Apply(car, mods)
end


local function Locked(opt): boolean
	return opt.Friends ~= nil and (player:GetAttribute("InviteStep") or 0) < opt.Friends
end

local function PriceText(cat: string, opt): string
	if (current[cat] or "Stock") == opt.Key then return "Fitted" end
	if Locked(opt) then return if opt.Friends == 1 then "1 friend" else opt.Friends .. " friends" end
	if not car or opt.Price == 0 then return "Free" end
	if owned[cat .. ":" .. opt.Key] then return "Owned" end
	return ShopFormat(CarMods.Price(car, opt))
end

local function UpdateBuy()
	if hurt then
		done.Text, buy.AutoButtonColor = "Done", not busy
		UIStyle.Dress(buy, if busy then UIStyle.Current().Small else UIStyle.Current().Button)
		buy.TextColor3 = if busy then GREY else UIStyle.Current().Button.TextColor
		buy.Text = if busy then "Repairing" else "Repair"
		return
	end
	local opt = picked and CarMods.Find(picked.cat, picked.opt)
	local text = if picked then PriceText(picked.cat, opt) else "Pick one"
	local on = picked ~= nil and text ~= "Fitted" and not Locked(opt)
	buy.AutoButtonColor = on
	done.Text = if on then "Cancel" else "Done"
	Afford.Show(buy, on and (text == "Free" or text == "Owned" or not car or Afford.Can(Hell.Price(CarMods.Price(car, opt)))))
	buy.Text = if not on then text
		elseif text == "Free" or text == "Owned" then "Fit " .. opt.Name
		else "Buy for " .. text
end

local function Row(order: number, cat: string, opt)
	local isPicked = picked and picked.cat == cat and picked.opt == opt.Key
	local row = UIStyle.Row("TextButton", { LayoutOrder = order, Size = UDim2.new(1, -6, 0, if opt.Note then 46 else 36), Parent = list })
	PadWay(list, row, buy)
	if isPicked then row.BackgroundTransparency = UIStyle.Current().Row.Selected end
	local x = 12
	if opt.Color then
		local dot = New("Frame", { BackgroundColor3 = opt.Color, Position = UDim2.fromOffset(10, 9), Size = UDim2.fromOffset(18, 18) }, { New("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
		dot:SetAttribute("KeepColour", true)
		dot.Parent = row
		x = 36
	end
	Label(opt.Name, 14, { Position = UDim2.fromOffset(x, 0), Size = UDim2.new(1, -x - 100, 0, 36), FontFace = UIStyle.Current().Bold, Parent = row })
	if opt.Note then
		Label(opt.Note, 12, { Position = UDim2.fromOffset(x, 26), Size = UDim2.new(1, -x - 10, 0, 16), TextColor3 = GREY, Parent = row })
	end
	local priceText = PriceText(cat, opt)
	Label(priceText, 14, { Position = UDim2.new(1, -100, 0, 0), Size = UDim2.fromOffset(90, 36), TextXAlignment = Enum.TextXAlignment.Right,
		TextColor3 = if priceText == "Fitted" then GREEN elseif Locked(opt) then AMBER else WHITE, Parent = row })
	local function Pick()
		picked = { cat = cat, opt = opt.Key }
		TuneCamera.Look(cat)
		Preview()
		Draw()
	end
	row.Activated:Connect(Pick)
	PadPick(row, buy, function() if not isPicked then Pick() end end)
	return row
end


local function Broken(car: Model)
	local tall = math.max(#broken * 20 + 20, 122)
	local row = UIStyle.Row("Frame", { LayoutOrder = 0, Size = UDim2.new(1, -6, 0, tall), Parent = list })
	local _, Show = CarStatus.Draw({ Name = "Car", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 16, 0.5, 0), Parent = row }, 2.2)
	Show(car)
	for i, item in broken do
		local y = (tall - #broken * 20) / 2 + (i - 1) * 20
		local fixed = i <= mended
		Label(item.Name, 14, { Position = UDim2.fromOffset(92, y), Size = UDim2.new(0.5, -46, 0, 20), Parent = row })
		Label(if fixed then "Fixed" else item.How, 14, { Position = UDim2.new(0.5, 46, 0, y), Size = UDim2.new(0.5, -58, 0, 20), TextXAlignment = Enum.TextXAlignment.Right,
			TextColor3 = if fixed then GREEN else CarHealth.Colour(math.max(item.Bad, 0.3)), Parent = row })
	end
end

local function LockedRow(order: number, cat)
	local row = UIStyle.Row("TextButton", { LayoutOrder = order, Size = UDim2.new(1, -6, 0, 34), AutoButtonColor = false, Parent = list })
	Label(cat.Name, 16, { Position = UDim2.fromOffset(12, 0), Size = UDim2.new(0.6, 0, 1, 0), TextColor3 = GREY, TextTransparency = 0.45, Parent = row })
	Label("Locked", 13, { Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.new(0.5, -12, 1, 0), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = GREY, TextTransparency = 0.45, Parent = row })
	row.Activated:Connect(function()
		if busy then return end
		status.Text, status.TextColor3 = "Repair first", AMBER
		UISound.Play("Error")
	end)
end


local function Reveal(from: number)
	RunService.Heartbeat:Wait()
	local top, bottom
	for _, row in list:GetChildren() do
		if not row:IsA("GuiObject") then continue end
		if row.LayoutOrder == from then top = row.AbsolutePosition.Y end
		if row.LayoutOrder >= from and row:GetAttribute("Of") == from then
			bottom = math.max(bottom or 0, row.AbsolutePosition.Y + row.AbsoluteSize.Y)
		end
	end
	if not top or not bottom then return end
	local at = list.AbsolutePosition.Y
	local up = math.min(top - at, bottom - at - list.AbsoluteSize.Y)
	if up > 0 then list.CanvasPosition += Vector2.new(0, up) end
end

local function Header(order: number, cat)
	local fitted = CarMods.Find(cat.Key, current[cat.Key] or "Stock")
	local row = UIStyle.Row("TextButton", { LayoutOrder = order, Size = UDim2.new(1, -6, 0, 34), Parent = list })
	Label((if open[cat.Key] then "-  " else "+  ") .. cat.Name, 16, { Position = UDim2.fromOffset(12, 0), Size = UDim2.new(0.55, 0, 1, 0), Parent = row })
	Label(fitted and fitted.Name or "", 13, { Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.new(0.5, -12, 1, 0), TextXAlignment = Enum.TextXAlignment.Right,
		TextColor3 = GREY, TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
	row.Activated:Connect(function()
		open[cat.Key] = not open[cat.Key]
		if open[cat.Key] then TuneCamera.Look(cat.Key) end
		Draw()
		if open[cat.Key] then Reveal(order) end
	end)
end

function Draw()
	if not car then return end
	for _, child in list:GetChildren() do
		if not child:IsA("UIListLayout") then child:Destroy() end
	end
	local order = 0
	if hurt then Broken(car) end
	for _, cat in CarMods.CategoriesFor(car) do
		order += 1
		if hurt then
			LockedRow(order, cat)
			continue
		end
		Header(order, cat)
		if open[cat.Key] then
			local header = order
			for _, opt in cat.Options do
				order += 1
				Row(order, cat.Key, opt):SetAttribute("Of", header)
			end
		end
	end
	UpdateBuy()
end


local function Look(isHurt: boolean)
	if not car then return end
	local was = hurt
	hurt, bill = isHurt, CarHealth.Bill(car)
	if hurt then
		broken, mended = CarHealth.List(car), 0
		if picked then
			picked = nil
			CarMods.Apply(car, current)
		end
		status.Text, status.TextColor3 = car.Name, GREY
	elseif was then
		status.Text = ""
	end
	Draw()
end

local function Close()
	if not gui.Enabled then return end
	gui.Enabled = false
	TuneCamera.Close()
	picked, hurt = nil, false
	if car and car.Parent then CarMods.Apply(car, current) end
	car, pad = nil, nil
end

local function Repair()
	local mine = car
	if busy or not mine or not hurt then return end
	busy = true
	UpdateBuy()
	local ok, success, message = pcall(repairRF.InvokeServer, repairRF, "Fix")
	if car ~= mine then
		busy = false
		return
	end
	if not (ok and success) then
		busy = false
		if ok then Look(CarHealth.Hurt(mine)) end
		status.Text, status.TextColor3 = if ok and message then message else "Try again", RED
		UpdateBuy()
		return UISound.Play("Error")
	end

	UISound.Play("Buy")
	for i = 1, #broken do
		mended = i
		Draw()
		task.wait(CarMended.Takes / #broken)
		if car ~= mine then break end
	end
	busy = false
	if car ~= mine then return end
	Look(false)
	status.Text, status.TextColor3 = message, GREEN
	UISound.Play("Mended")
end

buy.Activated:Connect(function()
	if hurt then return Repair() end
	if busy or not picked or not car then return end
	local opt = CarMods.Find(picked.cat, picked.opt)
	if not opt or Locked(opt) or PriceText(picked.cat, opt) == "Fitted" then return end
	busy = true
	status.Text, status.TextColor3 = "Fitting", GREY
	local ok, success, message, now, nowOwned = pcall(buyRF.InvokeServer, buyRF, picked.cat, picked.opt)
	busy = false
	status.Text = if ok then message else "Try again"
	status.TextColor3 = if ok and success then GREEN else RED
	if not (ok and success) then UISound.Play("Error") end
	if ok and message == "Repair first" then bill = -1 end
	if ok and success then
		current, owned = now, nowOwned
		picked = nil

		task.delay(0.4, function() if car then CarMods.Apply(car, current) end end)
	end
	Draw()
end)
done.Activated:Connect(Close)
UIStyle.CloseButton(panel, Close)
require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("PadClose"))(gui, "Enabled", Close)

openRE.OnClientEvent:Connect(function(newCar: Model?, mods, ownedNow, padAt: Vector3?, leave: number?, isHurt: boolean?)
	if not newCar then
		Notify.Show("Error", mods)
		return
	end
	car, current, owned, pad = newCar, mods or {}, ownedNow or {}, padAt
	reach = leave or reach
	picked = nil
	status.Text, status.TextColor3 = "", GREY
	Look(isHurt == true)
	list.CanvasPosition = Vector2.zero
	gui.Enabled = true
	TuneCamera.Open(newCar, panel, padAt)
end)

local function OwnCarBeside(prompt: ProximityPrompt): boolean
	local at, cars = prompt.Parent, workspace.Organised.Other.CarDealership:FindFirstChild("Spawned Cars")
	for _, parked in if at and at:IsA("Attachment") and cars then cars:GetChildren() else {} do
		if parked:GetAttribute("Owner") == player.UserId and not parked:GetAttribute("Wrecked") and (CarMods.Position(parked) - at.WorldPosition).Magnitude < 18 then return true end
	end
	return false
end


local function Label(prompt: ProximityPrompt)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	local rig = seat and seat.Name == "DriverSeat" and seat:FindFirstAncestor("Car Rig")
	prompt.ActionText = if not rig then (if OwnCarBeside(prompt) then "Get in to tune" else "Drive in to tune") elseif rig.Parent and not rig.Parent:GetAttribute("Wrecked") and CarHealth.Hurt(rig.Parent) then "Repair" else "Tune car"
end
local labelled: ProximityPrompt? = nil
ProximityPromptService.PromptShown:Connect(function(prompt)
	if prompt.Name ~= "CustomsPrompt" then return end
	labelled = prompt
	while labelled == prompt do
		Label(prompt)
		task.wait(0.3)
	end
end)
ProximityPromptService.PromptHidden:Connect(function(prompt)
	if prompt == labelled then labelled = nil end
end)

local lookedAt = 0

RunService.Heartbeat:Connect(function()
	if not gui.Enabled then return end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	if not car or not car.Parent or not pad or not humanoid or humanoid.Health <= 0 or not seat or not seat:IsDescendantOf(car) then
		Close()
	elseif ((CarMods.Position(car) - pad) * Vector3.new(1, 0, 1)).Magnitude > reach then
		Notify.Show("Too far away")
		Close()
	elseif not busy and os.clock() - lookedAt > 0.2 then
		lookedAt = os.clock()
		if CarHealth.Bill(car) ~= bill then Look(CarHealth.Hurt(car)) end
	end
end)
