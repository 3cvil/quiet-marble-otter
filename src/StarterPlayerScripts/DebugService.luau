local DebugService = {}

local isDebugEnabled = true
local isAdvancedDebugEnabled = false

function DebugService:Debug(...)
	if isDebugEnabled then
		warn("Client | ", ...)

	end
end

function DebugService:AdvancedDebug(...)
	if isAdvancedDebugEnabled then
		print("Client | ", ...)

	end
end

return DebugService