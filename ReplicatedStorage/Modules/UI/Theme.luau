-- Direction visuelle : interface d'arène compétitive, sombre, contrastée, accents néon.
-- (Inspiration générale uniquement : aucune ressource ni icône reprise d'un autre jeu.)

local Theme = {}

Theme.Colors = {
	Backdrop = Color3.fromRGB(4, 6, 12),
	Panel = Color3.fromRGB(16, 20, 33),
	PanelLight = Color3.fromRGB(30, 37, 60),
	PanelDark = Color3.fromRGB(10, 13, 22),
	Stroke = Color3.fromRGB(72, 86, 130),
	Accent = Color3.fromRGB(0, 205, 255), -- cyan néon : actions, sélection
	AccentWarm = Color3.fromRGB(255, 190, 40), -- or : arme équipée
	Danger = Color3.fromRGB(255, 64, 88), -- zones interdites, erreurs
	Success = Color3.fromRGB(70, 230, 140),
	Disabled = Color3.fromRGB(44, 50, 72),
	Text = Color3.fromRGB(240, 244, 255),
	TextDim = Color3.fromRGB(150, 162, 196),
}

Theme.Font = Enum.Font.GothamBold
Theme.FontMedium = Enum.Font.GothamMedium

Theme.CornerRadius = UDim.new(0, 10)
Theme.StrokeThickness = 1.5

-- Ordres d'affichage (ZIndex) des couches de l'interface
Theme.Z = {
	Dim = 1, -- voile du mode personnalisation
	Zones = 2, -- zones interdites
	Controls = 5, -- hotbar, boutons
	Panel = 20, -- inventaire, réglages
	Wheel = 25, -- roue d'emotes
	Banner = 40, -- bandeau du mode personnalisation
}

return Theme
