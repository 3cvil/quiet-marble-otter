--!strict


local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local HudLayout = require(script.Parent:WaitForChild("HudLayout"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local THEME: any = UIStyle.Current()
local Make = UIStyle.Make

local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()
local RED, GREEN = Color3.fromRGB(240, 100, 95), Color3.fromRGB(120, 200, 110)
local EMPTY = 0.5
local PALE = 0.55
local LINE, BAR, BLOCKS, NUMBER = 1, 2, 3, 4
local STAMINA_AUTO, STAMINA_OFF = 1, 2
local NUMBER_ROOM = 68

export type Meter = {
	Size: Vector2,

	Draw: (frac: number, stamina: number, hp: number, instant: boolean?, coming: number?) -> (),
	Destroy: () -> (),
}

local HudMeter = {}

local function Clear(own: number): number return HudLayout.Clear("Health", own) end


local function Piece(parent: Instance, colour: Color3, clear: number, radius: number, props: { [string]: any }): Frame
	local piece = Make("Frame", { BackgroundColor3 = colour, BackgroundTransparency = Clear(clear), BorderSizePixel = 0 }, {
		Make("UICorner", { CornerRadius = UDim.new(0, radius) }) })
	for k, v in props do (piece :: any)[k] = v end
	piece.Parent = parent
	return piece
end
local function Room(parent: Instance, props: { [string]: any }): Frame
	local room = Make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) })
	for k, v in props do room[k] = v end
	room.Parent = parent
	return room
end
local function Digits(parent: Instance, size: number, props: { [string]: any }): TextLabel
	local digits = UIStyle.Label("", size, props)
	digits.FontFace, digits.TextTransparency = THEME.Bold, Clear(0)
	local outline = digits:FindFirstChildOfClass("UIStroke")
	if outline then outline.Transparency = Clear(outline.Transparency) end
	digits.Parent = parent
	return digits
end

local function Heart(parent: Instance, x: number, size: number): ImageLabel
	local function One(wide: number, colour: Color3, clear: number, z: number): ImageLabel
		return Make("ImageLabel", { Image = "rbxassetid://140460251668278", ImageColor3 = colour, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0, x, 0.5, 0), Size = UDim2.fromOffset(wide, wide), ZIndex = z, ImageTransparency = Clear(clear), BackgroundTransparency = 1, Parent = parent })
	end
	One(size + 3, BLACK, 0.35, 1)
	return One(size, GREEN, 0, 2)
end
local function HeartAndNumber(parent: Instance): (ImageLabel, TextLabel)
	return Heart(parent, 7, 17), Digits(parent, 20, { Position = UDim2.fromOffset(18, 0), Size = UDim2.new(1, -18, 1, 0) })
end


local function LowColour(): Color3
	local hue, saturation = HudLayout.Colour("Health", GREEN):ToHSV()
	local apart = math.abs(hue - (RED:ToHSV()))
	return if saturation > 0.3 and math.min(apart, 1 - apart) <= 20 / 360 then WHITE else RED
end


function HudMeter.New(style: number, parent: Frame, side: Frame?): Meter
	local own = HudLayout.Get("Health")
	local numbered, stamina = own.n == 1, own.t
	local holder, aside = Room(parent, {}), if side then Room(side, {}) else nil
	local fills: { Frame }, pales: { Frame } = {}, {}
	local trail: Frame?, heart: ImageLabel?, digits: TextLabel?
	local size: Vector2
	local st: Frame

	local function Trailed(track: Frame, radius: number)
		trail = Piece(track, RED, 0, radius, { Size = UDim2.fromScale(1, 1) })
		pales[1] = Piece(track, WHITE, PALE, radius, { Size = UDim2.fromScale(0, 1) })
		fills[1] = Piece(track, WHITE, 0, radius, { Size = UDim2.fromScale(1, 1), ZIndex = 2 })
	end
	local function Stamina(room: Instance, props: { [string]: any })
		st = Piece(Room(room, props), Color3.fromHex("9EC5FF"), 0.1, 2, { Size = UDim2.fromScale(1, 1) })
	end

	local function Beside(wide: number, high: number): Frame
		if aside or not numbered then
			size = Vector2.new(wide, high)
			if aside and numbered then heart, digits = HeartAndNumber(aside) end
			return holder
		end
		size = Vector2.new(NUMBER_ROOM + wide, 22)
		heart, digits = HeartAndNumber(Room(holder, { Size = UDim2.fromOffset(NUMBER_ROOM - 8, 22) }))
		return Room(holder, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, NUMBER_ROOM, 0.5, 0), Size = UDim2.fromOffset(wide, high) })
	end

	if style == BAR then
		size = Vector2.new(180, 23)
		local box: Frame = Room(holder, { Size = UDim2.fromOffset(180, 18) })
		local look = HudLayout.Style("Health", THEME.HudBox or THEME.Small)
		look.Color = BLACK
		UIStyle.Dress(box, look)
		Trailed(box, look.Corner)
		if numbered then
			digits = Digits(box, 15, { Size = UDim2.new(1, -6, 1, 0), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 3 })
		end
		Stamina(holder, { Position = UDim2.fromOffset(0, 20), Size = UDim2.fromOffset(180, 3) })
	elseif style == BLOCKS then
		local room = Beside(207, 12)
		for i = 1, 10 do
			local block = Piece(room, BLACK, EMPTY, 2, { Position = UDim2.fromOffset((i - 1) * 21, 4), Size = UDim2.fromOffset(18, 8) })
			pales[i] = Piece(block, WHITE, PALE, 2, { Size = UDim2.fromScale(0, 1) })
			fills[i] = Piece(block, WHITE, 0, 2, { Size = UDim2.fromScale(1, 1), ZIndex = 2 })
		end
		Stamina(room, { Size = UDim2.new(1, 0, 0, 2) })
	elseif style == NUMBER then
		size = Vector2.new(76, 32)
		local room = Room(holder, { Size = UDim2.fromOffset(76, 28) })
		heart, digits = Heart(room, 10, 21), Digits(room, 26, { Position = UDim2.fromOffset(24, 0), Size = UDim2.new(1, -24, 1, 0) })
		Stamina(holder, { Position = UDim2.fromOffset(0, 30), Size = UDim2.fromOffset(64, 2) })
	else
		local room = Beside(300, 7)
		Trailed(Piece(room, BLACK, EMPTY, 3, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 4) }), 3)
		Stamina(room, { Size = UDim2.new(1, 0, 0, 2) })
	end
	st.Visible = stamina ~= STAMINA_OFF

	local shown, fullSince = 1, os.clock()
	return {
		Size = size,
		Draw = function(frac, stFrac, hp, instant, coming)
			local low = frac <= 0.3
			local colour = if low then LowColour() else HudLayout.Colour("Health", GREEN)
			for i, fill in fills do
				fill.Size = UDim2.fromScale(math.clamp(frac * #fills - i + 1, 0, 1), 1)
				fill.BackgroundColor3 = colour
			end
			for i, pale in pales do
				pale.Size = UDim2.fromScale(math.clamp((coming or 0) * #pales - i + 1, 0, 1), 1)
				pale.BackgroundColor3 = colour
			end
			if heart then heart.ImageColor3 = colour end
			if digits then
				digits.Text = tostring(math.ceil(hp))
				digits.TextColor3 = if low then colour else WHITE
			end
			local behind = trail
			if behind and frac < shown and not instant then
				task.delay(0.4, function()
					TweenService:Create(behind, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromScale(frac, 1) }):Play()
				end)
			elseif behind then
				behind.Size = UDim2.fromScale(frac, 1)
			end
			shown = frac
			st.Size = UDim2.fromScale(stFrac, 1)
			if stFrac < 0.999 or stamina ~= STAMINA_AUTO then
				fullSince = os.clock()
				st.BackgroundTransparency = Clear(0.1)
			elseif instant then
				st.BackgroundTransparency = 1
			else
				local since = fullSince
				task.delay(1.2, function()
					if since == fullSince then TweenService:Create(st, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play() end
				end)
			end
		end,
		Destroy = function()
			holder:Destroy()
			if aside then aside:Destroy() end
		end,
	}
end

return HudMeter
