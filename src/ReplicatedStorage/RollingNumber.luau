



local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local ROLL = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local MIN_TIME, MAX_TIME = 0.25, 0.55

local RollingNumber = {}
RollingNumber.__index = RollingNumber

local ALIGN = {
	[Enum.TextXAlignment.Left] = Enum.HorizontalAlignment.Left,
	[Enum.TextXAlignment.Right] = Enum.HorizontalAlignment.Right,
	[Enum.TextXAlignment.Center] = Enum.HorizontalAlignment.Center,
}


function RollingNumber.new(label: TextLabel, format: (number) -> string, slow: number?)
	local self = setmetatable({ Label = label, Format = format, Value = nil, Shown = nil, Cells = {}, Text = "", Slow = slow or 1 }, RollingNumber)
	local stroke = label:FindFirstChildOfClass("UIStroke")
	self.Stroke = stroke
	if stroke then stroke.Enabled = false end
	label.TextTransparency = 1
	local holder = Instance.new("Frame")
	holder.Name = "Rolling"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	holder:SetAttribute("KeepColour", true)
	holder.Parent = label
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = ALIGN[label.TextXAlignment] or Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = holder
	self.Holder = holder
	self.Layout = layout

	local ruler = Instance.new("Frame")
	ruler.Name = "Ruler"
	ruler.BackgroundTransparency = 1
	ruler.Size = UDim2.fromOffset(100, 0)
	ruler.Parent = label
	self.Ruler = ruler
	self.Size = math.max(1, math.floor(label.AbsoluteSize.Y))

	local function Fit()
		local room = label.AbsoluteSize.X * 0.96
		local height = math.max(1, math.floor(label.AbsoluteSize.Y / math.max(ruler.AbsoluteSize.X / 100, 0.01)))
		local used = layout.AbsoluteContentSize.X
		if room <= 0 or used <= 0 then return end




		if os.clock() - (self.ResizedAt or 0) < 0.12 then
			if not self.FitLater then
				self.FitLater = true
				task.delay(0.13, function() self.FitLater = false; Fit() end)
			end
			return
		end

		if self.TooBigFor ~= #self.Text then self.TooBig, self.TooBigFor = nil, #self.Text end
		local want = math.min(height, math.floor(self.Size * room / used))



		local growTo = math.min(height, math.floor(self.Size * room * 0.92 / used))



		local grow = growTo > self.Size
		local shrink = used > room * (if self.Counting then 1.2 else 1)
		if self.Counting and not shrink then return end
		if shrink then
			self.TooBig = math.min(self.TooBig or math.huge, self.Size)
			self.Size = math.max(1, math.min(want, self.Size - 1))
			self:Resize()
		elseif grow and not shrink then
			local size = math.max(1, growTo)
			if self.TooBig then size = math.min(size, self.TooBig - 1) end
			if size > self.Size then
				self.Size = size
				self:Resize()
			end
		end
	end

	local queued = false
	local function Queue()
		if queued then return end
		queued = true
		task.defer(function() queued = false; Fit() end)
	end

	local function Restyle()
		for _, cell in self.Cells do
			for _, child in cell.Frame:GetChildren() do
				if child:IsA("TextLabel") then
					child.FontFace = label.FontFace
					if child ~= cell.Sizer then
						child.TextColor3 = label.TextColor3
						if stroke then child:FindFirstChildOfClass("UIStroke").Color = stroke.Color end
					end
				end
			end
		end
		Queue()
	end
	label:GetPropertyChangedSignal("FontFace"):Connect(Restyle)
	label:GetPropertyChangedSignal("TextColor3"):Connect(Restyle)
	if stroke then stroke:GetPropertyChangedSignal("Color"):Connect(Restyle) end
	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(Queue)
	label:GetPropertyChangedSignal("AbsoluteSize"):Connect(Queue)
	self.Refit = Queue
	return self
end

function RollingNumber:TextSize(): number
	return self.Size
end

function RollingNumber:Glyph(char: string, parent: Instance): TextLabel
	local label = self.Label
	local glyph = Instance.new("TextLabel")
	glyph.BackgroundTransparency = 1
	glyph.Size = UDim2.fromScale(1, 1)
	glyph.FontFace = label.FontFace
	glyph.TextSize = self:TextSize()
	glyph.TextColor3 = label.TextColor3
	glyph.Text = char
	if self.Stroke then
		local stroke = Instance.new("UIStroke")
		stroke.Color, stroke.Thickness, stroke.Transparency = self.Stroke.Color, self.Stroke.Thickness, self.Stroke.Transparency
		stroke.Parent = glyph
	end
	glyph.Parent = parent
	return glyph
end


function RollingNumber:Cell(place: number)
	local cell = self.Cells[place]
	if cell then return cell end
	local frame = Instance.new("Frame")
	frame.BackgroundTransparency = 1
	frame.ClipsDescendants = true
	frame.Size = UDim2.fromScale(0, 1)
	frame.LayoutOrder = -place
	frame.Parent = self.Holder


	local sizer = Instance.new("TextLabel")
	sizer.BackgroundTransparency = 1
	sizer.TextTransparency = 0.995
	sizer.ZIndex = 0
	sizer.Size = UDim2.new(0, 1000, 1, 0)
	sizer.TextXAlignment = Enum.TextXAlignment.Left
	local function Widen()
		frame.Size = UDim2.new(0, sizer.TextBounds.X / math.max(self.Ruler.AbsoluteSize.X / 100, 0.01), 1, 0)
	end
	sizer:GetPropertyChangedSignal("TextBounds"):Connect(Widen)
	local follow = self.Ruler:GetPropertyChangedSignal("AbsoluteSize"):Connect(Widen)
	frame.Destroying:Once(function() follow:Disconnect() end)
	sizer.FontFace = self.Label.FontFace
	sizer.TextSize = self:TextSize()
	sizer.Text = ""
	sizer.Parent = frame
	cell = { Frame = frame, Sizer = sizer, Glyph = self:Glyph("", frame), Char = "" }
	self.Cells[place] = cell
	return cell
end

function RollingNumber:Resize()
	self.ResizedAt = os.clock()
	local size = self:TextSize()
	for _, cell in self.Cells do
		cell.Sizer.TextSize = size
		for _, child in cell.Frame:GetChildren() do
			if child:IsA("TextLabel") then child.TextSize = size end
		end
	end
end

local DRAW_EVERY = 0.08
function RollingNumber:Draw(text: string, up: boolean, animate: boolean)
	local length = #text
	for place = 1, math.max(length, #self.Text) do
		local char = if place <= length then text:sub(length - place + 1, length - place + 1) else ""
		local cell = self:Cell(place)
		if cell.Char ~= char then
			cell.Char = char
			cell.Sizer.Text = char
			local old = cell.Glyph
			if animate and old.Text ~= "" and char ~= "" then
				local new = self:Glyph(char, cell.Frame)
				new.Position = UDim2.fromScale(0, if up then 1 else -1)
				TweenService:Create(new, ROLL, { Position = UDim2.fromScale(0, 0) }):Play()
				local out = TweenService:Create(old, ROLL, { Position = UDim2.fromScale(0, if up then -1 else 1) })
				out.Completed:Once(function() old:Destroy() end)
				out:Play()
				cell.Glyph = new
			else
				old.Text = char
				old.Position = UDim2.fromScale(0, 0)
			end
		end
	end
	self.Text = text
end

function RollingNumber:Set(value: number, instant: boolean?)
	local label = self.Label
	label.Text = self.Format(value)
	if self.Counting then self.Counting:Disconnect(); self.Counting = nil end
	local from = self.Shown
	self.Value = value
	if instant or from == nil or from == value then
		self.Shown = value
		self:Draw(self.Format(value), true, from ~= nil and not instant)
		return
	end
	local up = value > from
	local time = math.clamp(0.2 + 0.06 * math.log10(math.abs(value - from) + 1), MIN_TIME, MAX_TIME) * self.Slow
	local started, drawn = os.clock(), 0
	self.Counting = RunService.Heartbeat:Connect(function()
		local now = os.clock()
		local alpha = math.min((now - started) / time, 1)
		if alpha < 1 and now - drawn < DRAW_EVERY then return end
		drawn = now
		local eased = 1 - (1 - alpha) ^ 3
		local shown = if alpha >= 1 then value else math.round(from + (value - from) * eased)
		self.Shown = shown
		self:Draw(self.Format(shown), up, true)
		if alpha >= 1 then
			self.Counting:Disconnect()
			self.Counting = nil
			self.Refit()
		end
	end)
end

return RollingNumber
