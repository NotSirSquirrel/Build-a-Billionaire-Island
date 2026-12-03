-- The one server entry point. Loads every system, runs init() on all of them,
-- then start() on all of them (two-phase so nothing starts half-wired).
local Systems = script.Systems

local loaded = {}
for _, child in Systems:GetChildren() do
	if child:IsA("ModuleScript") then
		loaded[child.Name] = require(child)
	end
end

for name, system in loaded do
	if typeof(system.init) == "function" then
		local ok, err = pcall(system.init)
		if not ok then
			warn(("[Server] %s.init failed: %s"):format(name, tostring(err)))
		end
	end
end

for _, system in loaded do
	if typeof(system.start) == "function" then
		task.spawn(system.start)
	end
end

print("[Build a Billionaire Island] server ready")
