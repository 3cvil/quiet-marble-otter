--!strict

local FoldLayout = {}

local FACE, GAP = 18, 4
local THUMB_FACE, THUMB_GAP, THUMB = 24, 6, 44
local BIGGER = 1.6

function FoldLayout.Face(touch: boolean): number return if touch then THUMB_FACE else FACE end


function FoldLayout.Room(touch: boolean): number
	return if touch then 2 * (THUMB_FACE + THUMB_GAP) else 2 * (FACE + GAP)
end



function FoldLayout.Button(i: number, corner: Vector2, scale: number, touch: boolean, down: boolean): (Vector2, Vector2, number)
	local face, gap = FoldLayout.Face(touch) * scale, (if touch then THUMB_GAP else GAP) * scale
	local press = if touch then math.max(THUMB, face + gap) else face + gap
	local step = if down then press else face + gap
	local middle = corner + Vector2.new(-face / 2 - (if down then 0 else i * step), if down then i * step else 0)

	local lean = if down then 0 else (press - step) / 2 * (if i == 0 then 1 else -1)
	return middle, middle + Vector2.new(lean - press / 2, -press / 2), press
end


function FoldLayout.Clear(middle: Vector2, at: Vector2, press: number, stick: Vector2, size: Vector2): Vector2?
	local across = at.X + press > stick.X and at.X < stick.X + size.X
	if not across or at.Y + press <= stick.Y or at.Y >= stick.Y + size.Y then return at end
	return if middle.Y < stick.Y then Vector2.new(at.X, stick.Y - press) else nil
end


function FoldLayout.Large(size: number, room: number): number
	return math.round(math.max(size, math.min(size * BIGGER, room)))
end



FoldLayout.KEYS = Vector2.new(154, 324)
function FoldLayout.Keys(area: Vector2, size: number): number
	return math.clamp(math.min(area.X * 0.2 / FoldLayout.KEYS.X, area.Y * 0.62 / FoldLayout.KEYS.Y) / size, 1, BIGGER)
end

return FoldLayout
