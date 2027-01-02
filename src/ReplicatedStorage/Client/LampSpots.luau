



type Spots = { Head: Vector3?, Tail: Vector3?, Beam: Vector3? }

local D11: Spots = { Head = Vector3.new(2.19, 0.76, -10.19), Tail = Vector3.new(2.94, 1.49, 8.09) }
local PICKUP: Spots = { Head = Vector3.new(3.1, 2.95, -8.35), Tail = Vector3.new(3.51, 3.09, 13.67) }
local AVENTA: Spots = { Head = Vector3.new(3.06, 1.43, -7.97), Tail = Vector3.new(2.9, 2.32, 7.67) }
local SKYRUN: Spots = { Head = Vector3.new(2.21, 0.8, -9.81), Tail = Vector3.new(2.45, 0.97, 8.14) }
local PFISTER: Spots = { Head = Vector3.new(2.69, 0.94, -9.47), Tail = Vector3.new(2.35, 1.48, 6.14) }
local STALLION: Spots = { Head = Vector3.new(3.29, 1.03, -8.85), Tail = Vector3.new(2.88, 1.2, 9.7) }
local VALLA: Spots = { Head = Vector3.new(2.67, 1.07, -10.02), Tail = Vector3.new(3.14, 1.23, 10.22) }

local LampSpots: { [string]: Spots } = {
	["Ashby Roadster"] = { Head = Vector3.new(0, 1.65, -5.97), Tail = Vector3.new(0, 0.91, 0.15) },
	["Astor D11"] = D11,
	["Astor D11 Race"] = D11,
	["Astor D7"] = { Head = Vector3.new(2.79, 0.53, -9.45), Tail = Vector3.new(2.47, 0.92, 7.84) },
	["Bavaro M3 Classic"] = { Head = Vector3.new(2.95, 1.13, -9.4), Tail = Vector3.new(3.12, 1.63, 7.82) },
	["Bravado Daytona"] = { Head = Vector3.new(2.82, 1.09, -10.16), Tail = Vector3.new(2.41, 1.55, 11.08) },
	["Bravado Demon"] = { Head = Vector3.new(2.81, 0.81, -9.88), Tail = Vector3.new(2.37, 1.24, 9.7) },
	["Bravado Gauntlet"] = { Head = Vector3.new(2.64, 0.68, -9.4), Tail = Vector3.new(2.79, 1.76, 8.68) },
	["Brute Bastion"] = { Head = Vector3.new(3.03, 1.53, -8.41), Tail = Vector3.new(3.46, 1, 12.5) },
	["Dubstepper"] = PICKUP,
	["Edan Classic"] = { Head = Vector3.new(2.97, 1.27, -9.2), Tail = Vector3.new(2.88, 2.16, 8.37) },
	["Fennick ST"] = { Head = Vector3.new(2.62, 1.11, -9.17), Tail = Vector3.new(2.95, 3.38, 4.58) },
	["Haulmark Pickup"] = PICKUP,
	["Hondo Blade RR"] = { Head = Vector3.new(0.48, 1.58, -6.95), Tail = Vector3.new(0, 2.03, -0.45) },
	["Kestrel BMX"] = { Beam = Vector3.new(0, 2.4, -6.2) },
	["Kestrel City"] = { Beam = Vector3.new(0, 1.6, -6.2) },
	["Kestrel Cruiser"] = { Beam = Vector3.new(0, 1.8, -6.4) },
	["Kestrel Fixie"] = { Beam = Vector3.new(0, 1.4, -6.2) },
	["Konig Agera"] = { Head = Vector3.new(3.09, 0.71, -8.24), Tail = Vector3.new(2.66, 0.69, 6.1) },
	["Kova 450 MX"] = { Beam = Vector3.new(0, 2, -7) },
	["Lambra Aventa"] = AVENTA,
	["Lambra Aventa SV"] = AVENTA,
	["Lexor LF"] = { Head = Vector3.new(2.71, 0.97, -8.88), Tail = Vector3.new(2.15, 1.4, 8.1) },
	["Maclan 720"] = { Head = Vector3.new(2.28, 0.02, -10.52), Tail = Vector3.new(2.47, 1.08, 8.22) },
	["Mazuka RX"] = { Head = Vector3.new(2.55, 1.5, -8.77), Tail = Vector3.new(2.56, 1.21, 6.14) },
	["Mobility Scooter"] = { Head = Vector3.new(0.5, 0.12, -7.8), Tail = Vector3.new(0.85, 0.6, -0.14), Beam = Vector3.new(0, 0.4, -7.8) },
	["Nisura 350"] = { Head = Vector3.new(2.41, 1.03, -9.81), Tail = Vector3.new(2.67, 1.21, 8.14) },
	["Nisura 350 Wide"] = SKYRUN,
	["Nisura Skyrun"] = SKYRUN,
	["Pfister 935"] = PFISTER,
	["Pfister 993 Wide"] = PFISTER,
	["Stallion '65"] = STALLION,
	["Stallion Hooni"] = STALLION,
	["Valla 240"] = VALLA,
	["Valla 240 Rally"] = VALLA,
	["Vento 125"] = { Head = Vector3.new(0, 3.55, -5.5), Tail = Vector3.new(0, 1.75, -0.4) },
	["Vexus Lightning"] = { Head = Vector3.new(3.5, 1.3, -8.24), Tail = Vector3.new(3.43, 1.93, 9.3) },
	["Voltra Roadster"] = { Head = Vector3.new(2.99, 0.52, -8.87), Tail = Vector3.new(3.14, 1.2, 5.51) },
}

return LampSpots
