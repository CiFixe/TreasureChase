local ServerScriptService = game:GetService("ServerScriptService")
local DataManager = require(ServerScriptService.Data.DataManager)



return function (Context, Player : Player, Item, Ammount)
	local Give
	local s, r = pcall(function()
		Give = DataManager.RemoveItem(Player, Item, Ammount, true)
	end)
	print(s)
	print(r)

	return Give
end