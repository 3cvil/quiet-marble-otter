


local fs = require("./gamefiles")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Vector3, CFrame = roblox.Vector3, roblox.CFrame


local Enum = { KeyCode = setmetatable({}, { __index = function(_, key) return key end }) }
local all, tagged = {}, {}
local source = string.gsub(fs.readFile("src/ReplicatedStorage/Client/PromptShare.luau"), "\r\n", "\n")
local Share = luau.load(source, { debugName = "PromptShare", environment = {
	Enum = Enum, Vector3 = Vector3,
	game = { GetService = function(_, name)
		if name == "CollectionService" then return { GetTagged = function() return tagged end } end
		return { WaitForChild = function() return { WaitForChild = function() return "PromptSight" end } end }
	end },
	require = function() return { Position = function(prompt) return prompt.At end } end,
} })()

local function Prompt(at, key, button, reach, shares)
	local prompt = { At = at, KeyboardKeyCode = key, GamepadKeyCode = button, MaxActivationDistance = reach, Enabled = true }
	function prompt.HasTag() return shares == true end
	all[prompt] = true
	if shares then table.insert(tagged, prompt) end
	return prompt
end
local function Clear() Share.Settle(all, nil) table.clear(all) table.clear(tagged) end

local function Stand(x, z, to)
	local at = Vector3.new(x, 3, z)
	Share.Settle(all, { Position = at, CFrame = CFrame.lookAt(at, Vector3.new(to.X, 3, to.Z)) })
end
local function Is(prompt, key, button, what)
	assert(prompt.KeyboardKeyCode == key and prompt.GamepadKeyCode == button, `{what}: {prompt.KeyboardKeyCode} and {prompt.GamepadKeyCode}`)
end


local door, view = Prompt(Vector3.new(0, 4, 0), "E", "ButtonX", 8), Prompt(Vector3.new(0, 4, 0), "F", "ButtonY", 8)
local package = Prompt(Vector3.new(0, 1, 4), "E", "ButtonX", 10, true)
Stand(0, 40, door.At)
Is(door, "E", "ButtonX", "the door from afar") Is(package, "E", "ButtonX", "the package from afar")
Stand(0, 13, door.At)
Is(package, "E", "ButtonX", "the package, the door out of reach")
Stand(0, 7, door.At)
Is(package, "E", "ButtonX", "at the package") Is(door, "T", "DPadLeft", "the door while you're at the package") Is(view, "F", "ButtonY", "View house stays")
assert(Share.Key(door) == "E" and Share.Key(package) == "E" and Share.Key(view) == "F", "the prompts change places on the screen as the keys move")
Stand(1.5, 2.5, door.At)
Is(door, "E", "ButtonX", "at the door, the package beside you") Is(package, "T", "DPadLeft", "the package while you're at the door")
Stand(1.5, 2.5, package.At)
Is(package, "E", "ButtonX", "turned round to the package") Is(door, "T", "DPadLeft", "the door behind you")


Stand(0, 6, door.At)
local before = package.KeyboardKeyCode
for i = 1, 20 do
	Stand(0, 4 + 0.3 * (i % 2), door.At)
	assert(package.KeyboardKeyCode == before, "the letters jump about")
end


for x = -12, 12, 1.5 do
	for z = -4, 16, 1.5 do
		for _, to in { door.At, package.At, Vector3.new(x + 1, 3, z), Vector3.new(x, 3, z + 1) } do
			if (to - Vector3.new(x, to.Y, z)).Magnitude < 0.1 then continue end
			Stand(x, z, to)
			local me = Vector3.new(x, 3, z)
			if (door.At - me).Magnitude > 8 or (package.At - me).Magnitude > 10 then continue end
			local keys, buttons = {}, {}
			for prompt in all do
				assert(not keys[prompt.KeyboardKeyCode] and not buttons[prompt.GamepadKeyCode], `two on {prompt.KeyboardKeyCode} or {prompt.GamepadKeyCode} at {x}, {z}`)
				keys[prompt.KeyboardKeyCode], buttons[prompt.GamepadKeyCode] = true, true
			end
			assert(keys.E and buttons.ButtonX, `nothing on E at {x}, {z}`)
		end
	end
end


Stand(0, 7, door.At) Share.Settle(all, nil)
Is(door, "E", "ButtonX", "the door from a car") Is(package, "E", "ButtonX", "the package from a car")
Stand(0, 7, door.At) Stand(0, 40, door.At)
Is(door, "E", "ButtonX", "the door once you've left")

Stand(0, 7, door.At)
package.Enabled = false Stand(0, 7, door.At)
Is(door, "E", "ButtonX", "the door once the package is gone")
package.Enabled, door.MaxActivationDistance = true, 0
Stand(1.5, 2.5, door.At)
Is(package, "E", "ButtonX", "a door behind a wall")
Clear()


local body = Prompt(Vector3.new(0, 1, 0), "E", "ButtonX", 6, true)
Prompt(Vector3.new(0, 1, 0), "F", "ButtonY", 6) Prompt(Vector3.new(0, 1, 0), "V", "DPadUp", 6)
local gun, other = Prompt(Vector3.new(3, 1, 0), "E", "ButtonX", 6), Prompt(Vector3.new(4, 1, 0), "E", "ButtonX", 6)
Stand(0, 2, body.At)
Is(body, "E", "ButtonX", "at the body") Is(gun, "T", "DPadLeft", "the gun by it") Is(other, "T", "DPadLeft", "the next gun: Roblox shows one of them")
Stand(3, 2, gun.At)
Is(gun, "E", "ButtonX", "at the gun") Is(body, "T", "DPadLeft", "the body then")
local second = Prompt(Vector3.new(-3, 1, 0), "E", "ButtonX", 6, true)
Stand(-1.4, 2, body.At)
local keys = { [body.KeyboardKeyCode] = true, [second.KeyboardKeyCode] = true, [gun.KeyboardKeyCode] = true }
assert(keys.E and keys.T and keys.G, "two bodies and a gun don't have a key each")
Clear()


for _, key in { "T", "R", "G", "F", "V" } do Prompt(Vector3.new(0, 3, 0), key, "ButtonY", 10) end
local talk, sell = Prompt(Vector3.new(0, 3, 0), "E", "ButtonX", 10), Prompt(Vector3.new(3, 3, 0), "E", "ButtonX", 8, true)
Stand(1, 3, talk.At)
Is(talk, "E", "ButtonX", "the dealer") Is(sell, "E", "ButtonX", "no spare left")
Clear()


local row = {}
for i = 1, 6 do row[i] = Prompt(Vector3.new(i, 2, 0), "E", "ButtonX", 6.5) end
Stand(3, 3, row[3].At)
for _, box in row do Is(box, "E", "ButtonX", "a box in the truck") end

for prompt in all do prompt.Gone = true end
Clear()


do
	local clock = 0
	local function Signal()
		local list = {}
		return { Connect = function(_, run) table.insert(list, run) return { Disconnect = function() end } end,
			Fire = function(...) for _, run in table.clone(list) do run(...) end end }
	end
	local Service = { PromptShown = Signal(), PromptHidden = Signal(), PromptButtonHoldBegan = Signal(), PromptButtonHoldEnded = Signal() }
	local seatChanged = Signal()
	local root = { Position = Vector3.new(0, 3, 7), CFrame = CFrame.lookAt(Vector3.new(0, 3, 7), Vector3.new(0, 3, 0)) }
	local humanoid = { GetPropertyChangedSignal = function() return seatChanged end }
	local character = {
		FindFirstChild = function(_, name) return if name == "HumanoidRootPart" or name == "Head" then root else nil end,
		FindFirstChildOfClass = function() return humanoid end, WaitForChild = function() return humanoid end,
	}
	local player = { Character = character, CharacterAdded = Signal() }
	local function Real(prompt, name, tags)
		prompt.Name = name
		prompt.Parent = { Name = "Spot", IsA = function() return false end }
		function prompt.HasTag(_, tag) return table.find(tags, tag) ~= nil end
		function prompt.SetAttribute() end
		function prompt.FindFirstAncestorOfClass() return nil end
		function prompt.IsDescendantOf() return not prompt.Gone end
		return prompt
	end
	local front = Real(Prompt(Vector3.new(0, 4, 0), "E", "ButtonX", 8), "Door", {})
	local box = Real(Prompt(Vector3.new(0, 1, 4), "E", "ButtonX", 10, true), "Steal", { "SharesKey" })
	local hack = Real(Prompt(Vector3.new(0, 4, 5), "R", "ButtonY", 8), "Hack", { "OnFoot" })
	local listed = {}
	for prompt in all do table.insert(listed, prompt) end
	local modules = { PromptShare = Share, PromptSight = { Position = function(prompt) return prompt.At end, Wall = function() return nil end },
		VehiclePrompt = {}, MeleeConfig = { Of = function() return nil end }, StreamIn = { Each = function() end } }
	local folder
	folder = { WaitForChild = function(_, name) return if name == "Client" then folder else name end }
	folder.Client = folder
	local services = { Players = { LocalPlayer = player }, ProximityPromptService = Service, ReplicatedStorage = folder,
		CollectionService = { GetTagged = function() return {} end },
		UserInputService = { InputBegan = Signal(), GetFocusedTextBox = function() return nil end } }
	Enum.PreferredInput = { Gamepad = "Gamepad" }
	local script = coroutine.create(luau.load((string.gsub(fs.readFile("src/StarterPlayerScripts/PromptWalls.client.luau"), "\r\n", "\n")), { debugName = "PromptWalls", environment = {
		Enum = Enum, Vector3 = Vector3, os = { clock = function() return clock end },
		game = { GetService = function(_, name) return services[name] end }, require = function(name) return assert(modules[name], name) end,
		workspace = { QueryDescendants = function() return listed end },
		task = { wait = function(seconds) clock += seconds coroutine.yield() end, spawn = function(run, ...) run(...) end },
	} }))
	local function resume()
		local ok, problem = coroutine.resume(script)
		if not ok then error(debug.traceback(script, problem)) end
	end
	resume() resume()
	for _, prompt in listed do Service.PromptShown.Fire(prompt) end
	Is(box, "E", "ButtonX", "the package") Is(front, "T", "DPadLeft", "the door")

	Service.PromptButtonHoldBegan.Fire(box)
	root.Position, root.CFrame = Vector3.new(1.5, 3, 2.5), CFrame.lookAt(Vector3.new(1.5, 3, 2.5), Vector3.new(0, 3, 0))
	resume() Is(box, "E", "ButtonX", "the package while you hold it")
	Service.PromptButtonHoldEnded.Fire(box)
	resume() Is(front, "E", "ButtonX", "the door once you've let go") Is(box, "T", "DPadLeft", "the package then")

	humanoid.SeatPart = { Name = "DriverSeat", FindFirstAncestor = function() return {} end }
	seatChanged.Fire()
	Is(box, "E", "ButtonX", "the package as you sit down")
	resume() Is(box, "F15", "ButtonSelect", "the package from a car") Is(front, "F15", "ButtonSelect", "the door from a car")
	assert(hack.MaxActivationDistance == 0, "hacking from the driver's seat")
	humanoid.SeatPart = nil
	seatChanged.Fire()
	Is(front, "E", "ButtonX", "the door the moment you're out")
	resume() resume()
	Is(box, "T", "DPadLeft", "the package, on foot again")
	assert(hack.MaxActivationDistance == 8, "hacking doesn't come back on foot")

	front.Gone = true
	for _ = 1, 40 do resume() end
	Is(box, "E", "ButtonX", "the package once the door has gone from the map")
end

print("promptshare_test: all good")
