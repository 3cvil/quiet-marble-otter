--!strict


local Rules = require(script.Parent:WaitForChild("HomeGameRules"):WaitForChild("Sew"))
local Shape = require(script.Parent:WaitForChild("NailArt")).Shape

local SneakerArt = {}

local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()

type Outline = { { number } }


local STYLES: { [string]: { Upper: Outline, Heel: Outline, Collar: Outline, Throat: Outline?, Tongue: { number }? } } = {
	Runner = {
		Upper = { { -144, 56 }, { -158, 14 }, { -152, -26 }, { -140, -50 }, { -124, -42 }, { -98, -28 }, { -72, -34 }, { -56, -58 }, { -34, -62 }, { -12, -44 }, { 26, -18 }, { 76, -6 }, { 118, -4 }, { 148, 10 }, { 160, 32 }, { 154, 56 } },
		Heel = { { -144, 56 }, { -158, 14 }, { -152, -26 }, { -140, -50 }, { -124, -42 }, { -108, -8 }, { -114, 18 }, { -90, 38 }, { -88, 54 } },
		Collar = { { -138, -44 }, { -122, -37 }, { -98, -24 }, { -74, -29 }, { -59, -51 } },
		Throat = { { -36, -50 }, { 2, -22 }, { 48, -4 } }, Tongue = { -46, -60, 34, 26, 28 },
	},
	High = {
		Upper = { { -140, 56 }, { -152, 14 }, { -142, -36 }, { -144, -72 }, { -134, -100 }, { -106, -96 }, { -78, -96 }, { -58, -104 }, { -40, -98 }, { -32, -72 }, { -6, -38 }, { 32, -14 }, { 78, -5 }, { 118, -4 }, { 148, 10 }, { 160, 32 }, { 154, 56 } },
		Heel = { { -140, 56 }, { -152, 14 }, { -142, -36 }, { -144, -72 }, { -134, -100 }, { -122, -94 }, { -110, -52 }, { -114, -10 }, { -92, 26 }, { -88, 54 } },
		Collar = { { -132, -93 }, { -106, -90 }, { -78, -90 }, { -58, -97 } },
		Throat = { { -48, -84 }, { -28, -46 }, { 6, -18 }, { 50, -2 } }, Tongue = { -50, -100, 32, 26, 16 },
	},
	Slip = {
		Upper = { { -144, 56 }, { -158, 18 }, { -150, -22 }, { -134, -38 }, { -100, -32 }, { -56, -32 }, { -18, -36 }, { 24, -22 }, { 76, -7 }, { 118, -4 }, { 148, 10 }, { 160, 32 }, { 154, 56 } },
		Heel = { { -144, 56 }, { -158, 18 }, { -150, -22 }, { -134, -38 }, { -116, -35 }, { -102, -8 }, { -106, 18 }, { -88, 38 }, { -86, 54 } },
		Collar = { { -132, -32 }, { -100, -26 }, { -56, -26 }, { -20, -30 } },
	},
}
local TOE: Outline = { { -52, 54 }, { -10, 24 }, { 32, 14 }, { 78, 14 }, { 116, 20 }, { 146, 34 }, { 150, 56 } }
local SOLE: Outline = { { -160, 46 }, { -168, 60 }, { -156, 76 }, { -60, 78 }, { 60, 78 }, { 140, 76 }, { 172, 64 }, { 170, 46 }, { 100, 50 }, { 0, 50 }, { -100, 50 } }

local LOOKS = {
	{ Color3.fromRGB(226, 226, 222), Color3.fromRGB(36, 54, 98), Color3.fromRGB(36, 54, 98), Color3.fromRGB(226, 118, 26) },
	{ Color3.fromRGB(46, 47, 52), Color3.fromRGB(146, 30, 36), Color3.fromRGB(146, 30, 36), Color3.fromRGB(244, 200, 84) },
	{ Color3.fromRGB(190, 152, 104), Color3.fromRGB(100, 62, 36), Color3.fromRGB(100, 62, 36), Color3.fromRGB(66, 190, 184) },
	{ Color3.fromRGB(54, 84, 66), Color3.fromRGB(214, 208, 190), Color3.fromRGB(36, 58, 46), Color3.fromRGB(236, 150, 40) },
	{ Color3.fromRGB(116, 32, 44), Color3.fromRGB(224, 218, 206), Color3.fromRGB(74, 20, 30), Color3.fromRGB(236, 172, 58) },
	{ Color3.fromRGB(126, 130, 136), Color3.fromRGB(40, 42, 48), Color3.fromRGB(206, 104, 32), Color3.fromRGB(255, 150, 46) },
}
local function Dark(colour: Color3, by: number): Color3 return colour:Lerp(BLACK, by) end
local function Round(x: number, y: number, wide: number): Outline
	local line = {}
	for i = 1, 10 do line[i] = { x + math.cos(i / 5 * math.pi) * wide / 2, y + math.sin(i / 5 * math.pi) * wide / 2 } end
	return line
end

function SneakerArt.Thread(look: number): Color3 return LOOKS[look][4] end


function SneakerArt.Shoe(canvas: any, name: string, look: number)
	local style, upper, piece, stripe = STYLES[name], LOOKS[look][1], LOOKS[look][2], LOOKS[look][3]
	local MAT, LINE, FAINT = Color3.fromRGB(38, 62, 60), Color3.fromRGB(104, 130, 124), Color3.fromRGB(52, 78, 75)
	canvas.Cover(MAT, { Grain = 0.05, Pattern = function(x: number, y: number): Color3?
		local across, down = x % 20, y % 20
		if across > 0.9 and down > 0.9 then return nil end
		return if (across <= 0.9 and x // 20 % 5 == 0) or (down <= 0.9 and y // 20 % 5 == 0) then LINE else FAINT
	end })
	local tongue = style.Tongue
	if tongue then
		local flap, turn = {}, math.rad(tongue[5])
		for i, at in { { -0.5, 0.5 }, { -0.5, -0.36 }, { -0.36, -0.5 }, { 0.36, -0.5 }, { 0.5, -0.36 }, { 0.5, 0.5 } } do
			local x, y = at[1] * tongue[3], at[2] * tongue[4]
			flap[i] = { tongue[1] + x * math.cos(turn) - y * math.sin(turn), tongue[2] + x * math.sin(turn) + y * math.cos(turn) }
		end
		canvas.Shape(flap, Dark(upper, 0.2), 0, { Rise = 3, Round = 9, Weave = 1, Stitch = 4, Thread = Dark(upper, 0.05) })
	end
	canvas.Shape(Rules.Curve(style.Upper, 9, true), upper, 0, { Rise = 5, Round = 26, Grain = 0.35, Fold = 0.35, Shade = 12, Shine = 0.05 })
	canvas.Shape(Rules.Curve(style.Collar, 9), Dark(piece, 0.15), 3, { Rise = 3.2, Round = 6, Open = 12, Weave = 1.4 })
	for row = 0, 2 do
		for i = 0, 4 - row do canvas.Shape(Round(62 + i * 11 + row * 6, 2 + row * 5 + i * 0.8, 2.6), Dark(upper, 0.75), 4.2, { Rise = 0.1, Round = 1, Shade = 1 }) end
	end
	local leather = { Rise = 1.5, Round = 2.4, Grain = 0.32, Fold = 0.3, Shade = 4, Shine = 0.08 }
	canvas.Shape(Rules.Curve(style.Heel, 9, true), piece, 4.4, leather)
	local toe = Rules.Curve(TOE, 9)
	canvas.Shape(toe, piece, 4.4, leather)
	local throat = style.Throat
	if throat then
		local rail, stay = Rules.Curve(throat, 14), {}
		for i, at in rail do stay[i] = { at[1] - 4, at[2] + 9 } end
		canvas.Shape(stay, piece, 4.4, { Rise = 1.5, Round = 2.2, Open = 16, Grain = 0.3, Stitch = 2.8, Thread = piece:Lerp(WHITE, 0.35), Shine = 0.08 })
		for i, at in rail do
			if i % 2 == 0 then continue end
			canvas.Shape(Round(at[1] - 6, at[2] + 12, 6.4), Color3.fromRGB(150, 146, 138), 6, { Rise = 0.8, Round = 1.4, Shade = 2, Shine = 0.4 })
			canvas.Shape(Round(at[1] - 6, at[2] + 12, 3), BLACK, 5.4, { Rise = 0.1, Round = 1, Shade = 1 })
		end
		for i, at in rail do
			if i % 2 == 0 then continue end
			canvas.Shape({ { at[1] - 6, at[2] + 12 }, { at[1] - 1, at[2] + 2 }, { at[1] + 6, at[2] - 7 } }, Color3.fromRGB(228, 224, 214), 6, { Rise = 2.4, Round = 2.8, Open = 5.6, Weave = 1.6, Shade = 4 })
		end
	end
	local RUBBER = Color3.fromRGB(226, 221, 208)
	local GRIP = Dark(RUBBER, 0.16)
	canvas.Shape(Rules.Curve(SOLE, 9, true), RUBBER, 2, { Rise = 6, Round = 5, Grain = 0.1, Shade = 12, Dark = 0.6, Pattern = function(x: number, y: number): Color3?
		if y > 59.5 and y < 62.5 then return stripe end
		return if y > 68 and x % 7 < 2.4 then GRIP else nil
	end })
	canvas.Shape({ { -150, 55 }, { -80, 55.5 }, { 60, 55.5 }, { 158, 54 } }, Dark(RUBBER, 0.1), 7.2, { Rise = 0.5, Round = 1, Open = 4.2, Shade = 1, Stitch = 2, Thread = Color3.fromRGB(244, 240, 230) })
end


function SneakerArt.Needle(ui: any, parent: Instance): (any, any)
	local STEEL, SHINE = Color3.fromRGB(168, 174, 184), Color3.fromRGB(236, 240, 246)
	local tool = ui.Make("Frame", { Name = "Needle", Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1, ZIndex = 20, Parent = parent })
	local function Steel(parent_: Instance, x: number, y: number, wide: number, tall: number, colour: Color3, round: number?, z: number?): any
		local part = Shape(ui, parent_, x, y, wide, tall, colour, round, { ZIndex = z or 1 })
		local dark = Color3.new(0.42, 0.44, 0.48)
		ui.Make("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, dark), ColorSequenceKeypoint.new(0.3, WHITE), ColorSequenceKeypoint.new(0.45, WHITE), ColorSequenceKeypoint.new(1, dark) }), Parent = part })
		return part
	end
	Shape(ui, tool, 3, 4, 26, 24, BLACK, 5, { BackgroundTransparency = 0.68, ZIndex = 0 })
	for _, side in { -1, 1 } do Steel(tool, side * 8, -2, 7, 22, STEEL, 2) end
	Steel(tool, 0, -17, 23, 9, STEEL, 2, 2)
	local bar = ui.Make("Frame", { Name = "Bar", Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1, ZIndex = 3, Parent = tool })
	Steel(bar, 0, -13, 2.4, 26, SHINE, 1)
	Steel(bar, 0, -32, 11, 14, STEEL, 2, 2)
	Steel(bar, 9, -32, 8, 5, SHINE, 1)
	Steel(bar, 0, -52, 7, 28, SHINE, 1)
	return tool, bar
end

return SneakerArt
