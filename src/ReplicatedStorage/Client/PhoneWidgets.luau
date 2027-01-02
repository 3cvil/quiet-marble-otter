--!strict


local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local DayNight = require(ReplicatedStorage:WaitForChild("DayNight"))
local Stations = require(script.Parent:WaitForChild("Stations"))
local Art = require(script.Parent:WaitForChild("SpoonifyArt"))

local player = Players.LocalPlayer
local GREY = Color3.fromRGB(186, 191, 203)
local FORTUNES = { "You will find $20. It is not yours.", "Someone near you owes you money.", "Check your tires.", "A stranger will offer you a deal. Say no.",
	"Lucky numbers: 4, 8, 911.", "You will be shot soon. Not badly.", "Bury it deeper.", "The man by the ATM is not waiting for a bus.", "Wear the vest today.",
	"Your next car will be stolen. By you.", "Buy the headphones.", "Nobody saw you. Probably.", "Delete the group chat.", "You left the stove on." }

export type Widget = { Title: string, Icon: string, Wide: number, High: number, Make: (any) -> TextButton }


return function(kit: any, press: (any, () -> ()) -> ()): { [string]: Widget }
	local New, Text, Corner, Picture = kit.New, kit.Text, kit.Corner, kit.Picture
	local MIDDLE = Vector2.new(0.5, 0.5)

	local function Money(value: number): string
		return "$" .. (tostring(value):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
	end
	local function Card(colour: Color3, low: Color3?): TextButton
		local card = New("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = if low then Color3.new(1, 1, 1) else colour, BackgroundTransparency = if low then 0 else 0.18,
			Position = UDim2.fromOffset(5, 4), Size = UDim2.new(1, -10, 1, -8) }, { Corner(18) })
		if low then New("UIGradient", { Rotation = 60, Color = ColorSequence.new(colour, low), Parent = card }) end
		return card
	end

	local function Small(item: any, icon: string, top: Color3, low: Color3, label: string, read: () -> string, run: () -> ()): TextButton
		local card = Card(top, low)
		local picture = Picture(icon, 18, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 9), Parent = card })
		local name = Text(label, 12, { Size = UDim2.new(1, -40, 0, 16), TextTransparency = 0.15, Parent = card })
		local value = Text("", 20, { AnchorPoint = Vector2.new(0, 1), Size = UDim2.new(1, -20, 0, 24), TextScaled = true, Parent = card })
		New("UITextSizeConstraint", { MaxTextSize = 20, MinTextSize = 10, Parent = value })
		item.Fit = function(_, high: number)
			local tight = high < 62
			picture.Visible = not tight
			name.Position, value.Position = UDim2.fromOffset(12, if tight then 4 else 8), UDim2.new(0, 12, 1, if tight then -3 else -7)
		end
		item.Update = function() value.Text = read() end
		card.Activated:Connect(function() press(item, run) end)
		return card
	end

	local bornAt = os.clock()
	player:GetAttributeChangedSignal("SpawnCount"):Connect(function() bornAt = os.clock() end)

	local widgets: { [string]: Widget } = {}

	widgets.Clock = { Title = "Clock", Icon = "Clock", Wide = 2, High = 1, Make = function(item)
		local card = New("TextButton", { Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) })
		local time = Text("", 22, { FontFace = kit.Light, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -44, 1, 0), TextStrokeTransparency = 0.85, Parent = card })
		local sun = Picture("Sun", 18, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Parent = card })
		item.Update = function()
			local clock = DayNight.Clock()
			local day = clock >= 6 and clock < 19
			time.Text = DayNight.Format(clock)
			kit.SetPicture(sun, if day then "Sun" else "Moon")
			sun.ImageColor3 = if day then Color3.fromRGB(255, 214, 120) else Color3.fromRGB(205, 217, 255)
		end
		card.Activated:Connect(function() press(item, function() kit.Go("Clock") end) end)
		return card
	end }

	widgets.Money = { Title = "Bank balance", Icon = "Wallet", Wide = 2, High = 1, Make = function(item)
		return Small(item, "Wallet", Color3.fromRGB(30, 128, 82), Color3.fromRGB(14, 74, 56), "Bank",
			function() return Money(player:GetAttribute("BankBalance") :: any or 0) end, function() kit.Run("Bank") end)
	end }

	widgets.Alive = { Title = "Time alive", Icon = "Skull", Wide = 2, High = 1, Make = function(item)
		return Small(item, "Skull", Color3.fromRGB(72, 76, 92), Color3.fromRGB(32, 34, 44), "Still alive", function()
			local s = math.floor(os.clock() - bornAt)
			return if s < 3600 then ("%d:%02d"):format(s // 60, s % 60) else ("%dh %02dm"):format(s // 3600, s % 3600 // 60)
		end, function() end)
	end }

	widgets.Music = { Title = "Music", Icon = "Note", Wide = 4, High = 1, Make = function(item)
		local card = Card(Color3.fromRGB(22, 24, 30))
		local radio = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("Radio")
		local cover = New("ImageLabel", { BackgroundColor3 = Color3.fromRGB(52, 54, 62), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0), Parent = card }, { Corner(10) })
		local title = Text("", 14, { FontFace = kit.Theme.Bold, TextTruncate = Enum.TextTruncate.AtEnd, Parent = card })
		local artist = Text("", 12, { TextColor3 = GREY, TextTruncate = Enum.TextTruncate.AtEnd, Parent = card })
		local function Key(name: string, x: number, size: number, run: () -> ()): ImageLabel
			local key = New("TextButton", { Name = name, Text = "", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, x, 0.5, 0), Size = UDim2.fromOffset(34, 38), Parent = card })
			key.Activated:Connect(run)
			return Picture(name, size, { AnchorPoint = MIDDLE, Position = UDim2.fromScale(0.5, 0.5), Parent = key })
		end
		local function Song(): (any, boolean)
			local song, _, _, paused = Stations.Now(Stations.Target(player))
			return song, paused
		end
		local play = Key("Play", -44, 22, function()
			if Song() then radio:FireServer("Toggle") else radio:FireServer("Play", 1) end
		end)
		Key("Skip", -8, 19, function() radio:FireServer("Skip") end)
		item.Fit = function(_, high: number)
			local size = math.min(46, high - 16)
			cover.Size = UDim2.fromOffset(size, size)
			title.Position, title.Size = UDim2.new(0, size + 18, 0.5, -17), UDim2.new(1, -size - 100, 0, 17)
			artist.Position, artist.Size = UDim2.new(0, size + 18, 0.5, 1), UDim2.new(1, -size - 100, 0, 15)
		end
		item.Update = function()
			local song, paused = Song()
			title.Text, artist.Text = if song then song[2] else "No music", if song then song[5] else "Spoonify"
			cover.ImageTransparency = if song then 0 else 1
			if song then Art.SetCover(cover, 0, song) end
			kit.SetPicture(play, if song and not paused then "Pause" else "Play")
		end
		card.Activated:Connect(function() press(item, function() kit.Run("Spoonify") end) end)
		return card
	end }


	widgets.Rat = { Title = "Pet rat", Icon = "🐀", Wide = 2, High = 2, Make = function(item)
		local card = Card(Color3.fromRGB(246, 190, 92), Color3.fromRGB(214, 108, 60))
		Text("Gary", 15, { FontFace = kit.Theme.Bold, Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -24, 0, 18), TextColor3 = Color3.fromRGB(58, 26, 12), Parent = card })
		local mood = Text("", 12, { Position = UDim2.fromOffset(12, 26), Size = UDim2.new(1, -24, 0, 15), TextColor3 = Color3.fromRGB(92, 42, 20), Parent = card })
		local rat = Text("🐀", 40, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.fromOffset(54, 48), TextXAlignment = Enum.TextXAlignment.Center, Parent = card })
		local fedAt, fed, wanderAt = os.clock() - 100, 0, 0
		item.Update = function()
			local since = os.clock() - fedAt
			mood.Text = if since < 4 then "Chewing" elseif since < 90 then (if fed > 6 then "Getting fat" else "Happy") elseif since < 240 then "Hungry" else "Judging you"
			if os.clock() < wanderAt then return end
			wanderAt = os.clock() + math.random(2, 5)
			TweenService:Create(rat, TweenInfo.new(1.2, Enum.EasingStyle.Sine), { Position = UDim2.new(math.random(26, 74) / 100, 0, 1, -8) }):Play()
		end
		card.Activated:Connect(function() press(item, function()
			fedAt, fed = os.clock(), fed + 1
			local cheese = Text("🧀", 24, { AnchorPoint = Vector2.new(0.5, 1), Position = rat.Position - UDim2.fromOffset(0, 46), Size = UDim2.fromOffset(30, 30), TextXAlignment = Enum.TextXAlignment.Center, Parent = card })
			local drop = TweenService:Create(cheese, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = rat.Position - UDim2.fromOffset(0, 8), TextTransparency = 0.4 })
			drop.Completed:Once(function() cheese:Destroy() end)
			drop:Play()
			item.Update()
		end) end)
		return card
	end }

	widgets.Fortune = { Title = "Fortune cookie", Icon = "Cookie", Wide = 4, High = 1, Make = function(item)
		local card = Card(Color3.fromRGB(150, 50, 62), Color3.fromRGB(92, 24, 48))
		Picture("Cookie", 28, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, 0), ImageColor3 = Color3.fromRGB(255, 214, 150), Parent = card })
		local last = math.random(#FORTUNES)
		local line = Text(FORTUNES[last], 13, { TextWrapped = true, Position = UDim2.fromOffset(54, 0), Size = UDim2.new(1, -66, 1, 0), Parent = card })
		card.Activated:Connect(function() press(item, function()
			last = (last + math.random(#FORTUNES - 1) - 1) % #FORTUNES + 1
			line.Text = FORTUNES[last]
		end) end)
		return card
	end }

	return widgets
end
