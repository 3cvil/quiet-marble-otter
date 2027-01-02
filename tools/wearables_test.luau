


local fs = require("./gamefiles")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Vector3 = roblox.Vector3
local function Read(path) return (string.gsub(fs.readFile(path), "\r\n", "\n")) end
local function Same(got, want, what)
	if got ~= want then error(`{what}: got {got}, wanted {want}`, 2) end
end
local function Near(got, want, what)
	if (got - want).Magnitude > 1e-3 then error(`{what}: got {got}, wanted {want}`, 2) end
end

local Outfits = luau.load(Read("src/ReplicatedStorage/Outfits.luau"), { environment = { Color3 = { fromRGB = function() return {} end } } })()


local wearables = Read("src/ReplicatedStorage/Wearables.luau")
local FIELDS = { HatAccessory = true, FaceAccessory = true, ShouldersAccessory = true }
local count, seen = { Shoes = 0, Watch = 0, Ear = 0, Audio = 0, Glasses = 0 }, {}
for _, store in Outfits.Stores do
	for _, item in store.Items do
		if not count[item.Slot] then continue end
		assert(not seen[item.Id], `{item.Id} is there twice`)
		seen[item.Id] = item
		assert(#item.Name <= 22, item.Name)
		count[item.Slot] += 1
		if item.Slot == "Shoes" then
			assert(item.Texture and wearables:find(`\n\t{item.Wearable} = Shoe(`, 1, true), `{item.Name} isn't a catalogue shoe`)
		else
			assert(item.Id > 1e6 and item.Mesh and not item.Wearable and FIELDS[item.Field], `{item.Name} isn't a catalogue item`)
		end
	end
end
Same(count.Shoes, 31, "shoes")
Same(count.Watch, 9, "watches")
Same(count.Ear, 13, "earrings")
Same(count.Audio, 12, "headphones")
Same(count.Glasses, 18, "glasses")

for key, store in Outfits.Stores do
	local low, high = math.huge, 0
	for _, item in store.Items do low, high = math.min(low, item.Price), math.max(high, item.Price) end
	assert(low <= (if store.Tier == "Low" or key == "Surplus" then 1000 elseif key == "DearJewellery" then 50000 else 7500), `{store.Name} starts at {low}`)
	assert(high >= low * 4, `{store.Name} has nothing to save for`)
end


local OLD = { [1101] = "Black digital watch", [1102] = "Steel watch", [1111] = "Gold watch", [1112] = "Iced-out watch",
	[1121] = "Glass studs", [1122] = "Gold diamond studs", [1131] = "Diamond studs", [1132] = "Big diamond studs", [1141] = "White earbuds",
	[1142] = "Black earbuds", [1143] = "Black headphones", [1144] = "White headphones", [1145] = "Red studio headphones" }
for old, name in OLD do
	local slot = if old < 1120 then "Watch" elseif old < 1140 then "Ear" else "Audio"
	local data = { Appearance = { [slot] = old }, SavedOutfits = { { [slot] = old } }, OwnedItems = { [tostring(old)] = true, ["1002"] = true }, MaskTime = {} }
	Outfits.SwapOld(data)
	local new = Outfits.Get(data.Appearance[slot])
	assert(new and new.Slot == slot, `{old} became nothing`)
	Same(new.Name, name, `{old}`)
	Same(data.SavedOutfits[1][slot], new.Id, `{name} in a wardrobe`)
	assert(data.OwnedItems[tostring(new.Id)] and not data.OwnedItems[tostring(old)] and data.OwnedItems["1002"], `{name} isn't theirs any more`)
end
for id = 1001, 1022 do
	if id <= 1004 or (id >= 1011 and id <= 1015) or id >= 1021 then Same(Outfits.Get(id).Slot, "Shoes", `{id}`) end
end


local HAT, FACE, WATCH, GOLD, SILVER, PODS, OVER = 12051951936, 5700137935, 112712185188401, 101780259366719, 14548334749, 139695455477560, 11710217060
local fields = Outfits.AccessoryFields({ Hat = HAT, Mask = FACE, Watch = WATCH, Ear = GOLD, Audio = 0 })
Same(fields.ShouldersAccessory, `{WATCH}`, "watch")
Same(fields.FaceAccessory, `{FACE},{GOLD}`, "mask and earrings")
Same(fields.HatAccessory, `{HAT}`, "hat")
fields = Outfits.AccessoryFields({ Hat = HAT, Ear = SILVER, Audio = PODS })
Same(fields.HatAccessory, `{HAT},{PODS}`, "one thing in an ear at a time")

local SHADES, NOSE, PLAGUE, JOKE = 5031008665, 7390473176, 6444705195, 16943030589
for mask, shows in { [0] = true, [FACE] = true, [NOSE] = true, [PLAGUE] = false, [JOKE] = false } do
	local face = Outfits.AccessoryFields({ Mask = mask, Glasses = SHADES }).FaceAccessory or ""
	Same(string.find(face, tostring(SHADES), 1, true) ~= nil, shows, `glasses with {if mask == 0 then "nothing" else Outfits.Get(mask).Name}`)
end


local HEADS = { Standard = Vector3.new(1.25, 1.25, 1.25), Wide = Vector3.new(1.34, 1.2, 1.26), Gaunt = Vector3.new(1.06, 1.36, 1.18) }
local HANDLEBAR, STUBBLE = 5231327743, 106782873148247
local modules = { Outfits = Outfits, HairFit = luau.load(Read("src/ReplicatedStorage/HairFit.luau"))(), CharacterOptions = { Heads = { { Scale = HEADS.Standard } }, JeansColour = roblox.Color3.new(), TeeColour = roblox.Color3.new(),
	Get = function(key, value) return if key == "FacialHair" then { Id = value, Accessory = if value == HANDLEBAR then true else nil } else nil end } }
local BodyShape = luau.load(Read("src/ReplicatedStorage/BodyShape.luau"), { environment = { Vector3 = Vector3, Color3 = roblox.Color3, Instance = { new = function() return { FaceAccessory = "" } end },
	script = { Parent = { WaitForChild = function(_, name) return name end } }, require = function(name) return modules[name] end } })()
local character = roblox.Instance.new("Model")
local meshes = {}
local function Wear(name, id, attachment)
	local accessory, handle, mesh, point = roblox.Instance.new("Accessory"), roblox.Instance.new("Part"), roblox.Instance.new("SpecialMesh"), roblox.Instance.new("Attachment")
	handle.Name, point.Name = "Handle", attachment
	mesh.MeshId, mesh.Scale = `rbxassetid://{id}`, Vector3.one
	mesh.Parent, point.Parent, handle.Parent, accessory.Parent = handle, handle, accessory, character
	meshes[name] = mesh
end
Wear("Hair", 1, "HairAttachment")
Wear("Hat", 2, "HatAttachment")
Wear("Mask", 3, "FaceFrontAttachment")
Wear("Watch", Outfits.Get(WATCH).Mesh, "LeftShoulderAttachment")
Wear("Ear", Outfits.Get(GOLD).Mesh, "FaceFrontAttachment")
Wear("Over", Outfits.Get(OVER).Mesh, "HatAttachment")
local look = { Mask = FACE, Watch = WATCH, Ear = GOLD, Audio = OVER }
BodyShape.Mark(character, look)
for _ = 1, 2 do
	for name, scale in HEADS do
		local ratio = scale / HEADS.Standard
		local most = math.max(1, ratio.X, ratio.Y, ratio.Z) * 1.07
		BodyShape.FitHair(character, scale)
		BodyShape.FitMask(character, look, scale)
		Near(meshes.Ear.Scale, Vector3.new(ratio.X, 1, 1), `earrings on a {name} head`)
		Near(meshes.Over.Scale, Vector3.one * most, `headphones on a {name} head`)
		Near(meshes.Hair.Scale, Vector3.one * most, `hair on a {name} head`)
		Near(meshes.Mask.Scale, ratio:Max(Vector3.one), `mask on a {name} head`)
	end
	for _, width in { 0.8, 1, 1.24 } do
		BodyShape.FitWatch(character, width)
		Near(meshes.Watch.Scale, Vector3.new(width, 1, width), `watch on a {width} arm`)
	end
end
BodyShape.FitWatch(character, 1.2, 1.1)
Near(meshes.Watch.Scale, Vector3.new(1.32, 1.1, 1.32), "a watch that loads late on a tall body")
Near(meshes.Hat.Scale, Vector3.one, "hat")

local CHICKEN, big = 121390996, Vector3.new(1.4, 1.38, 1.36)
local phones = meshes.Over.Scale
for _, mask in { 0, FACE } do
	BodyShape.FitMask(character, { Hat = CHICKEN, Mask = mask }, HEADS.Standard)
	Near(meshes.Hat.Scale, Vector3.one, "a chicken head on a standard head")
	BodyShape.FitMask(character, { Hat = CHICKEN, Mask = mask }, big)
	Near(meshes.Hat.Scale, big / HEADS.Standard, "a chicken head on a big head")
	Near(meshes.Over.Scale, phones, "headphones by a chicken head")
end

local torso, worn = roblox.Instance.new("Part"), roblox.Instance.new("Folder")
torso.Name, torso.Size, torso.Parent, worn.Name, worn.Parent = "Torso", Vector3.new(2, 2, 1), character, "Wearables", character
local leg, shoe, weld, sole = roblox.Instance.new("Part"), roblox.Instance.new("Part"), roblox.Instance.new("Weld"), roblox.Instance.new("SpecialMesh")
leg.Name, leg.Size, leg.Parent = "Left Leg", Vector3.new(1, 2, 1), character
weld.Part0, weld.C0, sole.Scale = leg, roblox.CFrame.new(0, -0.18, -0.3), Vector3.new(1.6, 1, 1.7)
weld.Parent, sole.Parent, shoe.Parent = shoe, shoe, worn
for _, width in { 1.24, 0.8, 1 } do
	BodyShape.SetBuild(character, width)
	Near(leg.Size, Vector3.new(width, 2, width), `a {width} leg`)
	Near(sole.Scale, Vector3.new(1.6 * width, 1, 1.7 * width), `shoes on a {width} leg`)
	Near(weld.C0.Position, Vector3.new(0, -0.18, -0.3 * width), `where shoes sit on a {width} leg`)
end


local function OnFace(a)
	local body = { Skin = "8D5524", Pants = 0, Shirt = 0, Hair = 0, FacialHair = HANDLEBAR }
	for key, value in a do body[key] = value end
	return BodyShape.Description(body).FaceAccessory or ""
end
Same(OnFace({}), tostring(HANDLEBAR), "a worn beard")
Same(OnFace({ Glasses = SHADES }), `{SHADES},{HANDLEBAR}`, "a worn beard and glasses")
Same(OnFace({ Mask = FACE }), tostring(FACE), "a worn beard under a mask")
Same(OnFace({ FacialHair = STUBBLE }), "", "a drawn beard")

print("wearables_test: all passed")
