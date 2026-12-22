-- Gestionnaire de disposition des contrôles tactiles personnalisables (hotbar, boutons, blocage).
--  * positions sauvegardées en proportion de l'écran (0..1) : elles survivent aux changements de taille / d'orientation ;
--  * mode « personnalisation » : chaque contrôle se déplace au doigt (ou à la souris) ;
--  * zones interdites : joystick et bouton de saut natifs Roblox (lus dans le TouchGui, sinon estimés) ;
--  * sauvegarde déléguée à props.OnChanged (le serveur valide et stocke dans le profil).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Fusion = require(ReplicatedStorage.Modules.Fusion)
local UIControls = require(ReplicatedStorage.Lists.UIControls)
local LayoutMath = require(ReplicatedStorage.Modules.UI.LayoutMath)

local peek = Fusion.peek

local MARGIN = 8 -- marge minimale entre un contrôle et le bord de l'écran utilisable

local ControlLayout = {}
ControlLayout.__index = ControlLayout

-- props : ScreenSize (Value<Vector2>), Root (ScreenGui), PlayerGui, OnChanged(positions)
function ControlLayout.new(scope, props)
	local self = setmetatable({}, ControlLayout)
	self.Scope = scope
	self.ScreenSize = props.ScreenSize
	self.Root = props.Root
	self.PlayerGui = props.PlayerGui
	self.OnChanged = props.OnChanged

	self.Customizing = scope:Value(false)
	self.Saved = scope:Value({}) -- [id] = {X, Y} normalisé
	self.Forbidden = scope:Value({}) -- liste de LayoutMath.Rect (pixels, repère de l'écran utilisable)

	self.SizeStates = {} -- [id] = UsedAs<Vector2> (taille en pixels du contrôle)
	self.DragCenters = {} -- [id] = Value<Vector2?> centre pendant un déplacement
	self.DragInvalid = {} -- [id] = Value<boolean> la position actuelle chevauche une zone interdite
	self.ActiveDrag = nil
	self.DragConnections = {}

	for id in pairs(UIControls.Controls) do
		self.DragCenters[id] = scope:Value(nil)
		self.DragInvalid[id] = scope:Value(false)
	end

	-- Quitter le mode personnalisation pendant un déplacement l'annule proprement
	scope:Observer(self.Customizing):onChange(function()
		if not peek(self.Customizing) then
			self:CancelDrag()
		end
	end)

	-- Les zones interdites suivent la taille de l'écran (rotation, redimensionnement)
	scope:Observer(self.ScreenSize):onChange(function()
		self:RefreshForbidden()
	end)

	return self
end

--// Enregistrement des tailles ---------------------------------------------------------------

function ControlLayout:RegisterSize(id: string, size)
	self.SizeStates[id] = size
end

--// Zones interdites -------------------------------------------------------------------------

-- Lit les vrais éléments des contrôles natifs (TouchGui) ; sinon estimation.
function ControlLayout:RefreshForbidden()
	if not UserInputService.TouchEnabled then
		self.Forbidden:set({})
		return
	end

	local screen: Vector2 = peek(self.ScreenSize)
	local estimates = LayoutMath.estimateNativeZones(screen.X, screen.Y)
	local zones = {}

	local rootPosition = Vector2.zero
	if self.Root then
		rootPosition = self.Root.AbsolutePosition
	end

	local function readRect(instance: Instance?, maxWidthRatio: number?)
		if not instance or not instance:IsA("GuiObject") then
			return nil
		end
		local size = instance.AbsoluteSize
		if size.X <= 0 or size.Y <= 0 then
			return nil
		end
		if maxWidthRatio and size.X > screen.X * maxWidthRatio then
			return nil -- grande zone dynamique : on préfère l'estimation
		end
		local position = instance.AbsolutePosition - rootPosition
		return { X = position.X, Y = position.Y, W = size.X, H = size.Y }
	end

	local touchGui = self.PlayerGui and self.PlayerGui:FindFirstChild("TouchGui")
	local controlFrame = touchGui and touchGui:FindFirstChild("TouchControlFrame")

	local thumbstick = readRect(controlFrame and controlFrame:FindFirstChild("ThumbstickFrame"), 0.4)
	table.insert(zones, thumbstick or estimates[1])

	local jump = readRect(controlFrame and controlFrame:FindFirstChild("JumpButton"), 0.4)
	table.insert(zones, jump or estimates[2])

	self.Forbidden:set(zones)
end

--// Positions --------------------------------------------------------------------------------

-- Centre (pixels) d'un contrôle : pendant un déplacement = position du doigt, sinon position
-- sauvegardée (ou par défaut), maintenue dans l'écran et écartée des zones interdites.
function ControlLayout:CenterPx(use, id: string): Vector2
	local dragging = use(self.DragCenters[id])
	if dragging then
		return dragging
	end

	local screen: Vector2 = use(self.ScreenSize)
	local sizeState = self.SizeStates[id]
	local size: Vector2 = if sizeState then use(sizeState) else Vector2.new(64, 64)
	local saved = use(self.Saved)[id]
	local normalized = saved or UIControls.Controls[id].Default

	local x, y = LayoutMath.fromNormalized(normalized.X, normalized.Y, screen.X, screen.Y)
	x, y = LayoutMath.clampCenter(x, y, size.X, size.Y, screen.X, screen.Y, MARGIN)
	x, y = LayoutMath.resolveOverlap(x, y, size.X, size.Y, use(self.Forbidden), screen.X, screen.Y, MARGIN)
	return Vector2.new(x, y)
end

-- Reçoit les positions sauvegardées par le serveur (déjà validées côté serveur, re-validées ici)
function ControlLayout:ApplyServerPositions(positions)
	if type(positions) ~= "table" then
		return
	end
	local clean = {}
	for id in pairs(UIControls.Controls) do
		local position = positions[id]
		if LayoutMath.isNormalizedPosition(position) then
			clean[id] = { X = position.X, Y = position.Y }
		end
	end
	self.Saved:set(clean)
end

function ControlLayout:_notifyChanged()
	if self.OnChanged then
		self.OnChanged(peek(self.Saved))
	end
end

--// Mode personnalisation --------------------------------------------------------------------

function ControlLayout:SetCustomizing(enabled: boolean)
	if enabled then
		self:RefreshForbidden()
	end
	self.Customizing:set(enabled)
end

-- Remet tous les contrôles à leur position par défaut
function ControlLayout:ResetAll()
	self:CancelDrag()
	self.Saved:set({})
	self:_notifyChanged()
end

--// Déplacement ------------------------------------------------------------------------------

function ControlLayout:_disconnectDrag()
	for _, connection in ipairs(self.DragConnections) do
		connection:Disconnect()
	end
	table.clear(self.DragConnections)
end

function ControlLayout:CancelDrag()
	local drag = self.ActiveDrag
	if not drag then
		return
	end
	self.ActiveDrag = nil
	self:_disconnectDrag()
	self.DragCenters[drag.Id]:set(nil)
	self.DragInvalid[drag.Id]:set(false)
end

-- Appelé par le calque de déplacement d'un contrôle (InputBegan)
function ControlLayout:BeginDrag(id: string, input: InputObject)
	local isTouch = input.UserInputType == Enum.UserInputType.Touch
	if not isTouch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then
		return
	end
	if self.ActiveDrag or not peek(self.Customizing) then
		return
	end

	local startCenter: Vector2 = self:CenterPx(function(state)
		return peek(state)
	end, id)
	local drag = {
		Id = id,
		Input = input,
		IsTouch = isTouch,
		StartPointer = Vector2.new(input.Position.X, input.Position.Y),
		StartCenter = startCenter,
	}
	self.ActiveDrag = drag
	self.DragCenters[id]:set(startCenter)

	local function sizeOf(): Vector2
		local sizeState = self.SizeStates[id]
		return if sizeState then peek(sizeState) else Vector2.new(64, 64)
	end

	-- On travaille avec des différences de position : indépendant du repère (inset, safe area)
	table.insert(self.DragConnections, UserInputService.InputChanged:Connect(function(changed: InputObject)
		if self.ActiveDrag ~= drag then
			return
		end
		if isTouch then
			if changed ~= drag.Input then
				return
			end
		elseif changed.UserInputType ~= Enum.UserInputType.MouseMovement then
			return
		end

		local pointer = Vector2.new(changed.Position.X, changed.Position.Y)
		local screen: Vector2 = peek(self.ScreenSize)
		local size = sizeOf()
		local target = drag.StartCenter + (pointer - drag.StartPointer)
		local x, y = LayoutMath.clampCenter(target.X, target.Y, size.X, size.Y, screen.X, screen.Y, MARGIN)

		self.DragCenters[id]:set(Vector2.new(x, y))
		self.DragInvalid[id]:set(LayoutMath.overlapsAny(x, y, size.X, size.Y, peek(self.Forbidden)))
	end))

	table.insert(self.DragConnections, UserInputService.InputEnded:Connect(function(ended: InputObject)
		if self.ActiveDrag ~= drag then
			return
		end
		local isSameInput = if isTouch then ended == drag.Input else ended.UserInputType == Enum.UserInputType.MouseButton1
		if isSameInput then
			self:EndDrag()
		end
	end))
end

function ControlLayout:EndDrag()
	local drag = self.ActiveDrag
	if not drag then
		return
	end
	local id = drag.Id
	local center: Vector2? = peek(self.DragCenters[id])
	local invalid = peek(self.DragInvalid[id])

	self.ActiveDrag = nil
	self:_disconnectDrag()

	if center and not invalid then
		local screen: Vector2 = peek(self.ScreenSize)
		local nx, ny = LayoutMath.toNormalized(center.X, center.Y, screen.X, screen.Y)
		local saved = table.clone(peek(self.Saved))
		saved[id] = { X = nx, Y = ny }
		self.Saved:set(saved)
		self:_notifyChanged()
	end
	-- Position refusée (zone interdite) : on retombe sur la dernière position valide

	self.DragCenters[id]:set(nil)
	self.DragInvalid[id]:set(false)
end

return ControlLayout
