--// Roblox Services
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Debris = game:GetService("Debris")

--// Module Requirements
local ShapecastHitbox = require(ServerScriptService.Modules.ShapecastHitbox)
local StunHandler = require(ServerScriptService.Modules.StunHandlerV2)
local InfoHandler = require(ReplicatedStorage.Modules.InfoHandler)

--Info
local WeaponInfo = InfoHandler.Weapons

--// Primary Variables
local EventsFolder = ReplicatedStorage.Events
local AnimeFolder = ReplicatedStorage.Assets.Animations.Combat
local CombatSoundFolder = ReplicatedStorage.Assets.Sound:FindFirstChild("Combat")


--// Secondary Variables
local MaxCombo = 4
local MaxBlockDurability = 25
local BlockDurabilityRegenDelay = 2
local BlockDurabilityRegenPerSecond = 5
local BlockBreakStunDuration = 1.5
local BlockRegenInterval = 0.1

--// Remotes
local CombatEvent = EventsFolder.RemoteEvents.CombatEvent
local BehaviourReport = EventsFolder.BindableEvent.BehaviourReport


--// Setting Variables

--// Table Variables



local Atributes = {
	{"Combo", 1}, -- Max 4
	{"Status", "Ready"},
	{"MaxBlockDurability", MaxBlockDurability},
	{"BlockDurability", MaxBlockDurability},
}




local Functions = {}
local BlockTracks = {} -- Garde l'animation de block de chaque joueur pour pouvoir l'arrêter
local ActiveAttackTracks = {}
local BlockRegenTokens = {}

local function PlayComboSound(Character : Model, WeaponType : string, Combo : number)
	local WeaponSounds = CombatSoundFolder and CombatSoundFolder:FindFirstChild(WeaponType)
	local SoundTemplate = WeaponSounds and WeaponSounds:FindFirstChild(tostring(Combo))
	local Root = Character:FindFirstChild("HumanoidRootPart")
	if not SoundTemplate or not SoundTemplate:IsA("Sound") or not Root then return end

	local Sound = SoundTemplate:Clone()
	Sound.Parent = Root
	Sound:Play()
	Debris:AddItem(Sound, math.max(Sound.TimeLength, 1) + 1)
end

local function ReportInvalidCombatRequest(Player : Player, Reason : string)
	BehaviourReport:Fire(Player, {
		Code = 1,
		Weight = {4, 5},
		RealReason = Reason,
		DisplayMessage = "Use of cheating",
	})
end

--// -------------------------------------------------------

--// Local Functions
local function AddAttributes(Character : Model) --Ajoute les attributs de base au personnage
	for _, Atribute in pairs(Atributes) do
		Character:SetAttribute(Atribute[1], Atribute[2])
		if Atribute[3] then
			Atribute[3]()
		end
	end
end

local function SetAttribute(Character : Model, Attribute, Value) --Définit les attribut du joueur
	Character:SetAttribute(Attribute, Value)
end

local function SetCombo(Character) -- Définit system de combot
	local Combo = Character:GetAttribute("Combo") or 1

	if Combo < MaxCombo then
		Character:SetAttribute("Combo",  Combo+1)
		return false
	else
		Character:SetAttribute("Combo",  1)
		return true
	end
end

local function GetPlayerFromHit(Hit) -- savoir si le hit fais partis du joueur (Chat gpt)
	if not Hit or not Hit.Parent then
		return nil
	end

	local Character = Hit:FindFirstAncestorWhichIsA("Model")
	while Character do
		if Character:FindFirstChildOfClass("Humanoid") then
			return Character
		end
		Character = Character.Parent and Character.Parent:FindFirstAncestorWhichIsA("Model")
	end

	return nil
end

local function ComboReset(Character, Oldcombo, PlayerWeaponInfo)
	task.delay(PlayerWeaponInfo.Cooldowns.ResetCooldown, function()
		local Combo = Character:GetAttribute("Combo")

		if Oldcombo == 4 then return end

		if Combo-1 == Oldcombo and Character:GetAttribute("Status") ~= "Attacking" then
			Character:SetAttribute("Combo", 1)
		end
	end)
end

local function StartBlockDurabilityRegen(Character : Model, Humanoid : Humanoid)
	local token = (BlockRegenTokens[Character] or 0) + 1
	BlockRegenTokens[Character] = token

	task.delay(BlockDurabilityRegenDelay, function()
		while Character.Parent and Humanoid.Health > 0 and BlockRegenTokens[Character] == token do
			local maxDurability = Character:GetAttribute("MaxBlockDurability") or MaxBlockDurability
			local durability = math.clamp(Character:GetAttribute("BlockDurability") or 0, 0, maxDurability)

			if durability >= maxDurability then
				Character:SetAttribute("BlockDurability", maxDurability)
				break
			end

			if Character:GetAttribute("Status") ~= "Block" then
				Character:SetAttribute(
					"BlockDurability",
					math.min(maxDurability, durability + BlockDurabilityRegenPerSecond * BlockRegenInterval)
				)
			end

			task.wait(BlockRegenInterval)
		end

		if BlockRegenTokens[Character] == token then
			BlockRegenTokens[Character] = nil
		end
	end)
end

local function StopBlock(Character : Model, Humanoid : Humanoid)
	local Track = BlockTracks[Character]
	if Track then
		Track:Stop()
		BlockTracks[Character] = nil
	end

	Character:SetAttribute("Status", "Ready")
	Humanoid.WalkSpeed = 16
end



--Global Function

function Functions.Attack(Player : Player, Params)
	local Character = Player.Character
	if not Character or Player:GetAttribute("CarryingChest") == true then return end
	if typeof(Params) ~= "table" or typeof(Params.Type) ~= "string" then
		ReportInvalidCombatRequest(Player, "Invalid attack parameters")
		return
	end

	local WeaponType = Params.Type
	local Humanoid = Character:FindFirstChildOfClass("Humanoid")
	local Root = Character:FindFirstChild("HumanoidRootPart")
	local Animator = Humanoid and Humanoid:FindFirstChildOfClass("Animator")
	local Animations = AnimeFolder:FindFirstChild(WeaponType)
	local PlayerWeaponInfo = WeaponInfo[WeaponType]
	local Weapon = Character:FindFirstChild(WeaponType)
	local Combo = Character:GetAttribute("Combo") or 1
	local Status = Character:GetAttribute("Status")
	local TargetsHit = {}
	
	local function Dammage(RaycastResult)
		local Hit = RaycastResult.Instance
		if not Hit then return end
	
		local HitPlayer = GetPlayerFromHit(Hit)
		if not HitPlayer then return end -- Si Aucun Joueur Trouvé
		if HitPlayer == Character then return end -- Si c’est le même joueur que le propriétaire, on ignore
	
	
		-- Exemple : infliger des dégâts
		local TargetCharacter = HitPlayer
		if table.find(TargetsHit, TargetCharacter) then
			return
		end
		table.insert(TargetsHit, TargetCharacter)
		
		

		if TargetCharacter then
			
			local TargetHumanoid = TargetCharacter:FindFirstChildOfClass("Humanoid")
			if TargetHumanoid then
				local Dammages = PlayerWeaponInfo.Dammages

				if TargetCharacter:GetAttribute("Status") == "Block" then
					local maxDurability = TargetCharacter:GetAttribute("MaxBlockDurability") or MaxBlockDurability
					local durability = TargetCharacter:GetAttribute("BlockDurability")
					if typeof(durability) ~= "number" then
						durability = maxDurability
						TargetCharacter:SetAttribute("MaxBlockDurability", maxDurability)
					end

					durability = math.max(0, durability - Dammages)
					TargetCharacter:SetAttribute("BlockDurability", durability)
					StartBlockDurabilityRegen(TargetCharacter, TargetHumanoid)

					if durability <= 0 then
						StopBlock(TargetCharacter, TargetHumanoid)
						StunHandler.Stun(TargetHumanoid, BlockBreakStunDuration)
					end

					return
				end

				TargetHumanoid:TakeDamage(Dammages) -- Inflige les dégats
				
				-- On stun l'ennemi quand il est frappé
				StunHandler.Stun(TargetHumanoid, 0.4)
				
				-- Lors du dernier M1, on repousse l'ennemi
				if Combo == MaxCombo then
					local AttackerRoot = Character:FindFirstChild("HumanoidRootPart")
					local TargetRoot = TargetCharacter:FindFirstChild("HumanoidRootPart")
					
					if AttackerRoot and TargetRoot then
						local Direction = (TargetRoot.Position - AttackerRoot.Position).Unit
						
						local Knockback = Instance.new("BodyVelocity")
						Knockback.MaxForce = Vector3.new(1, 1, 1) * math.huge
						Knockback.Velocity = Direction * 50 + Vector3.new(0, 25, 0)
						Knockback.Parent = TargetRoot
						
						Debris:AddItem(Knockback, 0.2)
					end
				end
			end
		end
	end
	
	if Status ~= "Ready" or Character:GetAttribute("Stunned") then return end

	local SegmentModule = Weapon and Weapon:FindFirstChild("Segments")
	local ComboAnimation = Animations and Animations:FindFirstChild(tostring(Combo))
	if not PlayerWeaponInfo or not PlayerWeaponInfo.Cooldowns or typeof(PlayerWeaponInfo.Cooldowns.ResetCooldown) ~= "number"
		or not Humanoid or Humanoid.Health <= 0 or not Root or not Animator
		or not Weapon or not Weapon:IsA("Tool") or not SegmentModule or not SegmentModule:IsA("ModuleScript")
		or not Animations or not ComboAnimation then
		ReportInvalidCombatRequest(Player, "Invalid combat weapon or attack parameters")
		return
	end

	local Segments = require(SegmentModule)
	local HitboxParams = RaycastParams.new()
	HitboxParams.FilterType = Enum.RaycastFilterType.Exclude
	HitboxParams.FilterDescendantsInstances = {Character}
	local Hitbox = ShapecastHitbox.new(Root, HitboxParams)
	Hitbox:BeforeStart(function()
		table.clear(TargetsHit)
	end):OnHit(Dammage)
	
	
	local AttackSegments = Segments(Character)
	for _, Segment in ipairs(AttackSegments) do
		Hitbox:AddSegment(Segment)
	end
	
	
	
	--L'attaque démare ici
	SetAttribute(Character, "Status", "Attacking")
	PlayComboSound(Character, WeaponType, Combo)
	
	-- Charge l'animation et la joue
	local Animation : Animation = Animator:LoadAnimation(ComboAnimation)
	ActiveAttackTracks[Character] = Animation

	
	local MarkerConnection = Animation:GetMarkerReachedSignal("Hitbox"):Connect(function(Value)
		ComboReset(Character, Combo, PlayerWeaponInfo)
		if Value == "true" then
			Hitbox:HitStart()	
		elseif Value == "false" then
			Hitbox:HitStop()
		end
	end)
	
	Animation.Stopped:Connect(function()
		if ActiveAttackTracks[Character] == Animation then
			ActiveAttackTracks[Character] = nil
		end
		MarkerConnection:Disconnect()
		Hitbox:HitStop()
		Hitbox:Destroy()
		for _, Segment in ipairs(AttackSegments) do
			Segment:Destroy()
		end

		if Character:GetAttribute("Status") ~= "Attacking" then return end

		if SetCombo(Character) then
			SetAttribute(Character, "Status", "Cooldown")
			task.delay(PlayerWeaponInfo.Cooldowns.ResetCooldown, function()
				if Character.Parent and Character:GetAttribute("Status") == "Cooldown" then
					SetAttribute(Character, "Status", "Ready")
				end
			end)
		else
			SetAttribute(Character, "Status", "Ready")
		end
	end)
	Animation:Play()
end

function Functions.Block(Player : Player, Params)
	local Character = Player.Character
	if not Character or Player:GetAttribute("CarryingChest") == true then return end
	if typeof(Params) ~= "table" or typeof(Params.Type) ~= "string" then
		ReportInvalidCombatRequest(Player, "Invalid block parameters")
		return
	end
	
	local Humanoid : Humanoid = Character:FindFirstChild("Humanoid")
	if not Humanoid then return end -- Sécurité : l'humanoid doit exister
	
	local Animator = Humanoid:FindFirstChild("Animator")
	if not Animator then return end -- Sécurité : l'animator doit exister
	
	local Animations = AnimeFolder:FindFirstChild(Params.Type)
	local Weapon = Character:FindFirstChild(Params.Type)
	if not Animations or not Weapon or not Weapon:IsA("Tool") then
		ReportInvalidCombatRequest(Player, "Invalid block weapon")
		return
	end
	
	local BlockAnim = Animations:FindFirstChild("Block")
	if not BlockAnim then return end -- Sécurité : l'arme n'a pas d'anim Block
	
	local Status = Character:GetAttribute("Status")

	if Status == "Block" or Character:GetAttribute("Stunned") then return end
	if (Character:GetAttribute("BlockDurability") or 0) <= 0 then return end
	if Humanoid.Health <= 0 then return end
	SetAttribute(Character, "Status", "Block")
	Humanoid.WalkSpeed = 5

	local AttackTrack = ActiveAttackTracks[Character]
	if AttackTrack then
		AttackTrack:Stop()
		ActiveAttackTracks[Character] = nil
	end
	
	-- On charge via l'Animator (LoadAnimation sur Humanoid est déprécié)
	local Animation : Animation = Animator:LoadAnimation(BlockAnim)
	Animation.Priority = Enum.AnimationPriority.Action
	Animation.Looped = true
	Animation:Play()
	
	-- On mémorise la track pour pouvoir l'arrêter dans UnBlock
	BlockTracks[Character] = Animation
end

function Functions.UnBlock(Player : Player, Params)
	local Character = Player.Character
	if not Character then return end -- Sécurité : le perso doit exister
	
	local Humanoid : Humanoid = Character:FindFirstChild("Humanoid")
	if not Humanoid then return end -- Sécurité : l'humanoid doit exister
	
	local Status = Character:GetAttribute("Status")
	
	if Status ~= "Block" then return end -- On ne débloque que si on bloque
	
	StopBlock(Character, Humanoid)
end






--// Connection Functions

local function SetupCharacter(Character : Model)
	AddAttributes(Character)

	local Humanoid = Character:WaitForChild("Humanoid")
	Humanoid.Died:Connect(function()
		local Track = BlockTracks[Character]
		if Track then
			Track:Stop()
			BlockTracks[Character] = nil
		end
		BlockRegenTokens[Character] = nil
		ActiveAttackTracks[Character] = nil
	end)
end

local function SetupPlayer(Player : Player)
	Player.CharacterAdded:Connect(function(Character : Model)
		SetupCharacter(Character)
	end)

	if Player.Character then
		SetupCharacter(Player.Character)
	end
end

Players.PlayerAdded:Connect(SetupPlayer)
for _, Player in Players:GetPlayers() do
	SetupPlayer(Player)
end


CombatEvent.OnServerEvent:Connect(function(Player : Player, Action, Params)
	local Function = Functions[Action]
	if Function then
		Function(Player, Params)
	end
end)
