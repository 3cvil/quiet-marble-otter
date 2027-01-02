



local CarWear = require(game:GetService("ReplicatedStorage"):WaitForChild("Client"):WaitForChild("CarWear"))
local DentRules = require(game:GetService("ReplicatedStorage"):WaitForChild("Client"):WaitForChild("DentRules"))

local CarHealth = {}

CarHealth.MOST = 2200
CarHealth.PEDAL = 350
CarHealth.ARMOUR_STOPS = 0.75

local N = {

	BodyFrom = 0.75,
	BodyFull = 0.15,
	EngineFrom = 0.08,
	EngineMost = 0.75,


	Body = 0.45, Engine = 0.25, Steer = 0.06, Wheels = 0.16, Lamps = 0.03, Dents = 0.05,
	FlatOf = 0.6,

}
CarHealth.Numbers = N

local function Share(value: any): number
	return if type(value) == "number" and value == value then math.clamp(value, 0, 1) else 0
end

function CarHealth.Max(car: Instance): number
	local own = car:GetAttribute("MaxCarHealth")
	if type(own) == "number" and own > 0 and own < math.huge then return own end
	if car:GetAttribute("Bicycle") then return CarHealth.PEDAL end
	return if car:GetAttribute("Armoured") then CarHealth.MOST / (1 - CarHealth.ARMOUR_STOPS) else CarHealth.MOST
end


function CarHealth.Body(car: Instance): number
	local health = car:GetAttribute("CarHealth")
	if health == nil then return 1 end
	return if type(health) == "number" then Share(health / CarHealth.Max(car)) else 0
end

function CarHealth.Smoke(car: Instance): number
	if car:GetAttribute("Burning") then return 1 end
	if car:GetAttribute("Bicycle") then return 0 end
	local body = (N.BodyFrom - CarHealth.Body(car)) / (N.BodyFrom - N.BodyFull)
	local engine = (Share(car:GetAttribute("EngineHurt")) - N.EngineFrom) / (1 - N.EngineFrom) * N.EngineMost
	return math.clamp(math.max(body, engine), 0, 1)
end

export type Parts = { Body: number, Engine: number, Steer: number, Wheels: { number }, Flats: number, Lamps: number, Dents: number }


function CarHealth.Parts(car: Instance): Parts
	local wear = CarWear.Of(car)
	local wheels = {}
	for i, wheel in wear.Wheels do
		wheels[i] = math.min((if wheel.Flat then N.FlatOf else 0) + (if wheel.Rim then 1 - N.FlatOf else wheel.Bent * (1 - N.FlatOf)), 1)
	end
	local deep = 0
	for _, hit in DentRules.Unpack(car:GetAttribute("Dents")) do deep += hit.Deep end
	return {
		Body = 1 - CarHealth.Body(car), Engine = wear.Engine, Steer = math.abs(wear.Steer), Wheels = wheels, Flats = wear.Flats,
		Lamps = (if car:GetAttribute("SmashedHead") then 0.5 else 0) + (if car:GetAttribute("SmashedTail") then 0.5 else 0),
		Dents = math.min(deep / 8, 1),
	}
end


function CarHealth.Bill(car: Instance): number
	local parts = CarHealth.Parts(car)
	local wheels = 0
	for _, wheel in parts.Wheels do wheels += wheel / #parts.Wheels end
	return Share(parts.Body * N.Body + parts.Engine * N.Engine + parts.Steer * N.Steer + wheels * N.Wheels + parts.Lamps * N.Lamps + parts.Dents * N.Dents)
end


function CarHealth.Hurt(car: Instance): boolean
	return CarHealth.Bill(car) > 0
end



local WHITE, AMBER, RED = Color3.fromRGB(255, 255, 255), Color3.fromRGB(240, 180, 80), Color3.fromRGB(240, 80, 70)

function CarHealth.Colour(bad: number): Color3
	bad = Share(bad)
	return if bad < 0.02 then WHITE elseif bad < 0.5 then WHITE:Lerp(AMBER, math.min(0.35 + bad * 2, 1)) else AMBER:Lerp(RED, math.min((bad - 0.5) / 0.3, 1))
end


function CarHealth.List(car: Instance): { { Name: string, How: string, Bad: number } }
	local parts, list = CarHealth.Parts(car), {}
	local function Add(name: string, bad: number, how: string?)
		if bad > 0 then table.insert(list, { Name = name, How = how or (if bad < 0.25 then "Worn" elseif bad < 0.6 then "Bad" else "Broken"), Bad = bad }) end
	end
	local bent = 0
	for _, wheel in parts.Wheels do bent = math.max(bent, if wheel < N.FlatOf then wheel else 0) end
	Add("Body", parts.Body)
	Add("Engine", parts.Engine)
	Add("Tyres", if parts.Flats > 0 then math.min(0.5 + parts.Flats * 0.15, 1) else 0, math.ceil(parts.Flats / (if car:GetAttribute("Bike") then 2 else 1)) .. " flat")
	Add("Wheels", bent / (1 - N.FlatOf), "Bent")
	Add("Steering", parts.Steer, "Bent")
	Add("Lights", parts.Lamps, "Broken")
	Add("Dents", parts.Dents, if parts.Dents < 0.3 then "Small" else "Deep")
	table.sort(list, function(a, b) return a.Bad > b.Bad end)
	return list
end

return CarHealth
