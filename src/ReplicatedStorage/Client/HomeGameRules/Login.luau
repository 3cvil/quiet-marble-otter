--!strict






local Login = {
	Title = "Laptop", Limit = 60, Least = 7,
	People = 3, Posts = 4, Tiles = 6, Tries = 3,
	Page = 1.6, Check = 0.6, Enter = 0.5,
	Lanes = 3, Traces = 11,
	First = 1.5, Gap = 0.9, Quicker = 0.035,
	Alarms = 5,
}


export type Person = { Name: string, Job: string, Posts: { string }, Slots: { string }, Tiles: { string }, Right: { number } }

local FIRST = { "Marcus", "Denise", "Calvin", "Tanya", "Victor", "Renee", "Curtis", "Monica", "Darren", "Alicia", "Raymond", "Yolanda", "Trevor", "Simone", "Andre", "Lorraine", "Keith", "Nadia", "Warren", "Carmen", "Glenn", "Tasha", "Ivan", "Paula" }
local LAST = { "Hale", "Doyle", "Mercer", "Ortiz", "Brandt", "Coles", "Whitlock", "Reyes", "Sutton", "Voss", "Pruitt", "Lang", "Maddox", "Kemp", "Dalton", "Quinn", "Barlow", "Novak", "Fields", "Strand" }
local JOBS = { "Truck driver", "Night nurse", "Realtor", "Bar manager", "Electrician", "Accountant", "Bus driver", "Line cook", "Security guard", "Dental tech", "Roofer", "Bank teller", "Paralegal", "Mechanic", "Teacher", "Dispatcher",
	"Plumber", "Pharmacist", "Welder", "Caterer", "Landlord", "Barber" }
local SITES = { "commonpost", "streetline", "localwire", "wallboard", "opencircle", "blockfeed" }


type Fact = { Words: { string }, Mine: { string }, Not: { string } }
local FACTS: { [string]: Fact } = {
	Pet = { Words = { "Duke", "Bella", "Rocky", "Luna", "Tank", "Ghost", "Diesel", "Shadow", "Rex", "Smokey" },
		Mine = { "Vet says %s is fine. $300 later", "Walked %s at 5am again", "Four years with %s today", "%s chewed through the couch" },
		Not = { "Neighbor's dog %s barked all night", "Watching my sister's cat %s this week", "Somebody lost a dog called %s" } },
	Born = { Words = { "1958", "1961", "1964", "1967", "1973", "1974", "1978", "1981", "1985", "1989", "1992" },
		Mine = { "Born in %s and I feel it today", "Born in %s, two blocks from here", "%s, the year I was born" },
		Not = { "This building went up in %s", "Found a coin from %s", "The last big flood was in %s" } },
	Lucky = { Words = { "11", "17", "23", "29", "36", "42", "48", "55", "64", "71", "77", "88", "93" },
		Mine = { "%s has always been my number", "I wore %s my whole career", "Got %s tattooed. It's my number" },
		Not = { "The %s bus never showed up", "%s emails before lunch", "Unit %s is still leaking" } },
	Team = { Words = { "Dockers", "Railmen", "Boilers", "Harriers", "Foundry", "Miners", "Sentinels", "Drifters", "Outlaws" },
		Mine = { "My %s season tickets came", "%s fan since I was six", "Drove five hours to see the %s" },
		Not = { "Never liked the %s", "My boss won't shut up about the %s" } },
	Street = { Words = { "Morrow", "Kirby", "Yarrow", "Alder", "Garnet", "Dexter", "Hollis", "Quarry", "Canal" },
		Mine = { "Grew up on %s St. I miss it", "Went by our old house on %s St", "%s St raised me" },
		Not = { "Water main burst on %s St", "Got a parking ticket on %s St", "%s St is closed until Monday" } },
	Car = { Words = { "Vexus", "Edan", "Haulmark", "Valla", "Kestrel" },
		Mine = { "Finally paid off my %s", "Put new tires on my %s", "My %s just hit 200,000 miles" },
		Not = { "Some %s cut me off today", "There's a %s blocking my driveway", "Rented a %s. Never again" } },
	School = { Words = { "Northgate", "Eastfield", "Ridgeway", "Lakeside", "Westbrook", "Fairmont", "Oakdale" },
		Mine = { "%s High reunion on Friday", "I still have my %s High jacket", "Drove past %s High. Good years" },
		Not = { "Our kids lost to %s High", "Traffic by %s High is awful" } },
}
local KINDS = { "Pet", "Born", "Lucky", "Team", "Street", "Car", "School" }
local CHATTER = { "Long week", "Coffee machine broke again", "Power's out on our block", "I need a new phone", "Anyone know a good plumber?", "Up since four", "Rent went up again", "Can't sleep", "Overtime again this weekend", "Gym was packed" }


local function Some<T>(list: { T }, count: number): { T }
	local from, some = table.clone(list), {}
	for i = 1, count do some[i] = table.remove(from, math.random(#from)) :: T end
	return some
end


function Login.Slot(slots: number, i: number): number
	return if slots == 2 then (i - 1) // 3 + 1 else (i - 1) % 3 + 1
end

local function Person(name: string, job: string): Person
	local count = math.random(2, 3)
	local slots = Some(KINDS, count)
	local tiles, right, posts = {}, {}, {}
	local words: { { string } } = {}
	for i, kind in slots do
		local fact = FACTS[kind]
		words[i] = Some(fact.Words, Login.Tiles / count)
		table.insert(posts, (string.format(fact.Mine[math.random(#fact.Mine)], words[i][1])))
	end
	for _, i in Some(if count == 2 then { 1, 2 } else { 1, 2, 3 }, Login.Posts - count) do
		if #posts == Login.Posts - 1 and math.random(3) == 1 then
			table.insert(posts, CHATTER[math.random(#CHATTER)])
		else
			local others = FACTS[slots[i]].Not
			table.insert(posts, (string.format(others[math.random(#others)], words[i][2])))
		end
	end
	for i, list in words do
		local mixed, n = Some(list, #list), 0
		for tile = 1, Login.Tiles do
			if Login.Slot(count, tile) ~= i then continue end
			n += 1
			tiles[tile] = mixed[n]
			if mixed[n] == list[1] then right[i] = tile end
		end
	end
	return { Name = name, Job = job, Posts = Some(posts, #posts), Slots = slots, Tiles = tiles, Right = right }
end



local function Traces(): { { number } }
	local list, safe = {}, 2
	local free = { 0, 0, 0 }
	for i = 1, Login.Traces do
		local last = safe
		repeat safe = math.random(Login.Lanes) until math.abs(safe - last) <= 1 and free[safe] < 2
		local lanes = {}
		for lane = 1, Login.Lanes do
			if lane ~= safe and (free[lane] >= 1 or math.random() < 0.7) then table.insert(lanes, lane) end
		end
		if #lanes == 0 then lanes[1] = safe % Login.Lanes + 1 end
		for lane = 1, Login.Lanes do free[lane] = if table.find(lanes, lane) then 0 else free[lane] + 1 end
		list[i] = lanes
	end
	return list
end


function Login.Make(with: any): any
	local count, people = Login.People, {}
	local first, last, jobs = Some(FIRST, count), Some(LAST, count), Some(JOBS, count)
	for i = 1, count do people[i] = Person(first[i] .. " " .. last[i], jobs[i]) end
	return { People = people, Traces = Traces(), Pace = math.random(94, 106) / 100, Site = SITES[math.random(#SITES)], Chair = if type(with) == "table" then with.Chair else nil }
end


function Login.At(puzzle: any, i: number): number
	return Login.First + puzzle.Pace * ((i - 1) * Login.Gap - (i - 1) * (i - 2) / 2 * Login.Quicker)
end

local function Whole(n: any, most: number): boolean return type(n) == "number" and n % 1 == 0 and n >= 1 and n <= most end


function Login.Pack(tiles: { number }): number
	local code = 0
	for i, tile in tiles do code += tile * 10 ^ (i - 1) end
	return code
end

local function Reads(person: Person, code: any): boolean?
	if not Whole(code, 10 ^ #person.Slots - 1) then return nil end
	local right = true
	for i in person.Slots do
		local tile = code // 10 ^ (i - 1) % 10
		if not Whole(tile, Login.Tiles) or Login.Slot(#person.Slots, tile) ~= i then return nil end
		if tile ~= person.Right[i] then right = false end
	end
	return right
end


function Login.Score(puzzle: any, answer: { any }): number?
	local who, tries, lanes = answer[1], answer[2], answer[3]
	if #answer ~= 3 or not Whole(who, Login.People) or type(tries) ~= "table" or type(lanes) ~= "table" then return nil end
	local count = #tries / 2
	if not Whole(count, Login.Tries) or #lanes > Login.Traces then return nil end
	local inside, last = false, 0
	for i = 1, count do
		local ms, right = tries[i * 2], Reads(puzzle.People[who], tries[i * 2 - 1])
		if right == nil or inside or not Whole(ms, Login.Limit * 1000) then return nil end
		if ms < (if i == 1 then Login.Page * 1000 else last + Login.Check * 1000 - 5) then return nil end
		inside, last = right, ms
	end
	local alarms = if inside then count - 1 else count
	for i = 1, #lanes do
		if not inside or not Whole(lanes[i], Login.Lanes) then return nil end
		if table.find(puzzle.Traces[i], lanes[i]) then alarms += 1 end
	end
	return if not inside or #lanes < Login.Traces or alarms >= Login.Alarms then 0 else 1 - alarms / Login.Alarms
end

function Login.Took(puzzle: any, answer: any): number
	local tries, lanes = answer[2], answer[3]
	local typed = tries[#tries] / 1000 + Login.Check
	return if #lanes > 0 then typed + Login.Enter + Login.At(puzzle, #lanes) else typed
end



function Login.Runs(share: number): (number, number)
	if share >= 0.95 then return 4, 3 end
	return if share >= 0.55 then 3 elseif share > 0 then 2 else 0, if share >= 0.55 then 2 else 1
end

return Login
