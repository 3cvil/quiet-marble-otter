



local Goes = {}

export type Set = { Most: number, Every: number, Done: string }

Goes.Sets = {
	ATM = { Most = 5, Every = 660, Done = "ATMs" },
	Store = { Most = 5, Every = 780, Done = "shops" },
	Safe = { Most = 5, Every = 780, Done = "safes" },
	House = { Most = 5, Every = 720, Done = "houses" },
	Card = { Most = 6, Every = 105, Done = "swipes" },
	Copper = { Most = 15, Every = 66, Done = "panels" },
	Parcel = { Most = 12, Every = 96, Done = "parcels" },
	Nails = { Most = 12, Every = 50, Done = "clients" },
	CarWash = { Most = 10, Every = 60, Done = "cars" },
	Ironing = { Most = 20, Every = 25, Done = "shirts" },
	Box = { Most = 6, Every = 140, Done = "boxes" },
	Wok = { Most = 6, Every = 115, Done = "orders" },
	Club = { Most = 3, Every = 190, Done = "dances" },
	["Package run"] = { Most = 3, Every = 300, Done = "runs" },
	Sneakers = { Most = 10, Every = 100, Done = "pairs" },
} :: { [string]: Set }

function Goes.Of(kind: string): Set
	return Goes.Sets[(string.gsub(kind, "%d+$", ""))]
end


function Goes.Left(kind: string, wait: number): number
	local set = Goes.Of(kind)
	return math.clamp(set.Most - math.ceil(wait / set.Every), 0, set.Most)
end


function Goes.Next(kind: string, wait: number): number
	local set = Goes.Of(kind)
	return math.max(math.ceil(wait - (set.Most - 1) * set.Every), 0)
end

function Goes.Clock(seconds: number): string
	return ("%d:%02d"):format(seconds // 60, seconds % 60)
end

function Goes.Text(kind: string, wait: number): string
	local next = Goes.Next(kind, wait)
	return if next > 0 then "Next one in " .. Goes.Clock(next) else ("%d left"):format(Goes.Left(kind, wait))
end


function Goes.Rule(kind: string): string
	local set = Goes.Of(kind)
	return ("You can do %d %s in a row. You get one back every %s."):format(set.Most, set.Done,
		if set.Every >= 120 then (if set.Every % 60 == 0 then "%d minutes" else "%d minutes or so"):format(math.round(set.Every / 60)) else ("%d seconds"):format(set.Every))
end


function Goes.Pack(ends: { [string]: number }): string
	local parts = {}
	for kind, at in ends do if Goes.Of(kind) then table.insert(parts, ("%s=%d"):format(kind, at)) end end
	table.sort(parts)
	return table.concat(parts, "|")
end


function Goes.Wait(player: Player, kind: string): number
	for part in string.gmatch(player:GetAttribute("Goes") or "", "[^|]+") do
		local name, at = string.match(part, "^(.-)=(%d+)$")
		if name == kind then return math.max(tonumber(at) :: number - math.floor(workspace:GetServerTimeNow()), 0) end
	end
	return 0
end

return Goes
