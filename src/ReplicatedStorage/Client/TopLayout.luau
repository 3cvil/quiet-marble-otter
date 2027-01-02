


local TopLayout = {}

export type Entry = {
	Height: number,
	Slide: boolean?,
	Drop: (() -> ())?,
	Space: number, Y: number, Shown: number,
}

export type Box = { Left: number, Top: number, Right: number, Bottom: number }

local GAP = 6
local ASIDE = 10
local RATE = 20

local function Wanted(entry: Entry): number
	return if entry.Height > 0 then entry.Height + GAP else 0
end


function TopLayout.Step(entries: { Entry }, start: number, dt: number): boolean
	local moving = false
	local y = start
	for _, entry in entries do
		local wanted = Wanted(entry)
		if entry.Slide or wanted < entry.Space then
			entry.Space += (wanted - entry.Space) * (1 - math.exp(-RATE * dt))
			if math.abs(wanted - entry.Space) < 0.5 then entry.Space = wanted end
		else
			entry.Space = wanted
		end
		if entry.Space ~= wanted then moving = true end
		entry.Y = math.round(y)
		y += entry.Space
		entry.Shown = math.max(math.round(y) - entry.Y - GAP, 0)
	end
	return moving
end


function TopLayout.TooLow(entries: { Entry }, start: number, limit: number): Entry?
	local bottom, lowest, count = start - GAP, nil, 0
	for _, entry in entries do
		bottom += Wanted(entry)
		if entry.Drop and entry.Height > 0 then lowest, count = entry, count + 1 end
	end
	return if bottom > limit and count > 1 then lowest else nil
end



function TopLayout.Spot(boxes: { Box }, across: number, wide: number, tall: number, start: number, top: number, limit: number): (number?, number?)
	local tries = { start, top }
	for _, box in boxes do table.insert(tries, box.Bottom + GAP) end
	local middle, bestX, bestY, least = across / 2, nil, nil, math.huge
	for _, y in tries do
		if y < top or (y ~= start and y + tall > limit) then continue end
		if math.abs(y - start) * 1.5 >= least then continue end
		local free = { { ASIDE, across - ASIDE } }
		for _, box in boxes do
			if box.Top >= y + tall or box.Bottom <= y then continue end
			local left = {}
			for _, room in free do
				local from, to = box.Left - ASIDE, box.Right + ASIDE
				if from >= room[2] or to <= room[1] then table.insert(left, room) continue end
				if from > room[1] then table.insert(left, { room[1], from }) end
				if to < room[2] then table.insert(left, { to, room[2] }) end
			end
			free = left
		end
		for _, room in free do
			if room[2] - room[1] < wide then continue end
			local x = math.clamp(middle, room[1] + wide / 2, room[2] - wide / 2)
			local far = math.abs(x - middle) + math.abs(y - start) * 1.5
			if far < least then bestX, bestY, least = x, y, far end
		end
		if least == 0 then break end
	end
	return bestX, bestY
end

return TopLayout
