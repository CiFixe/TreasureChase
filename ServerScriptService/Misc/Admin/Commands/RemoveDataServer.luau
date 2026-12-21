local ServerScriptService = game:GetService("ServerScriptService")
local DataManager = require(ServerScriptService.Data.DataManager)



return function (Context, Player : Player)
	local succes, reponse = pcall(function()
		DataManager.RemoveData(Player)
	end)
	if succes then
		return string.format("%s's data has been successfully removed", Player.Name)
	else 
		return "An error occurred while removing data"
	end
end
