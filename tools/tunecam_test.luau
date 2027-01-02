



local fs, luau, rbx, process = require("./gamefiles"), require("@lune/luau"), require("@lune/roblox"), require("@lune/process")
local Vector3, Vector2, CFrame = rbx.Vector3, rbx.Vector2, rbx.CFrame
local function Read(path) return (string.gsub(fs.readFile(path), "\r\n", "\n")) end
local TuneShots = luau.load(Read("src/ReplicatedStorage/Client/TuneShots.luau"), { debugName = "TuneShots", injectGlobals = true, codegenEnabled = true, environment = { Vector3 = Vector3, Vector2 = Vector2, CFrame = CFrame } })()


local CARS: { [string]: any } = {
	["Vexus Lightning"] = { Whole = { -4.80, 0.00, -10.24, 4.80, 6.10, 10.39 }, Front = { 3.39, 0.20, -6.89, 4.72, 3.37, -3.71 }, Rear = { 3.38, 0.00, 5.02, 4.71, 3.17, 8.19 }, Glass = { -3.84, 4.61, -3.04, 3.84, 6.00, 7.41 }, Lamp = { 3.50, 3.38, -8.24 }, Tip = { 2.95, 1.67, 10.09 } },
	["Edan Classic"] = { Whole = { -4.23, 0.00, -10.59, 4.23, 6.25, 9.67 }, Front = { 2.34, 0.00, -8.07, 3.57, 2.95, -5.11 }, Rear = { 2.79, 0.00, 4.11, 4.02, 2.96, 7.06 }, Glass = { -3.26, 4.44, -4.77, 3.27, 6.08, 8.17 }, Lamp = { 2.97, 3.26, -9.20 }, Tip = { -2.26, 1.53, 9.12 } },
	["Haulmark Pickup"] = { Whole = { -4.86, 0.00, -9.85, 4.86, 9.05, 14.54 }, Front = { 3.00, 0.20, -7.37, 4.68, 4.33, -3.23 }, Rear = { 3.00, 0.00, 7.65, 4.67, 4.13, 11.78 }, Glass = { -3.70, 6.36, -4.80, 3.70, 8.66, 5.95 }, Lamp = { 3.10, 5.51, -8.35 }, Tip = { -2.07, 3.32, 14.43 } },
	["Valla 240"] = { Whole = { -4.87, 0.00, -11.17, 4.87, 6.26, 11.05 }, Front = { 2.69, 0.00, -7.97, 3.84, 2.77, -5.21 }, Rear = { 3.14, 0.00, 4.30, 4.29, 2.77, 7.07 }, Glass = { -3.90, 4.04, -4.43, 3.90, 5.92, 7.52 }, Lamp = { 2.67, 2.97, -10.02 }, Tip = { -1.60, 1.73, 10.52 } },
	["Valla 240 Rally"] = { Whole = { -4.87, 0.00, -11.17, 4.87, 6.26, 11.05 }, Front = { 2.69, 0.00, -7.97, 3.84, 2.77, -5.21 }, Rear = { 3.14, 0.00, 4.30, 4.29, 2.77, 7.07 }, Glass = { -3.90, 4.04, -4.43, 3.90, 5.92, 7.52 }, Lamp = { 2.67, 2.97, -10.02 }, Tip = { -1.60, 1.73, 10.52 } },
	["Fennick ST"] = { Whole = { -4.91, 0.00, -9.95, 4.96, 6.28, 6.62 }, Front = { 2.79, 0.00, -7.78, 3.76, 2.39, -5.40 }, Rear = { 3.24, 0.00, 2.64, 4.21, 2.39, 5.02 }, Glass = { -3.70, 3.76, -5.59, 3.74, 5.79, 5.84 }, Lamp = { 2.62, 2.81, -9.17 }, Tip = { -1.60, 1.48, 4.88 } },
	["Bavaro M3 Classic"] = { Whole = { -4.46, 0.00, -10.17, 4.47, 5.79, 8.37 }, Front = { 2.79, 0.00, -7.82, 3.76, 2.46, -5.36 }, Rear = { 3.24, 0.00, 2.75, 4.21, 2.46, 5.21 }, Glass = { -3.58, 3.83, -4.88, 3.58, 5.78, 5.95 }, Lamp = { 2.95, 2.87, -9.40 }, Tip = { -1.60, 1.96, 8.12 } },
	["Stallion '65"] = { Whole = { -4.34, 0.00, -10.24, 4.33, 5.66, 10.07 }, Front = { 2.66, 0.00, -7.90, 3.88, 2.63, -5.28 }, Rear = { 3.11, 0.00, 4.19, 4.33, 2.63, 6.81 }, Glass = { -3.42, 3.82, -2.98, 3.42, 5.36, 6.14 }, Lamp = { 3.29, 2.86, -8.85 }, Tip = { -1.60, 1.63, 10.00 } },
	["Bravado Gauntlet"] = { Whole = { -4.56, 0.00, -11.20, 4.57, 5.69, 9.89 }, Front = { 2.67, 0.00, -7.95, 3.88, 2.72, -5.23 }, Rear = { 3.12, 0.00, 3.17, 4.33, 2.72, 5.89 }, Glass = { -3.94, 3.68, -5.46, 3.94, 5.59, 7.17 }, Lamp = { 2.64, 2.55, -9.40 }, Tip = { -1.60, 1.45, 8.98 } },
	["Bravado Demon"] = { Whole = { -4.39, 0.00, -10.47, 4.40, 5.83, 10.56 }, Front = { 2.66, 0.00, -7.97, 3.89, 2.77, -5.21 }, Rear = { 3.11, 0.00, 3.81, 4.34, 2.77, 6.58 }, Glass = { -3.68, 3.93, -3.10, 3.69, 5.63, 6.82 }, Lamp = { 2.81, 2.71, -9.88 }, Tip = { -1.60, 1.63, 10.00 } },
	["Bravado Daytona"] = { Whole = { -4.54, 0.00, -10.82, 4.54, 6.14, 11.69 }, Front = { 2.65, 0.00, -7.95, 3.88, 2.72, -5.23 }, Rear = { 3.10, 0.00, 4.67, 4.33, 2.72, 7.39 }, Glass = { -3.59, 4.28, -3.75, 3.59, 5.83, 6.69 }, Lamp = { 2.82, 2.96, -10.16 }, Tip = { -1.60, 1.87, 11.38 } },
	["Stallion Hooni"] = { Whole = { -4.34, 0.00, -10.24, 4.33, 5.66, 10.07 }, Front = { 2.66, 0.00, -7.90, 3.88, 2.63, -5.28 }, Rear = { 3.11, 0.00, 4.19, 4.33, 2.63, 6.81 }, Glass = { -3.42, 3.82, -2.98, 3.42, 5.36, 6.14 }, Lamp = { 3.29, 2.86, -8.85 }, Tip = { -1.60, 1.63, 10.00 } },
	["Mazuka RX"] = { Whole = { -4.78, 0.00, -10.01, 4.76, 5.33, 6.94 }, Front = { 2.73, 0.00, -7.83, 3.81, 2.48, -5.35 }, Rear = { 3.18, 0.00, 1.92, 4.26, 2.48, 4.40 }, Glass = { -3.58, 3.57, -4.49, 3.57, 5.06, 3.55 }, Lamp = { 2.55, 3.25, -8.77 }, Tip = { -1.60, 1.49, 6.44 } },
	["Nisura 350"] = { Whole = { -4.49, 0.00, -10.54, 4.49, 6.22, 8.96 }, Front = { 2.76, 0.00, -7.87, 3.79, 2.56, -5.31 }, Rear = { 3.21, 0.00, 3.29, 4.24, 2.56, 5.85 }, Glass = { -3.62, 4.27, -4.94, 3.62, 5.90, 6.18 }, Lamp = { 2.41, 2.82, -9.81 }, Tip = { -1.60, 1.60, 8.44 } },
	["Nisura 350 Wide"] = { Whole = { -4.40, 0.00, -10.82, 4.40, 6.05, 8.88 }, Front = { 2.61, 0.00, -7.94, 3.95, 2.70, -5.24 }, Rear = { 3.06, 0.00, 3.22, 4.40, 2.70, 5.92 }, Glass = { -3.32, 4.10, -4.94, 3.33, 5.74, 6.18 }, Lamp = { 2.21, 2.66, -9.81 }, Tip = { -1.60, 1.43, 8.44 } },
	["Nisura Skyrun"] = { Whole = { -4.40, 0.00, -10.82, 4.40, 6.05, 8.88 }, Front = { 2.61, 0.00, -7.94, 3.95, 2.70, -5.24 }, Rear = { 3.06, 0.00, 3.22, 4.40, 2.70, 5.92 }, Glass = { -3.32, 4.10, -4.94, 3.33, 5.74, 6.18 }, Lamp = { 2.21, 2.66, -9.81 }, Tip = { -1.60, 1.43, 8.44 } },
	["Astor D7"] = { Whole = { -4.37, 0.00, -10.04, 4.37, 5.49, 7.95 }, Front = { 2.71, 0.00, -7.81, 3.84, 2.44, -5.37 }, Rear = { 3.16, 0.00, 2.91, 4.29, 2.44, 5.35 }, Glass = { -3.54, 3.77, -3.37, 3.53, 5.21, 4.26 }, Lamp = { 2.79, 2.26, -9.45 }, Tip = { -1.60, 1.25, 8.14 } },
	["Pfister 993 Wide"] = { Whole = { -4.50, 0.00, -10.31, 4.50, 5.53, 6.78 }, Front = { 2.70, 0.00, -7.81, 3.82, 2.44, -5.37 }, Rear = { 3.15, 0.00, 2.45, 4.28, 2.44, 4.89 }, Glass = { -3.55, 3.78, -4.97, 3.55, 5.34, 5.86 }, Lamp = { 2.69, 2.67, -9.47 }, Tip = { -1.60, 1.56, 6.44 } },
	["Voltra Roadster"] = { Whole = { -4.66, 0.00, -9.81, 4.67, 4.81, 6.28 }, Front = { 2.68, 0.00, -7.88, 3.88, 2.58, -5.30 }, Rear = { 3.13, 0.00, 2.17, 4.33, 2.59, 4.75 }, Glass = { -3.31, 3.18, -5.62, 3.32, 4.51, 0.92 }, Lamp = { 2.99, 2.32, -8.87 }, Tip = { -1.60, 1.30, 5.81 } },
	["Astor D11"] = { Whole = { -4.88, 0.00, -11.29, 4.88, 5.82, 8.91 }, Front = { 2.58, 0.00, -8.03, 3.97, 2.87, -5.15 }, Rear = { 3.03, 0.00, 3.04, 4.42, 2.87, 5.91 }, Glass = { -3.71, 4.02, -4.72, 3.70, 5.53, 6.14 }, Lamp = { 2.19, 2.71, -10.19 }, Tip = { -1.60, 1.60, 8.39 } },
	["Astor D11 Race"] = { Whole = { -4.88, 0.00, -11.29, 4.88, 5.82, 8.91 }, Front = { 2.58, 0.00, -8.03, 3.97, 2.87, -5.15 }, Rear = { 3.03, 0.00, 3.04, 4.42, 2.87, 5.91 }, Glass = { -3.71, 4.02, -4.72, 3.70, 5.53, 6.14 }, Lamp = { 2.19, 2.71, -10.19 }, Tip = { -1.60, 1.60, 8.39 } },
	["Pfister 935"] = { Whole = { -4.50, 0.00, -10.31, 4.50, 5.53, 6.78 }, Front = { 2.70, 0.00, -7.81, 3.82, 2.44, -5.37 }, Rear = { 3.15, 0.00, 2.45, 4.28, 2.44, 4.89 }, Glass = { -3.55, 3.78, -4.97, 3.55, 5.34, 5.86 }, Lamp = { 2.69, 2.67, -9.47 }, Tip = { -1.60, 1.56, 6.44 } },
	["Lexor LF"] = { Whole = { -4.68, 0.00, -10.52, 4.68, 5.23, 8.60 }, Front = { 2.70, 0.10, -7.91, 3.85, 2.73, -5.28 }, Rear = { 3.07, 0.00, 3.01, 4.39, 2.83, 5.85 }, Glass = { -3.52, 3.33, -5.49, 3.52, 5.03, 4.50 }, Lamp = { 2.71, 2.90, -8.88 }, Tip = { -1.60, 1.34, 8.40 } },
	["Maclan 720"] = { Whole = { -4.45, 0.00, -10.89, 4.44, 5.39, 8.74 }, Front = { 2.76, 0.13, -7.92, 3.78, 2.79, -5.26 }, Rear = { 3.01, 0.00, 3.17, 4.44, 2.92, 6.09 }, Glass = { -3.16, 3.43, -5.24, 3.16, 5.08, 2.46 }, Lamp = { 2.28, 1.99, -10.52 }, Tip = { -1.60, 1.47, 8.52 } },
	["Lambra Aventa"] = { Whole = { -5.08, 0.00, -10.81, 5.08, 6.05, 8.67 }, Front = { 2.64, 0.18, -8.01, 3.90, 3.02, -5.17 }, Rear = { 2.86, 0.00, 3.63, 4.58, 3.20, 6.83 }, Glass = { -3.93, 3.75, -6.32, 3.93, 5.91, 5.82 }, Lamp = { 3.06, 3.54, -7.97 }, Tip = { -1.60, 1.36, 7.97 } },
	["Lambra Aventa SV"] = { Whole = { -5.08, 0.00, -10.81, 5.08, 6.05, 8.67 }, Front = { 2.64, 0.18, -8.01, 3.90, 3.02, -5.17 }, Rear = { 2.86, 0.00, 3.63, 4.58, 3.20, 6.83 }, Glass = { -3.93, 3.75, -6.32, 3.93, 5.91, 5.82 }, Lamp = { 3.06, 3.54, -7.97 }, Tip = { -1.60, 1.36, 7.97 } },
	["Konig Agera"] = { Whole = { -4.47, 0.00, -10.82, 4.46, 5.57, 6.87 }, Front = { 2.68, 0.12, -7.97, 3.86, 2.87, -5.21 }, Rear = { 2.97, 0.00, 1.98, 4.46, 2.99, 4.97 }, Glass = { -3.18, 3.08, -5.27, 3.18, 4.71, 0.31 }, Lamp = { 3.09, 2.72, -8.24 }, Tip = { -1.60, 1.30, 6.40 } },
	["Brute Bastion"] = { Whole = { -5.88, 0.00, -9.79, 5.94, 12.10, 12.97 }, Front = { 3.45, 0.20, -7.60, 5.35, 4.76, -3.00 }, Rear = { 3.44, 0.00, 6.94, 5.35, 4.56, 11.54 }, Glass = { -5.07, 6.30, -2.14, 4.89, 10.01, 12.49 }, Lamp = { 3.03, 4.31, -8.41 }, Tip = { -1.59, 2.39, 12.92 } },
	["Kestrel BMX"] = { Whole = { -1.57, 0.00, -7.44, 1.57, 4.55, -1.64 }, Front = { -0.23, 0.00, -7.44, 0.23, 1.70, -5.74 }, Rear = { -0.54, 0.00, -4.09, 0.52, 1.74, -1.64 }, Bars = { -1.55, 2.67, -6.51, 1.55, 4.55, -5.21 }, Kind = "Bicycle" },
	["Hondo Blade RR"] = { Whole = { -1.23, 0.00, -7.74, 1.23, 4.51, -0.09 }, Front = { -0.22, 0.03, -7.74, 0.28, 2.33, -5.44 }, Rear = { -0.32, 0.00, -2.45, 0.38, 2.37, -0.09 }, Glass = { -0.56, 3.80, -6.62, 0.56, 4.51, -5.59 }, Lamp = { 0.48, 3.27, -6.95 }, Tip = { 0.46, 2.47, -1.06 }, Kind = "Motorbike" },
	["Kova 450 MX"] = { Whole = { -1.32, 0.82, -7.42, 1.54, 4.75, -0.36 }, Front = { -0.30, 0.00, -7.81, 0.30, 2.44, -5.37 }, Rear = { -0.30, 0.00, -2.49, 0.30, 2.44, -0.05 }, Tip = { 0.65, 3.44, -1.46 }, Kind = "Motorbike" },
	["Ashby Roadster"] = { Whole = { -1.65, 0.00, -7.87, 1.67, 4.22, 0.49 }, Front = { -0.37, 0.00, -7.87, 0.22, 2.57, -5.31 }, Rear = { -0.39, 0.00, -2.56, 0.20, 2.57, 0.02 }, Lamp = { 0.00, 3.44, -5.97 }, Tip = { 0.46, 0.95, -0.72 }, Kind = "Motorbike" },
	["Vento 125"] = { Whole = { -1.46, 0.00, -7.45, 1.46, 5.62, 0.09 }, Front = { -0.21, 0.00, -7.45, 0.25, 1.66, -5.73 }, Rear = { -0.25, 0.00, -2.11, 0.19, 1.66, -0.41 }, Lamp = { 0.00, 4.22, -5.60 }, Tip = { 0.45, 1.07, -0.98 }, Kind = "Motorbike" },
	["Dubstepper"] = { Whole = { -4.86, 0.00, -11.22, 4.86, 12.65, 14.54 }, Front = { 3.00, 0.20, -7.37, 4.68, 4.33, -3.23 }, Rear = { 3.00, 0.00, 7.65, 4.67, 4.13, 11.78 }, Glass = { -3.70, 6.36, -4.80, 3.70, 8.66, 5.95 }, Lamp = { 3.10, 5.51, -8.35 }, Tip = { -2.07, 3.32, 14.43 } },
	["Mobility Scooter"] = { Whole = { -1.86, 0.00, -7.76, 1.83, 5.63, -0.14 }, Front = { -0.30, 0.07, -7.40, 0.30, 1.68, -5.78 }, Rear = { -0.30, 0.07, -2.08, 0.30, 1.69, -0.46 }, Lamp = { 0.50, 1.51, -7.80 }, Tip = { -1.60, 0.59, 0.16 }, Kind = "Motorbike" },
	["Kestrel Cruiser"] = { Whole = { -1.34, 0.00, -7.64, 1.30, 3.54, -1.34 }, Front = { -0.15, 0.01, -7.64, 0.17, 2.29, -5.36 }, Rear = { -0.22, 0.00, -3.64, 0.18, 2.30, -1.34 }, Bars = { -1.34, 2.94, -5.83, 1.30, 3.50, -5.06 }, Kind = "Bicycle" },
	["Kestrel Fixie"] = { Whole = { -0.85, 0.00, -7.00, 0.77, 3.11, -1.32 }, Front = { -0.28, 0.02, -7.00, 0.27, 2.32, -4.70 }, Rear = { -0.22, 0.00, -3.66, 0.22, 2.35, -1.32 }, Bars = { -0.85, 2.36, -6.10, 0.77, 2.86, -5.50 }, Kind = "Bicycle" },
	["Kestrel City"] = { Whole = { -2.25, 0.00, -7.11, 2.21, 3.38, -1.36 }, Front = { -0.18, 0.00, -7.11, 0.19, 2.32, -4.85 }, Rear = { -0.18, 0.00, -3.62, 0.19, 2.32, -1.36 }, Bars = { -2.25, 2.91, -5.54, 2.21, 3.38, -5.39 }, Kind = "Bicycle" },
}



local FLOOR = { -45.95, -17.5, 14.35, 19 }
local TALL = 17.2
local SOLID = {
	{ -15.8, 9.2, 31.2, 62.7, 20, 24.5 }, { 14.95, 9.2, 0.75, 1.2, 20, 36.5 }, { -46.55, 9.2, 0.75, 1.2, 20, 36.5 }, { -15.8, 18.2, 0.75, 60.3, 2, 36.5 },
	{ 10.68, 5.7, -17, 7.3, 13, 1 }, { -15.8, 5.7, -17, 17.6, 13, 1 }, { -42.27, 5.7, -17, 7.3, 13, 1 }, { -15.8, 14.7, -17, 60.3, 5, 1 },
	{ 7.25, 6.1, -17.8, 0.5, 12.2, 0.6 }, { -7.25, 6.1, -17.8, 0.5, 12.2, 0.6 },
	{ 12.5, 1.8, 16.6, 2.7, 3.7, 2.7 }, { 12.6, 1.8, 13.6, 2.7, 3.7, 2.7 }, { 12.6, 1.8, -11, 2.7, 3.7, 2.7 }, { 9.6, 1.8, 16.8, 2.7, 3.7, 2.7 },
	{ -24.4, 3.1, 17.4, 5.6, 6.3, 3.2 }, { -15.8, 4.3, 17, 11.6, 6.2, 3.6 }, { -7.2, 2.2, 17.3, 4.6, 4.4, 2.9 },
}
local WASHED = { -31.6, 3, 0, 10, 6, 22 }
local ROUND = 0.5


local function Cast(from: any, to: any, solid: { any }, round: number): number
	local way, share = to - from, 1
	for _, box in solid do
		local enter, leave = 0, 1
		for i, axis in { "X", "Y", "Z" } do
			local low, high = box[i] - box[i + 3] / 2 - round, box[i] + box[i + 3] / 2 + round
			local at, by = from[axis], way[axis]
			if math.abs(by) < 1e-9 then
				if at < low or at > high then leave = -1 end
			else
				local a, b = (low - at) / by, (high - at) / by
				enter, leave = math.max(enter, math.min(a, b)), math.min(leave, math.max(a, b))
			end
		end
		if enter < leave and enter > 0 then share = math.min(share, enter) end
	end
	return share
end

local function Open(from: any, to: any, middle: any, solid: { any }): number
	if Cast(middle, from, solid, 0) < 1 then return 0 end
	local ball = Cast(from, to, solid, ROUND)
	if ball < 1 then return ball end
	local ray, far = Cast(from, to, solid, 0), (to - from).Magnitude
	return if ray < 1 then math.max(ray * far - ROUND, 0) / far else 1
end

local function Box(list) return list and { Low = Vector3.new(list[1], list[2], list[3]), High = Vector3.new(list[4], list[5], list[6]) } end
local function Point(list) return list and Vector3.new(list[1], list[2], list[3]) end
local function ShapeOf(car)
	return { Whole = Box(car.Whole), Front = Box(car.Front), Rear = Box(car.Rear), Glass = Box(car.Glass), Bars = Box(car.Bars), Lamp = Point(car.Lamp), Tip = Point(car.Tip), Bike = car.Kind ~= nil }
end



local shop = Read("src/ReplicatedStorage/CarMods.luau")
local KEYS: { { Key: string, For: string } } = {}
for key, rest in string.gmatch(string.match(shop, "CarMods%.Categories = (%b{})"), '\n\t\tKey = "(%w+)"([^\n]*)') do table.insert(KEYS, { Key = key, For = string.match(rest, "For = (%b{})") or "Car Motorbike Bicycle" }) end
assert(#KEYS >= 17, `only {#KEYS} categories read`)
for _, one in KEYS do assert(TuneShots.Has(one.Key), one.Key .. " has no camera angle of its own") end



local SCREENS = {
	{ Name = "1920x1080", Wide = 1920, High = 1080, Bar = 58 }, { Name = "1366x768", Wide = 1366, High = 768, Bar = 58 }, { Name = "667x375", Wide = 667, High = 375, Bar = 58 },
}
local STANDS = {
	{ 0, 0, 180 }, { 0, 0, 0 }, { 2.5, 4, 172 }, { -3, -4, 190 }, { 1, 3, 20 },
}

local TOUCHING = {
	{ "nose to the back wall", function(low, _) return 0, FLOOR[4] + low.Z, 180 end }, { "tail to the back wall", function(_, high) return 0, FLOOR[4] - high.Z, 0 end },
	{ "nose in the back wall", function(low, _) return 0, FLOOR[4] + low.Z + 0.5, 180 end }, { "tail in the back wall", function(_, high) return 0, FLOOR[4] - high.Z + 0.5, 0 end },
	{ "along the side wall", function(_, high) return FLOOR[3] - high.X, 0, 0 end },
	{ "nose to the side wall", function(low, _) return FLOOR[3] + low.Z, 0, 270 end, true }, { "tail to the side wall", function(_, high) return FLOOR[3] - high.Z, 0, 90 end, true },
}
local BUSY = table.clone(SOLID)
table.insert(BUSY, WASHED)

local LOW, HIGH = Vector3.new(FLOOR[1], 0, FLOOR[2]), Vector3.new(FLOOR[3], TALL, FLOOR[4])
local function Within(at, box, more: number): boolean
	return at.X > box.Low.X - more and at.X < box.High.X + more and at.Y > box.Low.Y - more and at.Y < box.High.Y + more and at.Z > box.Low.Z - more and at.Z < box.High.Z + more
end

local shots, cramped, streets, lines = 0, 0, 0, {}
local function Try(name: string, key: string, screen: any, i: number, solid: { any }, stand: { any })
	local shape = ShapeOf(CARS[name])
	local flat = CFrame.new(stand[1], 0, stand[2]) * CFrame.Angles(0, math.rad(stand[3]), 0)
	local window = TuneShots.Free(Vector2.new(screen.Wide, screen.High), screen.Wide - 452, screen.Wide - 112, screen.Bar, 70)
	local middle = (shape.Whole.Low + shape.Whole.High) / 2
	local pose, box = TuneShots.For(key, shape, window, function(a, b) return Open(flat * a, flat * b, flat * middle, solid), TuneShots.Inside(flat * a, flat * b, LOW, HIGH) end, math.pi)
	local shown, at = TuneShots.Shown(pose, box, window), TuneShots.Place(pose).Position
	local room = flat * at
	local what = string.format("%-10s %-20s %-11s %d  shown %3.0f%%  far %5.1f  turn %4.0f up %3.0f  at %5.1f %4.1f %5.1f", screen.Name, name, key, i, shown * 100, pose.Far, math.deg(pose.Turn), math.deg(pose.Up), room.X, room.Y, room.Z)
	table.insert(lines, what)
	shots += 1
	if shown < 0.9 then cramped += 1 end
	assert(shown > (if i > 0 then 0.7 else 0.35), "not in the free part of the screen: " .. what)
	assert(room.Y > 0.6 and room.Y < TALL - 1, "through the floor or the roof: " .. what)
	local off = if i > 0 then 1 else 0.45
	assert(room.X > FLOOR[1] + off and room.X < FLOOR[3] - off and room.Z < FLOOR[4] - off, "in a wall: " .. what)
	if room.Z < FLOOR[2] + 1 then
		streets += 1
		assert(room.Z > FLOOR[2] - 14 and math.abs(pose.Turn) > math.pi / 2, "out in the street: " .. what)
	end
	assert(Open(flat * pose.Focus, room, flat * middle, solid) > 0.999, "something is in the way: " .. what)
	assert(not Within(at, shape.Whole, 0.5), "in the car: " .. what)
	return pose, at, shape
end

for _, screen in SCREENS do
	for name, car in CARS do
		for _, one in KEYS do
			if not string.find(one.For, car.Kind or "Car") then continue end
			for i, stand in STANDS do
				if screen.Wide ~= 1920 or i <= 2 then Try(name, one.Key, screen, i, SOLID, stand) end
			end
			if screen.Wide ~= 1920 then Try(name, one.Key, screen, 1, BUSY, STANDS[1]) end
		end
	end
end
assert(cramped < shots * 0.02 and streets < shots * 0.02, `of {shots} shots {cramped} are cut off a tenth or more, and {streets} are from the street`)
for s = 2, 3 do
	for name, car in CARS do
		local whole = Box(car.Whole)
		for _, key in { "Paint", "Rims", "Headlights", "Exhaust" } do
			if key == "Exhaust" and car.Kind == "Bicycle" or key == "Headlights" and car.Kind == "Bicycle" then continue end
			for i, stand in TOUCHING do
				if not (stand[3] and s == 3) then Try(name, key, SCREENS[s], -i, SOLID, { stand[2](whole.Low, whole.High) }) end
			end
		end
	end
end
if process.args[1] == "look" then print(table.concat(lines, "\n")) end



local PC = SCREENS[1]
for name, car in CARS do
	for key, from in { Paint = { 20, 70 }, Finish = { 20, 80 }, Headlights = { 0, 60 }, Spoiler = { 100, 180 }, Exhaust = { 100, 180 }, Rims = { 40, 110 }, Tint = { 40, 110 }, Height = { 60, 110 }, Underglow = { 30, 80 } } do
		local allowed = false
		for _, one in KEYS do if one.Key == key and string.find(one.For, car.Kind or "Car") then allowed = true end end
		if not allowed then continue end
		local pose, at, shape = Try(name, key, PC, 1, SOLID, STANDS[1])
		local turn = math.abs(math.deg(pose.Turn))
		assert(turn >= from[1] and turn <= from[2], `{name}: {key} is seen from {turn} degrees`)
		if key == "Rims" or key == "Height" or key == "Exhaust" or key == "Underglow" then assert(at.Y < math.max(5.5, shape.Whole.High.Y * 0.8), `{name}: {key} should be low, it's at {at.Y}`) end
		if key == "Spoiler" and shape.Whole.High.Y < 7 then assert(at.Y > shape.Whole.High.Y, name .. ": the spoiler is seen from above") end
		if key == "Exhaust" and car.Tip and math.abs(car.Tip[1]) > 0.3 then assert(at.X * car.Tip[1] > 0, name .. ": the exhaust is on the other side") end
	end
end



local function Near(a: number, b: number, what: string) assert(math.abs(a - b) < 1e-3, `{what}: {a}, not {b}`) end
local window = TuneShots.Free(Vector2.new(1000, 500), 600, 900, 50, 90)
Near(window.Left, -2, "left edge") Near(window.Right, 0.4, "beside the menu") Near(window.Bottom, -1, "bottom") Near(window.Top, 0.8, "under the top bar")
window = TuneShots.Free(Vector2.new(1000, 500), 100, 400, 0, 90)
Near(window.Left, -0.4, "a menu on the left") Near(window.Right, 2, "leaves the right")
local function AllClear() return 1, 1 end
for _, size in { { 1, 1, 1 }, { 2, 3, 5 }, { 7, 5, 18 }, { 12, 14, 34 } } do
	local half = Vector3.new(size[1] / 2, 0, size[3] / 2)
	local whole = { Low = -half, High = half + Vector3.new(0, size[2], 0) }
	for _, one in KEYS do
		for _, view in { { -2, 0.4 }, { -0.4, 2 }, { -0.6, -0.2 } } do
			local free = { Left = view[1], Right = view[2], Bottom = -0.7, Top = 0.55 }
			local pose, box = TuneShots.For(one.Key, { Whole = whole, Bike = false }, free, AllClear, 0)
			assert(TuneShots.Shown(pose, box, free) > 0.999, `{one.Key} of a {size[1]} x {size[2]} x {size[3]} box doesn't fit`)
			local place = TuneShots.Place(pose)
			assert(place.Position.Y > 0.69 and not Within(place.Position, whole, 0.7), one.Key .. " stands in the floor or the box")
			Near(place.RightVector.Y, 0, "level")

			local again = TuneShots.Place(TuneShots.Read(place, pose.Focus))
			assert((again.Position - place.Position).Magnitude < 0.01 and again.LookVector:Dot(place.LookVector) > 0.99999, "read back wrong")
		end
	end
end
do
	local function At(turn) return { Focus = Vector3.zero, Turn = math.rad(turn), Up = 0, Far = 10, X = 0, Y = 0 } end
	Near(math.cos(TuneShots.Between(At(170), At(-170), 0.5).Turn), -1, "the short way round")
end



local WORLD = CFrame.new(120, 40, -65) * CFrame.Angles(0, math.rad(90), 0)
local clock, bound, held, posed = 100, {}, false, {}
local function Signal()
	local list = {}
	return { List = list, Connect = function(_, call) list[call] = true return { Disconnect = function() list[call] = nil end } end, Fire = function(_, ...) for call in table.clone(list) do call(...) end end }
end
local Enum = rbx.Enum
local input = { InputBegan = Signal(), InputChanged = Signal(), InputEnded = Signal(), WindowFocusReleased = Signal(), MouseBehavior = Enum.MouseBehavior.Default }
local gui = { ReducedMotionEnabled = false, GetGuiInset = function() return Vector2.new(0, 58), Vector2.zero end }
local camera = { ViewportSize = Vector2.new(1366, 768), FieldOfView = 70, CFrame = CFrame.identity, Focus = CFrame.identity }
local function Class(name) return function(_, what) return what == name end end
local floorPart = { CFrame = WORLD * CFrame.new(-15.8, -0.37, 0.75), Size = Vector3.new(60.3, 0.74, 36.5) }
local me = { GetAttribute = function() return nil end }
local pretend = {
	CurrentCamera = camera, Organised = { Other = { CarDealership = { ["Spawned Cars"] = {} } } },
	Raycast = function(_, from, way)
		if way.Magnitude == 10 and way.Y == -10 then return { Instance = floorPart, Position = WORLD.Position } end
		local share = Cast(WORLD:PointToObjectSpace(from), WORLD:PointToObjectSpace(from + way), SOLID, 0)
		return if share < 1 then { Distance = way.Magnitude * share, Position = from + way * share } else nil
	end,
	Spherecast = function(_, from, _, way)
		local share = Cast(WORLD:PointToObjectSpace(from), WORLD:PointToObjectSpace(from + way), SOLID, ROUND)
		return if share < 1 then { Distance = way.Magnitude * share } else nil
	end,
}
local services = {
	GuiService = gui, UserInputService = input, VRService = { VREnabled = false }, Players = { LocalPlayer = me, GetPlayers = function() return { me } end },
	RunService = { BindToRenderStep = function(_, name, _, call) bound[name] = call end, UnbindFromRenderStep = function(_, name) bound[name] = nil end },
	ReplicatedStorage = setmetatable({ WaitForChild = function(self, name) return if name == "Client" then self else name end }, {}),
}
local using = "Edan Classic"
local lamps = {}
local pretendInstance = { new = function(class)
	local made = { ClassName = class, Destroy = function(self) lamps[self] = nil end }
	if class == "Part" then lamps[made] = true end
	return made
end }
local Tune = luau.load(Read("src/ReplicatedStorage/Client/TuneCamera.luau"), { debugName = "TuneCamera", injectGlobals = true, environment = {
	Instance = pretendInstance, Color3 = rbx.Color3,
	Vector3 = Vector3, Vector2 = Vector2, CFrame = CFrame, Enum = Enum, workspace = pretend, os = { clock = function() return clock end },
	game = { GetService = function(_, name) return assert(services[name], name) end }, RaycastParams = { new = function() return {} end },
	UserSettings = function() return { GetService = function() return { GetCameraYInvertValue = function() return 1 end } end } end,
	require = function(name)
		if name == "TuneShots" then return setmetatable({ Measure = function() return ShapeOf(CARS[using]) end }, { __index = TuneShots }) end
		return if name == "CameraFeel" then posed elseif name == "ScreenFlow" then { Held = function() return held end } else {}
	end,
} })()

local BEHIND = CFrame.lookAt(Vector3.new(0, 7, 15), Vector3.new(0, 3, 0))
local function Park(x: number, z: number, turn: number): any
	local chassis = { CFrame = WORLD * CFrame.new(x, 1.8, z) * CFrame.Angles(math.rad(2), math.rad(turn), 0), Parent = true, AssemblyLinearVelocity = Vector3.zero, IsA = Class("BasePart") }
	chassis.Position = chassis.CFrame.Position
	camera.CFrame = WORLD * CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(turn), 0) * BEHIND
	return { Name = using, GetAttribute = function() return nil end, FindFirstChild = function() return chassis end, Chassis = chassis }
end
local panel = { AbsolutePosition = Vector2.new(914, 90), AbsoluteSize = Vector2.new(340, 470) }

local function Run(seconds: number, flat: any): number
	local far = 0
	for _ = 1, math.ceil(seconds * 60) do
		clock += 1 / 60
		local was = camera.CFrame
		bound.TuneCamera(1 / 60)
		if bound.TuneCameraRiders then bound.TuneCameraRiders() end
		far = math.max(far, (camera.CFrame.Position - was.Position).Magnitude)
		local room, at = WORLD:PointToObjectSpace(camera.CFrame.Position), flat:PointToObjectSpace(camera.CFrame.Position)
		assert(room.Y > 0.6 and room.Y < TALL and room.X > FLOOR[1] and room.X < FLOOR[3] and room.Z < FLOOR[4], `out of the room: {room}`)
		assert(not Within(at, ShapeOf(CARS[using]).Whole, 0), `in the car: {at}`)
		assert(math.abs(camera.CFrame.RightVector.Y) < 1e-3, "tilted")
	end
	return far
end
local function Same(a: any, b: any): boolean return (a.Position - b.Position).Magnitude < 0.05 and a.LookVector:Dot(b.LookVector) > 0.9999 end
local function Mouse(kind, x, y) return { UserInputType = kind, KeyCode = 0, Position = Vector3.new(x, y, 0), Delta = Vector3.zero } end
local function Drag(kind, x: number, y: number, processed: boolean?)
	local touch = kind == Enum.UserInputType.Touch
	local press = Mouse(kind, 300, 300)
	input.InputBegan:Fire(press, processed == true)
	for i = 1, 10 do
		if touch then press.Position = Vector3.new(300 + x * i / 10, 300 + y * i / 10, 0) end
		input.InputChanged:Fire(if touch then press else Mouse(Enum.UserInputType.MouseMovement, 300 + x * i / 10, 300 + y * i / 10), processed == true)
	end
	input.InputEnded:Fire(press, false)
end

local car = Park(0, 0, 180)
local flat = WORLD * CFrame.Angles(0, math.pi, 0)
local before = camera.CFrame
Tune.Look("Rims")
Tune.Open(car, panel, WORLD.Position)
assert(posed.Posed == true and bound.TuneCamera and not bound.TuneCameraRiders, "it didn't open")
assert(next(lamps), "no lamp")
clock += 1 / 60
bound.TuneCamera(1 / 60)
assert((camera.CFrame.Position - before.Position).Magnitude < 1, "it jumped as it opened")
Run(0.8, flat)
local opened = camera.CFrame
Run(0.5, flat)
assert(Same(opened, camera.CFrame), "it doesn't come to rest")


local free = TuneShots.Free(camera.ViewportSize, 914, 1254, 58, 70)
local set = {}
for _, one in KEYS do
	if not string.find(one.For, "Car") then continue end
	Tune.Look(one.Key)
	local far = Run(0.75, flat)
	assert(far < 3.5, `{one.Key}: {far} studs in one frame`)
	set[one.Key] = camera.CFrame
	Run(0.2, flat)
	assert(Same(set[one.Key], camera.CFrame), one.Key .. " takes too long")
	local at = camera.CFrame:PointToObjectSpace(camera.Focus.Position)
	assert(at.X / -at.Z > free.Left and at.X / -at.Z < free.Right and at.Y / -at.Z > free.Bottom and at.Y / -at.Z < free.Top, one.Key .. " is behind the menu")
end


Tune.Look("Paint")
Run(1, flat)
local paint = camera.CFrame
local LEFT, RIGHT, TOUCH = Enum.UserInputType.MouseButton1, Enum.UserInputType.MouseButton2, Enum.UserInputType.Touch
for _, kind in { LEFT, RIGHT, TOUCH } do
	Drag(kind, 60, 0, true)
	Run(0.1, flat)
	assert(Same(paint, camera.CFrame), "a drag that began on the menu turned it")
	Drag(kind, 60, 0)
	Run(0.1, flat)
	assert(not Same(paint, camera.CFrame), "a drag doesn't turn it")
	assert((camera.CFrame.Position - paint.Position):Dot(paint.RightVector) < -1, "dragging right goes the other way from the driving camera")
	local at = camera.CFrame:PointToObjectSpace(camera.Focus.Position)
	assert(at.X / -at.Z > free.Left and at.X / -at.Z < free.Right, "turned, it's behind the menu")
	Run(1, flat)
	assert(not Same(paint, camera.CFrame), "it doesn't stay where the player put it")
	Tune.Look("Paint")
	Run(0.8, flat)
	assert(Same(paint, camera.CFrame), "a pick doesn't bring it back")
end
input.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
local press = Mouse(RIGHT, 300, 300)
input.InputBegan:Fire(press, false)
local moved = Mouse(Enum.UserInputType.MouseMovement, 300, 300)
moved.Delta = Vector3.new(50, 0, 0)
input.InputChanged:Fire(moved, false)
input.InputEnded:Fire(press, false)
input.MouseBehavior = Enum.MouseBehavior.Default
Run(0.1, flat)
assert(not Same(paint, camera.CFrame), "the held right button doesn't turn it")
for _, way in { 4000, -4000 } do
	Drag(LEFT, 0, way)
	Run(0.2, flat)
	assert((camera.CFrame.Position.Y - paint.Position.Y) * way > 0, "up and down are the wrong way round")
end
Drag(LEFT, 0, 40)
local low = camera.CFrame.Position.Y
Run(0.1, flat)
assert(camera.CFrame.Position.Y > low + 0.3, "it has to be dragged all the way back first")
Tune.Look("Rims")
Run(0.9, flat)
assert(Same(set.Rims, camera.CFrame), "another category starts from its own angle")
local push = { UserInputType = Enum.UserInputType.Gamepad1, KeyCode = Enum.KeyCode.Thumbstick2, Position = Vector3.new(1, 0, 0) }
input.InputChanged:Fire(push, false)
Run(0.3, flat)
assert(not Same(set.Rims, camera.CFrame), "the stick doesn't turn it")
input.InputEnded:Fire(push, false)
local rest = camera.CFrame
Run(0.3, flat)
assert(Same(rest, camera.CFrame), "the stick let go still turns it")


Tune.Close()
car = Park(0, 8.2, 180)
flat = WORLD * CFrame.new(0, 0, 8.2) * CFrame.Angles(0, math.pi, 0)
Tune.Open(car, panel, WORLD.Position)
for _, key in { "Paint", "Headlights", "Rims" } do
	local far = 0
	for _, way in { 30, -30 } do
		Tune.Look(key)
		Run(1, flat)
		for _ = 1, 40 do
			local was = camera.CFrame.Position
			Drag(LEFT, way, 0)
			Run(0.05, flat)
			far += (camera.CFrame.Position - was).Magnitude
		end
		local was = camera.CFrame
		Drag(LEFT, -way, 0)
		Run(0.05, flat)
		assert(not Same(was, camera.CFrame), "it can't be dragged away from the wall")
	end
	assert(far > 20, `{key}: stuck, {far} studs either way`)
end
Tune.Close()
car = Park(0, 0, 180)
flat = WORLD * CFrame.Angles(0, math.pi, 0)
Tune.Open(car, panel, WORLD.Position)

input.InputBegan:Fire(Mouse(LEFT, 300, 300), false)
input.WindowFocusReleased:Fire()
Run(1, flat)
rest = camera.CFrame
input.InputChanged:Fire(Mouse(Enum.UserInputType.MouseMovement, 500, 300), false)
Run(0.1, flat)
assert(Same(rest, camera.CFrame), "it still follows the mouse")
car.Chassis.Position = Vector3.one * (0 / 0)
bound.TuneCamera(1 / 60)
car.Chassis.Position = car.Chassis.CFrame.Position
Run(0.1, flat)
assert(Same(rest, camera.CFrame), "one broken number broke it for good")


held, camera.CFrame = true, CFrame.identity
clock += 1 / 60
bound.TuneCamera(1 / 60)
assert(camera.CFrame == CFrame.identity, "it writes over a scene")
held = false
Tune.Look("Paint")
Run(1, flat)
car.Chassis.CFrame += WORLD:VectorToWorldSpace(Vector3.new(2, 0, 3))
car.Chassis.Position = car.Chassis.CFrame.Position
flat = WORLD * CFrame.new(2, 0, 3) * CFrame.Angles(0, math.pi, 0)
Run(3, flat)
assert(not Same(paint, camera.CFrame) and (camera.Focus.Position - paint.Position).Magnitude < 60, "it doesn't go with the car")
local settled = camera.CFrame
panel.AbsolutePosition = Vector2.new(112, 90)
Run(1.5, flat)
assert(not Same(settled, camera.CFrame), "the menu moved, and the car is behind it")
panel.AbsolutePosition = Vector2.new(914, 90)


Tune.Close()
assert(posed.Posed == false and next(bound) == nil, "it doesn't let go of the camera")
for _, signal in { input.InputBegan, input.InputChanged, input.InputEnded, input.WindowFocusReleased } do assert(next(signal.List) == nil, "it still listens") end
Tune.Close()
gui.ReducedMotionEnabled = true
car = Park(0, 0, 180)
flat = WORLD * CFrame.Angles(0, math.pi, 0)
Tune.Open(car, panel, WORLD.Position)
Tune.Look("Rims")
clock += 1 / 60
bound.TuneCamera(1 / 60)
assert((camera.CFrame.Position - set.Rims.Position).Magnitude < 0.3, "Reduced Motion still gets the moves")
car.Chassis.Parent = nil
bound.TuneCamera(1 / 60)
Tune.Look("Paint")
Tune.Close()
gui.ReducedMotionEnabled = false


using = "Hondo Blade RR"
car = Park(0, 0, 180)
local skin = { LocalTransparencyModifier = 0, IsA = Class("BasePart") }
local seated: any = { SeatPart = { IsDescendantOf = function(_, of) return of == car end } }
me.Character = { FindFirstChildOfClass = function() return seated end, GetDescendants = function() return { skin, { IsA = Class("Sound") } } end }
Tune.Open(car, panel, WORLD.Position)
Run(0.5, flat)
assert(skin.LocalTransparencyModifier == 1, "the rider hides the bike")
seated.SeatPart = nil
Run(0.5, flat)
assert(skin.LocalTransparencyModifier == 0, "got off, and still not there")
seated.SeatPart = { IsDescendantOf = function() return true end }
Run(0.5, flat)
Tune.Close()
assert(skin.LocalTransparencyModifier == 0 and next(bound) == nil, "the rider stays gone")
assert(next(lamps) == nil, "its lamp stays on")
services.VRService.VREnabled = true
Tune.Open(car, panel, WORLD.Position)
assert(next(bound) == nil, "it takes a headset's view away")

print(`the tuning camera works: {shots} shots of {#KEYS} categories, {cramped} of them cut off a little`)
