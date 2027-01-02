--!strict



















local HomeGames = {}

export type Puzzle = { Kind: string, [string]: any }
export type Rules = { Limit: number, Least: number, Make: (any) -> any, Score: (any, { any }) -> number?, Title: string?, Took: ((any, any) -> number)? }

local Folder = script.Parent:WaitForChild("HomeGameRules")

function HomeGames.Rules(kind: string): Rules
	return (require :: any)(Folder:WaitForChild(kind))
end

function HomeGames.Make(kind: string, with: any): Puzzle
	local puzzle = HomeGames.Rules(kind).Make(with)
	puzzle.Kind = kind
	return puzzle
end


function HomeGames.Score(puzzle: Puzzle, answer: any): number?
	return if type(answer) == "table" then HomeGames.Rules(puzzle.Kind).Score(puzzle, answer) else nil
end

return HomeGames
