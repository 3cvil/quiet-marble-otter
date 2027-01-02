


local fs = require("./gamefiles")
local luau = require("@lune/luau")
local task = require("@lune/task")

local heard, connected = nil, 0
local workspace = { DescendantAdded = { Connect = function(_, run) heard, connected = run, connected + 1 end } }
local StreamIn = luau.load((string.gsub(fs.readFile("src/ReplicatedStorage/Client/StreamIn.luau"), "\r\n", "\n")), {
	debugName = "StreamIn", environment = { workspace = workspace, task = { spawn = task.spawn } },
})()

local got = { Sound = 0, Second = 0, Light = 0 }
assert(connected == 0, "nothing listens until something is asked for")
StreamIn.Each({ "Sound" }, function(thing) assert(thing.ClassName == "Sound") got.Sound += 1 end)
StreamIn.Each({ "Sound" }, function() got.Second += 1 end)
StreamIn.Each(StreamIn.LIGHTS, function() got.Light += 1 end)
assert(connected == 1, "one listener for all of them")
for _, class in { "Part", "Sound", "Model", "PointLight", "SpotLight", "SurfaceLight", "Decal", "Sound", "ProximityPrompt" } do heard({ ClassName = class }) end
assert(got.Sound == 2 and got.Second == 2, "both hear every sound")
assert(got.Light == 3, "every kind of light")

local ALLOWED = {
	["src/ReplicatedStorage/Client/StreamIn.luau"] = true,
	["src/StarterPlayerScripts/ThrowablesClient.client.luau"] = true,
}
local function Look(folder: string)
	for _, name in fs.readDir(folder) do
		local path = `{folder}/{name}`
		if fs.isDir(path) then
			Look(path)
		elseif string.match(name, "%.luau$") and not ALLOWED[path] then
			local text = fs.readFile(path)
			assert(not string.find(text, "[wW]orkspace%.Descendant%a+:Connect"), `{path} listens to the whole workspace: use Client/StreamIn`)
		end
	end
end
for _, folder in { "src/ReplicatedStorage", "src/StarterPlayerScripts", "src/StarterCharacterScripts", "src/ReplicatedFirst" } do Look(folder) end

print("streamin_test: all good")
