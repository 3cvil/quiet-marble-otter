--!native
--!strict



local LIGHT = Vector3.new(-0.42, -0.6, 0.68).Unit
local SLICE = 0.03

local GameCanvas = {}
local noise, sqrt, clamp, floor = math.noise, math.sqrt, math.clamp, math.floor

type Outline = { { number } }



export type Look = { Rise: number?, Round: number?, Shade: number?, Dark: number?, Grain: number?, Weave: number?, Fold: number?, Shine: number?, Pattern: ((number, number) -> Color3?)?, Stitch: number?, Thread: Color3?, Fine: boolean?, Open: number? }


function GameCanvas.New(wide: number, tall: number, dots: number, under: Color3)
	local across, down = math.ceil(wide * dots), math.ceil(tall * dots)
	local count = across * down
	local jobs: { () -> () } = {}
	local high, red, green, blue, shine = table.create(count, 0), table.create(count, under.R), table.create(count, under.G), table.create(count, under.B), table.create(count, 0)
	local near, arc = table.create(count, 1e3), table.create(count, 0)
	local canvas = {}

	local slice = os.clock()
	local function Breathe()
		if os.clock() - slice > SLICE then
			task.wait()
			slice = os.clock()
		end
	end
	local red0, green0, blue0 = 0, 0, 0

	local function Lay(at: number, x: number, y: number, inside: number, colour: Color3, look: Look, cover: number, base: number)
		local round, rise = look.Round or 2, look.Rise or 1
		local h = base + rise * (if inside < round then sqrt(1 - (1 - inside / round) ^ 2) else 1)
		local tone = 1
		if look.Grain then
			local rough = noise(x * 0.9, y * 0.9, 2.5) * 0.6 + noise(x * 2.1, y * 2.1, 7.5) * 0.4
			h += rough * look.Grain
			tone += rough * look.Grain * 0.22 + noise(x * 0.05, y * 0.05, 4.4) * 0.07
		end
		if look.Weave then
			h += (math.sin(x * 3.1) * math.sin(y * 3.1)) * look.Weave * 0.2
			tone += noise(x * 1.3, y * 1.3, 5) * look.Weave * 0.1
		end
		if look.Fold then h += (noise(x * 0.028, y * 0.011, 3.3) * 3 + noise(x * 0.06, y * 0.02, 8.1)) * look.Fold end
		local own = look.Pattern and look.Pattern(x, y)
		local r, g, b = red0, green0, blue0
		if own then r, g, b = own.R, own.G, own.B end
		r, g, b = r * tone, g * tone, b * tone
		local stitch = look.Stitch
		if stitch then
			local off = math.abs(inside - stitch)
			local thick, long = if look.Fine then 0.6 else 1.1, if look.Fine then 3 else 4.6
			if off < thick then
				local thread = look.Thread or colour
				if arc[at] % long < long * 0.7 then
					h += (if look.Fine then 0.12 else 0.55) * sqrt(1 - (off / thick) ^ 2)
					r, g, b = thread.R, thread.G, thread.B
				else
					h -= if look.Fine then 0.15 else 0.4
				end
			end
		end
		high[at] += (h - high[at]) * cover
		red[at] += (r - red[at]) * cover
		green[at] += (g - green[at]) * cover
		blue[at] += (b - blue[at]) * cover
		shine[at] += ((look.Shine or 0) - shine[at]) * cover
	end


	function canvas.Cover(colour: Color3, look: Look)
		table.insert(jobs, function()
			red0, green0, blue0 = colour.R, colour.G, colour.B
			for row = 1, down do
				for column = 1, across do Lay((row - 1) * across + column, (column - 0.5) / dots - wide / 2, (row - 0.5) / dots - tall / 2, 1e3, colour, look, 1, 0) end
				if row % 8 == 0 then Breathe() end
			end
		end)
	end


	function canvas.Shape(line: Outline, colour: Color3, base: number, look: Look)
		table.insert(jobs, function()
			local open = look.Open
			red0, green0, blue0 = colour.R, colour.G, colour.B
			local half = if open then open / 2 else 0
			local shade, dark = look.Shade or 5, look.Dark or 0.45
			local reach = math.max((look.Round or 2) + 1, shade, (look.Stitch or 0) + 2) + half
			local left, right, top, bottom = across, 0, down, 0
			local function Column(x: number): number return (x + wide / 2) * dots + 0.5 end
			local function Row(y: number): number return (y + tall / 2) * dots + 0.5 end

			local gone = 0
			for i = 1, if open then #line - 1 else #line do
				local a, b = line[i], line[i % #line + 1]
				local dx, dy = b[1] - a[1], b[2] - a[2]
				local long = dx * dx + dy * dy
				local root = sqrt(long)
				local x0, x1 = math.max(floor(Column(math.min(a[1], b[1]) - reach)), 1), math.min(math.ceil(Column(math.max(a[1], b[1]) + reach)), across)
				local y0, y1 = math.max(floor(Row(math.min(a[2], b[2]) - reach)), 1), math.min(math.ceil(Row(math.max(a[2], b[2]) + reach)), down)
				left = math.min(left, x0)
				right = math.max(right, x1)
				top = math.min(top, y0)
				bottom = math.max(bottom, y1)
				for row = y0, y1 do
					local y = (row - 0.5) / dots - tall / 2
					for column = x0, x1 do
						local x = (column - 0.5) / dots - wide / 2
						local part = if long > 0 then clamp(((x - a[1]) * dx + (y - a[2]) * dy) / long, 0, 1) else 0
						local off = sqrt((a[1] + dx * part - x) ^ 2 + (a[2] + dy * part - y) ^ 2)
						local at = (row - 1) * across + column
						if off < near[at] then near[at], arc[at] = off, gone + part * root end
					end
				end
				gone += root
				Breathe()
			end
			for row = top, bottom do
				local y = (row - 0.5) / dots - tall / 2
				local crossings: { number } = {}
				if not open then
					for i, a in line do
						local b = line[i % #line + 1]
						if (a[2] <= y) ~= (b[2] <= y) then table.insert(crossings, a[1] + (b[1] - a[1]) * (y - a[2]) / (b[2] - a[2])) end
					end
					table.sort(crossings)
				end
				local next, is = 1, false
				for column = left, right do
					local x = (column - 0.5) / dots - wide / 2
					while crossings[next] and crossings[next] <= x do
						is = not is
						next += 1
					end
					local at = (row - 1) * across + column
					local inside = if open then half - near[at] elseif is then near[at] else -near[at]
					near[at] = 1e3
					local cover = clamp(inside * dots + 0.5, 0, 1)
					if cover < 1 and -inside < shade then
						local shaded = 1 - dark * (1 - math.max(-inside, 0) / shade) ^ 2
						red[at] *= shaded
						green[at] *= shaded
						blue[at] *= shaded
					end
					if cover > 0 then Lay(at, x, y, math.max(inside, 0), colour, look, cover, base) end
				end
				if row % 8 == 0 then Breathe() end
			end
		end)
	end



	function canvas.Show(label: any, done: ((boolean) -> ())?, other: any?)
		task.spawn(function()
			slice = os.clock()
			for side, on in { label, other } do
				local ok, image = pcall(function() return (game:GetService("AssetService") :: any):CreateEditableImage({ Size = Vector2.new(across, down) }) end)
				if not ok or typeof(image) ~= "Object" and typeof(image) ~= "Instance" then
					if done then done(false) end
					return
				end
				if side == 1 then
					for _, job in jobs do job() end
				end
				local spots = buffer.create(count * 4)
				local slope = dots / 2
				local way = if side == 1 then 1 else -1
				for row = 1, down do
					local above, below = (math.max(row - 1, 1) - 1) * across, (math.min(row + 1, down) - 1) * across
					local here = (row - 1) * across
					for column = 1, across do
						local at = here + column
						local dx, dy = way * (high[here + math.min(column + 1, across)] - high[here + math.max(column - 1, 1)]) * slope, (high[below + column] - high[above + column]) * slope
						local long = sqrt(dx * dx + dy * dy + 1)
						local lit = (-dx * LIGHT.X - dy * LIGHT.Y + LIGHT.Z) / long
						local bright = 0.42 + 0.86 * math.max(lit, 0)
						local glint = if shine[at] > 0 then math.max((-dx * -0.23 - dy * -0.33 + 0.916) / long, 0) ^ 24 * shine[at] else 0
						local spot = (here + (if side == 1 then column else across + 1 - column) - 1) * 4
						buffer.writeu8(spots, spot, clamp((red[at] * bright + glint) * 255, 0, 255))
						buffer.writeu8(spots, spot + 1, clamp((green[at] * bright + glint) * 255, 0, 255))
						buffer.writeu8(spots, spot + 2, clamp((blue[at] * bright + glint) * 255, 0, 255))
						buffer.writeu8(spots, spot + 3, 255)
					end
					if row % 8 == 0 then Breathe() end
				end
				if not on.Parent then
					image:Destroy()
					return
				end
				image:WritePixelsBuffer(Vector2.zero, Vector2.new(across, down), spots)
				on.ImageContent = (Content :: any).fromObject(image)
				on.Destroying:Once(function() image:Destroy() end)
			end
			if done then done(true) end
		end)
	end

	canvas.Size = Vector2.new(across, down)
	return canvas
end



local ROOM = 20
local DOTS = 1.25



function GameCanvas.Crease(ui: any, parent: Instance, dots: { { number } }): (({ boolean }, boolean) -> ())?
	local left, right, top, bottom = dots[1][1], dots[1][1], dots[1][2], dots[1][2]
	for _, dot in dots do
		left = math.min(left, dot[1])
		right = math.max(right, dot[1])
		top = math.min(top, dot[2])
		bottom = math.max(bottom, dot[2])
	end
	left, right, top, bottom = left - ROOM, right + ROOM, top - ROOM, bottom + ROOM
	local across, down = math.ceil((right - left) * DOTS), math.ceil((bottom - top) * DOTS)
	local ok, image = pcall(function() return (game:GetService("AssetService") :: any):CreateEditableImage({ Size = Vector2.new(across, down) }) end)
	if not ok or typeof(image) ~= "Object" and typeof(image) ~= "Instance" then return nil end
	local label = ui.Make("ImageLabel", { Name = "Crease", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, (left + right) / 2, 0.5, (top + bottom) / 2), Size = UDim2.fromOffset(across / DOTS, down / DOTS), BackgroundTransparency = 1, ZIndex = 5, Parent = parent })
	label.ImageContent = (Content :: any).fromObject(image)
	label.Destroying:Once(function() image:Destroy() end)


	local heights, whose, share = table.create(across * down, 0), table.create(across * down, 1), table.create(across * down, 0)
	local seed = dots[1][1] * 0.37 + dots[1][2] * 0.11
	for row = 1, down do
		for column = 1, across do
			local x, y = left + (column - 0.5) / DOTS, top + (row - 0.5) / DOTS
			local best, at, part, along, signed = math.huge, 1, 0, 0, 0
			for i = 1, #dots - 1 do
				local a, b = dots[i], dots[i + 1]
				local dx, dy = b[1] - a[1], b[2] - a[2]
				local t = clamp(((x - a[1]) * dx + (y - a[2]) * dy) / math.max(dx * dx + dy * dy, 0.01), 0, 1)
				local ox, oy = x - a[1] - dx * t, y - a[2] - dy * t
				local off = ox * ox + oy * oy
				if off < best then best, at, part, along, signed = off, i, t, (i - 1 + t) / (#dots - 1), dx * oy - dy * ox end
			end
			local off = sqrt(best) * (if signed < 0 then -1 else 1)
			local ends = math.sin(clamp(along * 0.9 + 0.05, 0, 1) * math.pi) ^ 0.6
			local bent = off + noise(along * 5, seed, 1) * 3
			local ridge = 2.6 * math.exp(-(bent / 2.2) ^ 2) - 1.9 * math.exp(-((bent - 4.4) / 2.6) ^ 2) + 1.1 * math.exp(-((bent + 7) / 3) ^ 2)
			local pulled = noise(along * 9 + off * 0.09, off * 0.05, seed) * 2.4 * math.exp(-(off / 11) ^ 2)
			local index = (row - 1) * across + column
			heights[index] = (ridge * 0.8 + pulled) * ends * clamp((ROOM - sqrt(best)) / 7, 0, 1)
			whose[index], share[index] = at, part
		end
	end
	local spots, left_ = buffer.create(across * down * 4), table.create(across * down, 0)
	return function(flat: { boolean }, deep: boolean)
		local tall = if deep then 1.7 else 1
		for index, high in heights do
			local at = whose[index]
			local a, b = if flat[at] then 0 else 1, if flat[at + 1] then 0 else 1
			left_[index] = high * tall * (a + (b - a) * share[index])
		end
		local flatLight = LIGHT.Z
		for row = 1, down do
			local here, above, below = (row - 1) * across, (math.max(row - 1, 1) - 1) * across, (math.min(row + 1, down) - 1) * across
			for column = 1, across do
				local dx = (left_[here + math.min(column + 1, across)] - left_[here + math.max(column - 1, 1)]) * DOTS / 2
				local dy = (left_[below + column] - left_[above + column]) * DOTS / 2
				local by = (-dx * LIGHT.X - dy * LIGHT.Y + LIGHT.Z) / sqrt(dx * dx + dy * dy + 1) - flatLight
				local spot = (here + column - 1) * 4
				local tint = if by > 0 then 255 else 0
				buffer.writeu8(spots, spot, tint)
				buffer.writeu8(spots, spot + 1, tint)
				buffer.writeu8(spots, spot + 2, tint)
				buffer.writeu8(spots, spot + 3, clamp(math.abs(by) * (if by > 0 then 200 else 250), 0, 225))
			end
		end
		image:WritePixelsBuffer(Vector2.zero, Vector2.new(across, down), spots)
	end
end

return GameCanvas
