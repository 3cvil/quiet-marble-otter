

local fs = require("@lune/fs")

local PLAIN = "({} :: any)"
local files = table.clone(fs)
function files.readFile(path: string): string
	local source = fs.readFile(path)
	if string.sub(path, -5) ~= ".luau" then return source end
	return (string.gsub(source, 'require%(game:GetService%("ReplicatedStorage"%)[%w%.:%("%)]-Kept"?%)*%.New%(%)', PLAIN))
end
return files
