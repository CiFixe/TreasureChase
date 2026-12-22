--// Roblox Services
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")


--// Module Requirements
local CombatBridge = require(ReplicatedStorage.Modules.UI.CombatBridge)

--// Primary Variables
local Player = game.Players.LocalPlayer
local RemoteFolder = ReplicatedStorage.Events.RemoteEvents
local AnimationFolder = ReplicatedStorage.Assets.Animations

--// Secondary Variables

--// Remotes
local CombatEvent = RemoteFolder.CombatEvent

--// Setting Variables

--// Table Variables


--// -------------------------------------------------------

--// Local Functions

local Actions = { -- Configuer les différents inputs du jeu
	Attack = {
		Action = "Attack",
		CreateTouchButton = false,
		PCInput = Enum.UserInputType.MouseButton1,
		MobileInput = Enum.UserInputType.Touch,
		ConsoleInput = Enum.KeyCode.ButtonX,
		Hold = false,
	},
	Block = {
		Action = "Block",
		CreateTouchButton = false, -- le bouton tactile est fourni par l'UI Fusion (déplaçable), voir CombatBridge
		PCInput = Enum.KeyCode.F,
		MobileInput = Enum.UserInputType.Touch,
		ConsoleInput = Enum.KeyCode.ButtonA,
		Hold = true,
	},
}

local Functions = {} -- Chaque fonction va return params
local BoundWeapons = setmetatable({}, {__mode = "k"})
local BlockingWeapon = nil
local BlockHeldInputs = {}
local EquippedIdleTrack : AnimationTrack? = nil
local EquippedWalkTrack : AnimationTrack? = nil
local EquippedLocomotionWeapon : Tool? = nil
local EquippedLocomotionConnection : RBXScriptConnection? = nil
local EquippedDefaultToolPoseConnection : RBXScriptConnection? = nil

local function StopWeaponLocomotion()
	if EquippedLocomotionConnection then
		EquippedLocomotionConnection:Disconnect()
		EquippedLocomotionConnection = nil
	end

	if EquippedDefaultToolPoseConnection then
		EquippedDefaultToolPoseConnection:Disconnect()
		EquippedDefaultToolPoseConnection = nil
	end

	if EquippedIdleTrack then
		EquippedIdleTrack:Stop(0.15)
		EquippedIdleTrack = nil
	end

	if EquippedWalkTrack then
		EquippedWalkTrack:Stop(0.15)
		EquippedWalkTrack = nil
	end

	EquippedLocomotionWeapon = nil
end

local function StartWeaponLocomotion(Weapon : Tool)
	if Weapon.Name ~= "SoulCarver" and Weapon.Name ~= "Knife" then return end

	local Character = Player.Character
	local Humanoid = Character and Character:FindFirstChildOfClass("Humanoid")
	local Animator = Humanoid and Humanoid:FindFirstChildOfClass("Animator")
	local CombatAnimations = AnimationFolder:FindFirstChild("Combat")
	local WeaponAnimations = CombatAnimations and CombatAnimations:FindFirstChild(Weapon.Name)
	local IdleAnimation = WeaponAnimations and WeaponAnimations:FindFirstChild("Idle")
	local WalkAnimation = WeaponAnimations and WeaponAnimations:FindFirstChild("Walk")
	if not Character or not Humanoid or not Animator then return end

	if IdleAnimation and IdleAnimation:IsA("Animation") then
		EquippedIdleTrack = Animator:LoadAnimation(IdleAnimation)
		EquippedIdleTrack.Priority = Enum.AnimationPriority.Idle
		EquippedIdleTrack.Looped = true
	end

	if WalkAnimation and WalkAnimation:IsA("Animation") then
		EquippedWalkTrack = Animator:LoadAnimation(WalkAnimation)
		EquippedWalkTrack.Priority = Enum.AnimationPriority.Movement
		EquippedWalkTrack.Looped = true
	end

	if not EquippedIdleTrack and not EquippedWalkTrack then return end
	EquippedLocomotionWeapon = Weapon

	local AnimateScript = Character:FindFirstChild("Animate")
	local ToolNoneFolder = AnimateScript and AnimateScript:FindFirstChild("toolnone")
	local ToolNoneAnimation = ToolNoneFolder and ToolNoneFolder:FindFirstChild("ToolNoneAnim")
	if ToolNoneAnimation and ToolNoneAnimation:IsA("Animation") then
		local function StopDefaultToolPose(Track : AnimationTrack)
			if EquippedLocomotionWeapon == Weapon and Track.Animation == ToolNoneAnimation then
				Track:Stop(0.15)
			end
		end

		for _, Track in ipairs(Humanoid:GetPlayingAnimationTracks()) do
			StopDefaultToolPose(Track)
		end
		EquippedDefaultToolPoseConnection = Animator.AnimationPlayed:Connect(StopDefaultToolPose)
	end

	local function GetMovementAmount()
		local RootPart = Character:FindFirstChild("HumanoidRootPart")
		local Velocity = RootPart and RootPart.AssemblyLinearVelocity or Vector3.zero
		local HorizontalSpeed = Vector3.new(Velocity.X, 0, Velocity.Z).Magnitude
		return math.max(Humanoid.MoveDirection.Magnitude, HorizontalSpeed / math.max(Humanoid.WalkSpeed, 1))
	end

	local function UpdateLocomotion(MovementAmount : number)
		if EquippedLocomotionWeapon ~= Weapon or Weapon.Parent ~= Character then return end

		if MovementAmount > 0.1 and EquippedWalkTrack then
			if EquippedIdleTrack and EquippedIdleTrack.IsPlaying then
				EquippedIdleTrack:Stop(0.15)
			end
			if not EquippedWalkTrack.IsPlaying then
				EquippedWalkTrack:Play(0.15)
			end
		else
			if EquippedWalkTrack and EquippedWalkTrack.IsPlaying then
				EquippedWalkTrack:Stop(0.15)
			end
			if EquippedIdleTrack and not EquippedIdleTrack.IsPlaying then
				EquippedIdleTrack:Play(0.15)
			end
		end
	end

	EquippedLocomotionConnection = RunService.RenderStepped:Connect(function()
		UpdateLocomotion(GetMovementAmount())
	end)
	UpdateLocomotion(GetMovementAmount())
end

function Functions.Attack()
	return {Type = _G.EquipedWeapon} -- le Tool que le joueur a équipé
end

function Functions.Block()
	return {Type = _G.EquipedWeapon}
end

function Functions.UnBlock()
	return {Type = BlockingWeapon or _G.EquipedWeapon}
end

  
function OnInput(ActionName, InputState, InputObject, Weapon : Tool) -- Le script se déclanche quand le joueurs appuye sur une des touche d'action
	local Action = Actions[ActionName]
	local ActionFunction = Functions[ActionName]
	if not Action or not ActionFunction then
		return Enum.ContextActionResult.Pass
	end

	local InputKey = nil
	if InputObject then
		if InputObject.KeyCode and InputObject.KeyCode ~= Enum.KeyCode.Unknown then
			InputKey = "Key:" .. tostring(InputObject.KeyCode)
		elseif InputObject.UserInputType then
			InputKey = "Input:" .. tostring(InputObject.UserInputType)
		end
	end

	if InputState == Enum.UserInputState.Begin then
		if ActionName == "Block" and InputKey then
			BlockHeldInputs[InputKey] = true
		end
		local Params = ActionFunction(Weapon)
		if ActionName == "Block" and Params.Type then
			BlockingWeapon = Params.Type
		end
		CombatEvent:FireServer(ActionName, Params)
	elseif (InputState == Enum.UserInputState.End or InputState == Enum.UserInputState.Cancel) and Action.Hold then
		if ActionName == "Block" and InputKey then
			BlockHeldInputs[InputKey] = nil
			for _ in pairs(BlockHeldInputs) do
				return Enum.ContextActionResult.Sink
			end
		end

		CombatEvent:FireServer("Un" .. ActionName, ActionFunction(Weapon))
		if ActionName == "Block" then
			BlockingWeapon = nil
			BlockHeldInputs = {}
		end
	end

	return Enum.ContextActionResult.Sink
end

--// Connection Functions

local function BindWeapon(Weapon : Instance)
	if not Weapon:IsA("Tool") or Weapon:GetAttribute("WeaponType") ~= "Melee" or BoundWeapons[Weapon] then
		return
	end
	BoundWeapons[Weapon] = true

	Weapon.Equipped:Connect(function()
		_G.EquipedWeapon = Weapon.Name
		StopWeaponLocomotion()
		StartWeaponLocomotion(Weapon)

		for _, Action in pairs(Actions) do
			local Inputs = {Action.PCInput, Action.MobileInput, Action.ConsoleInput}
			ContextActionService:BindAction(Action.Action, OnInput, Action.CreateTouchButton, table.unpack(Inputs))
		end
	end)

	Weapon.Unequipped:Connect(function()
		if EquippedLocomotionWeapon == Weapon then
			StopWeaponLocomotion()
		end

		if BlockingWeapon == Weapon.Name then
			CombatEvent:FireServer("UnBlock", {Type = BlockingWeapon})
			BlockingWeapon = nil
			BlockHeldInputs = {}
		end

		_G.EquipedWeapon = nil
		for _, Action in pairs(Actions) do
			ContextActionService:UnbindAction(Action.Action)
		end
	end)
end

-- Bouton de blocage tactile de l'UI : même chemin que l'input clavier/manette (OnInput -> CombatEvent)
CombatBridge.BlockInput.Event:Connect(function(Pressed : boolean)
	if Pressed then
		if not _G.EquipedWeapon then return end -- le blocage n'existe que si une arme est équipée
		OnInput("Block", Enum.UserInputState.Begin, nil, nil)
	elseif BlockingWeapon then
		OnInput("Block", Enum.UserInputState.End, nil, nil)
	end
end)

for _, Weapon : Tool in CollectionService:GetTagged("Weapon") do
	BindWeapon(Weapon)
end
CollectionService:GetInstanceAddedSignal("Weapon"):Connect(BindWeapon)