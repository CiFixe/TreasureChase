local ServerScriptService = game:GetService("ServerScriptService")
local ShapecastHitbox = require(ServerScriptService.Modules.ShapecastHitbox)


return function (Context, State)
	print(State)
	if State == "visible" then
		ShapecastHitbox.Settings.Debug_Visible = true
		return "Raycast Visibility is set to".. State
	else
		ShapecastHitbox.Settings.Debug_Visible = false
		return "Raycast Visibility is set to".. State
	end
end


