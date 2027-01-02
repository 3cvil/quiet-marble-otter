

local InviteRewards = {}

InviteRewards.MINUTES = 20
InviteRewards.CASH = 1800
InviteRewards.DOUBLE = 10

InviteRewards.Steps = {
	{ Friends = 1, Name = "Mint paint" },
	{ Friends = 3, Name = "Gold paint" },
	{ Friends = 10, Name = "Gold glow + title" },
}
InviteRewards.TITLE, InviteRewards.TITLE_AT = "Connected", 10


function InviteRewards.Step(friends: number): number
	local reached = 0
	for _, step in InviteRewards.Steps do
		if friends >= step.Friends then reached = step.Friends end
	end
	return reached
end

return InviteRewards
