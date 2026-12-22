-- Liste et lecture des emotes.
-- Sources, dans l'ordre (aucun faux asset) :
--   1. ReplicatedStorage.Assets.Animations.Emotes : dossier d'objets Animation du projet (le nom de l'Animation = le libellé) ;
--   2. à défaut, les emotes natives de Roblox gérées par le script Animate du personnage (Humanoid:PlayEmote).
-- La roue affiche au maximum MAX_EMOTES emotes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MAX_EMOTES = 8

-- Emotes natives R15 (noms reconnus par Humanoid:PlayEmote avec le script Animate par défaut)
local DEFAULT_EMOTES = {
	{ Id = "wave", Label = "Salut" },
	{ Id = "point", Label = "Pointer" },
	{ Id = "cheer", Label = "Hourra" },
	{ Id = "laugh", Label = "Rire" },
	{ Id = "dance", Label = "Danse 1" },
	{ Id = "dance2", Label = "Danse 2" },
	{ Id = "dance3", Label = "Danse 3" },
}

local EmoteController = {}
EmoteController.__index = EmoteController

function EmoteController.new(scope, player: Player)
	local self = setmetatable({}, EmoteController)
	self.Player = player
	self.List = scope:Value({}) -- { {Id, Label, Animation?} }
	self.Track = nil :: AnimationTrack?
	self.MoveConnection = nil :: RBXScriptConnection?

	table.insert(scope, function()
		self:Stop()
	end)

	self:Refresh()
	return self
end

-- Relit les emotes disponibles (appelé à l'ouverture de la roue)
function EmoteController:Refresh()
	local list = {}

	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local animations = assets and assets:FindFirstChild("Animations")
	local folder = animations and animations:FindFirstChild("Emotes")
	if folder then
		for _, child in ipairs(folder:GetChildren()) do
			if child:IsA("Animation") and #list < MAX_EMOTES then
				table.insert(list, { Id = child.Name, Label = child.Name, Animation = child })
			end
		end
		table.sort(list, function(a, b)
			return a.Label < b.Label
		end)
	end

	if #list == 0 then
		for _, emote in ipairs(DEFAULT_EMOTES) do
			if #list < MAX_EMOTES then
				table.insert(list, { Id = emote.Id, Label = emote.Label })
			end
		end
	end

	self.List:set(list)
end

function EmoteController:Stop()
	if self.MoveConnection then
		self.MoveConnection:Disconnect()
		self.MoveConnection = nil
	end
	local track = self.Track
	self.Track = nil
	if track then
		track:Stop(0.2)
	end
end

-- Un emote ne se lance pas en plein combat, pendant un stun ni en portant un coffre
function EmoteController:CanPlay(): boolean
	local character = self.Player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 then
		return false
	end
	if self.Player:GetAttribute("CarryingChest") == true or character:GetAttribute("Stunned") then
		return false
	end
	local status = character:GetAttribute("Status")
	return status == nil or status == "Ready"
end

function EmoteController:Play(emote): boolean
	if not self:CanPlay() then
		return false
	end
	local humanoid = (self.Player.Character :: Model):FindFirstChildOfClass("Humanoid") :: Humanoid

	self:Stop()

	if emote.Animation then
		local animator = humanoid:FindFirstChildOfClass("Animator")
		if not animator then
			return false
		end
		local track = animator:LoadAnimation(emote.Animation)
		track.Priority = Enum.AnimationPriority.Action
		track.Looped = false
		self.Track = track
		track.Stopped:Once(function()
			if self.Track == track then
				self.Track = nil
				if self.MoveConnection then
					self.MoveConnection:Disconnect()
					self.MoveConnection = nil
				end
			end
		end)
		-- l'emote s'interrompt dès que le joueur se déplace
		self.MoveConnection = humanoid.Running:Connect(function(speed: number)
			if speed > 0.5 then
				self:Stop()
			end
		end)
		track:Play(0.2)
		return true
	end

	local ok, played = pcall(function()
		return humanoid:PlayEmote(emote.Id)
	end)
	return ok and played == true
end

return EmoteController
