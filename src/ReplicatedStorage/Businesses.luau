

local Businesses = {}




Businesses.List = {
	{ Key = "CarWash", Name = "Rub-a-dub-dub Car Wash", Job = "Car wash", Pay = 80, XP = 7, Soonest = 20, Usual = 40 },
	{ Key = "Nails", Name = "Absolutely Nailed", Job = "Nails", Pay = 68, XP = 6, Soonest = 16, Usual = 33 },
	{ Key = "Wok", Name = "Chongqing Delight", Job = "Food orders", XP = 11 },
} :: { any }


Businesses.Scrub = { Hold = 0.4, Reach = 15 }


Businesses.Client = { Perfect = 0.85, Good = 0.5, Least = 0.1, Poor = 0.4 }


Businesses.Run = { Near = 150, Far = 500, Reach = 12, Fastest = 120, Ready = 12, Pace = 8, PayPerStud = 0.49 }






Businesses.Drop = { Chance = 1 / 5, Near = 250, Rest = 120, Take = 90, Ready = 120, Pace = 8, Kerb = 45, Reach = 40, Tall = 15,
	Base = 90, PerStud = 0.2, XP = 19, Crash = 0.04, Free = 0.02, Full = 0.3, Lost = 200, Fault = 0.5 }

local byKey: { [string]: any } = {}
for _, business in Businesses.List do byKey[business.Key] = business end
function Businesses.Get(key: any): any
	return if type(key) == "string" then byKey[key] else nil
end


function Businesses.ClientGrade(share: number): number
	return if share >= Businesses.Client.Perfect then 3 elseif share >= Businesses.Client.Good then 2 elseif share >= Businesses.Client.Least then 1 else 0
end

function Businesses.ClientPay(grade: number, work: any?): (number, number)
	local of, part = work or byKey.Nails, if grade >= 2 then 1 elseif grade == 1 then Businesses.Client.Poor else 0
	return math.round(of.Pay * part), math.round(of.XP * part)
end

function Businesses.NextLevel(level: number, grade: number): number
	return if grade == 3 then level + 1 elseif grade == 2 then level else 0
end


function Businesses.RunTime(studs: number): number
	return math.ceil(Businesses.Run.Ready + studs / Businesses.Run.Pace)
end

function Businesses.Follow(seen: Vector3, at: Vector3, dt: number): Vector3
	local step, most = at - seen, Businesses.Run.Fastest * dt
	return if step.Magnitude <= most then at else seen + step.Unit * most
end
function Businesses.RunPay(studs: number): number
	return math.floor(studs * Businesses.Run.PayPerStud + 0.5)
end

function Businesses.DropPay(studs: number): number
	return math.round(Businesses.Drop.Base + studs * Businesses.Drop.PerStud)
end
function Businesses.DropTime(studs: number): number
	return math.ceil(Businesses.Drop.Ready + studs / Businesses.Drop.Pace)
end

function Businesses.DropOff(hurt: number): number
	local rule = Businesses.Drop
	return if hurt < rule.Full then math.max((hurt - rule.Free) / (rule.Full - rule.Free), 0) else 1
end


function Businesses.TooQuick(last: number?, now: number, soonest: number): number
	return if last then math.clamp(last + soonest - now, 0, soonest) else 0
end


function Businesses.PayText(business: any): string
	if business.Pay then return "~$" .. business.Pay end
	return ("$%d-%d"):format(Businesses.RunPay(Businesses.Run.Near), Businesses.RunPay(Businesses.Run.Far))
end

return Businesses
