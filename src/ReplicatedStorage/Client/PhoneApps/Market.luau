

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Places = require(script.Parent.Parent:WaitForChild("Places"))
local SearchBox = require(script.Parent.Parent:WaitForChild("SearchBox"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local remote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("FleaPrices")

local RGB = Color3.fromRGB
local BOARD, LIFT, LINE = RGB(30, 36, 34), RGB(48, 57, 54), RGB(56, 65, 62)
local CHALK, SOFT, INK = RGB(244, 240, 230), RGB(172, 180, 174), RGB(30, 20, 12)
local ORANGE, ORANGE_DOWN, CANVAS = RGB(236, 132, 62), RGB(200, 104, 42), RGB(246, 234, 212)
local GREEN, RED = RGB(126, 214, 134), RGB(255, 140, 128)
local STRIPES, AWNING = 9, 20
local SAME = 1
local EVERY = 5

return function(App: any)
	local New = App.New
	local BOLD, SIGN = App.Font("Arimo", Enum.FontWeight.Bold), App.Font("PermanentMarker")
	local Text = App.Writer(App.Font("Arimo"), CHALK)

	local page = App.Screen("Market", BOARD, ORANGE, BOARD)

	local function Awning(parent: any, y: UDim)
		local cloth = New("Frame", { Name = "Awning", BackgroundTransparency = 1, Position = UDim2.new(UDim.new(), y), Size = UDim2.new(1, 0, 0, AWNING), Parent = parent })
		for i = 1, STRIPES do
			local colour = if i % 2 == 1 then ORANGE else CANVAS
			local stripe = New("Frame", { BackgroundColor3 = colour, BorderSizePixel = 0, Position = UDim2.fromScale((i - 1) / STRIPES, 0), Size = UDim2.new(1 / STRIPES, 1, 1, 0), Parent = cloth }, { App.Corner(7) })
			New("Frame", { BackgroundColor3 = colour, BorderSizePixel = 0, Size = UDim2.fromScale(1, 0.5), Parent = stripe })
		end
	end
	App.Splash("Market", BOARD, function(cover)
		Awning(cover, UDim.new(0.5, -58))
		Text("Flea market", 34, { FontFace = SIGN, TextXAlignment = App.Centre, Position = UDim2.new(0, 0, 0.5, -28), Size = UDim2.new(1, 0, 0, 56), Parent = cover })
	end)

	local scroll = App.List({ Size = UDim2.new(1, 0, 1, -64), Parent = page })
	local head = New("Frame", { LayoutOrder = 1, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, AWNING + 42), Parent = scroll })
	Awning(head, UDim.new())
	Text("Flea market", 24, { FontFace = SIGN, Position = UDim2.fromOffset(16, AWNING + 4), Size = UDim2.new(1, -106, 0, 34), Parent = head })
	local far = Text("", 15, { Name = "Far", TextColor3 = SOFT, TextXAlignment = App.Right, Position = UDim2.new(1, -90, 0, AWNING + 12), Size = UDim2.fromOffset(74, 20), Parent = head })
	local finder = New("Frame", { Name = "Finder", LayoutOrder = 2, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 52), Parent = scroll })
	local none = Text("Nothing found", 16, { Name = "None", LayoutOrder = 3, TextColor3 = SOFT, TextXAlignment = App.Centre, Size = UDim2.new(1, 0, 0, 60), Visible = false, Parent = scroll })
	local problem = Text("No signal", 16, { Name = "Problem", LayoutOrder = 3, TextColor3 = SOFT, TextXAlignment = App.Centre, Size = UDim2.new(1, 0, 0, 60), Visible = false, Parent = scroll })
	local list = New("Frame", { Name = "Prices", LayoutOrder = 4, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = scroll },
		{ New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }) })

	local go, Paint = App.Button({ Name = "Go", BackgroundColor3 = ORANGE, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 16, 1, -8), Size = UDim2.new(1, -32, 0, 48), Parent = page }, ORANGE_DOWN, { App.Corner(6) })
	go:SetAttribute("PadFirst", true)
	local goText = Text("Set Waypoint", 17, { FontFace = BOLD, TextColor3 = INK, TextXAlignment = App.Centre, Size = UDim2.fromScale(1, 1), Parent = go })

	local function Route()
		local at = Places.Nearest("Market")
		if at then App.Route(at) end
	end
	go.Activated:Connect(Route)

	local rows: { [string]: any } = {}
	local search
	local function Narrow()
		local any = false
		for name, row in rows do
			row.Box.Visible = not search.On() or search.Has(name)
			any = any or row.Box.Visible
		end
		none.Visible = search.On() and not any and next(rows) ~= nil
		head.Visible = not (search.On() and UIStyle.Touch())
	end
	search = SearchBox.New({ Parent = finder, Right = UDim2.new(1, -16, 0, 26), Width = UDim.new(1, -32), Lists = { scroll }, Look = { Back = LIFT, Ink = CHALK, Soft = SOFT, Font = App.Font("Arimo"), Corner = 6 },
		Changed = function()
			scroll.CanvasPosition = Vector2.zero
			Narrow()
		end })

	local function Row(name: string, order: number): any
		local row: any = {}
		row.Box = App.Button({ Name = name, LayoutOrder = order, BackgroundColor3 = BOARD, Size = UDim2.new(1, 0, 0, 50), Parent = list }, LIFT)
		Text(name, 15, { Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -104, 1, 0), Parent = row.Box })
		row.Price = Text("", 17, { Name = "Price", FontFace = BOLD, TextXAlignment = App.Right, Position = UDim2.new(1, -88, 0, 6), Size = UDim2.fromOffset(72, 21), Parent = row.Box })
		row.Mark = Text("", 14, { Name = "Mark", FontFace = BOLD, TextXAlignment = App.Right, Position = UDim2.new(1, -88, 0, 27), Size = UDim2.fromOffset(72, 17), Parent = row.Box })
		App.Line(LINE, { Position = UDim2.new(0, 16, 1, -1), Size = UDim2.new(1, -32, 0, 1), Parent = row.Box })
		row.Box.Activated:Connect(Route)
		rows[name] = row
		return row
	end
	local function Look()
		local at = Places.Nearest("Market")
		far.Text = at and App.Far(at) or ""
		Paint(if at then ORANGE else LIFT, if at then ORANGE_DOWN else LIFT)
		goText.TextColor3 = if at then INK else SOFT
		local ok, prices = pcall(remote.InvokeServer, remote)
		if not ok or type(prices) ~= "table" then
			problem.Visible = next(rows) == nil
			return
		end
		problem.Visible = false
		for i, info in prices do
			local row = rows[info.Name] or Row(info.Name, i)
			local over = math.round((info.Sell / info.Usual - 1) * 100)
			row.Price.Text = App.Money(info.Sell)
			row.Mark.Text = if over > SAME then ("▲ %d%%"):format(over) elseif over < -SAME then ("▼ %d%%"):format(-over) else "Usual"
			row.Mark.TextColor3 = if over > SAME then GREEN elseif over < -SAME then RED else SOFT
		end
		Narrow()
	end
	task.spawn(function()
		while true do
			task.wait(EVERY)
			if App.Up("Market") then Look() end
		end
	end)

	return {
		Show = function()
			App.Go("Market")
			scroll.CanvasPosition = Vector2.zero
			search.Clear()
			Narrow()
			Look()
		end,
	}
end
