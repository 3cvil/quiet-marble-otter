--!strict

local Sea = require(script.Parent.Deep.Plan)

return {
	Heaven = require(script.Parent.Plan) :: any,
	Sea = Sea :: any,
	Lake = Sea :: any,
	Zeus = require(script.Parent.Zeus.Plan) :: any,
}
