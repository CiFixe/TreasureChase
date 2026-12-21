local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterPack = game:GetService("StarterPack")
local TweenService = game:GetService("TweenService")

local Settings = require(ReplicatedStorage:WaitForChild("Lists"):WaitForChild("ChestInfo"))
local ChestEffects = ReplicatedStorage:WaitForChild("Events"):WaitForChild("RemoteEvents"):WaitForChild("ChestEffects")
local EffectModules = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Effects"):WaitForChild("ChestOpening")
local Animations = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Animations")

local function findChestRoot(chest)
	return chest.PrimaryPart or chest:FindFirstChild("Root")
end

local function playChestOpen(chest)
	if not chest or not chest:IsA("Model") or not chest.Parent then
		return
	end

	local animation = Animations:FindFirstChild(Settings.ChestOpenAnimationName)
	local animator = chest:FindFirstChildWhichIsA("Animator", true)
	if animation and animation:IsA("Animation") and animation.AnimationId ~= "" and animation.AnimationId ~= "rbxassetid://0" and animator then
		local ok, track = pcall(function()
			return animator:LoadAnimation(animation)
		end)
		if ok and track then
			track.Priority = Enum.AnimationPriority.Action
			track:Play()
			return
		end
		warn("[ChestEffectsClient] Chest animation asset could not be loaded; using hinge tween")
	end

	local root = findChestRoot(chest)
	local hinge = root and root:FindFirstChild("Hinge")
	if hinge and hinge:IsA("Motor6D") then
		local tween = TweenService:Create(
			hinge,
			TweenInfo.new(Settings.OpenAnimationSeconds, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{C0 = hinge.C0 * CFrame.Angles(math.rad(-100), 0, 0)}
		)
		tween:Play()
	else
		warn(string.format("[ChestEffectsClient] Chest '%s' has no Hinge Motor6D", chest.Name))
	end
end

local function createRewardDisplay(chest, weaponName, displayName, rarity)
	if not chest or not chest:IsA("Model") or not chest.Parent then
		return
	end
	local chestRoot = findChestRoot(chest)
	local tool = ReplicatedStorage.Assets.Tools:FindFirstChild(weaponName)
	local handle = tool and tool:IsA("Tool") and tool:FindFirstChild("Handle")
	if not chestRoot or not handle or not handle:IsA("BasePart") then
		warn(string.format("[ChestEffectsClient] Cannot display reward '%s': chest root or StarterPack tool handle is missing", tostring(weaponName)))
		return
	end

	local display = Instance.new("Model")
	display.Name = "ChestRewardReveal"
	local weapon = handle:Clone()
	weapon.Name = "DisplayWeapon"
	weapon.Anchored = true
	weapon.CanCollide = false
	weapon.CanTouch = false
	weapon.CanQuery = false
	weapon.Massless = true
	weapon.CFrame = CFrame.new(chestRoot.Position + Vector3.new(0, 3, 0)) * handle.CFrame.Rotation
	weapon.Parent = display
	display.PrimaryPart = weapon
	display.Parent = workspace

	local rarityName = rarity or "Common"
	local rarityColor = Settings.RarityColors[rarityName] or Color3.new(1, 1, 1)
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "RewardReveal"
	billboard.Size = UDim2.fromOffset(250, 76)
	billboard.StudsOffset = Vector3.new(0, 1.8, 0)
	billboard.AlwaysOnTop = true
	billboard.MaxDistance = Settings.StatusMaxDistance
	billboard.Parent = weapon

	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundColor3 = Color3.fromRGB(20, 20, 28)
	frame.BackgroundTransparency = 0.15
	frame.Parent = billboard

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = frame

	local stroke = Instance.new("UIStroke")
	stroke.Color = rarityColor
	stroke.Thickness = 2
	stroke.Parent = frame

	local weaponLabel = Instance.new("TextLabel")
	weaponLabel.Name = "WeaponName"
	weaponLabel.BackgroundTransparency = 1
	weaponLabel.Position = UDim2.fromScale(0.04, 0.08)
	weaponLabel.Size = UDim2.fromScale(0.92, 0.48)
	weaponLabel.Font = Enum.Font.GothamBold
	weaponLabel.Text = displayName or weaponName
	weaponLabel.TextColor3 = Color3.new(1, 1, 1)
	weaponLabel.TextScaled = true
	weaponLabel.Parent = frame

	local rarityLabel = Instance.new("TextLabel")
	rarityLabel.Name = "Rarity"
	rarityLabel.BackgroundTransparency = 1
	rarityLabel.Position = UDim2.fromScale(0.04, 0.58)
	rarityLabel.Size = UDim2.fromScale(0.92, 0.3)
	rarityLabel.Font = Enum.Font.GothamBold
	rarityLabel.Text = string.upper(rarityName)
	rarityLabel.TextColor3 = rarityColor
	rarityLabel.TextScaled = true
	rarityLabel.Parent = frame

	local scale = Instance.new("UIScale")
	scale.Scale = 0.1
	scale.Parent = frame
	TweenService:Create(scale, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
	TweenService:Create(billboard, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		StudsOffset = Vector3.new(0, 2.4, 0),
	}):Play()

	local startTime = os.clock()
	local baseCFrame = weapon.CFrame
	local rotationConnection
	rotationConnection = RunService.RenderStepped:Connect(function()
		if not display.Parent or not weapon.Parent then
			rotationConnection:Disconnect()
			return
		end
		local elapsed = os.clock() - startTime
		weapon.CFrame = CFrame.new(baseCFrame.Position + Vector3.new(0, math.sin(elapsed * 2.5) * 0.3, 0))
			* CFrame.Angles(0, elapsed * math.rad(90), 0)
			* baseCFrame.Rotation
	end)

	local module = EffectModules:FindFirstChild(weaponName)
	if module and module:IsA("ModuleScript") then
		local loaded, effect = pcall(require, module)
		if not loaded then
			warn(string.format("[ChestEffectsClient] Failed to load effect module '%s': %s", weaponName, tostring(effect)))
		elseif type(effect) ~= "table" or type(effect.Play) ~= "function" then
			warn(string.format("[ChestEffectsClient] Effect module '%s' must return a table with Play(displayModel, context)", weaponName))
		else
			local played, problem = pcall(effect.Play, display, {
				WeaponName = weaponName,
				DisplayName = displayName or weaponName,
				Rarity = rarityName,
				RarityColor = rarityColor,
			})
			if not played then
				warn(string.format("[ChestEffectsClient] Effect module '%s' failed: %s", weaponName, tostring(problem)))
			end
		end
	end

	task.delay(Settings.RevealDurationSeconds, function()
		if rotationConnection then
			rotationConnection:Disconnect()
		end
		if display.Parent then
			display:Destroy()
		end
	end)
end

ChestEffects.OnClientEvent:Connect(function(action, ...)
	if action == "Open" then
		playChestOpen(...)
	elseif action == "Reveal" then
		createRewardDisplay(...)
	end
end)
