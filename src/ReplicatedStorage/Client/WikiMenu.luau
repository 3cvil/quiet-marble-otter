





local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Hell = require(ReplicatedStorage:WaitForChild("Hell"))
local HudActions = require(ReplicatedStorage:WaitForChild("HudActions"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local GuideGoals = require(script.Parent:WaitForChild("GuideGoals"))
local MenuPrompts = require(script.Parent:WaitForChild("MenuPrompts"))
local PadClose = require(script.Parent:WaitForChild("PadClose"))
local Places = require(script.Parent:WaitForChild("Places"))
local TvSize = require(script.Parent:WaitForChild("TvSize"))

local player = Players.LocalPlayer
local THEME = UIStyle.Current()
local Make = UIStyle.Make

local WHITE = Color3.new(1, 1, 1)
local TEXT = Color3.fromRGB(222, 222, 226)
local GREY = Color3.fromRGB(165, 165, 172)
local GOLD = Color3.fromRGB(232, 192, 92)
local WIDTH, HEIGHT = 940, 640
local LEFT = 280
local BOTH = 760
local SHORT = 500
local COLUMN = 610
local NARROW = 520
local GAP = 4
local LOAD_FOR = 5
local CHUNK = 20
local STICK_SPEED = 1300
local ACTION = "WikiScroll"

type Article = { Key: string, Title: string, Words: string?, Facts: { any }?, Body: { any }?, Go: string?, See: { string }?, Category: Category }
type Category = { Title: string, Order: number, Articles: { Article } }
type Row = { Button: TextButton, Label: TextLabel, Y: number, Height: number }

local WikiMenu = {}



local categories: { Category } = {}
local articles: { [string]: Article } = {}
local index: { { Article: Article, Fields: { string } } }? = nil

local function AddCategory(name: string, found: any)
	if type(found) ~= "table" or type(found.Title) ~= "string" or type(found.Articles) ~= "table" then
		warn(`Wiki: {name} has no Title or Articles, left out`)
		return
	end
	local category: Category = { Title = found.Title, Order = tonumber(found.Order) or 100, Articles = {} }
	for i, article in found.Articles do
		if type(article) ~= "table" or type(article.Key) ~= "string" or type(article.Title) ~= "string" then
			warn(`Wiki: page {i} of {name} has no Key or Title, left out`)
		elseif articles[article.Key] then
			warn(`Wiki: two pages called {article.Key}, the one in {name} is left out`)
		else
			local copy = table.clone(article)
			copy.Category = category
			articles[copy.Key] = copy
			table.insert(category.Articles, copy)
		end
	end
	if #category.Articles == 0 then return end
	table.insert(categories, category)
	table.sort(categories, function(a, b)
		if a.Order ~= b.Order then return a.Order < b.Order end
		return a.Title < b.Title
	end)
	index = nil
end

local loaded = false
local function Load()
	if loaded then return end
	loaded = true
	local folder = script.Parent:FindFirstChild("Wiki")
	local modules = if folder then folder:GetChildren() else {}
	table.sort(modules, function(a, b) return a.Name < b.Name end)
	local waiting = 0
	for _, module in modules do
		if not module:IsA("ModuleScript") then continue end
		waiting += 1
		task.spawn(function()
			local ok, found = pcall(require, module)
			if ok then AddCategory(module.Name, found) else warn(`Wiki: {module.Name} left out: {found}`) end
			waiting -= 1
		end)
	end
	local began = os.clock()
	while waiting > 0 and os.clock() - began < LOAD_FOR do task.wait() end
	if waiting > 0 then warn(`Wiki: {waiting} categories still loading`) end
end


local function Ask(value: any, key: string): any
	if type(value) ~= "function" then return value end
	local ok, got = pcall(value)
	if ok then return got end
	warn(`Wiki: {key}: {got}`)
	return nil
end
local function Words(value: any, key: string): string?
	local got = Ask(value, key)
	return if got == nil then nil else tostring(got)
end
local function TableRows(spec: any, key: string): { { any } }
	local rows = Ask(spec.rows or spec.Rows, key)
	return if type(rows) == "table" then rows else {}
end




local SPELLINGS = { colour = "color", armour = "armor", tyre = "tire", grey = "gray", jewellery = "jewelry", licence = "license", centre = "center" }
local FILLER = { how = true, ["do"] = true, i = true, to = true, a = true, an = true, the = true, where = true, can = true, what = true, is = true, my = true, you = true }
local WEIGHTS = { 60, 30, 12, 4 }


local function Plain(text: string): string
	local plain = text:lower():gsub("'", ""):gsub("[^%w]+", " ")
	for ours, theirs in SPELLINGS do plain = plain:gsub(ours, theirs) end
	return " " .. (plain:match("^%s*(.-)%s*$") or "") .. " "
end

local function Index(): { { Article: Article, Fields: { string } } }
	if index then return index end
	local list = {}
	for _, category in categories do
		for _, article in category.Articles do
			local key = article.Key
			local heads, body = { category.Title }, {}
			local function Add(to: { string }, value: any)
				local words = Words(value, key)
				if words then table.insert(to, words) end
			end
			for _, fact in article.Facts or {} do
				Add(body, fact[1])
				Add(body, fact[2])
			end
			for _, block in article.Body or {} do
				if block.Head then Add(heads, block.Head) end
				if block.Text then Add(body, block.Text) end
				if block.Tip then Add(body, block.Tip) end
				for _, step in block.Steps or {} do Add(body, step) end
				if block.Table then
					for _, head in block.Table[1] or {} do Add(body, head) end
					for _, row in TableRows(block.Table, key) do
						for _, cell in row do Add(body, cell) end
					end
				end
			end
			table.insert(list, { Article = article, Fields = { Plain(article.Title), Plain(article.Words or ""), Plain(table.concat(heads, " ")), Plain(table.concat(body, " ")) } })
		end
	end
	index = list
	return list
end


local function Search(text: string): { Article }
	local phrase = Plain(text)
	local words, all = {}, {}
	for word in phrase:gmatch("%w+") do
		local stem = if #word > 3 and word:sub(-1) == "s" and word:sub(-2) ~= "ss" then word:sub(1, -2) else word
		table.insert(all, stem)
		if not FILLER[word] then table.insert(words, stem) end
	end
	if #words == 0 then words = all end
	if #words == 0 then return {} end

	local hits: { { Article: Article, Score: number, At: number } } = {}
	for at, entry in Index() do
		local score = 0
		for _, word in words do
			local best = 0
			for i, field in entry.Fields do
				if field:find(" " .. word, 1, true) then best = math.max(best, WEIGHTS[i])
				elseif field:find(word, 1, true) then best = math.max(best, WEIGHTS[i] / 3) end
			end
			if best == 0 then
				score = 0
				break
			end
			score += best
		end
		if score == 0 then continue end
		local title = entry.Fields[1]
		if title == phrase then score += 200 elseif title:sub(1, #phrase - 1) == phrase:sub(1, -2) then score += 50 end
		table.insert(hits, { Article = entry.Article, Score = score, At = at })
	end
	table.sort(hits, function(a, b)
		if a.Score ~= b.Score then return a.Score > b.Score end
		return a.At < b.At
	end)
	local found = {}
	for i, hit in hits do found[i] = hit.Article end
	return found
end



local gui: any, panel: any, heading: any, back: any, search: any, clear: any, list: any, page: any, hint: any
local content: any = nil
local mapButton: GuiObject? = nil
local compact, touch = false, false
local pageWidth = COLUMN
local reading = false
local current: string? = nil
local openCategory: Category? = nil
local history: { string } = {}
local seen: { [string]: number } = {}
local rows: { [any]: Row } = {}
local results: { Article } = {}
local building = 0

local Show: (key: string, how: string, part: string?) -> ()

local function RowHeight(): number return if touch then 44 else 36 end
local function OnPad(): boolean return UserInputService.PreferredInput == Enum.PreferredInput.Gamepad end


local function Paragraph(text: string, size: number, props: { [string]: any }): TextLabel
	local label = Make("TextLabel", { BackgroundTransparency = 1, Text = text, TextSize = size, TextColor3 = TEXT, FontFace = THEME.Font, LineHeight = 1.15,
		TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
		AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.fromScale(1, 0) })
	for name, value in props do if name ~= "Parent" then (label :: any)[name] = value end end
	label.Parent = props.Parent
	return label
end

local function Stack(order: number, padding: number, parent: Instance): Frame
	return Make("Frame", { BackgroundTransparency = 1, LayoutOrder = order, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.fromScale(1, 0), Parent = parent },
		{ Make("UIListLayout", { Padding = UDim.new(0, padding), SortOrder = Enum.SortOrder.LayoutOrder }) })
end
local function Pad(x: number, y: number): UIPadding
	return Make("UIPadding", { PaddingLeft = UDim.new(0, x), PaddingRight = UDim.new(0, x), PaddingTop = UDim.new(0, y), PaddingBottom = UDim.new(0, y) })
end
local function Tint(object: GuiObject, transparency: number, colour: Color3?)
	object.BackgroundColor3, object.BackgroundTransparency = colour or WHITE, transparency
end
local function Quiet(text: string, props: { [string]: any }): TextButton
	local button = UIStyle.TextButton(text, props, true)
	Tint(button, 0.9)
	return button
end


local function Steering(): boolean
	local picked = GuiService.SelectedObject
	return picked ~= nil and picked:IsDescendantOf(gui)
end
local function Pick(object: GuiObject?)
	if object then GuiService.SelectedObject = object end
end


local function Layout()
	local goBack = #history > 0 or (compact and reading)
	local top = if compact then 6 else 10
	local under = top + 44 + top
	back.Visible, heading.Visible = goBack, not goBack
	back.Position, heading.Position = UDim2.fromOffset(12, top), UDim2.fromOffset(16, top)
	search.Position, search.Size = UDim2.fromOffset(92, top), UDim2.new(1, -92 - 64, 0, 44)
	clear.Position = UDim2.new(1, -64, 0, top)
	panel.Close.Position = UDim2.new(1, -12, 0, top)
	local foot = if OnPad() and not compact then 26 else 0
	hint.Visible = foot > 0
	list.Visible, page.Visible = not (compact and reading), not compact or reading
	list.Position = UDim2.fromOffset(12, under)
	list.Size = if compact then UDim2.new(1, -24, 1, -under - 8) else UDim2.new(0, LEFT, 1, -under - 12 - foot)
	page.Position = UDim2.fromOffset(if compact then 12 else LEFT + 32, under)
	page.Size = UDim2.new(1, if compact then -24 else -LEFT - 44, 1, if compact then -under - 8 else -under - 12)
end

local function Fit()
	touch = UIStyle.Touch()
	local view = workspace.CurrentCamera.ViewportSize
	local margin = if touch then 6 else 24
	local wide = math.min(view.X - 2 * margin, WIDTH)
	compact = wide < BOTH or view.Y < SHORT
	pageWidth = if compact then wide - 24 else wide - LEFT - 44
	gui.IgnoreGuiInset = not touch and view.Y >= SHORT
	panel.Size = UDim2.new(1, -2 * margin, 1, -2 * margin)
end



local function Paint()
	for key, row in rows do
		local on = key == current
		if type(key) ~= "string" then continue end
		Tint(row.Button, if on then 0.84 else 1)
		row.Label.TextColor3 = if on then WHITE else TEXT
	end
end


local function Reveal(top: number, bottom: number)
	local times = TvSize.Inside(list)
	local view = list.AbsoluteWindowSize.Y / times
	if view < 44 then return end
	local at = list.CanvasPosition.Y / times
	if bottom > at + view then at = bottom - view end
	if top < at then at = top end
	list.CanvasPosition = Vector2.new(0, math.max(at, 0) * times)
end

local DrawList: (pressed: Category?) -> ()

local function AddRow(id: any, text: string, y: number, height: number, indent: number, run: () -> ()): Row
	local button = UIStyle.Row("TextButton", { Position = UDim2.fromOffset(indent, y), Size = UDim2.new(1, -indent - 8, 0, height), Parent = list })
	local label = Make("TextLabel", { BackgroundTransparency = 1, Text = text, TextSize = 15, TextColor3 = TEXT, FontFace = THEME.Font, TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -20, 1, 0), Parent = button })
	button.Activated:Connect(run)
	local row = { Button = button, Label = label, Y = y, Height = height }
	rows[id] = row
	return row
end


function DrawList(pressed: Category?)
	local steering = Steering()
	local was = pressed and rows[pressed]
	local heldAt = if was then was.Y - list.CanvasPosition.Y else 0
	for _, child in list:GetChildren() do child:Destroy() end
	table.clear(rows)

	local tall, y = RowHeight(), 0
	if search.Text:match("%S") then
		results = Search(search.Text)
		for _, article in results do
			local row = AddRow(article.Key, article.Title, y, 50, 0, function() Show(article.Key, "list") end)
			row.Label.Position, row.Label.Size = UDim2.fromOffset(12, 6), UDim2.new(1, -20, 0, 20)
			Make("TextLabel", { BackgroundTransparency = 1, Text = article.Category.Title, TextSize = 13, TextColor3 = GREY, FontFace = THEME.Font, TextXAlignment = Enum.TextXAlignment.Left,
				Position = UDim2.fromOffset(12, 26), Size = UDim2.new(1, -20, 0, 17), Parent = row.Button })
			y += 50 + GAP
		end
		if #results == 0 then
			Make("TextLabel", { BackgroundTransparency = 1, Text = "Nothing found", TextSize = 15, TextColor3 = GREY, FontFace = THEME.Font,
				TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -20, 0, tall), Parent = list })
		end
		list.CanvasPosition = Vector2.zero
	else
		for _, category in categories do
			local opened = category == openCategory
			local row = AddRow(category, category.Title, y, tall, 0, function()
				openCategory = if openCategory == category then nil else category
				DrawList(category)
			end)
			Tint(row.Button, 0.93)
			row.Label.FontFace, row.Label.TextColor3, row.Label.Size = THEME.Bold, WHITE, UDim2.new(1, -44, 1, 0)
			Make("TextLabel", { BackgroundTransparency = 1, Text = if opened then "-" else "+", TextSize = 18, TextColor3 = GREY, FontFace = THEME.Bold,
				AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 0), Size = UDim2.new(0, 28, 1, 0), Parent = row.Button })
			y += tall + GAP
			if not opened then continue end
			for _, article in category.Articles do
				AddRow(article.Key, article.Title, y, tall, 10, function() Show(article.Key, "list") end)
				y += tall + GAP
			end
		end
	end
	list.CanvasSize = UDim2.fromOffset(0, y)

	local now = pressed and rows[pressed]
	if pressed and now then
		list.CanvasPosition = Vector2.new(0, math.max(now.Y - heldAt, 0))
		if openCategory == pressed then Reveal(now.Y, now.Y + (tall + GAP) * (#pressed.Articles + 1)) end
		if steering then Pick(now.Button) end
	end
	Paint()
end

local function RevealCurrent()
	local row = current and rows[current]
	if row then Reveal(row.Y, row.Y + row.Height + GAP) end
end





local function Finder(go: string): (() -> Vector2?)?
	for _, goal in GuideGoals do
		if goal.Key ~= go or not goal.Now().Target then continue end
		return function()
			local target = goal.Now().Target
			return target and target()
		end
	end
	if Places.Nearest(go) then return function() return Places.Nearest(go) end end
	local name = go:lower()
	if Places.Nearest(nil, name) then return function() return Places.Nearest(nil, name) end end
	return nil
end

local SetOpen: (on: boolean) -> ()

local finding = false
local function ShowOnMap(button: TextButton, find: () -> Vector2?)
	if finding then return end
	finding = true
	local ok, at = pcall(find)
	finding = false
	if not ok or not at then
		button.Text = "None found"
		return
	end
	if not gui.Enabled then return end
	SetOpen(false)
	Places.RouteTo(at, true)
	player.PlayerScripts:WaitForChild("MapClient"):WaitForChild("Open"):Fire()
end


local function Facts(facts: { any }, key: string, parent: Instance)
	local shown: { { string } } = {}
	for _, fact in facts do
		local name, value = Words(fact[1], key), Words(fact[2], key)
		if name and value and value ~= "" then table.insert(shown, { name, value }) end
	end
	if #shown == 0 then return end
	local group = Stack(2, 8, parent)
	local across = if #shown == 4 or pageWidth < NARROW then 2 else 3
	for first = 1, #shown, across do
		local count = math.min(across, #shown - first + 1)
		local line = Make("Frame", { BackgroundTransparency = 1, LayoutOrder = first, Size = UDim2.new(1, 0, 0, 56), Parent = group })
		local values: { TextLabel } = {}
		local function Level()
			local tall = 20
			for _, value in values do tall = math.max(tall, value.AbsoluteSize.Y / TvSize.Inside(value)) end
			line.Size = UDim2.new(1, 0, 0, tall + 36)
		end
		for i = 0, count - 1 do
			local fact = shown[first + i]
			local box = UIStyle.Row("Frame", { Position = UDim2.new(i / count, if i > 0 then 4 else 0, 0, 0),
				Size = UDim2.new(1 / count, if count == 1 then 0 elseif i > 0 and i < count - 1 then -8 else -4, 1, 0), Parent = line })
			Tint(box, 0.94)
			Make("TextLabel", { BackgroundTransparency = 1, Text = fact[1], TextSize = 13, TextColor3 = GREY, FontFace = THEME.Font, TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -20, 0, 16), Parent = box })
			local value = Paragraph(fact[2], 16, { TextColor3 = WHITE, FontFace = THEME.Bold, LineHeight = 1, Position = UDim2.fromOffset(12, 26), Size = UDim2.new(1, -20, 0, 0), Parent = box })
			table.insert(values, value)
			value:GetPropertyChangedSignal("AbsoluteSize"):Connect(Level)
		end
		Level()
	end
end


local function Shares(heads: { string }, body: { { string } }): { number }
	local shares, total = {}, 0
	for column, head in heads do
		local longest, word = 0, 0
		local function Measure(text: string)
			longest = math.max(longest, #text)
			for one in text:gmatch("%S+") do word = math.max(word, #one) end
		end
		Measure(head)
		for _, row in body do Measure(row[column] or "") end
		shares[column] = math.max(math.min(longest, 28), word) + 2
		total += shares[column]
	end
	for column, share in shares do shares[column] = share / total end
	return shares
end


local function DrawTable(spec: any, key: string, order: number, parent: Instance, token: number): boolean
	local heads: { string }, body: { { string } } = {}, {}
	for i, head in spec[1] or {} do heads[i] = Words(head, key) or "" end
	for i, row in TableRows(spec, key) do
		local cells = {}
		for column = 1, #heads do cells[column] = Words(row[column], key) or "" end
		body[i] = cells
	end
	if #heads == 0 or #body == 0 then return true end
	local shares = Shares(heads, body)
	local group = Stack(order, 0, parent)
	local function Line(at: number, cells: { string }, size: number, props: { [string]: any })
		local line = Make("Frame", { BackgroundColor3 = WHITE, BackgroundTransparency = if at > 0 and at % 2 == 1 then 0.95 else 1, BorderSizePixel = 0, LayoutOrder = at,
			AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.fromScale(1, 0) }, { Make("UIPadding", { PaddingTop = UDim.new(0, 7), PaddingBottom = UDim.new(0, 7) }) })
		local x = 0
		for column, text in cells do
			local cell = Paragraph(text, size, { Position = UDim2.new(x, 10, 0, 0), Size = UDim2.new(shares[column], -14, 0, 0), Parent = line })
			if column == 1 then cell.TextColor3 = WHITE end
			for name, value in props do (cell :: any)[name] = value end
			x += shares[column]
		end
		line.Parent = group
	end
	Line(0, heads, 13, { TextColor3 = GREY, FontFace = THEME.Bold })
	for i, cells in body do
		Line(i, cells, 15, {})
		if i % CHUNK == 0 then
			task.wait()
			if token ~= building then return false end
		end
	end
	return true
end

local function Block(block: any, key: string, order: number, parent: Instance, token: number): boolean
	if block.Head then
		local text = Words(block.Head, key)
		if text then
			local head = Paragraph(text, 18, { LayoutOrder = order, TextColor3 = WHITE, FontFace = THEME.Bold, LineHeight = 1, Parent = parent })
			Make("UIPadding", { PaddingTop = UDim.new(0, 10), Parent = head })
		end
	end
	if block.Text then
		local text = Words(block.Text, key)
		if text then Paragraph(text, 16, { LayoutOrder = order, Parent = parent }) end
	end
	if block.Steps then
		local group = Stack(order, 8, parent)
		for i, step in block.Steps do
			local text = Words(step, key)
			if not text then continue end
			local line = Make("Frame", { BackgroundTransparency = 1, LayoutOrder = i, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.fromScale(1, 0), Parent = group })
			Paragraph(tostring(i), 16, { TextColor3 = GOLD, FontFace = THEME.Bold, TextWrapped = false, Size = UDim2.fromOffset(28, 0), Parent = line })
			Paragraph(text, 16, { Position = UDim2.fromOffset(32, 0), Size = UDim2.new(1, -32, 0, 0), Parent = line })
		end
	end
	if block.Tip then
		local text = Words(block.Tip, key)
		if text then
			local box = Stack(order, 3, parent)
			Tint(box, 0.9, GOLD)
			Make("UICorner", { CornerRadius = UDim.new(0, THEME.Row.Corner), Parent = box })
			Pad(12, 10).Parent = box
			Paragraph("Tip", 13, { LayoutOrder = 1, TextColor3 = GOLD, FontFace = THEME.Bold, LineHeight = 1, Parent = box })
			Paragraph(text, 15, { LayoutOrder = 2, Parent = box })
		end
	end
	if block.Table then return DrawTable(block.Table, key, order, parent, token) end
	return true
end

local function SeeAlso(keys: { string }, order: number, parent: Instance)
	local found: { Article } = {}
	for _, key in keys do if articles[key] and key ~= current then table.insert(found, articles[key]) end end
	if #found == 0 then return end
	local head = Paragraph("See also", 18, { LayoutOrder = order, TextColor3 = WHITE, FontFace = THEME.Bold, LineHeight = 1, Parent = parent })
	Make("UIPadding", { PaddingTop = UDim.new(0, 10), Parent = head })
	local tall = RowHeight()
	local lines = math.ceil(#found / 2)
	local grid = Make("Frame", { BackgroundTransparency = 1, LayoutOrder = order + 1, Size = UDim2.new(1, 0, 0, lines * (tall + 8) - 8), Parent = parent })
	for i, article in found do
		local right = (i - 1) % 2
		Quiet(article.Title, { TextSize = 14, FontFace = THEME.Font, TextWrapped = true, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.new(right / 2, right * 4, 0, (i - 1) // 2 * (tall + 8)),
			Size = UDim2.new(0.5, -4, 0, tall), Parent = grid }).Activated:Connect(function() Show(article.Key, "see") end)
	end
end


local function Down(head: GuiObject, token: number): number
	local last = -1
	for _ = 1, 20 do
		task.wait()
		if token ~= building then return 0 end
		local at = head.AbsolutePosition.Y - content.AbsolutePosition.Y
		if at == last and at > 0 then break end
		last = at
	end
	return last
end


local function Draw(article: Article, scrollTo: number, part: string?)
	building += 1
	local token = building
	if content then content:Destroy() end
	page.CanvasPosition = Vector2.zero
	mapButton = nil
	content = Stack(0, 12, page)
	content.AnchorPoint, content.Position, content.Size = Vector2.new(0.5, 0), UDim2.new(0.5, -4, 0, 0), UDim2.new(1, -14, 0, 0)
	Make("UISizeConstraint", { MaxSize = Vector2.new(COLUMN, math.huge), Parent = content })
	Make("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 16), Parent = content })

	Paragraph(article.Title, 24, { LayoutOrder = 1, TextColor3 = WHITE, FontFace = THEME.Bold, LineHeight = 1, Parent = content })
	if Hell.On() then Paragraph(("Prices here: x%d"):format(Hell.TIMES), 14, { LayoutOrder = 1, TextColor3 = GREY, Parent = content }) end
	if article.Facts then Facts(article.Facts, article.Key, content) end
	local find = article.Go and Finder(article.Go)
	if find then
		local button = UIStyle.TextButton("Show on map", { LayoutOrder = 3, Size = UDim2.fromOffset(170, if touch then 44 else 38), Parent = content })
		button.Activated:Connect(function() ShowOnMap(button, find) end)
		mapButton = button
	end
	local order = 10
	local head: TextLabel? = nil
	for _, block in article.Body or {} do
		order += 1
		if not Block(block, article.Key, order, content, token) then return end
		if not part or block.Head ~= part then continue end
		for _, made in content:GetChildren() do if made:IsA("TextLabel") and made.LayoutOrder == order then head = made end end
	end
	if article.See then SeeAlso(article.See, order + 1, content) end
	if head then
		head.TextColor3 = GOLD
		scrollTo = Down(head, token)
		if scrollTo < page.AbsoluteWindowSize.Y / 2 then scrollTo = 0 end
	end
	if scrollTo <= 0 then return end
	for _ = 1, 10 do
		task.wait()
		if token ~= building then return end
		if page.AbsoluteCanvasSize.Y >= scrollTo + page.AbsoluteWindowSize.Y then break end
	end
	page.CanvasPosition = Vector2.new(0, scrollTo)
end


function Show(key: string, how: string, part: string?)
	local article = articles[key]
	if not article then return end
	local steering = Steering()
	if current and page.Visible then seen[current] = page.CanvasPosition.Y end
	if how == "see" and current then table.insert(history, current) elseif how == "list" then table.clear(history) end
	current = key
	if how ~= "again" then reading = true end
	if openCategory ~= article.Category and how ~= "again" then
		openCategory = article.Category
		if not search.Text:match("%S") then DrawList() end
	end
	Paint()
	Layout()
	task.spawn(Draw, article, if how == "back" or how == "again" then seen[key] or 0 else 0, part)
	if how ~= "list" then RevealCurrent() end
	if not steering or how == "again" then return end

	local row = rows[key]
	if compact or how ~= "list" or not row then Pick(mapButton or (if back.Visible then back else row and row.Button)) end
end


local function Back(): boolean
	local last = table.remove(history)
	if last then
		Show(last, "back")
		return true
	end
	if not (compact and reading) then return false end
	local steering = Steering()
	if current then seen[current] = page.CanvasPosition.Y end
	reading = false
	Layout()
	RevealCurrent()
	local row = current and rows[current]
	if steering and row then Pick(row.Button) end
	return true
end



local stick = 0
local scrolling: RBXScriptConnection? = nil
local function ScrollBy(pixels: number)
	local frame = if page.Visible then page else list
	local most = math.max(frame.AbsoluteCanvasSize.Y - frame.AbsoluteWindowSize.Y, 0)
	frame.CanvasPosition = Vector2.new(0, math.clamp(frame.CanvasPosition.Y + pixels, 0, most))
end

local function Scrolling(on: boolean)
	stick = 0
	if scrolling then scrolling:Disconnect() end
	scrolling = nil
	ContextActionService:UnbindAction(ACTION)
	if not on then return end
	scrolling = RunService.RenderStepped:Connect(function(dt)
		if stick ~= 0 then ScrollBy(-stick * STICK_SPEED * dt) end
	end)
	ContextActionService:BindActionAtPriority(ACTION, function(_, state: Enum.UserInputState, input: InputObject)
		if input.KeyCode == Enum.KeyCode.Thumbstick2 then
			local y = input.Position.Y
			stick = if state ~= Enum.UserInputState.End and state ~= Enum.UserInputState.Cancel and math.abs(y) > 0.15 then y else 0
		elseif state == Enum.UserInputState.Begin then
			ScrollBy((if input.KeyCode == Enum.KeyCode.PageDown then 0.85 else -0.85) * page.AbsoluteWindowSize.Y)
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.ContextActionPriority.High.Value + 6, Enum.KeyCode.Thumbstick2, Enum.KeyCode.PageUp, Enum.KeyCode.PageDown)
end

function SetOpen(on: boolean)
	if not gui or gui.Enabled == on then return end
	if not on then
		search:ReleaseFocus()
		if current and page.Visible then seen[current] = page.CanvasPosition.Y end
	end
	gui.Enabled = on
	Scrolling(on)
end

local function Build()
	gui = Make("ScreenGui", { Name = "Wiki", ResetOnSpawn = false, IgnoreGuiInset = true, ClipToDeviceSafeArea = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 30, Enabled = false, Parent = player:WaitForChild("PlayerGui") })

	local backdrop = Make("TextButton", { Name = "Backdrop", Text = "", AutoButtonColor = false, Modal = true, Selectable = false, BackgroundColor3 = Color3.new(), BackgroundTransparency = 0.45,
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 400, 1, 400), Parent = gui })
	panel, heading = UIStyle.Window("Wiki", { Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Active = true, Parent = gui })
	Make("UISizeConstraint", { MaxSize = Vector2.new(WIDTH, HEIGHT), Parent = panel })
	heading.Size = UDim2.fromOffset(72, 44)
	back = Quiet("←", { Name = "Back", TextSize = 22, Size = UDim2.fromOffset(68, 44), Visible = false, Parent = panel })
	search = Make("TextBox", { Name = "Search", Text = "", PlaceholderText = "Search", PlaceholderColor3 = GREY, TextColor3 = WHITE, FontFace = THEME.Font, TextSize = 16,
		ClearTextOnFocus = false, ClipsDescendants = true, TextXAlignment = Enum.TextXAlignment.Left, Parent = panel },
		{ Make("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 72) }) })
	UIStyle.Dress(search, THEME.Small)
	Tint(search, 0.92)
	clear = Make("TextButton", { Name = "Clear", Text = "Clear", TextSize = 14, TextColor3 = GREY, FontFace = THEME.Bold, BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0),
		Size = UDim2.fromOffset(68, 44), Visible = false, ZIndex = 2, Parent = panel })
	local close = Quiet("X", { Name = "Close", TextSize = 18, AnchorPoint = Vector2.new(1, 0), Size = UDim2.fromOffset(44, 44), Parent = panel })
	local function Scroller(name: string): ScrollingFrame
		return Make("ScrollingFrame", { Name = name, BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(), ScrollingDirection = Enum.ScrollingDirection.Y,
			ScrollBarThickness = 4, ScrollBarImageTransparency = 0.5, Selectable = false, Parent = panel })
	end
	list, page = Scroller("List"), Scroller("Page")
	page.AutomaticCanvasSize = Enum.AutomaticSize.Y
	hint = Make("TextLabel", { Name = "Hint", BackgroundTransparency = 1, Text = "Right stick: scroll", TextSize = 13, TextColor3 = GREY, FontFace = THEME.Font, TextXAlignment = Enum.TextXAlignment.Left,
		AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 24, 1, -10), Size = UDim2.fromOffset(LEFT - 12, 20), Visible = false, Parent = panel })

	search:GetPropertyChangedSignal("Text"):Connect(function()
		clear.Visible = search.Text ~= ""
		if compact and reading and current and search.Text ~= "" then
			seen[current] = page.CanvasPosition.Y
			reading = false
		end
		DrawList()
		Layout()
		if search.Text == "" then RevealCurrent() end
	end)
	search.FocusLost:Connect(function(enter: boolean)
		if enter and search.Text:match("%S") and results[1] and UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then Show(results[1].Key, "list") end
	end)
	clear.Activated:Connect(function()
		local steering = Steering()
		search.Text = ""
		if steering then Pick(search) end
	end)
	back.Activated:Connect(function() Back() end)
	close.Activated:Connect(function() SetOpen(false) end)
	UIStyle.CloseOutside(backdrop, panel, function() SetOpen(false) end)
	MenuPrompts(gui, "Enabled")
	PadClose(gui, "Enabled", function()
		if search:IsFocused() then return end
		if not Back() then SetOpen(false) end
	end)

	local function Refit()
		if not gui.Enabled then return end
		Fit()
		DrawList()
		Layout()
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(Refit)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(Refit)
	player:GetAttributeChangedSignal("InCreator"):Connect(function()
		if player:GetAttribute("InCreator") then SetOpen(false) end
	end)
end


local opening = false
function WikiMenu.Open(key: string?, part: string?)
	if opening then return end
	opening = true
	Load()
	opening = false
	if #categories == 0 then return end
	if not gui then Build() end
	index = nil
	Fit()
	SetOpen(true)
	if key and articles[key] then
		search.Text = ""
		openCategory = articles[key].Category
		DrawList()
		Show(key, "list", part)
	elseif current then
		DrawList()
		Show(current, "again")
	else
		openCategory = categories[1]
		DrawList()
		Show(if articles.start then "start" else categories[1].Articles[1].Key, "list")
		reading = false
		Layout()
	end
	task.wait()
	RevealCurrent()
end

function WikiMenu.Toggle()
	if gui and gui.Enabled then SetOpen(false) else WikiMenu.Open() end
end

HudActions.Register("Wiki", 8.5, WikiMenu.Toggle)

return WikiMenu
