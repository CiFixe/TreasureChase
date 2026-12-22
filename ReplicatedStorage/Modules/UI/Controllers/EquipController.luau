-- Actions d'équipement du joueur.
--  * Armes : demande au SERVEUR (EquipService) qui vérifie la possession et applique la règle « une seule arme ».
--  * Autres objets (outils de construction...) : Humanoid:EquipTool côté client, comme le Backpack natif.
-- L'interface ne change jamais d'état « équipé » toute seule : elle suit ce qui est répliqué (ToolsState).

local peek = require(game:GetService("ReplicatedStorage").Modules.Fusion).peek

local COOLDOWN = 0.12 -- évite les doubles taps

local EquipController = {}
EquipController.__index = EquipController

-- equipRemote : RemoteEvent (peut être nil si le serveur ne l'a pas créé : l'UI reste utilisable en lecture)
function EquipController.new(player: Player, tools, equipRemote: RemoteEvent?)
	local self = setmetatable({}, EquipController)
	self.Player = player
	self.Tools = tools
	self.Remote = equipRemote
	self.LastAction = 0
	return self
end

function EquipController:_ready(): boolean
	local now = os.clock()
	if now - self.LastAction < COOLDOWN then
		return false
	end
	self.LastAction = now
	return true
end

function EquipController:_humanoid(): Humanoid?
	local character = self.Player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 then
		return humanoid
	end
	return nil
end

-- Équipe l'arme `name`, ou la déséquipe si elle est déjà en main
function EquipController:ToggleWeapon(name: string)
	if not self:_ready() then
		return
	end
	if not self.Remote then
		warn("[UI] Remote d'équipement introuvable : impossible d'équiper l'arme")
		return
	end
	if peek(self.Tools.EquippedWeaponName) == name then
		self.Remote:FireServer("")
	else
		self.Remote:FireServer(name)
	end
end

-- Équipe / déséquipe un objet non-arme (le Humanoid déséquipe l'outil précédent, arme comprise)
function EquipController:ToggleTool(tool: Tool)
	if not self:_ready() then
		return
	end
	local humanoid = self:_humanoid()
	if not humanoid then
		return
	end
	if tool.Parent == self.Player.Character then
		humanoid:UnequipTools()
	else
		humanoid:EquipTool(tool)
	end
end

return EquipController
