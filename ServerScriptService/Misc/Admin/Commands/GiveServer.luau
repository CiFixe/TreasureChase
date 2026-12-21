local ServerScriptService = game:GetService("ServerScriptService")
local DataManager = require(ServerScriptService.Data.DataManager)



return function (Context, Player : Player, Item, Ammount)
	local added, Give = DataManager.AddWeapon(Player, Item, Ammount)
	if not added then
		return Give
	end
	for i = 1, Ammount do
		local weapon = game.ReplicatedStorage.Assets.Tools:FindFirstChild(Item):Clone()
		weapon:SetAttribute("PersistentInventoryWeapon", true)
		weapon.Parent = Player.Backpack
		task.wait(0.1)
	end
	return Give
end