--!strict






local MenuRows = require(script.Parent:WaitForChild("MenuRows"))

export type Own = { [string]: any }
export type Layout = { [string]: Own }
export type Option = { Key: string, Name: string, Values: { string }, Default: number?, Touch: number?, Link: string?, On: string? }
export type Widget = {
	Name: string, On: string,
	Size: { number }, Styles: { string }?, Colour: boolean?, Opacity: boolean?, Options: { Option }?,
	Lock: string?,
	Link: string?,
	Extra: boolean?,
	Press: boolean?, Hand: boolean?,
	Teach: boolean?,
	Fixed: boolean?,
	Own: boolean?,
	Pick: boolean?,
	Guns: boolean?,
	Ghost: { number },
	Action: string?,
}

local HudSpec = {}
HudSpec.MAX = 4400
HudSpec.GO_LIMIT = 6
HudSpec.Swatches = { "FFFFFF", "FF4545", "45E06A", "45C2FF", "FFE045", "F25CE6", "FF9A3C", "000000" }

local FIELDS = { "a", "x", "y", "s", "o", "c", "k", "v" }
local SHAPES = { "Round", "Square", "Bare" }
local OFF_ON = { "Off", "On" }

local function Range(low: number, high: number): { string }
	local values = { "Auto" }
	for n = low, high do table.insert(values, tostring(n)) end
	return values
end
local function Switch(key: string, name: string): Option return { Key = key, Name = name, Values = OFF_ON, Default = 1 } end
local function Fold(...: string): Option return { Key = "f", Name = "Fold", Values = { "Open", "Folded", ... } } end
local function Linked(key: string, name: string, link: string): Option return { Key = key, Name = name, Values = OFF_ON, Link = link } end

local widgets: { [string]: Widget } = {
	Health = { Name = "Health", On = "Both", Size = { 70, 200 }, Styles = { "Line", "Bar", "Blocks", "Number" }, Colour = true, Opacity = true,
		Options = { Switch("n", "Number"), { Key = "t", Name = "Stamina", Values = { "On", "Auto", "Off" } } }, Ghost = { 300, 7 } },
	Combat = { Name = "Combat", On = "Both", Size = { 80, 160 }, Opacity = true, Ghost = { 32, 32 } },
	Toolbar = { Name = "Toolbar", On = "Both", Size = { 70, 150 }, Styles = { "Boxes", "Round", "Bare" }, Colour = true, Opacity = true,
		Options = { { Key = "n", Name = "Slots", Values = Range(3, 10) }, { Key = "d", Name = "Direction", Values = { "Across", "Down" } }, Switch("h", "Keys") },
		Press = true, Teach = true, Lock = "Touch", Ghost = { 300, 60 } },
	Bag = { Name = "Bag", On = "Both", Size = { 70, 130 }, Styles = { "Grid", "List" }, Colour = true, Opacity = true,
		Options = { { Key = "q", Name = "Columns", Values = Range(4, 10) }, { Key = "r", Name = "Rows", Values = Range(2, 6) } },
		Press = true, Pick = true, Lock = "Both", Ghost = { 500, 260 } },
	Money = { Name = "Money", On = "Both", Size = { 70, 200 }, Styles = { "Text", "Box" }, Colour = true, Opacity = true, Ghost = { 170, 24 } },
	Cash = { Name = "Cash", On = "Both", Size = { 70, 200 }, Colour = true, Opacity = true, Ghost = { 120, 24 } },
	Level = { Name = "Level", On = "Both", Size = { 80, 200 }, Styles = { "Text", "Bar", "Number" }, Colour = true, Opacity = true,
		Options = { Switch("u", "Unlock") }, Ghost = { 200, 34 } },
	Map = { Name = "Map", On = "Both", Size = { 60, 200 }, Styles = { "Square", "Round" }, Colour = true, Opacity = true,
		Options = { { Key = "z", Name = "Zoom", Values = { "Near", "Normal", "Far" }, Default = 1 }, Switch("w", "Turn"),
			Linked("g", "Grid", "MapGrid"), Linked("m", "Markers", "MapMine"), Linked("p", "Crew", "MapCrew"), Fold("Large") },
		Press = true, Teach = true, Ghost = { 120, 120 } },
	Compass = { Name = "Compass", On = "Both", Size = { 70, 150 }, Styles = { "Full", "Letters" }, Colour = true, Opacity = true, Link = "HudCompass", Ghost = { 300, 40 } },
	Ammo = { Name = "Ammo", On = "Both", Size = { 60, 200 }, Styles = { "Text", "Card", "Number" }, Colour = true, Opacity = true, Guns = true, Hand = true, Ghost = { 150, 60 } },
	Icons = { Name = "Icons", On = "Both", Size = { 80, 130 }, Styles = { "Square", "Round" }, Colour = true, Opacity = true,
		Options = { { Key = "i", Name = "Invite", Values = OFF_ON, Default = 1, Touch = 0 }, { Key = "e", Name = "Servers", Values = OFF_ON, Default = 1, Touch = 0 } }, Press = true, Lock = "Both", Ghost = { 212, 44 } },
	Crew = { Name = "Crew", On = "Both", Size = { 70, 150 }, Options = { Fold() }, Press = true, Ghost = { 220, 70 } },
	Station = { Name = "Radio", On = "Both", Size = { 70, 150 }, Ghost = { 320, 52 } },
	Lyrics = { Name = "Lyrics", On = "Both", Size = { 70, 150 }, Link = "MusicLyrics", Ghost = { 560, 78 } },
	Throw = { Name = "Throwables", On = "Both", Size = { 70, 150 }, Colour = true, Ghost = { 200, 28 } },
	CarKeys = { Name = "Car keys", On = "Both", Size = { 80, 130 }, Press = true, Lock = "Both", Ghost = { 228, 174 } },
	Fps = { Name = "FPS", On = "Both", Size = { 80, 200 }, Colour = true, Opacity = true, Link = "FpsCounter", Ghost = { 80, 20 } },
	Music = { Name = "Music", On = "Both", Size = { 100, 100 }, Link = "MusicWidget", Own = true, Ghost = { 252, 84 } },
	Clock = { Name = "Clock", On = "Both", Size = { 80, 200 }, Colour = true, Opacity = true, Extra = true, Ghost = { 60, 22 } },
	Mask = { Name = "Mask time", On = "Both", Size = { 80, 200 }, Colour = true, Opacity = true, Ghost = { 106, 24 } },
	Pay = { Name = "Next pay", On = "Both", Size = { 80, 200 }, Colour = true, Opacity = true, Ghost = { 112, 24 } },
	Double = { Name = "Double time", On = "Both", Size = { 80, 200 }, Colour = true, Opacity = true, Lock = "Both", Ghost = { 96, 24 } },
	Finder = { Name = "Box tracker", On = "Both", Size = { 70, 150 }, Lock = "Both", Ghost = { 150, 104 } },
	Scanner = { Name = "Amaz1 Scanner", On = "Both", Size = { 70, 150 }, Press = true, Lock = "Both", Ghost = { 226, 116 } },
	Keys = { Name = "Keys", On = "Pc", Size = { 80, 150 }, Colour = true, Opacity = true, Options = { Fold("Large") }, Press = true, Ghost = { 150, 120 } },
}
local order = { "Health", "Combat", "Toolbar", "Bag", "Money", "Cash", "Level", "Map", "Compass", "Ammo", "Icons", "Crew", "Station", "Lyrics", "Throw",
	"CarKeys", "Fps", "Music", "Clock", "Mask", "Pay", "Double", "Finder", "Scanner", "Keys" }

local function Touch(id: string, name: string, ghost: { number }, more: { [string]: any }?)
	local widget: any = { Name = name, On = "Touch", Size = { 80, 160 }, Styles = SHAPES, Colour = true, Opacity = true, Press = true, Hand = true, Ghost = ghost }
	for key, value in more or {} do widget[key] = value end
	widgets[id] = widget
	table.insert(order, id)
end
Touch("Jump", "Jump", { 70, 70 }, { Size = { 75, 160 }, Lock = "Both" })
widgets.Jump.Styles = nil
Touch("Fire", "Fire", { 91, 91 }, { Size = { 75, 160 }, Lock = "Both", Guns = true })
Touch("Reload", "Reload", { 59, 59 }, { Lock = "Both", Guns = true })
Touch("Aim", "Aim", { 59, 59 }, { Teach = true, Guns = true })
Touch("Mode", "Mode", { 59, 59 }, { Guns = true })
Touch("Light", "Light", { 59, 59 }, { Guns = true })
for _, id in { "Sprint", "Crouch", "Car", "Kick", "Grab", "Block" } do Touch(id, id, { 56, 56 }) end
Touch("Emotes", "Emotes", { 56, 56 })
Touch("Goggles", "Goggles", { 56, 56 })
Touch("Drop", "Drop", { 56, 56 }, { Teach = true })
Touch("More", "More", { 56, 56 }, { Lock = "Both" })
Touch("Stick", "Stick", { 200, 187 }, { Fixed = true, Lock = "Both", Colour = false, Opacity = false,
	Options = { { Key = "h", Name = "Side", Values = { "Left", "Right" } } } })
widgets.Stick.Styles = nil


for _, names in { MenuRows.Start, MenuRows.More, MenuRows.Apps } do
	for _, name in names do
		if name == "Edit HUD" or name == "Admin" then continue end
		local id = "Go" .. (name:gsub("%s", ""))
		widgets[id] = { Name = MenuRows.Label(name), On = "Both", Size = { 80, 160 }, Styles = SHAPES, Colour = true, Opacity = true, Press = true, Extra = true,
			Ghost = { 52, 52 }, Action = name }
		table.insert(order, id)
	end
end
HudSpec.Widgets, HudSpec.Order = widgets, order
local RENAMED: { [string]: string } = { GoNearestplace = "GoWaypoints", Hands = "Emotes" }


local function Whole(v: string, low: number, high: number): number?
	if not v:match("^%-?%d%d?%d?%d?$") then return nil end
	return math.clamp(tonumber(v) :: number, low, high) + 0
end

function HudSpec.Read(text: any): Layout
	local out: Layout = {}
	local given: string = if type(text) == "string" then text else ""
	if #given > HudSpec.MAX or given:sub(1, 2) ~= "1;" then return out end
	local gos = 0

	for _, piece in given:split(";") do
		local id: any, body: any = piece:match("^(%a+):(.*)$")
		id = RENAMED[id or ""] or id
		local spec = widgets[id or ""]
		if not spec or out[id] then continue end
		local own: Own = {}
		for _, field in (body :: string):split(",") do
			local key: any, v: any = field:match("^(%l)=(%-?%w+)$")
			if not key then continue end
			if key == "a" then own.a = Whole(v, 1, 9)
			elseif key == "x" or key == "y" then own[key] = Whole(v, -4000, 4000)
			elseif key == "s" then own.s = Whole(v, spec.Size[1], spec.Size[2])
			elseif key == "o" then if spec.Opacity then own.o = Whole(v, 20, 100) end
			elseif key == "c" then if spec.Colour and v:match("^%x%x%x%x%x%x$") then own.c = v:upper() end
			elseif key == "k" then if spec.Styles then own.k = Whole(v, 1, #spec.Styles) end
			elseif key == "v" then own.v = Whole(v, 0, 1)
			else
				for _, option in spec.Options or {} do
					if option.Key == key and not option.Link then own[key] = Whole(v, 0, #option.Values - 1) end
				end
			end
		end
		if spec.Fixed or not (own.a and own.x and own.y) then own.a, own.x, own.y = nil, nil, nil end
		if spec.Link or spec.Lock == "Both" then own.v = nil end
		if spec.Action and own.v == 1 then
			gos += 1
			if gos > HudSpec.GO_LIMIT then own.v = nil end
		end
		out[id] = own
	end
	return out
end

function HudSpec.Write(layout: Layout): string
	local parts = { "1" }
	for _, id in order do
		local own = layout[id]
		if not own then continue end
		local spec, fields = widgets[id], {}
		local usual: Own = { s = 100, o = 100, k = 1, v = if spec.Extra then 0 else 1 }
		local function Add(key: string)
			local value = own[key]
			if value == nil or value == usual[key] then return end
			table.insert(fields, key .. "=" .. (if type(value) == "number" then string.format("%d", math.round(value)) else value))
		end
		for _, key in FIELDS do Add(key) end
		for _, option in spec.Options or {} do
			usual[option.Key] = if option.Touch then nil else option.Default or 0
			if not option.Link then Add(option.Key) end
		end
		if #fields > 0 then table.insert(parts, id .. ":" .. table.concat(fields, ",")) end
	end
	return if #parts > 1 then table.concat(parts, ";") else ""
end



local answers: { [string]: string }, asked: { string } = {}, {}
function HudSpec.Clean(value: any): string
	if type(value) ~= "string" or value == "" or #value > HudSpec.MAX then return "" end
	local clean = answers[value]
	if clean then return clean end
	clean = HudSpec.Write(HudSpec.Read(value))
	if #asked >= 16 then answers[table.remove(asked, 1) :: string] = nil end
	table.insert(asked, value)
	answers[value] = clean
	return clean
end


function HudSpec.For(id: string, device: string): boolean
	local spec = widgets[id]
	return spec ~= nil and (spec.On == "Both" or (spec.On == "Pc") == (device == "Pc"))
end
function HudSpec.Locked(id: string, device: string): boolean
	local lock = widgets[id] and widgets[id].Lock
	return lock == "Both" or (lock == "Touch" and device ~= "Pc")
end

local function Every(size: number, device: string): Layout
	local layout: Layout = {}
	for _, id in order do
		local limits = widgets[id].Size
		if HudSpec.For(id, device) then layout[id] = { s = math.clamp(size, limits[1], limits[2]) } end
	end
	return layout
end

function HudSpec.Preset(name: string, device: string, now: Layout): Layout
	if name == "Small" then return Every(80, device) end
	if name == "Large" then return Every(if device == "Pc" then 130 else 115, device) end
	if name == "Bare" then
		return { Health = { k = 4 }, Toolbar = { k = 3 }, Ammo = { k = 3 }, Level = { v = 0 }, Keys = if device == "Pc" then { v = 0 } else nil } :: Layout
	end
	if name == "Left hand" then
		local layout = table.clone(now)
		if device == "Pc" then return layout end
		local stick = table.clone(layout.Stick or {})
		stick.h = 1 - (stick.h or 0)
		layout.Stick = stick
		return layout
	end
	return {}
end

return HudSpec
