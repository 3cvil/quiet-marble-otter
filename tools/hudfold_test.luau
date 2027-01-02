


local fs = require("./gamefiles")
local luau = require("@lune/luau")
local Vector2 = require("@lune/roblox").Vector2

local Fold = luau.load(fs.readFile("src/ReplicatedStorage/Client/FoldLayout.luau"), { debugName = "FoldLayout", environment = { Vector2 = Vector2, math = math } })()

local CORNER = Vector2.new(200, 120)
for _, touch in { true, false } do
	for _, down in { true, false } do
		for _, scale in { 0.7, 1, 1.5 } do
			local what = `touch {touch}, down {down}, scale {scale}`
			local half = Fold.Face(touch) * scale / 2
			local middle1, at1, press1 = Fold.Button(0, CORNER, scale, touch, down)
			local middle2, at2, press2 = Fold.Button(1, CORNER, scale, touch, down)
			assert(press1 == press2 and press1 >= (if touch then 44 else 2 * half), `{what}: {press1} to press`)
			assert(math.abs(middle1.X + half - CORNER.X) < 0.01 and middle1.Y == CORNER.Y, `{what}: the first isn't in the corner`)
			for _, one in { { middle1, at1 }, { middle2, at2 } } do
				local from, to = one[1] - one[2] - Vector2.one * half, one[2] + Vector2.one * press1 - one[1] - Vector2.one * half
				assert(math.min(from.X, from.Y, to.X, to.Y) >= -0.01, `{what}: the face sticks out`)
			end

			assert(at2.X + press2 <= at1.X + 0.01 or at1.Y + press1 <= at2.Y + 0.01, `{what}: they overlap`)
			if not down then assert(CORNER.X - (middle2.X - half) <= Fold.Room(touch) * scale, `{what}: Room is too small`) end
		end
	end
end


for _, phone in { { 667, 375, 98 }, { 844, 390, 104 } } do
	local stick, size = Vector2.new(0, phone[2] / 2 - 58), Vector2.new(phone[1] * 0.3, phone[2] / 2)
	for i = 0, 1 do
		local middle, at, press = Fold.Button(i, Vector2.new(190, phone[3] + 8 + 15), 1, true, false)
		local clear = Fold.Clear(middle, at, press, stick, size)
		assert(clear and (clear.Y + press <= stick.Y or clear.X >= size.X), `{phone[1]}: button {i} is on the thumbstick`)
		assert(middle.Y - clear.Y >= 0 and clear.Y + press - middle.Y >= 6, `{phone[1]}: button {i} moved off its face`)
	end
	local middle, at, press = Fold.Button(0, Vector2.new(150, stick.Y + 40), 1, true, false)
	assert(Fold.Clear(middle, at, press, stick, size) == nil, "a button on the thumbstick stayed")
	assert(Fold.Clear(middle, at, press, stick + Vector2.new(400, 0), size) == at, "a button moved for a thumbstick on the other side")
end

assert(Fold.Large(222, 511) == 355 and Fold.Large(93, 124) == 124 and Fold.Large(200, 124) == 200, "Large")


local KEYS = Fold.KEYS
for _, screen in { { 1280, 720 }, { 1280, 672 }, { 1366, 768 }, { 1920, 1080 }, { 2560, 1440 }, { 1024, 768 } } do
	local area = Vector2.new(screen[1], screen[2])
	local by = Fold.Keys(area, 1)
	local what = `keys at {screen[1]}x{screen[2]}, {by} times`
	assert(by >= 1.28 and by <= 1.6, what .. ": not clearly bigger, or too big")
	assert(area.Y - 16 - KEYS.Y * by >= 238, what .. ": on the car panel")
	assert(KEYS.X * by * KEYS.Y * by <= area.X * area.Y * 0.13, what .. ": covers the screen")
	local half = area.X / 2 - 32 - KEYS.X * by
	assert(half * 2 >= 692 * 0.79, what .. ": the toolbar doesn't fit")
	local both = Fold.Keys(area, 1.5) * 1.5
	assert(both == 1.5 or KEYS.Y * both <= area.Y * 0.63, what .. ": bigger twice over")
end
assert(Fold.Keys(Vector2.zero, 1) == 1, "keys before there is a screen")


local chosen: { [string]: number } = {}
local ran: { string } = {}
local pressed: { [string]: () -> () } = {}
local quiet = { Connect = function() end }
local function Thing(props)
	props = props or {}
	props.GetChildren = function() return {} end
	props.GetPropertyChangedSignal = function() return quiet end
	props.FindFirstChildOfClass = function() return nil end
	props.MouseEnter, props.MouseLeave = quiet, quiet
	return props
end
local made = 0
local style = { Current = function() return { HudBox = {}, Row = {} } end, Dress = function() end, Touch = function() return false end, Make = function(class, props)
	local thing = Thing(props)
	if class == "TextButton" then
		made += 1
		local name = thing.Name .. made % 2
		thing.Activated = { Connect = function(_, press) pressed[name] = press end }
	end
	return thing
end }
local layout = { Get = function(id) return { f = chosen[id] or 0 } end, Choose = function(id, _, value) chosen[id] = value end, Fade = function() end, Object = function() return nil end,
	On = function() return true end, Watch = function() end, Placed = quiet }
local function Folder(children) return { WaitForChild = function(_, name) return assert(children[name], name) end } end
local services = { Players = { LocalPlayer = { GetAttribute = function() return "crew" end } }, ReplicatedStorage = Folder({ UIStyle = style }), UserInputService = Thing() }
local HudFold = luau.load(fs.readFile("src/ReplicatedStorage/Client/HudFold.luau"), { debugName = "HudFold", environment = {
	game = { GetService = function(_, name) return services[name] end }, script = { Parent = Folder({ FoldLayout = Fold, HudLayout = layout }) },
	require = function(module) return module end, Vector2 = Vector2, Color3 = require("@lune/roblox").Color3,
} })()
local MenuRows = luau.load(fs.readFile("src/ReplicatedStorage/MenuRows.luau"))()
local HudSpec = luau.load(fs.readFile("src/ReplicatedStorage/HudSpec.luau"), { environment = { script = { Parent = Folder({ MenuRows = MenuRows }) }, require = function(module) return module end } })()


local OWN = { Keys = false, Map = false, Crew = true }
for id, file in { Keys = "GunHud", Map = "MapClient", Crew = "CrewClient" } do
	local line = fs.readFile(`src/StarterPlayerScripts/{file}.client.luau`):match(`Fold%.Add%("{id}"[^\n]*`)
	assert(line, `{file} doesn't add {id}`)
	assert((line:find("function", 1, true) ~= nil) == OWN[id], `{id}: the arrows open something else`)
	HudFold.Add(id, Thing({ Parent = {} }) :: any, Vector2.zero, false, if OWN[id] then function() table.insert(ran, id) end else nil)
end
for _, id in { "Keys", "Map" } do
	pressed[id .. "Fold0"]()
	assert(chosen[id] == HudFold.Large, `{id}: the arrows didn't make it bigger`)
	local kept = HudSpec.Read(HudSpec.Clean(HudSpec.Write({ [id] = { f = chosen[id] } })))
	assert(kept[id] and kept[id].f == HudFold.Large, `{id}: bigger isn't saved`)
	pressed[id .. "Fold0"]()
	assert(chosen[id] == HudFold.Open, `{id}: the arrows didn't put it back`)
	pressed[id .. "Fold0"]()
	pressed[id .. "Fold1"]()
	assert(chosen[id] == HudFold.Folded, `{id}: the minus didn't fold it`)
	pressed[id .. "Fold1"]()
	assert(chosen[id] == HudFold.Large, `{id}: it didn't open as it was`)
end
assert(#ran == 0, "the arrows opened a page")
pressed.CrewFold0()
assert(ran[1] == "Crew" and chosen.Crew == nil, "the crew's arrows")
local words = {}
for _, row in HudFold.Rows() do words[row.Text] = row.Run end
assert(words["Smaller keys"] and words["Smaller map"] and words["Fold crew"] and not words["Bigger crew"], "a controller's rows")
words["Smaller keys"]()
assert(chosen.Keys == HudFold.Open, "a controller can't make the keys smaller")


local Page = luau.load(fs.readFile("src/ReplicatedStorage/Client/ControlsLayout.luau"), { debugName = "ControlsLayout", environment = { Vector2 = Vector2, math = math } })()
assert(Page.CLOSE >= 44 and Page.HEAD >= Page.CLOSE + 16, "the X is too small, or on the list")
for _, screen in { { 667, 375 }, { 844, 390 }, { 1280, 720 }, { 1920, 1080 }, { 1024, 768 }, { 320, 480 } } do
	for _, kind in { { 42, 240 }, { 17, 276 }, { 8, 290 } } do
		local count, wide = kind[1], kind[2]
		local page = Page.Of(Vector2.new(screen[1], screen[2]), count, wide)
		local what = `{count} controls at {screen[1]}x{screen[2]}`
		assert(page.Width <= math.max(screen[1] - 24, wide + 32) and page.Height <= screen[2] - 24, what .. ": off the screen")
		assert(page.Width >= 200, what .. ": no room for the title and the X")
		assert(page.Body <= page.Canvas and page.Body >= 100, what .. ": the list")
		if screen[2] >= 720 or count < 20 and screen[1] >= 667 then assert(page.Body == page.Canvas, what .. ": it scrolls") end
		if screen[1] >= 1280 then assert(page.Width * page.Height <= screen[1] * screen[2] * 0.4, what .. ": covers the screen") end
		local seen = {}
		for i = 1, count do
			local at = Page.At(page, i, wide)
			assert(at.X + wide <= page.Width - 32 and at.Y + 22 <= page.Canvas and not seen[`{at}`], `{what}: control {i}`)
			seen[`{at}`] = true
		end
	end
end
print("hudfold ok")
