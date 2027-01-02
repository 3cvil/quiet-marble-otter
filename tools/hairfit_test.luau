
local fs = require("./gamefiles")
local luau = require("@lune/luau")

local function Load(path: string, environment: any)
	return luau.load(fs.readFile(path), { environment = environment or {} })()
end
local colour = { Color3 = { fromRGB = function() return {} end, fromHex = function() return {} end } }
local Outfits = Load("src/ReplicatedStorage/Outfits.luau", colour)
local HairFit = Load("src/ReplicatedStorage/HairFit.luau")


local SMALL = { ["Bunny ears"] = true, ["Clown nose"] = true, ["Eye patch"] = true, ["Joke glasses"] = true, ["Googly eyes"] = true, ["Giant moustache"] = true }
local AGAIN = "run tools/studio/hair_fit.luau again"
for _, store in Outfits.Stores do
	for _, item in store.Items do
		if (item.Slot ~= "Hat" and item.Slot ~= "Mask") or item.HidesHair or SMALL[item.Name] then continue end
		local marks = HairFit.Worn[item.Id]
		assert(marks, `{item.Name} isn't measured: {AGAIN}`)
		assert(#marks == #HairFit.Hairs and not string.find(marks, "[^x%.]"), `{item.Name}'s marks`)
	end
end

local known = {}
for _, id in HairFit.Hairs do known[id] = true end
local options = fs.readFile("src/ReplicatedStorage/CharacterOptions.luau")
local count = 0
for _, name in { "Hairs", "ShopHairs" } do
	local body = string.match(options, `Options%.{name}[^\n]-= (%b\{\})`)
	assert(body, name)
	for id in string.gmatch(body, "Id = (%d+)") do
		if id == "0" then continue end
		count += 1
		assert(known[tonumber(id)], `hair {id} isn't measured: {AGAIN}`)
	end
end
assert(count >= 90, `only {count} hairs found`)


local shape = fs.readFile("src/ReplicatedStorage/BodyShape.luau")
local from = assert(string.find(shape, "local hairAt", 1, true))
local to = select(2, assert(string.find(shape, "\nend", assert(string.find(shape, "function BodyShape.HidesHair", 1, true)), true)))
local BodyShape = luau.load("local BodyShape = {}\n" .. string.sub(shape, from, to) .. "\nreturn BodyShape", { environment = { Outfits = Outfits, HairFit = HairFit, string = string } })()
local DURAG, AFRO, FITS = 6105416783, 11207845538, 6712905660
local look = { Hair = AFRO, Hat = DURAG, Mask = 0, Bag = 0 }
assert(BodyShape.HidesHair(look) and look.Hair == AFRO, "an afro through a durag, still theirs")
look.Hat = 0
assert(not BodyShape.HidesHair(look), "back when the durag comes off")
assert(not BodyShape.HidesHair({ Hair = FITS, Hat = 12051951936, Mask = 0, Bag = 0 }), "a low fade under a beanie shows")
assert(BodyShape.HidesHair({ Hair = 5148899026, Hat = DURAG, Mask = 0, Bag = 0 }), "nor a short cut round the edge of a durag")
assert(not BodyShape.HidesHair({ Hair = 0, Hat = 12051951936, Mask = 0, Bag = 0 }) and not BodyShape.HidesHair({ Hair = AFRO }), "no hair, no hat")
print("hairfit_test ok")
