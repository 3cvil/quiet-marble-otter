--!strict






local Freefall = {}

local GRAVITY = 42
Freefall.Terminal = { Flat = 110, Level = 145, Dive = 185 }
local ALONG = { Flat = -26, Level = 0, Dive = 56 }
local SLIDE = 42
local FALL_ANSWERS = 5

local GLIDE_DOWN = { Slow = 14, Level = 18, Fast = 23 }
local GLIDE_ALONG = { Slow = -12, Level = 0, Fast = 34 }
local GLIDE_SLIDE = 28
local GLIDE_ANSWERS = 1.7

Freefall.OPENS = 0.8
Freefall.LATE = 3.2

local function Between(back: number, none: number, on: number, ahead: number): number
	return if ahead >= 0 then none + (on - none) * ahead else none + (back - none) * -ahead
end


function Freefall.Fall(down: number, along: number, across: number, ahead: number, aside: number, dt: number): (number, number, number)
	local most = Between(Freefall.Terminal.Flat, Freefall.Terminal.Level, Freefall.Terminal.Dive, ahead)
	local pull = GRAVITY * (1 - (down / most) * math.abs(down / most))
	local follow = 1 - math.exp(-dt * FALL_ANSWERS)
	return down + pull * dt, along + (Between(ALONG.Flat, ALONG.Level, ALONG.Dive, ahead) - along) * follow, across + (aside * SLIDE - across) * follow
end

function Freefall.Glide(down: number, along: number, across: number, ahead: number, aside: number, dt: number): (number, number, number)
	local follow = 1 - math.exp(-dt * GLIDE_ANSWERS)
	return down + (Between(GLIDE_DOWN.Slow, GLIDE_DOWN.Level, GLIDE_DOWN.Fast, ahead) - down) * follow,
		along + (Between(GLIDE_ALONG.Slow, GLIDE_ALONG.Level, GLIDE_ALONG.Fast, ahead) - along) * follow, across + (aside * GLIDE_SLIDE - across) * follow
end

return Freefall
