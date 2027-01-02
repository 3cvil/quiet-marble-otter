--!strict

local At = require(script.Parent.Plan).At
local Plan = require(script.Parent.Plan)

return {
	{ Id = 9112777364, At = At.Still, To = At.Hush, Volume = 1.4, In = 2.5, Out = 0.15, Speed = 0.8 },
	{ Id = 9114246318, At = At.Static, To = At.Static + 2.2, Volume = 1.2, In = 0.2, Out = 0.4, Near = true, Skip = 0.72 },
	{ Id = 9120018411, At = At.Wind, To = At.Strike, Volume = 5, In = 1, Out = 0.6, Skip = 4 },
	{ Id = 9114249288, At = At.Lift, To = At.Lift + 1.4, Volume = 1.6, In = 0.1, Out = 0.3, Near = true },
	{ Id = 1837083405, At = At.Lift, To = At.Hush, Volume = 1.8, In = 0.8, Out = 0.08, Skip = 9.2 },
	{ Id = 9114246318, At = At.Eye, To = At.Hush, Volume = 2, In = 0.2, Out = 0.1, Near = true, Skip = 0.72, Speed = 1.15 },
	{ Id = 9114628620, At = At.God, To = At.God + 1.1, Volume = 2.4, In = 0.15, Out = 0.2, Speed = 0.4 },

	{ Id = 1837830050, At = At.Strike, To = At.Strike + 3, Volume = 2.6, In = 0, Out = 1 },
	{ Id = 9120021540, At = At.Strike, To = At.Strike + 7, Volume = 4.5, In = 0, Out = 3, Skip = 0.1 },
	{ Id = 9126099928, At = At.Strike, To = At.Strike + 4.5, Volume = 5, In = 0, Out = 1.5, Skip = 0.62 },
	{ Id = 9114249288, At = At.Strike + 0.25, To = At.Strike + 1.9, Volume = 3, In = 0, Out = 0.4, Near = true, Speed = 0.9 },
	{ Id = 9120021539, At = Plan.StrikeAt(2) + 0.8, To = Plan.Length, Volume = 2.6, In = 0, Out = 3, Skip = 0.25 },
	{ Id = 9119380785, At = At.Stand - 0.4, To = At.Gone + 0.6, Volume = 8, In = 0.3, Out = 0.8, Near = true, Skip = 1.5 },
	{ Id = 9118693443, At = At.Crumble + 0.1, To = At.Crumble + 2.6, Volume = 1.2, In = 0, Out = 0.8, Near = true, Skip = 0.65, Speed = 0.85 },
	{ Id = 9120018411, At = At.Gone, To = Plan.Length, Volume = 4, In = 1, Out = 1.6, Skip = 30 },
}
