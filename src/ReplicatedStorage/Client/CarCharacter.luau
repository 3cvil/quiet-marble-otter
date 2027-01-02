




local CarCharacter = {}

export type Character = {
	Kind: string,
	Drive: "Front" | "Rear" | "All",
	Gears: number,
	Shift: number,
	Pull: number,
	Top: number,
	Launch: number,
	Coast: number,
	Brake: number,
	Hold: number,
	Slow: number,
	Build: number,
	Wide: number,
	Tail: number,
	Drift: number,
	Held: number,
	Spring: number,
	Bars: number,
	Damp: number,
	Mass: number,
	Lens: number,
	Sound: "Four" | "Six" | "V8" | "Exotic" | "Diesel" | "Electric",
	Quiet: number,
	Engine: "Front" | "Rear",
}

local BASE: Character = {
	Kind = "Saloon", Drive = "Front", Gears = 5, Shift = 0.2,
	Pull = 1, Top = 1, Launch = 0, Coast = 6.5, Brake = 0.45,
	Hold = 0.62, Slow = 11, Build = 0.22, Wide = 0.12, Tail = 0,
	Drift = 27, Held = 40,
	Spring = 0.75, Bars = 0.3, Damp = 0.5, Mass = 1,
	Lens = 5, Sound = "Four", Quiet = 0.3, Engine = "Front",
}

local KINDS: { [string]: any } = {
	Saloon = {},

	Compact = { Brake = 0.5, Hold = 0.7, Slow = 10, Build = 0.16, Spring = 0.9, Bars = 0.45, Damp = 0.58, Quiet = 0.15 },

	Muscle = { Drive = "Rear", Gears = 4, Shift = 0.24, Launch = 0.7, Brake = 0.42, Hold = 0.65, Slow = 12, Build = 0.25, Wide = 0, Tail = 9,
		Drift = 34, Held = 43, Bars = 0.28, Damp = 0.42, Mass = 1.1, Lens = 6, Sound = "V8", Quiet = 0.2 },
	Sports = { Drive = "Rear", Gears = 6, Shift = 0.14, Launch = 0.3, Coast = 7, Brake = 0.52, Hold = 0.8, Build = 0.17, Wide = 0, Tail = 6,
		Drift = 32, Held = 42, Spring = 0.95, Bars = 0.7, Damp = 0.6, Lens = 7, Sound = "Six", Quiet = 0.2 },
	Hyper = { Drive = "All", Gears = 7, Shift = 0.09, Launch = 0.35, Coast = 7.5, Brake = 0.6, Hold = 1, Build = 0.14, Wide = 0.03, Tail = 4,
		Drift = 30, Held = 41, Spring = 1.1, Bars = 1.1, Damp = 0.7, Lens = 8, Sound = "Exotic", Quiet = 0.2 },
	Truck = { Drive = "Rear", Shift = 0.26, Launch = 0.15, Brake = 0.4, Hold = 0.52, Slow = 11.5, Build = 0.3, Wide = 0.04, Tail = 4,
		Drift = 30, Held = 38, Spring = 0.85, Bars = 0.2, Damp = 0.42, Mass = 1.2, Lens = 5, Sound = "Diesel" },

	Armoured = { Drive = "All", Gears = 4, Shift = 0.34, Pull = 0.72, Top = 0.78, Coast = 4, Brake = 0.2, Hold = 0.44, Slow = 13.2, Build = 0.6, Wide = 0.12,
		Drift = 24, Held = 34, Spring = 1.1, Bars = 0.14, Damp = 0.45, Mass = 1.8, Lens = 4, Sound = "Diesel", Quiet = 0.7 },
}


local CARS: { [string]: { any } } = {
	["Edan Classic"] = { "Saloon", { Top = 1.05 } },
	["Valla 240"] = { "Saloon", { Top = 1.05, Drive = "Rear", Wide = 0, Tail = 3, Build = 0.25 } },
	["Valla 240 Rally"] = { "Compact", { Drive = "All", Wide = 0.04, Tail = 6, Drift = 33, Held = 43, Launch = 0.2 } },
	["Fennick ST"] = { "Compact" },
	["Mazuka RX"] = { "Sports", { Hold = 0.76, Tail = 8, Drift = 35 } },
	["Bavaro M3 Classic"] = { "Sports", { Hold = 0.77, Gears = 5, Tail = 7 } },
	["Nisura 350"] = { "Sports", { Hold = 0.77, Tail = 7, Drift = 34 } },
	["Nisura 350 Wide"] = { "Sports", { Tail = 8, Drift = 36, Held = 44 } },
	["Nisura Skyrun"] = { "Sports", { Drive = "All", Tail = 4, Hold = 0.83 } },
	["Vexus Lightning"] = { "Sports", { Sound = "Exotic" } },
	["Astor D7"] = { "Sports", { Slow = 11.5, Build = 0.2, Sound = "V8", Quiet = 0.45 } },
	["Astor D11"] = { "Sports", { Hold = 0.85, Build = 0.19, Sound = "V8", Quiet = 0.45 } },
	["Astor D11 Race"] = { "Sports", { Top = 1.03, Hold = 0.93, Brake = 0.57, Bars = 1, Damp = 0.72, Sound = "V8", Quiet = 0 } },
	["Pfister 993 Wide"] = { "Sports", { Engine = "Rear", Hold = 0.86, Tail = 8, Launch = 0.15 } },
	["Pfister 935"] = { "Sports", { Engine = "Rear", Hold = 0.95, Brake = 0.58, Tail = 7, Bars = 1, Damp = 0.72, Lens = 8, Quiet = 0 } },
	["Voltra Roadster"] = { "Sports", { Engine = "Rear", Drive = "All", Gears = 1, Shift = 0, Launch = 0, Tail = 3, Coast = 10, Sound = "Electric", Quiet = 0.4 } },
	["Lexor LF"] = { "Sports", { Hold = 0.92, Brake = 0.58, Shift = 0.1, Lens = 8, Sound = "Exotic" } },
	["Stallion '65"] = { "Muscle" },
	["Bravado Gauntlet"] = { "Muscle", { Hold = 0.67 } },
	["Bravado Demon"] = { "Muscle", { Pull = 0.96, Launch = 1, Hold = 0.68, Gears = 5, Tail = 11, Lens = 7 } },
	["Bravado Daytona"] = { "Muscle", { Launch = 0.8, Slow = 12.5, Build = 0.28, Lens = 7 } },
	["Stallion Hooni"] = { "Muscle", { Drive = "All", Hold = 0.78, Build = 0.17, Tail = 10, Drift = 38, Held = 46, Gears = 6, Shift = 0.12, Bars = 0.5, Lens = 8 } },
	["Maclan 720"] = { "Hyper", { Top = 1.02, Engine = "Rear", Drive = "Rear", Hold = 0.97, Tail = 5, Wide = 0 } },
	["Lambra Aventa"] = { "Hyper", { Top = 1.04, Engine = "Rear", Hold = 0.95, Build = 0.16 } },
	["Lambra Aventa SV"] = { "Hyper", { Top = 1.07, Pull = 1.06, Engine = "Rear", Hold = 0.98 } },
	["Konig Agera"] = { "Hyper", { Engine = "Rear", Launch = 0.5 } },
	["Haulmark Pickup"] = { "Truck", { Top = 1.05 } },
	["Dubstepper"] = { "Truck", { Drive = "All", Hold = 0.58, Mass = 1.3, Spring = 0.9, Launch = 0.1, Build = 0.32 } },
	["Brute Bastion"] = { "Armoured" },
}

local function Make(kind: string, more: any?): Character
	local character = table.clone(BASE) :: any
	character.Kind = kind
	for _, from in { KINDS[kind], more or {} } do
		for key, value in from do character[key] = value end
	end
	return table.freeze(character)
end

CarCharacter.ByName = {} :: { [string]: Character }
for name, spec in CARS do CarCharacter.ByName[name] = Make(spec[1], spec[2]) end
local plain = Make("Saloon")



function CarCharacter.TopSpeed(raw: number): number
	local over = math.max(raw - 30, 0)
	return math.min(raw, 30) + over * 0.13 + over * over * 0.0017
end
function CarCharacter.Acceleration(raw: number): number
	local over = math.max(raw - 10, 0)
	return math.min(raw, 10) + over * 0.104 + over * over * 0.0012
end

function CarCharacter.For(car: Model): Character
	return CarCharacter.ByName[(car:GetAttribute("SaveId") or car.Name)] or plain
end

return CarCharacter
