--!strict

local Rules = require(script.Parent:WaitForChild("HomeGameRules"):WaitForChild("Ironing"))
local Curve = require(script.Parent:WaitForChild("HomeGameRules"):WaitForChild("Sew")).Curve

local ShirtArt = {}
local WHITE, BLACK, RGB = Color3.new(1, 1, 1), Color3.new(), Color3.fromRGB

ShirtArt.Cloths = {
	{ RGB(228, 228, 230), RGB(78, 104, 152) }, { RGB(142, 170, 204), RGB(240, 240, 242) }, { RGB(206, 158, 164), RGB(128, 52, 70) }, { RGB(46, 58, 88), RGB(176, 188, 212) },
	{ RGB(132, 42, 44), RGB(224, 204, 184) }, { RGB(74, 104, 80), RGB(206, 214, 190) }, { RGB(206, 176, 116), RGB(104, 68, 34) }, { RGB(84, 80, 96), RGB(206, 200, 214) },
}

type Outline = { { number } }


local function Pattern(name: string, trim: Color3, cloth: Color3): ((number, number) -> Color3?)?
	local thin, both = cloth:Lerp(trim, 0.6), cloth:Lerp(trim, 0.85)
	if name == "Stripes" then return function(x) return if (x + 4.5) % 9 < 1.5 then thin else nil end end
	if name == "Check" then
		return function(x, y)
			local across, down = (x + 9) % 18 < 7, (y + 9) % 18 < 7
			return if across and down then both elseif across or down then cloth:Lerp(trim, 0.38) else nil
		end
	end
	if name == "Dots" then
		return function(x, y)
			local row = y // 9
			local dx, dy = (x + (if row % 2 == 0 then 0 else 5)) % 10 - 5, y % 9 - 4.5
			return if dx * dx + dy * dy < 2 then both else nil
		end
	end
	return nil
end
local function Box(x: number, y: number, wide: number, tall: number): Outline
	return { { x - wide / 2, y - tall / 2 }, { x + wide / 2, y - tall / 2 }, { x + wide / 2, y + tall / 2 }, { x - wide / 2, y + tall / 2 } }
end
local function Round(x: number, y: number, wide: number): Outline
	local line = {}
	for i = 1, 12 do line[i] = { x + math.cos(i / 6 * math.pi) * wide / 2, y + math.sin(i / 6 * math.pi) * wide / 2 } end
	return line
end
local function Mirror(line: Outline, side: number): Outline
	local other = {}
	for i, at in line do other[i] = { at[1] * side, at[2] } end
	return other
end


function ShirtArt.Shirt(canvas: any, shirt: any, cloth: Color3, trim: Color3)
	canvas.Cover(Color3.fromRGB(88, 98, 108), { Weave = 1.6, Fold = 0.25 })
	local pattern = Pattern(shirt.Pattern, trim, cloth)
	local polo = shirt.Cut == "Polo"
	local thread = if cloth.R + cloth.G + cloth.B > 1.5 then cloth:Lerp(BLACK, 0.16) else cloth:Lerp(WHITE, 0.2)
	local sleeve = (Rules.Sleeves :: any)[shirt.Sleeve]
	for _, side in { -1, 1 } do
		local function On(x: number, y: number): { number }
			local a, b = Rules.OnSleeve(sleeve, side, x, y)
			return { a, b }
		end
		local half, long, turn = sleeve.Wide / 2, sleeve.Long / 2, math.rad(sleeve.Turn)
		local cuff = if shirt.Sleeve == "Long" then half - 6 else half - 1
		local own = pattern and function(x: number, y: number): Color3?
			local dx, dy = -side * x - sleeve.X, y - sleeve.Y
			return (pattern :: any)(dx * math.cos(turn) + dy * math.sin(turn), dy * math.cos(turn) - dx * math.sin(turn))
		end or nil
		canvas.Shape({ On(-half, -long), On(half, -long), On(half - 1, 0), On(cuff, long), On(-cuff, long), On(-half + 1, 0) }, cloth, 0, { Rise = 3, Round = 7, Weave = 0.5, Fold = 0.9, Shade = 9, Pattern = own })
		local band = cloth:Lerp(if polo then trim else BLACK, if polo then 0.85 else 0.04)
		if shirt.Sleeve == "Long" then
			canvas.Shape({ On(-cuff - 1, long - 15), On(cuff + 1, long - 15), On(cuff + 1, long), On(-cuff - 1, long) }, band, 2, { Rise = 1.6, Round = 2.5, Weave = 0.5, Shade = 4, Stitch = 2.6, Fine = true, Thread = thread, Pattern = own })
			local button = On(cuff - 8, long - 7.5)
			canvas.Shape(Round(button[1], button[2], 6), trim:Lerp(WHITE, 0.4), 4, { Rise = 1.2, Round = 1.6, Shade = 2, Shine = 0.5 })
		else
			canvas.Shape({ On(-cuff - 0.5, long - 8), On(cuff + 0.5, long - 8), On(cuff + 0.5, long), On(-cuff - 0.5, long) }, band, 2.4, { Rise = 0.8, Round = 2, Weave = 0.8, Shade = 3, Stitch = if polo then nil else 6, Fine = true, Thread = thread, Pattern = if polo then nil else own })
		end
	end

	local left, top, right, bottom = -Rules.Body[3] / 2, Rules.Body[2] - Rules.Body[4] / 2, Rules.Body[3] / 2, Rules.Body[2] + Rules.Body[4] / 2
	local body = Curve({ { -26, top }, { 26, top }, { right - 14, top + 13 }, { right - 3, top + 30 }, { right - 5, 0 }, { right, bottom - 12 }, { right - 12, bottom - 2 }, { 0, bottom }, { left + 12, bottom - 2 }, { left, bottom - 12 }, { left + 5, 0 }, { left + 3, top + 30 }, { left + 14, top + 13 } }, 8, true)
	canvas.Shape(body, cloth, 1.5, { Rise = 3, Round = 9, Weave = 0.5, Fold = 1, Shade = 9, Pattern = pattern, Stitch = 5, Fine = true, Thread = thread })

	canvas.Shape(Curve({ { -24, top + 2 }, { 0, top - 3 }, { 24, top + 2 }, { 13, top + 15 }, { 0, top + 22 }, { -13, top + 15 } }, 5, true), cloth:Lerp(BLACK, 0.5), 2, { Rise = 0.6, Round = 4, Weave = 0.5 })
	canvas.Shape(Box(0, top + 7, 15, 7), Color3.fromRGB(226, 222, 212), 2.4, { Rise = 0.5, Round = 1, Shade = 2 })
	local long = if polo then 92 else bottom - top - 18
	canvas.Shape(Box(0, top + 16 + long / 2, 19, long), cloth:Lerp(WHITE, 0.05), 4, { Rise = 1.1, Round = 1.8, Weave = 0.5, Fold = 1, Shade = 4, Stitch = 3, Fine = true, Thread = thread, Pattern = pattern })
	local collar = if polo then cloth:Lerp(trim, 0.85) else cloth:Lerp(WHITE, 0.08)
	for _, side in { -1, 1 } do
		canvas.Shape(Mirror({ { 25, top - 1 }, { 33, top + 9 }, { 25, top + 34 }, { 3, top + 19 }, { 15, top + 13 } }, side), collar, 5, { Rise = 2.2, Round = 3, Weave = 0.5, Shade = 7, Stitch = 3, Fine = true, Thread = if polo then collar:Lerp(BLACK, 0.2) else thread, Pattern = if polo then nil else pattern })
	end
	local STUD = trim:Lerp(WHITE, 0.5)
	for i, box in shirt.Keep do
		if i == #shirt.Keep and shirt.Pocket ~= 0 then
			local x, y, wide, tall = box[1], box[2], box[3] / 2 - 1, box[4] / 2 - 1
			canvas.Shape({ { x - wide, y - tall }, { x + wide, y - tall }, { x + wide, y + tall - 7 }, { x, y + tall }, { x - wide, y + tall - 7 } }, cloth:Lerp(BLACK, 0.03), 4, { Rise = 1.3, Round = 2, Weave = 0.5, Shade = 5, Stitch = 2.6, Fine = true, Thread = thread, Pattern = pattern })
			canvas.Shape(Box(x, y - tall + 4.5, wide * 2, 9), cloth:Lerp(WHITE, 0.06), 5, { Rise = 0.7, Round = 1.4, Weave = 0.5, Shade = 3, Stitch = 2, Fine = true, Thread = thread, Pattern = pattern })
			local pen = x + 9 * shirt.Pocket
			canvas.Shape({ { pen, y - tall - 5 }, { pen, y - tall + 8 } }, Color3.fromRGB(28, 40, 78), 6, { Rise = 2.6, Round = 2.6, Open = 5.4, Shade = 4, Shine = 0.6 })
			canvas.Shape({ { pen, y - tall - 4 }, { pen, y - tall + 11 } }, Color3.fromRGB(196, 164, 90), 8.4, { Rise = 0.8, Round = 0.9, Open = 1.9, Shade = 1.5, Shine = 0.8 })
		else
			canvas.Shape(Round(box[1], box[2], 10.5), STUD, 5.4, { Rise = 1.6, Round = 2.2, Shade = 3.5, Shine = 0.5 })
			for _, hole in { { -1.7, -1.7 }, { 1.7, -1.7 }, { -1.7, 1.7 }, { 1.7, 1.7 } } do canvas.Shape(Round(box[1] + hole[1], box[2] + hole[2], 1.7), STUD:Lerp(BLACK, 0.75), 6.4, { Rise = 0.1, Round = 1, Shade = 0.8 }) end
		end
	end
end

return ShirtArt
