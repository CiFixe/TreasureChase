--[[ Block Note
	Room Client Module Script
]]--

-------------------------------------------------------

--[[ Roblox Services ]]--
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")


--[[ Module Requirements ]]--
local WeldModule = require(ReplicatedStorage.Modules.WeldModule)
local InfoHandler = require(ReplicatedStorage.InformationHandler)

--[[ Primary Variables ]]--
local RemotesFolder = ReplicatedStorage:WaitForChild("Remotes")
local AssetsFolder = ReplicatedStorage:WaitForChild("Assets")
local UiStorage = AssetsFolder.Ui
local DebrisFolder = game.Workspace.Debris

local AnimationsFolder = AssetsFolder.Animations.Ope
--[[ Secondary Variables ]]--
local Room = script.Room

--[[ Setting Variables ]]--


--[[ Table Variables ]]--
local EffectModule = {}
local InstanceToDestroy = {}
local Connections = {}

--[[ Remotes ]]--
local ReplicateRemote = RemotesFolder.Replicate
-------------------------------------------------------

--[[ Local Functions ]]--


--[[ Global Functions ]]--
function EffectModule.Hold(Player)
	--// Variables
	local LocalInstanceToDestroy = {}
	local LocalConnections = {}
	local Character = Player.Character or Player.CharacterAdded:Wait()
	local HumanoidRootPart = Character:WaitForChild("HumanoidRootPart")
	local Humanoid = Character:WaitForChild("Humanoid")
	local Indicator = UiStorage.FruitUi.Indicator
	local Mouse = Player:GetMouse()
	local CurrentMWheel = 1
	local MinimumMWheel = 1
	local MaximumMWheel = 10
	local PlayerMemory = require(ReplicatedStorage.PlayerMemorys:FindFirstChild(Player.Name))
	
	
	--// Create plr data
	if not EffectModule[Player.Name] then EffectModule[Player.Name] = {} end
	if not EffectModule[Player.Name].AnimsTrack then EffectModule[Player.Name].AnimsTrack = {} end
	
	--// Animations
	local Animator = Humanoid:WaitForChild("Animator")
	for _, Animation in pairs(AnimationsFolder.Room:GetChildren()) do
		if Animation:IsA("Animation") then
			EffectModule[Player.Name].AnimsTrack[Animation] = Animator:LoadAnimation(Animation)
		end
	end

	--// Function
	local function GetCameraZoom()
		local Camera = game.Workspace.CurrentCamera
		local Character = Players.LocalPlayer.Character 
		local Head = Character:WaitForChild("Head")
		return (Head.CFrame.p - Camera.CFrame.p).magnitude
	end
	
	
	local Animation = AnimationsFolder.Room.Hold
	local Track : AnimationTrack = EffectModule[Player.Name].AnimsTrack[Animation]
	Track.Looped = true
	Track:AdjustSpeed(3)
	Track:Play()
	
	local Room = Room:Clone()
	Room.PrimaryPart.Rotation = Vector3.new(0, 0, 0)
	Room.Parent = Player.Character:FindFirstChild("Left Arm")
	table.insert(InstanceToDestroy, {Player ,Room})
	
	local Motor : Motor6D = WeldModule:MotorWeld(Player.Character:FindFirstChild("Left Arm"), Room.PrimaryPart)
	Motor.C1 = CFrame.new(0, 0.7, 0)
	Motor.Parent = Player.Character:FindFirstChild("Left Arm")
	table.insert(LocalInstanceToDestroy, Motor)
	
	if Players.LocalPlayer == Player then
		Players.LocalPlayer.CameraMaxZoomDistance = (Player.Character:FindFirstChild("Head").Position - workspace.CurrentCamera.CFrame.Position).Magnitude
		Players.LocalPlayer.CameraMinZoomDistance = (Player.Character:FindFirstChild("Head").Position - workspace.CurrentCamera.CFrame.Position).Magnitude
		local IndicatorClone = Indicator:Clone()
		IndicatorClone.Parent = Players.LocalPlayer.PlayerGui:FindFirstChild("FruitFrame")
		table.insert(LocalInstanceToDestroy, IndicatorClone)
		
		local MouseWheelForward =Mouse.WheelForward:Connect(function()
			if CurrentMWheel < MaximumMWheel then
				CurrentMWheel = CurrentMWheel + 1
				IndicatorClone.Text.Text = "X"..CurrentMWheel
			end
		end)
		table.insert(LocalConnections, MouseWheelForward)


		local MouseWheelBack = Mouse.WheelBackward:Connect(function()
			if CurrentMWheel > MinimumMWheel then
				CurrentMWheel = CurrentMWheel - 1
				IndicatorClone.Text.Text = "X"..CurrentMWheel
			end
		end)
		table.insert(LocalConnections, MouseWheelBack)
	end
	local ImputEndedConnection = UserInputService.InputEnded:Connect(function(input, isTyping)
		if isTyping == false then
			if input.KeyCode == PlayerMemory.PlayerSettings.Keys.PCKey.MainAbility  then
				if Players.LocalPlayer == Player then
					Players.LocalPlayer.CameraMaxZoomDistance = 100
					Players.LocalPlayer.CameraMinZoomDistance = 0.5
					for i, AllInstance in ipairs(LocalInstanceToDestroy) do
						game.Debris:AddItem(AllInstance, .1)
					end
					for i, LocalConnections : RBXScriptConnection in ipairs(LocalConnections) do
						LocalConnections:Disconnect()
					end
					RemotesFolder.ServerRemote:FireServer({SkillSet = "Ope", Key = "Room", Function = "CreateRoom",},CurrentMWheel, Room.PrimaryPart.Position)
				end
				Track:Stop()
			end
		end
	end)
	table.insert(LocalConnections,ImputEndedConnection )
end

function EffectModule.Create(Player, RoomSize)
	local Room : Model
	local LocalInstanceToDestroy = {}
	local LocalConnections = {}
	local Character = Player.Character or Player.CharacterAdded:Wait()
	local Humanoid = Character:WaitForChild("Humanoid")
	

	for n, Rooms in ipairs(InstanceToDestroy) do
		if Rooms[1] == Player then
			Room = Rooms[2]
		end
	end
	

	
	Room.PrimaryPart.Anchored = true
	Room.Parent = DebrisFolder
	Room.PrimaryPart.Rotation = Vector3.new(0, 0, 0)
	for i, inst in ipairs(Room:GetDescendants()) do
		if inst:IsA("ParticleEmitter") and inst.Name == "HoldSpecs" then
			game.Debris:AddItem(inst, .1)
		end
	end
	
	local Animator = Humanoid:WaitForChild("Animator")
	for _, Animation in pairs(AnimationsFolder.Room:GetChildren()) do
		if Animation:IsA("Animation") then
			EffectModule[Player.Name].AnimsTrack[Animation] = Animator:LoadAnimation(Animation)
		end
	end

	task.wait(0.5)

	local TweenValue = Instance.new("NumberValue")
	--table.insert(LocalInstanceToDestroy, TweenValue)
	TweenValue.Value = 1
	--local TweenConnection = 
	TweenValue.Changed:Connect(function()
		Room:ScaleTo(TweenValue.Value)
	end)
	--table.insert(LocalConnections, TweenConnection)
	local Tween = TweenService:Create(TweenValue, TweenInfo.new(2), {Value = RoomSize * 40}):Play()
	
	
	for i, AllInstance in ipairs(LocalInstanceToDestroy) do
		game.Debris:AddItem(AllInstance, .1)
	end
	for i, LocalConnections : RBXScriptConnection in ipairs(LocalConnections) do
		LocalConnections:Disconnect()
	end
end

function EffectModule.Clear(Player)
	local Room : Model
	local LocalInstanceToDestroy = {}
	local LocalConnections = {}

	for n, Rooms in ipairs(InstanceToDestroy) do
		if Rooms[1] == Player then
			Room = Rooms[2]
			Rooms = nil
		end
	end
	


	local TweenValue = Instance.new("NumberValue")
	--table.insert(LocalInstanceToDestroy, TweenValue)
	TweenValue.Value = Room:GetScale()
	--local TweenConnection = 
	TweenValue.Changed:Connect(function()
		if TweenValue.Value >= 0.0001 then
			Room:ScaleTo(TweenValue.Value)
		end
		
	end)
	--table.insert(LocalConnections, TweenConnection)
	local Tween = TweenService:Create(TweenValue, TweenInfo.new(1), {Value = 0}):Play()
	game.Debris:AddItem(Room, 2)
	
	for i, AllInstance in ipairs(LocalInstanceToDestroy) do
		game.Debris:AddItem(AllInstance, .1)
	end
	for i, LocalConnections : RBXScriptConnection in ipairs(LocalConnections) do
		LocalConnections:Disconnect()
	end
end

function EffectModule.Highlight(Player, Status)
	local PlayerMemory = require(ReplicatedStorage.PlayerMemorys:FindFirstChild(Player.Name))
	if Status == true then
		local Highlight = Instance.new("Highlight")
		Highlight.Parent = Player.Character
		Highlight.FillTransparency = 1
	else
		if Player.Character:FindFirstChildWhichIsA("Highlight") then
			local Highlight = Player.Character:FindFirstChildWhichIsA("Highlight")
			Highlight:Destroy()
		end
	end
end


--[[ Connection Functions ]]--


-------------------------------------------------------

--[[ Global Connections ]]--






return EffectModule



--for i, AllInstance in ipairs(LocalInstanceToDestroy) do
--	game.Debris:AddItem(AllInstance, .1)
--end
--for i, Connection : RBXScriptConnection in ipairs(LocalConnections) do
--	Connection:Disconnect()
--end