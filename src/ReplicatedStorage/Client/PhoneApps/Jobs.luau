

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Businesses = require(ReplicatedStorage:WaitForChild("Businesses"))
local Goes = require(ReplicatedStorage:WaitForChild("Goes"))
local JobRanks = require(ReplicatedStorage:WaitForChild("JobRanks"))
local Places = require(script.Parent.Parent:WaitForChild("Places"))
local player = game:GetService("Players").LocalPlayer

local RGB = Color3.fromRGB
local HIVIS, BLACK, TAPE = RGB(250, 204, 40), RGB(24, 24, 22), RGB(222, 224, 226)
local PAGE, DOWN, LINE, SOFT = Color3.new(1, 1, 1), RGB(255, 243, 196), RGB(226, 226, 222), RGB(98, 98, 92)
local GREEN = RGB(18, 118, 66)

local JOBS = {
	{ Name = "Box delivery", Set = "Box", Note = "Truck in Mo's car park", Pay = "$55-305", Where = function()
		local pos = workspace:GetAttribute("DeliveryTruck")
		return if typeof(pos) == "Vector3" then Vector2.new(pos.X, pos.Z) else nil
	end },
	{ Name = "Parcel runs", Set = "Parcel", Note = "Porch Pirate", Pay = "$125-445", Where = function() return Places.Nearest("Job") end },
	{ Name = "Ironing", Set = "Ironing", Note = "Laundromat", Pay = "~$32 each", Where = function() return Places.Nearest("Ironing") end },

	{ Name = "Scrap copper wire", Set = "Copper", Note = "Scrap Dealer buys it", Pay = "$155-235", Where = function() return Places.Nearest("Scrap") end },

}
for i, shop in Businesses.List do
	table.insert(JOBS, 3 + i, { Name = shop.Job, Set = shop.Key, Note = shop.Note or shop.Name, Pay = Businesses.PayText(shop), Where = function() return Places.Nearest(shop.Key) end })
end

return function(App: any)
	local New, Icon = App.New, App.Icon
	local PLAIN, BOLD, BLACKEST = App.Font("TitilliumWeb"), App.Font("TitilliumWeb", Enum.FontWeight.Bold), App.Font("TitilliumWeb", Enum.FontWeight.Heavy)
	local Text = App.Writer(PLAIN, BLACK)

	local page = App.Screen("Jobs", PAGE, HIVIS, PAGE)

	local function Tape(parent: any, y: UDim)
		New("Frame", { BackgroundColor3 = TAPE, BorderSizePixel = 0, Position = UDim2.new(UDim.new(), y), Size = UDim2.new(1, 0, 0, 7), Parent = parent })
	end
	App.Splash("Jobs", HIVIS, function(cover)
		Text("GRAFT", 58, { FontFace = BLACKEST, TextXAlignment = App.Centre, Position = UDim2.new(0, 0, 0.5, -36), Size = UDim2.new(1, 0, 0, 72), Parent = cover })
		Tape(cover, UDim.new(0.5, -58))
		Tape(cover, UDim.new(0.5, 50))
	end)

	local scroll = App.List({ Parent = page })
	local head = New("Frame", { LayoutOrder = 1, BackgroundColor3 = HIVIS, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 54), Parent = scroll })
	Text("GRAFT", 30, { FontFace = BLACKEST, Position = UDim2.fromOffset(16, 0), Size = UDim2.new(0.5, 0, 0, 40), Parent = head })
	Tape(head, UDim.new(1, -7))

	local list = New("Frame", { LayoutOrder = 2, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = scroll },
		{ New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }) })
	local left: { [any]: string } = {}
	local function Count()
		for label, set in left do label.Text = Goes.Text(set, Goes.Wait(player, set)) end
	end
	local function Draw()
		App.Clear(list)
		table.clear(left)
		local open = {}
		for i, job in JOBS do
			local at = job.Where()
			table.insert(open, { Job = job, At = at, Far = App.Metres(at) or math.huge, Order = i })
		end
		table.sort(open, function(a, b) return if a.Far ~= b.Far then a.Far < b.Far else a.Order < b.Order end)
		for i, entry in open do
			local job, here = entry.Job, entry.At ~= nil
			local ranked = table.find(JobRanks.Jobs, job.Name) ~= nil
			local row = App.Button({ Name = job.Name, LayoutOrder = i, BackgroundColor3 = PAGE, Size = UDim2.new(1, 0, 0, if ranked then 96 else 76), Active = here, Selectable = here, Interactable = here, Parent = list }, DOWN)
			Text(job.Name, 21, { FontFace = BOLD, TextColor3 = if here then BLACK else SOFT, Position = UDim2.fromOffset(16, 7), Size = UDim2.new(1, -84, 0, 25), Parent = row })
			local note = if here then job.Note .. (if entry.Far < math.huge then ", " .. App.Far(entry.At) else "") else "Not around right now"
			Text(note, 17, { TextColor3 = SOFT, Position = UDim2.fromOffset(16, 31), Size = UDim2.new(1, -84, 0, 20), TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
			if job.Pay then Text(job.Pay, 18, { FontFace = BOLD, TextColor3 = GREEN, Position = UDim2.fromOffset(16, 49), Size = UDim2.new(1, -84, 0, 20), Parent = row }) end
			left[Text("", 16, { TextColor3 = SOFT, TextXAlignment = if job.Pay then App.Right else App.Left, Position = UDim2.fromOffset(16, 49), Size = UDim2.new(1, -84, 0, 20), Parent = row })] = job.Set
			if ranked then
				local points = JobRanks.Of(player, job.Name)
				local level = JobRanks.Level(points)
				local from = if level > 0 then JobRanks.Needs(level) else 0
				Text(if level > 0 then ("Level %d, +%d%% pay"):format(level, level * JobRanks.Each * 100 + 0.5) else "Level 0", 16, { FontFace = BOLD, Position = UDim2.fromOffset(16, 69), Size = UDim2.fromOffset(142, 20), Parent = row })
				local track = New("Frame", { BackgroundColor3 = LINE, BorderSizePixel = 0, Position = UDim2.fromOffset(164, 77), Size = UDim2.new(1, -248, 0, 6), Parent = row })
				New("Frame", { BackgroundColor3 = HIVIS, BorderSizePixel = 0, Size = UDim2.fromScale(if level < JobRanks.Top then math.clamp((points - from) / (JobRanks.Needs(level + 1) - from), 0, 1) else 1, 1), Parent = track })
			end
			if here then
				local arrow = New("Frame", { BackgroundColor3 = BLACK, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0), Size = UDim2.fromOffset(42, 42), Parent = row }, { App.Corner(4) })
				Icon("Arrow", 22, HIVIS, { Rotation = 180, Parent = arrow })
			end
			App.Line(LINE, { Position = UDim2.new(0, 0, 1, -1), Parent = row })
			row.Activated:Connect(function()
				local where = job.Where()
				if where then App.Route(where) end
			end)
		end
		Count()
	end
	task.spawn(function()
		while true do
			task.wait(1)
			if App.Up("Jobs") then Count() end
		end
	end)

	return {
		Show = function()
			App.Go("Jobs")
			scroll.CanvasPosition = Vector2.zero
			Draw()
		end,
	}
end
