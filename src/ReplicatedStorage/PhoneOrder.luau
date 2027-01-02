--!strict



local PhoneOrder = {}

PhoneOrder.ACROSS, PhoneOrder.DOCK_MOST = 4, 4
PhoneOrder.MAX = 600
PhoneOrder.Apps = { "Bank", "Messages", "Map", "Spoonify", "Guide", "Jobs", "Crew", "QuikClean", "Homes", "Cars", "Grow", "Runner", "Market", "Shop", "Rewards", "Skills", "Emotes",
	"Report", "Settings", "Customise" }
PhoneOrder.Widgets = { "Clock", "Money", "Rat", "Alive", "Music", "Fortune" }
PhoneOrder.Start = "Bank,Messages,Map,Spoonify;Guide,Jobs,Crew,QuikClean,Homes,Cars,Grow,Runner,Market,Shop,Rewards,Skills,Emotes,Report,Settings,Customise,Money,Rat,Alive,Music,Fortune"
local BEFORE_951 = "Bank,Messages,Map,Spoonify;Clock,Guide,Jobs,Crew,Business,QuikClean,Homes,Cars,Grow,Shop,Rewards,Skills,Emotes,Report,Settings,Customise,Money,Rat,Alive,Music,Fortune"

export type Sizes = { [string]: { number } }

local isApp: { [string]: boolean } = {}
for _, name in PhoneOrder.Widgets do isApp[name] = false end
for _, name in PhoneOrder.Apps do isApp[name] = true end


function PhoneOrder.Tidy(order: { string }): { string }
	local clean: { string } = {}
	for _, name in order do
		if name ~= "-" or (#clean > 0 and clean[#clean] ~= "-") then table.insert(clean, name) end
	end
	if clean[#clean] == "-" then table.remove(clean) end
	return clean
end


function PhoneOrder.Read(text: string): ({ string }, { string })
	local docked: { string }, order: { string }, has: { [string]: boolean } = {}, {}, {}
	local halves = (if text == "" or text == BEFORE_951 then PhoneOrder.Start else text):split(";")
	for half, list in { docked, order } do
		for _, name in (halves[half] or ""):split(",") do
			if half == 2 and name == "-" then
				table.insert(list, name)
			elseif isApp[name] ~= nil and not has[name] and (half == 2 or (isApp[name] and #list < PhoneOrder.DOCK_MOST)) then
				has[name] = true
				table.insert(list, name)
			end
		end
	end
	for _, name in PhoneOrder.Apps do if not has[name] then table.insert(order, name) end end
	return docked, PhoneOrder.Tidy(order)
end

function PhoneOrder.Write(docked: { string }, order: { string }): string
	return table.concat(docked, ",") .. ";" .. table.concat(order, ",")
end


function PhoneOrder.Clean(value: any): string
	if type(value) ~= "string" or value == "" or #value > PhoneOrder.MAX then return "" end
	return PhoneOrder.Write(PhoneOrder.Read(value))
end



function PhoneOrder.Pour(order: { string }, sizes: Sizes, rows: number): ({ [string]: { number } }, { [number]: number }, number)
	local across = PhoneOrder.ACROSS
	local at: { [string]: { number } }, last: { [number]: number } = {}, {}
	local sheet, used = 1, {} :: { [number]: boolean }
	local function Space(wide: number, high: number): (number?, number?)
		for row = 0, rows - high do
			for column = 0, across - wide do
				local free = true
				for r = row, row + high - 1 do
					for c = column, column + wide - 1 do if used[r * across + c] then free = false end end
				end
				if free then return column, row end
			end
		end
		return nil, nil
	end
	for index, name in order do
		if name == "-" then
			sheet, used = sheet + 1, {}
			last[sheet] = index
			continue
		end
		local size = sizes[name]
		local wide, high = if size then size[1] else 1, if size then math.min(size[2], rows) else 1
		local column, row = Space(wide, high)
		if not column or not row then
			sheet, used = sheet + 1, {}
			column, row = 0, 0
		end
		for r = row :: number, row :: number + high - 1 do
			for c = column :: number, column :: number + wide - 1 do used[r * across + c] = true end
		end
		at[name], last[sheet] = { sheet, column :: number, row :: number }, index
	end
	return at, last, sheet
end

local function Without(list: { string }, name: string): { string }
	local rest = table.clone(list)
	local at = table.find(rest, name)
	if at then table.remove(rest, at) end
	return rest
end


function PhoneOrder.Lifted(order: { string }, name: string): { string }
	local rest = Without(order, name)
	while rest[#rest] == "-" do table.remove(rest) end
	return rest
end


function PhoneOrder.Put(order: { string }, name: string, sizes: Sizes, rows: number, page: number, column: number, row: number): { string }
	local rest = PhoneOrder.Lifted(order, name)
	local at, last, sheets = PhoneOrder.Pour(rest, sizes, rows)
	if page > sheets then
		if #rest > 0 then table.insert(rest, "-") end
		table.insert(rest, name)
		return rest
	end
	for index, other in rest do
		local place, size = at[other], sizes[other]
		if not place or place[1] ~= page then continue end
		local wide, high = if size then size[1] else 1, if size then math.min(size[2], rows) else 1
		if column >= place[2] and column < place[2] + wide and row >= place[3] and row < place[3] + high then
			table.insert(rest, index, name)
			return rest
		end
	end
	table.insert(rest, (last[page] or #rest) + 1, name)
	return rest
end


function PhoneOrder.PutInDock(docked: { string }, app: string, place: number): { string }?
	local rest = Without(docked, app)
	if #rest >= PhoneOrder.DOCK_MOST or not isApp[app] then return nil end
	table.insert(rest, math.clamp(place, 1, #rest + 1), app)
	return rest
end

return PhoneOrder
