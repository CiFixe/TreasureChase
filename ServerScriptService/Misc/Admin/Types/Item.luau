-- Une exemple de type
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local WeaponInfo = require(ReplicatedStorage.Lists.WeaponInfo)
local NewItemList = {}

for _, v in pairs(WeaponInfo) do
	table.insert(NewItemList, v.Name)
end

return function (registry)
	registry:RegisterType("item", registry.Cmdr.Util.MakeEnumType("item", NewItemList))
end
