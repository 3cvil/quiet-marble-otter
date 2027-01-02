

local TextService = game:GetService("TextService")

local LyricLines = {}
LyricLines.__index = LyricLines

local GLIDE = 7
local FADE = 9

type Look = { Colour: Color3, Clear: number }
export type Looks = { Past: Look, Now: Look, Next: Look, Later: Look }


function LyricLines.New(frame: ScrollingFrame, looks: Looks, rest: number, make: (string, number, any) -> any)
	return setmetatable({ Frame = frame, Looks = looks, Rest = rest, Make = make, Labels = {}, Mix = {}, Y = 0, Seen = 0, Settle = 2, Width = 0 }, LyricLines)
end

function LyricLines.Draw(self: any, lines: { any })
	for _, label in self.Labels do label:Destroy() end
	table.clear(self.Labels)
	table.clear(self.Mix)
	self.Y, self.Settle, self.Width = 0, 2, 0
	self.Frame.CanvasPosition = Vector2.zero
	for i, line in lines do
		self.Labels[i] = self.Make(if line.Text == "" then "♪" else line.Text, i, line)
	end
end


local function Fit(self: any)
	self.Width = self.Frame.AbsoluteSize.X
	for _, label in self.Labels do
		task.spawn(function()
			local scale = label.AbsoluteSize.Y / label.Size.Y.Offset
			local ask = Instance.new("GetTextBoundsParams")
			ask.Text, ask.Font, ask.Size, ask.Width = label.Text, label.FontFace, label.TextSize, math.floor(label.AbsoluteSize.X / scale)
			local ok, bounds = pcall(TextService.GetTextBoundsAsync, TextService, ask)
			if not ok then return end
			label.Size = UDim2.new(1, 0, 0, math.ceil(bounds.Y))
			self.Settle = 2
		end)
	end
end

local function Paint(label: any, colour: Color3, clear: number)
	label.TextColor3, label.TextTransparency = colour, clear
	local outline = label:FindFirstChildWhichIsA("UIStroke")
	if outline then outline.Transparency = clear end
end


function LyricLines.Step(self: any, now: number, dt: number, held: boolean?)
	if os.clock() - self.Seen > 0.5 then self.Settle = 2 end
	self.Seen = os.clock()
	if self.Frame.AbsoluteSize.X ~= self.Width then Fit(self) end
	local jump = self.Settle > 0
	self.Settle -= 1
	local fade = if jump then 1 else 1 - math.exp(-FADE * dt)
	for i, label in self.Labels do
		local look = if i < now then self.Looks.Past elseif i == now then self.Looks.Now elseif i == now + 1 then self.Looks.Next else self.Looks.Later
		local mix = self.Mix[i]
		if not mix then
			mix = { Colour = look.Colour, Clear = look.Clear }
			self.Mix[i] = mix
			Paint(label, mix.Colour, mix.Clear)
		elseif mix.Colour ~= look.Colour or mix.Clear ~= look.Clear then
			mix.Colour, mix.Clear = mix.Colour:Lerp(look.Colour, fade), mix.Clear + (look.Clear - mix.Clear) * fade
			if math.abs(mix.Clear - look.Clear) < 0.01 then mix.Colour, mix.Clear = look.Colour, look.Clear end
			Paint(label, mix.Colour, mix.Clear)
		end
	end
	local frame = self.Frame
	if held then
		self.Y = frame.CanvasPosition.Y
		return
	end
	local label = self.Labels[now]
	local to = if label then label.AbsolutePosition.Y - frame.AbsolutePosition.Y + frame.CanvasPosition.Y - frame.AbsoluteWindowSize.Y * self.Rest else 0
	to = math.max(to, 0)
	self.Y = if jump or math.abs(to - self.Y) < 0.3 then to else self.Y + (to - self.Y) * (1 - math.exp(-GLIDE * dt))
	frame.CanvasPosition = Vector2.new(0, self.Y)
end

return LyricLines
