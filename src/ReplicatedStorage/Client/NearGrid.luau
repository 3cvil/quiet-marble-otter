--!strict

local NearGrid = {}
NearGrid.__index = NearGrid

local WIDE = 4096

function NearGrid.new(cell: number)
	return setmetatable({ Cell = cell, Cells = {} :: { [number]: { [Instance]: boolean } }, Where = {} :: { [Instance]: number }, At = nil :: number?, List = {} :: { Instance } }, NearGrid)
end

export type NearGrid = typeof(NearGrid.new(1))

local function Key(grid: NearGrid, at: Vector3): number
	return at.X // grid.Cell * WIDE + at.Z // grid.Cell
end

function NearGrid.Put(self: NearGrid, thing: Instance, at: Vector3)
	self:Take(thing)
	local key = Key(self, at)
	local cell = self.Cells[key]
	if not cell then
		cell = {}
		self.Cells[key] = cell
	end
	cell[thing] = true
	self.Where[thing] = key
	self.At = nil
end

function NearGrid.Take(self: NearGrid, thing: Instance)
	local key = self.Where[thing]
	if not key then return end
	self.Where[thing] = nil
	self.Cells[key][thing] = nil
	if not next(self.Cells[key]) then self.Cells[key] = nil end
	self.At = nil
end


function NearGrid.Near(self: NearGrid, at: Vector3): ({ Instance }, boolean)
	local key = Key(self, at)
	if self.At == key then return self.List, false end
	local list = {}
	for x = -1, 1 do
		for z = -1, 1 do
			local cell = self.Cells[key + x * WIDE + z]
			if cell then
				for thing in cell do table.insert(list, thing) end
			end
		end
	end
	self.At, self.List = key, list
	return list, true
end

return NearGrid
