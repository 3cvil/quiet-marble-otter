--!native















local AssetService = game:GetService("AssetService") :: any
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Client = script.Parent
local CarDents = require(Client:WaitForChild("CarDents"))
local CarNet = require(Client:WaitForChild("CarNet"))
local CarSense = require(Client:WaitForChild("CarSense"))
local FinishRules = require(Client:WaitForChild("FinishRules"))

local CarFinish = {}



local FULL = { Cars = 12, Scraped = 8, Range = 170, Dirt = 512, Fine = 2, Near = 1024, Far = 512, Glass = 256, Steps = 16 }
local LOW = { Cars = 10, Scraped = 5, Range = 85, Dirt = 256, Fine = 0, Near = 512, Far = 512, Glass = 0, Steps = 8 }
local NEAR = 2
local STAY = 1.25
local LOOK_EVERY = 0.4
local SLICE, LESS = 0.003, 0.001
local SHEETS = 5
local AGAIN = 30
local SETTLE = 1.5
local DIRTS = 3
local WINDOW = 0.45

local frames, frameBegan, lastFrame, share = 0, 0, -1, SLICE
RunService.Heartbeat:Connect(function() frames += 1 end)
local function Rest()
	if lastFrame ~= frames then
		lastFrame, frameBegan = frames, os.clock()
		share = if frameBegan - CarDents.WorkedAt < 0.1 then LESS else SLICE
	elseif os.clock() - frameBegan > share then
		RunService.Heartbeat:Wait()
	end
end
local LEFT = {}
local doing: Painted? = nil
local function Breathe()
	Rest()
	if doing and doing.Left then error(LEFT) end
end





type Sheet = { Count: number, Fine: number, At: { Vector3 }, Face: { Vector3 }, U: { number }, V: { number } }

local function Read(mesh: any, frame: CFrame, scale: Vector3): Sheet
	local sheet: Sheet = { Count = 0, Fine = 0, At = {}, Face = {}, U = {}, V = {} }
	local where, facing, place = {}, {}, {}
	local real, flat = 0, 0
	for i, id in mesh:GetFaces() do
		local corners, normals, uvs = mesh:GetFaceVertices(id), mesh:GetFaceNormals(id), mesh:GetFaceUVs(id)
		for k = 1, 3 do
			local v, n, t = corners[k], normals[k], uvs[k]
			where[v] = where[v] or frame * (mesh:GetPosition(v) * scale)
			facing[n] = facing[n] or frame:VectorToWorldSpace(mesh:GetNormal(n) / scale).Unit
			place[t] = place[t] or mesh:GetUV(t)
			table.insert(sheet.At, where[v])
			table.insert(sheet.Face, facing[n])
			table.insert(sheet.U, place[t].X)
			table.insert(sheet.V, place[t].Y)
		end
		local a, b, c = place[uvs[1]], place[uvs[2]], place[uvs[3]]
		real += (where[corners[2]] - where[corners[1]]):Cross(where[corners[3]] - where[corners[1]]).Magnitude
		flat += math.abs((b - a):Cross(c - a))
		if i % 64 == 0 then Breathe() end
	end
	sheet.Count, sheet.Fine = #sheet.At // 3, math.sqrt(flat / math.max(real, 1e-6))
	return sheet
end




local spare: { [number]: buffer } = {}
local function Each(sheet: Sheet, size: number, Skip: ((Vector3, Vector3, Vector3) -> boolean)?, Dot: ((Vector3, Vector3, number) -> ())?): buffer
	local taken = spare[size]
	if taken then
		spare[size] = nil :: any
		buffer.fill(taken, 0, 0)
	else
		taken = buffer.create(size * size)
	end
	local At, Face, U, V = sheet.At, sheet.Face, sheet.U, sheet.V
	for i = 1, sheet.Count * 3, 3 do
		local a, b, c = At[i], At[i + 1], At[i + 2]
		if i % 48 == 1 then Breathe() end
		if Skip and Skip(a, b, c) then continue end
		local ax, ay = U[i] * size, V[i] * size
		local bx, by = U[i + 1] * size - ax, V[i + 1] * size - ay
		local cx, cy = U[i + 2] * size - ax, V[i + 2] * size - ay
		local area = bx * cy - cx * by
		if math.abs(area) < 1e-6 then continue end
		local na, nb, nc = Face[i], Face[i + 1], Face[i + 2]

		local room = 1.1 / math.abs(area)
		local p1, p2 = room * math.sqrt(cx * cx + cy * cy), room * math.sqrt(bx * bx + by * by)
		local p0 = room * math.sqrt((cx - bx) ^ 2 + (cy - by) ^ 2)
		local x0, x1 = math.max(math.floor(ax + math.min(bx, cx, 0) - 1), 0), math.min(math.floor(ax + math.max(bx, cx, 0) + 1), size - 1)
		local y0, y1 = math.max(math.floor(ay + math.min(by, cy, 0) - 1), 0), math.min(math.floor(ay + math.max(by, cy, 0) + 1), size - 1)
		for y = y0, y1 do
			for x = x0, x1 do
				local dx, dy = x + 0.5 - ax, y + 0.5 - ay
				local w1, w2 = (dx * cy - cx * dy) / area, (bx * dy - dx * by) / area
				local w0 = 1 - w1 - w2
				if w0 < -p0 or w1 < -p1 or w2 < -p2 then continue end
				local index = y * size + x
				local mark = if w0 >= 0 and w1 >= 0 and w2 >= 0 then 2 else 1
				if buffer.readu8(taken, index) >= mark then continue end
				buffer.writeu8(taken, index, mark)
				if Dot then Dot(a * w0 + b * w1 + c * w2, na * w0 + nb * w1 + nc * w2, index) end
			end
			if y % 16 == 0 then Breathe() end
		end
	end
	return taken
end



local function Blank(size: number): buffer
	local spots = buffer.create(size * size * 4)
	buffer.writeu32(spots, 0, 0x007490A4)
	local done, all = 4, size * size * 4
	while done < all do
		buffer.copy(spots, done, spots, 0, math.min(done, all - done))
		done *= 2
	end
	return spots
end

local function Put(spots: buffer, index: number, colour: Vector3, alpha: number)
	local i = index * 4
	buffer.writeu8(spots, i, math.clamp(colour.X, 0, 255))
	buffer.writeu8(spots, i + 1, math.clamp(colour.Y, 0, 255))
	buffer.writeu8(spots, i + 2, math.clamp(colour.Z, 0, 255))
	buffer.writeu8(spots, i + 3, math.clamp(alpha * 255, 0, 255))
end

local STAINS = 0.4
local function Scrape(spots: buffer, index: number, colour: Vector3, alpha: number)
	local i = index * 4
	local under = buffer.readu8(spots, i + 3) / 255
	local was = Vector3.new(buffer.readu8(spots, i), buffer.readu8(spots, i + 1), buffer.readu8(spots, i + 2))
	local all = alpha + under * (1 - alpha)
	if all <= 0 then return end
	Put(spots, index, colour:Lerp(was, under * STAINS):Lerp(was, under * (1 - alpha) / all), all)
end

function CarFinish.PaintDirt(sheet: Sheet, body: FinishRules.Body, size: number, dirt: number, salt: number): buffer
	local spots = Blank(size)
	spare[size] = Each(sheet, size, nil, function(at, facing, index)
		Put(spots, index, FinishRules.Dirt(body, at, facing, dirt, salt))
	end)
	return spots
end



function CarFinish.PaintScrapes(sheet: Sheet, spots: buffer, size: number, scrapes: { FinishRules.Scrape }, lip: number?)
	for _, s in scrapes do
		local reach = math.sqrt(s.Long ^ 2 + s.Tall ^ 2) * 1.4 + 1
		spare[size] = Each(sheet, size, function(a, b, c)
			local low, high = a:Min(b):Min(c), a:Max(b):Max(c)
			return (s.At - s.At:Max(low):Min(high)).Magnitude > reach
		end, function(at, facing, index)
			local colour, alpha = FinishRules.Scratch(s, at, facing, size * sheet.Fine)
			if lip and s.Way.Z > 0.6 then alpha *= math.clamp((lip - at.Y) / 0.6, 0, 1) end
			if alpha > 0.004 then Scrape(spots, index, colour, alpha) end
		end)
	end
end


function CarFinish.PaintFilm(sheet: Sheet, size: number, dirt: number, salt: number): buffer
	local spots = Blank(size)
	local taken = Each(sheet, size)
	local far = buffer.create(size * size)
	local step, slant = 8, 11
	for y = 1, size - 2 do
		for x = 1, size - 2 do
			local i = y * size + x
			if buffer.readu8(taken, i) < 2 then continue end
			buffer.writeu8(far, i, math.min(buffer.readu8(far, i - 1) + step, buffer.readu8(far, i - size) + step, buffer.readu8(far, i - size - 1) + slant, buffer.readu8(far, i - size + 1) + slant, 255))
		end
		if y % 8 == 0 then Breathe() end
	end
	for y = size - 2, 1, -1 do
		for x = size - 2, 1, -1 do
			local i = y * size + x
			buffer.writeu8(far, i, math.min(buffer.readu8(far, i), buffer.readu8(far, i + 1) + step, buffer.readu8(far, i + size) + step, buffer.readu8(far, i + size + 1) + slant, buffer.readu8(far, i + size - 1) + slant))
		end
		if y % 8 == 0 then Breathe() end
	end
	local reach = WINDOW * sheet.Fine * size * step
	spare[size] = taken
	spare[size] = Each(sheet, size, nil, function(at, _, index)
		Put(spots, index, FinishRules.Film(at, buffer.readu8(far, index) / reach, dirt, salt))
	end)
	return spots
end


local function Larger(spots: buffer, from: number, to: number): buffer
	local times = to // from
	if times <= 1 then return buffer.fromstring(buffer.tostring(spots)) end
	local out = buffer.create(to * to * 4)
	for y = 0, from - 1 do
		local row = y * times * to * 4
		for x = 0, from - 1 do
			local spot = buffer.readu32(spots, (y * from + x) * 4)
			for k = 0, times - 1 do buffer.writeu32(out, row + (x * times + k) * 4, spot) end
		end
		for k = 1, times - 1 do buffer.copy(out, row + k * to * 4, out, row, to * 4) end
		if y % 8 == 0 then Breathe() end
	end
	return out
end


local function Bake(spots: buffer, size: number, paint: Color3?): any
	local image = AssetService:CreateEditableImage({ Size = Vector2.new(size, size) })
	if not image then error("no memory for a picture") end
	image:WritePixelsBuffer(Vector2.zero, image.Size, spots)
	if paint then
		local coat = AssetService:CreateEditableImage({ Size = image.Size })
		if not coat then
			image:Destroy()
			error("no memory for a picture")
		end
		coat:DrawRectangle(Vector2.zero, image.Size, paint, 0, Enum.ImageCombineType.Overwrite)
		coat:DrawImage(Vector2.zero, image, Enum.ImageCombineType.AlphaBlend)
		image:Destroy()
		image = coat
	end
	local ok, result, made = pcall(function() return AssetService:CreateDataModelContentAsync((Content :: any).fromObject(image)) end)
	image:Destroy()
	if not ok or result ~= Enum.CreateContentResult.Success then error(tostring(result)) end
	return made
end



type Cover = { Part: MeshPart, Frame: CFrame, Film: string?, Ours: boolean }
type Painted = { Car: Model, Root: BasePart, Body: FinishRules.Body, Model: string, Covers: { Cover }, Wears: { any }, Text: string, Failed: number, Links: { RBXScriptConnection }, Gone: boolean,
	Left: boolean, Has: Has? }
type Has = { Rest: string, Scrapes: string, Dents: any, Ground: Color3?, Fine: number, At: number }
local painted: { [Model]: Painted } = {}


local sheets: { [string]: { Sheet: Sheet, At: number } } = {}
local function SheetOf(name: string, Make: () -> Sheet): Sheet
	local kept = sheets[name]
	if not kept then
		local sheet = Make()
		local count, oldest = 0, nil
		for id, other in sheets do
			count += 1
			if not oldest or other.At < sheets[oldest].At then oldest = id end
		end
		if count >= SHEETS and oldest then sheets[oldest] = nil end
		kept = { Sheet = sheet, At = 0 }
		sheets[name] = kept
	end
	kept.At = os.clock()
	return kept.Sheet
end
local function BodySheet(b: Painted): Sheet
	return SheetOf(b.Model, function() return CarNet.Sheet(CarNet.Plan(b.Body, 1), Breathe) end)
end
local function FilmSheet(cover: Cover): Sheet
	return SheetOf(cover.Film :: string, function()
		local mesh = AssetService:CreateEditableMeshAsync((Content :: any).fromAssetId(tonumber(cover.Film)))
		if not mesh then error("no memory for a mesh") end
		local ok, sheet = pcall(Read, mesh, cover.Frame, cover.Part.Size / cover.Part.MeshSize)
		mesh:Destroy()
		if not ok then error(sheet) end
		return sheet
	end)
end


local shared: { [string]: any } = setmetatable({}, { __mode = "v" }) :: any
local lastDirts: { { Key: string, Spots: buffer } } = {}

local function DirtOf(b: Painted, size: number, dirt: number, salt: number): buffer
	local key = ("%s %d %.3f %.2f"):format(b.Model, size, dirt, salt)
	for i, kept in lastDirts do
		if kept.Key ~= key then continue end
		table.insert(lastDirts, 1, table.remove(lastDirts, i) :: any)
		return kept.Spots
	end
	local spots = if dirt > 0 then CarFinish.PaintDirt(BodySheet(b), b.Body, size, dirt, salt) else Blank(size)
	table.insert(lastDirts, 1, { Key = key, Spots = spots })
	lastDirts[DIRTS + 1] = nil
	return spots
end


local function ScaleOf(cover: Cover): number return cover.Part.Size.Z / cover.Part.MeshSize.Z end
local function Cage(b: Painted, cover: Cover, on: BasePart): boolean
	return on:FindFirstChildOfClass("WrapTarget") ~= nil or CarNet.Wrap(on, if cover.Film then nil else CarNet.Plan(b.Body, ScaleOf(cover)), cover.Frame)
end

local function Wear(b: Painted, cover: Cover, picture: any, coat: any): boolean
	local new = false
	local copy = nil :: any
	local bent = CarDents.Bent[b.Car]
	for _, piece in if bent then bent.Pieces else {} do
		if piece.Part == cover.Part and piece.Stand and not piece.Stand.Copy:GetAttribute("Broken") then copy = piece.Stand.Copy end
	end
	if cover.Ours then
		CarDents.Coats[cover.Part] = coat
		if copy and not cover.Film then copy.TextureContent = coat or (Content :: any).none end
		copy = nil
	end
	for _, on in { cover.Part, copy } :: { BasePart } do
		local grime = on:FindFirstChild("Grime") :: any
		if grime and not picture then
			grime:Destroy()
		elseif grime then
			grime.ColorMapContent = picture
		elseif picture and Cage(b, cover, on) then
			CarNet.Follow(on, CarNet.Cover(on, "Grime", picture))
			new = true
		end
	end
	local target = if picture then nil else cover.Part:FindFirstChildOfClass("WrapTarget")
	if target then target:Destroy() end
	return new
end

local function Drop(b: Painted, again: boolean?)
	if b.Gone then return end
	b.Gone, b.Left = true, not again
	if painted[b.Car] == b then painted[b.Car] = nil end
	for _, link in b.Links do link:Disconnect() end
	b.Wears = {}
	for _, cover in b.Covers do Wear(b, cover, nil, nil) end
end

local function Begin(car: Model): Painted?
	local root = CarDents.Root(car)
	if not root then return nil end
	local body, pieces = CarDents.Measure(car, root)
	if not body then return nil end
	local covers: { Cover } = {}
	for _, piece in pieces do
		local part = piece.Part
		if part.TextureID ~= "" or part:FindFirstChildOfClass("SurfaceAppearance") then continue end
		local mine = CarDents.Ours(part)
		if part:GetAttribute("Glass") then
			if mine then table.insert(covers, { Part = part, Frame = piece.Frame, Film = part.MeshId:match("%d+"), Ours = true }) end
		elseif part:GetAttribute("Paint") then
			table.insert(covers, { Part = part, Frame = piece.Frame, Ours = mine })
		end
	end
	local b: Painted = { Car = car, Root = root, Body = body, Model = ("%.2f %.2f %.2f %.2f"):format(body.Low.X, body.Low.Z, body.High.Y, body.High.Z), Covers = covers, Wears = {}, Text = "", Failed = -math.huge, Links = {}, Gone = false, Left = false }
	painted[car] = b
	local function Changed(part: Instance)
		if part:IsA("BasePart") then Drop(b, true) end
	end
	table.insert(b.Links, car.DescendantAdded:Connect(Changed))
	table.insert(b.Links, car.DescendantRemoving:Connect(Changed))
	table.insert(b.Links, car:GetAttributeChangedSignal("Wrecked"):Connect(function() if car:GetAttribute("Wrecked") then Drop(b) end end))
	return b
end


local function Ground(b: Painted, near: boolean): Color3?
	if not near and (b.Car:GetAttribute("Dents") or "") == "" then return nil end
	for _, cover in b.Covers do
		if cover.Ours and not cover.Film then return cover.Part.Color end
	end
	return nil
end
local function Text(want: Want, ground: Color3?): string
	return ("%s %s %s"):format(want.Rest, want.Scrapes, if ground then ground:ToHex() else "")
end

local function Uncoat(b: Painted, has: Has, text: string)
	for _, cover in b.Covers do CarDents.Coats[cover.Part] = nil end
	b.Wears[3], has.Ground, b.Text = nil, nil, text
end


local function Paint(b: Painted, text: string, dirtText: any, scrapesText: any, rule: typeof(FULL), fine: number, ground: Color3?)
	if #b.Covers == 0 then
		b.Text = text
		return
	end
	local dirt, salt = FinishRules.UnpackDirt(dirtText)
	dirt = math.ceil(dirt * rule.Steps) / rule.Steps
	local scrapes = if fine > 0 then FinishRules.Unpack(scrapesText) else {}
	local function Shared(name: string, size: number, Make: () -> buffer, paint: Color3?): any
		local key = ("%s %d %.3f %.2f %s"):format(name, size, dirt, salt, if paint then paint:ToHex() else "")
		shared[key] = shared[key] or Bake(Make(), size, paint)
		return shared[key]
	end
	local body, coat = nil :: any, nil :: any
	if #scrapes > 0 then
		local spots = Larger(DirtOf(b, rule.Dirt, dirt, salt), rule.Dirt, fine)
		local cabin = (b.Body :: any).Cabin
		local lip = if cabin then b.Body.Low.Y + (cabin.Low.Y - b.Body.Low.Y) * 0.65 else nil
		CarFinish.PaintScrapes(BodySheet(b), spots, fine, scrapes, lip)
		body = Bake(spots, fine)
		coat = if ground then Bake(spots, fine, ground) else nil
	elseif dirt > 0 then
		local function Make() return DirtOf(b, rule.Dirt, dirt, salt) end
		body = Shared(b.Model, rule.Dirt, Make)
		coat = if ground then Shared(b.Model, rule.Dirt, Make, ground) else nil
	end
	local made: { [Cover]: any } = {}
	for _, cover in b.Covers do
		if b.Gone then return end
		if not cover.Film then
			made[cover] = body
		elseif rule.Glass > 0 and dirt > 0 then
			made[cover] = Shared(cover.Film, rule.Glass, function() return CarFinish.PaintFilm(FilmSheet(cover), rule.Glass, dirt, salt) end)
		end
	end
	b.Wears = { body, made, coat }
	local new = 0
	for _, cover in b.Covers do
		if not Wear(b, cover, made[cover], if cover.Film then nil else coat) then continue end
		new += 1
		if new % 3 == 0 then
			RunService.Heartbeat:Wait()
			if b.Gone then return end
		end
	end
	b.Text = text
end

local Folders: { Instance } = {}
function CarFinish.Watch(place: Instance)
	if table.find(Folders, place) then return end
	table.insert(Folders, place)
	place.ChildRemoved:Connect(function(car: any)
		if car:HasTag("Fading") then task.wait(1) end
		if painted[car] then Drop(painted[car]) end
	end)
end

local warned = false
local busy = false

type Want = { Car: Model, Rest: string, Dirt: any, Scrapes: any, Fine: number, Away: number, Near: boolean }

function CarFinish.Look()
	local camera = Workspace.CurrentCamera
	if not camera then return end
	local rule = if CarSense.Quality() < 1 then LOW else FULL
	local eye = camera.CFrame.Position
	local list: { Want } = {}
	for _, place in Folders do
		for _, car in place:GetChildren() do
			if not car:IsA("Model") then continue end
			local b = painted[car]
			local dirt, scrapes = car:GetAttribute("Dirt"), car:GetAttribute("Scrapes")
			if (not dirt and not scrapes) or car:GetAttribute("Wrecked") then
				if b then Drop(b) end
				continue
			end
			local root = CarDents.Root(car)
			local away = if root then (root.Position - eye).Magnitude else math.huge
			if not (away < rule.Range * (if b then STAY else 1)) then
				if b then Drop(b) end
				continue
			end
			table.insert(list, { Car = car, Rest = "", Dirt = dirt, Scrapes = scrapes, Fine = 0, Near = false, Away = if b then away * 0.85 else away })
		end
	end
	table.sort(list, function(a, b) return a.Away < b.Away end)
	local scraped, next = 0, nil :: Want?
	for i, want in list do
		local b = painted[want.Car]
		if i > rule.Cars then
			if b then Drop(b) end
			continue
		end

		local has = b and b.Has
		want.Near = FinishRules.Keeps(i, NEAR, has ~= nil and has.Ground ~= nil)
		if want.Scrapes then
			scraped += 1
			want.Fine = if FinishRules.Keeps(scraped, rule.Fine, has ~= nil and has.Fine == rule.Near) then rule.Near
				elseif FinishRules.Keeps(scraped, rule.Scraped, has ~= nil and has.Fine > 0) then rule.Far else 0
		end
		if want.Fine == 0 then want.Scrapes = "" end
		local dirt, salt = FinishRules.UnpackDirt(want.Dirt)
		want.Rest = ("%d %.2f %d %d"):format(math.ceil(dirt * rule.Steps), salt, want.Fine, rule.Dirt)
		if next then continue end
		if not b then
			next = want
			continue
		end
		local ground = Ground(b, want.Near)
		local text = Text(want, ground)
		if has and has.Ground and not ground and b.Text == Text(want, has.Ground) then
			if CarDents.Bent[want.Car] then continue end
			Uncoat(b, has, text)
		end
		if b.Text == text or os.clock() - b.Failed <= AGAIN then continue end
		if has and os.clock() - has.At < SETTLE and has.Rest == want.Rest and has.Ground == ground and has.Dents == want.Car:GetAttribute("Dents")
			and FinishRules.Grown(has.Scrapes, want.Scrapes) then continue end
		next = want
	end
	if busy or not next then return end
	busy = true
	task.spawn(function()
		local want = next :: Want
		local b = painted[want.Car]
		local ok, problem = pcall(function()
			b = b or Begin(want.Car)
			if not b then return end
			doing = b
			local ground, dents = Ground(b, want.Near), want.Car:GetAttribute("Dents")
			local text = Text(want, ground)
			Paint(b, text, want.Dirt, want.Scrapes, rule, want.Fine, ground)
			if b.Text == text then b.Has = { Rest = want.Rest, Scrapes = want.Scrapes, Dents = dents, Ground = ground, Fine = want.Fine, At = os.clock() } end
		end)
		busy, doing = false, nil
		if ok or problem == LEFT then return end
		if b then b.Failed = os.clock() end
		if not warned then
			warned = true
			warn("[CarFinish] Can't paint cars here: " .. tostring(problem))
		end
	end)
end

function CarFinish.Start()
	local lookedAt = 0
	RunService.Heartbeat:Connect(function()
		if os.clock() - lookedAt < LOOK_EVERY then return end
		lookedAt = os.clock()
		CarFinish.Look()
	end)
end

CarFinish.Painted = painted
CarFinish.Read = Read
return CarFinish
