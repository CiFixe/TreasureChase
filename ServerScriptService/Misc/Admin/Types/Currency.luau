-- Une exemple de type
local Currency = {
	"money",
	"xp",
}

return function (registry)
	registry:RegisterType("currency", registry.Cmdr.Util.MakeEnumType("currency", Currency))
end
