--!strict
-- Calculs purs (sans Roblox) pour placer les contrôles tactiles dans une zone sûre de l'écran
-- et les écarter des commandes natives (joystick, bouton de saut).

export type Rect = { X: number, Y: number, W: number, H: number } -- coin haut-gauche + taille, en pixels

local LayoutMath = {}

local function isFiniteNumber(v: any): boolean
	return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge
end

function LayoutMath.isNormalizedPosition(v: any): boolean
	return type(v) == "table"
		and isFiniteNumber(v.X) and isFiniteNumber(v.Y)
		and v.X >= 0 and v.X <= 1 and v.Y >= 0 and v.Y <= 1
end

-- Rectangle (haut-gauche + taille) d'un contrôle défini par son centre
function LayoutMath.rectFromCenter(cx: number, cy: number, w: number, h: number): Rect
	return { X = cx - w / 2, Y = cy - h / 2, W = w, H = h }
end

-- Chevauchement strict : deux rectangles qui se touchent seulement par un bord ne se chevauchent pas
function LayoutMath.overlaps(a: Rect, b: Rect): boolean
	return a.X < b.X + b.W and b.X < a.X + a.W and a.Y < b.Y + b.H and b.Y < a.Y + a.H
end

function LayoutMath.overlapsAny(cx: number, cy: number, w: number, h: number, zones: { Rect }): boolean
	local rect = LayoutMath.rectFromCenter(cx, cy, w, h)
	for _, zone in ipairs(zones) do
		if LayoutMath.overlaps(rect, zone) then
			return true
		end
	end
	return false
end

-- Garde le contrôle entièrement dans l'écran, avec une marge. Si le contrôle est plus grand que
-- l'écran utilisable, il est centré.
function LayoutMath.clampCenter(cx: number, cy: number, w: number, h: number, sw: number, sh: number, margin: number): (number, number)
	local minX, maxX = margin + w / 2, sw - margin - w / 2
	local minY, maxY = margin + h / 2, sh - margin - h / 2
	local x = if minX > maxX then sw / 2 else math.clamp(cx, minX, maxX)
	local y = if minY > maxY then sh / 2 else math.clamp(cy, minY, maxY)
	return x, y
end

-- Si le contrôle chevauche une zone interdite, cherche la position libre la plus proche
-- (au-dessus, en dessous, à gauche ou à droite d'une zone). Sinon renvoie la position inchangée.
function LayoutMath.resolveOverlap(cx: number, cy: number, w: number, h: number, zones: { Rect }, sw: number, sh: number, margin: number): (number, number)
	if #zones == 0 or not LayoutMath.overlapsAny(cx, cy, w, h, zones) then
		return cx, cy
	end

	local gap = 4
	local bestX: number? = nil
	local bestY: number? = nil
	local bestDistance = math.huge
	for _, zone in ipairs(zones) do
		local candidates = {
			{ cx, zone.Y - h / 2 - gap },
			{ cx, zone.Y + zone.H + h / 2 + gap },
			{ zone.X - w / 2 - gap, cy },
			{ zone.X + zone.W + w / 2 + gap, cy },
		}
		for _, candidate in ipairs(candidates) do
			local x, y = LayoutMath.clampCenter(candidate[1], candidate[2], w, h, sw, sh, margin)
			if not LayoutMath.overlapsAny(x, y, w, h, zones) then
				local distance = (x - cx) ^ 2 + (y - cy) ^ 2
				if distance < bestDistance then
					bestX, bestY, bestDistance = x, y, distance
				end
			end
		end
	end

	if bestX ~= nil and bestY ~= nil then
		return bestX, bestY
	end
	return cx, cy
end

function LayoutMath.fromNormalized(nx: number, ny: number, sw: number, sh: number): (number, number)
	return nx * sw, ny * sh
end

function LayoutMath.toNormalized(cx: number, cy: number, sw: number, sh: number): (number, number)
	if sw <= 0 or sh <= 0 then
		return 0.5, 0.5
	end
	return math.clamp(cx / sw, 0, 1), math.clamp(cy / sh, 0, 1)
end

-- Estimation des zones occupées par les commandes natives Roblox (joystick en bas à gauche,
-- bouton de saut en bas à droite). Utilisée quand les vrais éléments du TouchGui sont introuvables.
function LayoutMath.estimateNativeZones(sw: number, sh: number): { Rect }
	local thumbW = math.max(170, sw * 0.24)
	local thumbH = math.max(170, sh * 0.42)
	local jumpW = math.max(130, sw * 0.16)
	local jumpH = math.max(130, sh * 0.34)
	return {
		{ X = 0, Y = sh - thumbH, W = thumbW, H = thumbH },
		{ X = sw - jumpW, Y = sh - jumpH, W = jumpW, H = jumpH },
	}
end

return LayoutMath
