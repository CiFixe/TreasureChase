-- Pont entre l'interface (Fusion) et le système de combat client (StarterPlayerScripts/CombatFramework.local).
-- Le bouton de blocage tactile de l'UI envoie Pressed = true / false ici ; CombatFramework.local le
-- traite exactement comme l'ancien bouton ContextActionService (même chemin : OnInput -> CombatEvent).
-- Le module est mis en cache par client : les deux scripts partagent donc le même BindableEvent.

local CombatBridge = {}

CombatBridge.BlockInput = Instance.new("BindableEvent") -- :Fire(pressed: boolean)

return CombatBridge
