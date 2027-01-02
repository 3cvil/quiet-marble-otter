




local HomeUpgrades = {}

HomeUpgrades.Gear = {
	{ Key = "Safe2", Name = "Steel safe", Note = "+6 slots", Price = 2500, Slots = 6 },
	{ Key = "Safe3", Name = "Vault", Note = "+12 slots", Product = "HomeSafe3", Slots = 12, Needs = "Safe2" },
	{ Key = "Safe4", Name = "Gold vault", Note = "+18 slots", Product = "HomeSafe4", Slots = 18, Needs = "Safe3" },
	{ Key = "SideSafe", Name = "Second safe", Note = "+8 slots", Price = 6000, Slots = 8, Only = { "MidApartment", "RichApartment" } },
	{ Key = "Crates", Name = "Weapon crates", Note = "+12 slots", Price = 15000, Slots = 12, Only = { "RichApartment" } },
	{ Key = "Laptop", Name = "Laptop", Note = "Loads blank cards", Price = 16000 },
	{ Key = "Radio", Name = "Radio", Note = "Plays Spoonify", Price = 1200 },
	{ Key = "Target", Name = "Practice target", Price = 1500 },
	{ Key = "Clean", Name = "Clean up", Done = "Done", Price = 250, Only = { "PoorApartment" } },
	{ Key = "Furniture", Name = "Furniture", Price = 1500, Only = { "PoorApartment" }, Needs = "Clean" },
	{ Key = "Plant", Name = "Plant", Price = 300 },
	{ Key = "Lamp", Name = "Floor lamp", Price = 250 },
}

HomeUpgrades.Looks = {
	{ Key = "Walls", Name = "Walls", Price = 200, Options = {
		{ "White", Color3.fromRGB(226, 226, 222), Id = "White" }, { "Grey", Color3.fromRGB(120, 122, 126), Id = "Grey" }, { "Black", Color3.fromRGB(44, 44, 48), Id = "Black" },
		{ "Sand", Color3.fromRGB(205, 184, 148), Id = "Sand" }, { "Green", Color3.fromRGB(92, 116, 92), Id = "Green" }, { "Blue", Color3.fromRGB(82, 104, 138), Id = "Blue" }, { "Red", Color3.fromRGB(132, 58, 54), Id = "Red" },
	} },
	{ Key = "Floor", Name = "Floor", Price = 300, Options = {
		{ "Oak", Color3.fromRGB(196, 156, 112), Id = "Oak" }, { "Walnut", Color3.fromRGB(120, 82, 52), Id = "Walnut" }, { "Grey", Color3.fromRGB(150, 150, 150), Id = "Grey" }, { "Black", Color3.fromRGB(58, 54, 52), Id = "Black" },
	} },
	{ Key = "Lights", Name = "LED strips", Price = 400, Options = {
		{ "White", Color3.fromRGB(255, 236, 206), Id = "White" }, { "Red", Color3.fromRGB(255, 60, 60), Id = "Red" }, { "Blue", Color3.fromRGB(70, 130, 255), Id = "Blue" },
		{ "Green", Color3.fromRGB(80, 255, 130), Id = "Green" }, { "Purple", Color3.fromRGB(176, 84, 255), Id = "Purple" },
	} },
}


HomeUpgrades.Doors = { "Locked", "Friends", "Unlocked" }

function HomeUpgrades.Find(list, key: any)
	for _, item in list do
		if item.Key == key then return item end
	end
	return nil
end

function HomeUpgrades.Option(look, id: any): Color3?
	for _, option in look.Options do
		if option.Id == id then return option[2] end
	end
	return nil
end


function HomeUpgrades.Slots(gear: { [string]: boolean }?): number
	local slots = 0
	for _, item in HomeUpgrades.Gear do
		if item.Slots and gear and gear[item.Key] then slots += item.Slots end
	end
	return slots
end

return HomeUpgrades
