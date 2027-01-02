--!strict



local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local HackLines = require(script.Parent:WaitForChild("HackLines"))
local New = require(ReplicatedStorage:WaitForChild("UIStyle")).Make

local HackTerm = {}

HackTerm.Font = Font.new("rbxasset://fonts/families/Inconsolata.json")
HackTerm.Back = Color3.fromRGB(10, 11, 12)
HackTerm.Pad = 6
HackTerm.Colours = { Ok = Color3.fromHex("8ae234"), Warn = Color3.fromHex("fcaf3e"), Fail = Color3.fromHex("ef2929") }
HackTerm.Ends = { Won = "Ok", Lost = "Fail", Late = "Fail", Stopped = "Warn" } :: { [string]: string }
local INK = Color3.fromHex(HackLines.Ink)
local STEP, MOST = 0.03, 12
local BLINK = 0.53

local CURSOR = `<mark color="#{HackLines.Ink}" transparency="0"><font color="#{HackLines.Ink}">0</font></mark>`
local WEIGHT = { Typed = 3, Load = 2 }

export type Term = {
	Frame: Frame, Labels: { TextLabel }, Rows: number, Columns: number,
	Label: TextLabel, Line: string, Lit: boolean, Rest: string?, Count: number, Job: number, Wrote: number, On: any, Session: any,
}


HackTerm.Smallest, HackTerm.Biggest, HackTerm.Measured = 11, 16, 0
local widths: { [number]: number } = {}
function HackTerm.Letter(text: number): number return widths[text] or text * 0.477 end
task.spawn(function()
	for size = HackTerm.Smallest, HackTerm.Biggest do
		local ask = Instance.new("GetTextBoundsParams")
		ask.Text, ask.Font, ask.Size, ask.Width = string.rep("0", 40), HackTerm.Font, size, 1e4
		local ok, bounds = pcall(TextService.GetTextBoundsAsync, TextService, ask)
		if ok and bounds.X > 0 then
			widths[size] = bounds.X / 40
			HackTerm.Measured += 1
		end
	end
end)

function HackTerm.New(most: number, props: { [string]: any }): Term
	local frame = New("Frame", { Name = "Terminal", BackgroundColor3 = HackTerm.Back, BorderSizePixel = 0, ClipsDescendants = true })
	for name, value in props do (frame :: any)[name] = value end
	local list = New("Frame", { Name = "Lines", BackgroundTransparency = 1, ZIndex = 2, Position = UDim2.fromOffset(HackTerm.Pad, HackTerm.Pad / 2), Size = UDim2.new(1, -HackTerm.Pad * 2, 1, -HackTerm.Pad), Parent = frame }, {
		New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local labels = {}
	for i = 1, most do
		labels[i] = New("TextLabel", { Name = "Line", AutoLocalize = false, BackgroundTransparency = 1, BorderSizePixel = 0, FontFace = HackTerm.Font, RichText = true, Text = "", TextColor3 = INK,
			TextXAlignment = Enum.TextXAlignment.Left, Visible = false, Parent = list })
	end
	return { Frame = frame, Labels = labels, Rows = most, Columns = 60, Label = labels[1], Line = "", Lit = true, Rest = nil, Count = 0, Job = 0, Wrote = 0, On = nil, Session = nil }
end


function HackTerm.Fit(term: Term, text: number, room: Vector2)
	local each = math.ceil(text * 1.14)
	term.Columns, term.Rows = room.X // HackTerm.Letter(text), math.clamp(room.Y // each, 1, #term.Labels)
	for i, label in term.Labels do
		label.TextSize, label.Size = text, UDim2.new(1, 0, 0, each)
		if i > term.Rows then label.Visible = false end
	end
end


local function Draw(term: Term, line: string)
	term.Line, term.Label.Text = line, HackLines.Colour(line) .. (if term.Lit then CURSOR else "")
end
local function Fresh(term: Term)
	if term.Count > 0 and not HackLines.Banner(term.Line) then term.Label.Text = HackLines.Colour(term.Line) end
	term.Count += 1
	local label = term.Labels[term.Count % term.Rows + 1]
	label.LayoutOrder, label.BackgroundTransparency, label.Visible = term.Count, 1, true
	term.Label = label
	Draw(term, "")
end


local function Put(term: Term, line: string)
	for i, row in HackLines.Fold(HackLines.Fit(HackLines.Load(line, 1), term.Columns), term.Columns) do
		if i > 1 then Fresh(term) end
		Draw(term, row)
	end
	if not HackLines.Typed(line) then Fresh(term) end
end

local function Finish(term: Term)
	term.Job += 1
	local rest = term.Rest
	term.Rest = nil
	if rest then Put(term, rest) end
end


function HackTerm.Write(term: Term, line: string, seconds: number)
	Finish(term)
	if term.Line ~= "" then Fresh(term) end
	term.Wrote, term.Lit = os.clock(), true
	local sign = HackLines.Banner(line)
	if sign then
		term.Label.BackgroundColor3, term.Label.BackgroundTransparency = HackTerm.Colours[HackLines.Tone(line)], 0
		term.Label.Text, term.Line = `<font color="#{HackTerm.Back:ToHex()}"> {sign}</font>`, line
		Fresh(term)
		return
	end
	local loads = HackLines.Load(line, 0) ~= line
	local short = HackLines.Fit(HackLines.Load(line, 0), term.Columns)
	local from = HackLines.Typed(short) or #short
	if GuiService.ReducedMotionEnabled or not (loads or from < #short) then
		Put(term, line)
		return
	end
	term.Rest = line
	local job, steps = term.Job, math.clamp(seconds // STEP, 1, MOST)
	task.spawn(function()
		for i = 0, steps - 1 do
			Draw(term, if loads then HackLines.Fit(HackLines.Load(line, i / steps), term.Columns) else string.sub(short, 1, from + (#short - from) * i // steps))
			task.wait(seconds / steps)
			if term.Job ~= job then return end
		end
		Finish(term)
	end)
end


function HackTerm.Play(term: Term, lines: { string }, seconds: number)
	local mine, all, due = {}, 0, os.clock()
	term.Session = mine
	local function Weight(line: string): number
		local from = HackLines.Typed(line)
		return if from and from < #line then WEIGHT.Typed elseif HackLines.Load(line, 0) ~= line then WEIGHT.Load else 1
	end
	for _, line in lines do all += Weight(line) end
	task.spawn(function()
		for _, line in lines do
			local long = seconds * Weight(line) / all
			HackTerm.Write(term, line, long * 0.8)
			due += long
			if not GuiService.ReducedMotionEnabled and due > os.clock() then task.wait(due - os.clock()) end
			if term.Session ~= mine then return end
		end
	end)
end


function HackTerm.Open(term: Term)
	local mine = {}
	term.On, term.Session, term.Rest, term.Count = mine, nil, nil, 0
	term.Job += 1
	for _, label in term.Labels do label.Visible = false end
	term.Lit = true
	Fresh(term)
	if GuiService.ReducedMotionEnabled then return end
	task.spawn(function()
		while true do
			task.wait(BLINK)
			if term.On ~= mine then return end
			if os.clock() - term.Wrote >= BLINK then
				term.Lit = not term.Lit
				Draw(term, term.Line)
			end
		end
	end)
end

function HackTerm.Shut(term: Term)
	term.On, term.Session, term.Rest = nil, nil, nil
	term.Job += 1
end

return HackTerm
