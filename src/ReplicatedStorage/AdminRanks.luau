





local AdminRanks = {}

AdminRanks.GROUP_ID = 2


AdminRanks.OWNER_ID = 1


AdminRanks.Levels = {
	Owner = 7,
	["Head Admin"] = 6,
	Admin = 5,
	Developer = 4,
	Moderator = 3,
	["Trial Moderator"] = 2,
	["Community Member"] = 1,
}
AdminRanks.Order = { "Owner", "Head Admin", "Admin", "Developer", "Moderator", "Trial Moderator", "Community Member" }


local ROLES = {
	headadministrator = "Head Admin",
	administrator = "Admin",
	seniormoderator = "Moderator",
	juniormoderator = "Trial Moderator",
}

local BY_NUMBER = { { 255, "Owner" }, { 254, "Admin" }, { 100, "Developer" } }


AdminRanks.STAFF = 2


AdminRanks.MENU = 1

AdminRanks.RAPID_FIRE = 3
AdminRanks.FAST_RELOAD = 0.15


AdminRanks.ReportReasons = { "Exploiting", "Harassment", "Spawn killing", "Scamming", "Bug abuse", "Other" }


local function Plain(name: string): string
	return (string.lower(name):gsub("[%s_%-]", ""))
end

function AdminRanks.LevelOf(roleName: string?, rank: number?): number
	local typed = Plain(roleName or "")
	if ROLES[typed] then return AdminRanks.Levels[ROLES[typed]] end
	for name, level in AdminRanks.Levels do
		if Plain(name) == typed then return level end
	end
	for _, pair in BY_NUMBER do
		if (rank or 0) >= pair[1] then return AdminRanks.Levels[pair[2]] end
	end
	return 0
end

function AdminRanks.NameOf(level: number): string?
	for name, l in AdminRanks.Levels do
		if l == level then return name end
	end
	return nil
end

return AdminRanks
