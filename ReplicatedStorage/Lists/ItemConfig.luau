local ItemConfig = {}

-- Placez les Models dans ReplicatedStorage.Modules.BuildSystem.Templates.

ItemConfig.Items = {}

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Modules = ReplicatedStorage:WaitForChild("Modules")
local BuildSystem = Modules:WaitForChild("BuildSystem")
local Templates = BuildSystem:WaitForChild("Templates")

-- AUTO-ENREGISTREMENT : les Models de ReplicatedStorage.Modules.BuildSystem.Templates deviennent des items.
-- Le nom du Model devient l'id ET le nom de l'item. Aucune modif de ce fichier requise.
local templates = ReplicatedStorage.Assets.Chests
if not templates then
	error("BuildSystem.Templates folder is missing")
end


for _, model in ipairs(templates:GetChildren()) do
	if model:IsA("Model") then
		table.insert(ItemConfig.Items, {
			id = model.Name,
			name = model.Name,
			color = Color3.fromRGB(200, 200, 200),
			template = model.Name,
			chestOnly = model:GetAttribute("ChestOnly") == true,
			chestType = model:GetAttribute("ChestType"),
		})
	end
end

function ItemConfig.get(id)
	for _, item in ipairs(ItemConfig.Items) do
		if item.id == id then
			return item
		end
	end
	return nil
end

return ItemConfig
