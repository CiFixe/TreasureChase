local InformationModules = {}

for i,v in ipairs(script:GetDescendants()) do
	if v:IsA("ModuleScript") then
		InformationModules[v.Name] = require(v)
	end
end

return InformationModules