--!strict

local Plan = require(script.Parent.Plan)
local At = Plan.At

local cues: { any } = {
	{ Id = 9126190860, At = At.Seep, To = At.Fingers, Volume = 2.4, In = 0.1, Out = 1, Near = true, Skip = 0.4 },
	{ Id = 9120548576, At = 1.5, To = 3.5, Volume = 1.6, In = 0.2, Out = 0.5, Near = true, Speed = 0.8 },
	{ Id = 9112795571, At = 1.2, To = At.Burst, Volume = 2, In = 3, Out = 0.6, Speed = 0.85 },
	{ Id = 9120548576, At = 3.6, To = 6, Volume = 2, In = 0.2, Out = 0.5, Near = true, Speed = 0.62 },
	{ Id = 9114628620, At = At.Horn, To = At.Horn + 5.6, Volume = 3.4, In = 0.7, Out = 1.6, Speed = 0.34 },
	{ Id = 9120674127, At = At.Fingers - 0.3, To = At.Close, Volume = 1.8, In = 0.3, Out = 0.6, Near = true, Skip = 0.3, Speed = 0.8 },
	{ Id = 9120589559, At = At.Fingers + 0.2, To = At.Fingers + 3, Volume = 2, In = 0, Out = 0.8, Near = true, Skip = 0.25, Speed = 0.8 },

	{ Id = 1837830050, At = At.Close - 0.02, To = At.Close + 2, Volume = 1.6, In = 0, Out = 0.8 },
	{ Id = 9120589380, At = At.Pull + 0.2, To = At.Pull + 3.6, Volume = 2.6, In = 0, Out = 1.2, Near = true, Speed = 0.85 },
	{ Id = 9112795571, At = At.Swell - 0.3, To = At.Burst, Volume = 3, In = 0.6, Out = 0.1, Speed = 0.6, Near = "Water" },
	{ Id = 9120557866, At = At.Burst - 0.3, To = At.Burst + 6, Volume = 3.6, In = 0, Out = 2.5, Near = "Water", Skip = 1.7 },
	{ Id = 1837830050, At = At.Burst, To = At.Burst + 2.4, Volume = 2, In = 0, Out = 1, Speed = 0.8 },
	{ Id = 9114628620, At = 11.9, To = 14.4, Volume = 3, In = 0.1, Out = 0.6, Speed = 0.5 },
	{ Id = 9120558177, At = At.Second - 0.1, To = At.Second + 5, Volume = 2.2, In = 0.1, Out = 2, Near = "Water", Skip = 0.85 },
	{ Id = 9120610532, At = At.Burst + 1.5, To = At.Swirl, Volume = 1.6, In = 1, Out = 2, Near = "Water" },
	{ Id = 9120611452, At = 19, To = At.Down, Volume = 1.6, In = 0.4, Out = 1.2, Near = "Water" },
	{ Id = 9113604121, At = At.Hold + 0.2, To = At.Gasp, Volume = 2.6, In = 0.2, Out = 0.3, Near = "Water", Skip = 4 },
	{ Id = 9112795571, At = At.Hold, To = At.Gasp, Volume = 1.8, In = 0.3, Out = 0.1, Speed = 0.5 },
	{ Id = 9125572110, At = At.Gasp + 0.05, To = At.Gasp + 1.6, Volume = 3.4, In = 0, Out = 0.3, Near = "Water", Skip = 0.4 },
	{ Id = 9120673937, At = At.Swirl - 0.2, To = At.Swirl + 5.6, Volume = 2.6, In = 0.5, Out = 1.8, Near = "Water", Skip = 0.3 },
	{ Id = 9113604121, At = 26.2, To = At.Still, Volume = 2, In = 0.6, Out = 0.5, Near = "Water", Skip = 7 },
	{ Id = 9114628620, At = 26.6, To = 29.6, Volume = 2, In = 0.8, Out = 1.4, Speed = 0.3 },
}
for i, at in Plan.Slams do
	table.insert(cues, { Id = 9120589380, At = at - 0.02, To = at + 4, Volume = 3 + 0.4 * i, In = 0, Out = 1.6, Near = "Water", Speed = 0.86 - 0.06 * i })
	table.insert(cues, { Id = 1837830050, At = at, To = at + 1.6, Volume = 1.3 + 0.3 * i, In = 0, Out = 0.8, Speed = 1.05 - 0.1 * i })
	if i < 3 then table.insert(cues, { Id = 9120611160, At = at + 0.7, To = at + 2, Volume = 2.2, In = 0, Out = 0.6, Near = "Water", Speed = 1.1 }) end
end
table.insert(cues, { Id = 9120589559, At = At.Down - 0.05, To = At.Down + 4, Volume = 2.8, In = 0, Out = 1.6, Near = "Water", Skip = 0.25, Speed = 0.7 })

return cues :: { any }
