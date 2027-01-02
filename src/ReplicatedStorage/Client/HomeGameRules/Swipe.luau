--!strict



local Swipe = {
	Title = "Swipe as fast as the lights", Say = { Type = "Type the numbers" }, Limit = 25, Least = 3,
	Pace = { 450, 1050 },
	Off = 0.3,
	Long = 4,
	None = 10,
	Looks = 5,
}

function Swipe.Make(): any
	local code = {}
	for i = 1, Swipe.Long do

		repeat code[i] = math.random(0, 9) until code[i] ~= code[i - 1]
	end
	return { Pace = math.random(Swipe.Pace[1], Swipe.Pace[2]), Way = if math.random(2) == 1 then 1 else -1, Code = code, Look = math.random(Swipe.Looks) }
end


function Swipe.Pull(puzzle: any, took: number): number
	local off = took / puzzle.Pace - 1
	return if math.abs(off) <= Swipe.Off then 0 else off
end

function Swipe.Score(puzzle: any, answer: { any }): number?
	if #answer ~= Swipe.Long + 1 then return nil end
	for i = 1, #answer do
		local n = answer[i]
		if type(n) ~= "number" or n % 1 ~= 0 or not (n >= 0 and n <= (if i == 1 then Swipe.Limit * 1000 else Swipe.None)) then return nil end
	end
	if Swipe.Pull(puzzle, answer[1]) ~= 0 then return 0 end
	for i, number in puzzle.Code do if answer[i + 1] ~= number then return 0 end end
	return 1
end

return Swipe
