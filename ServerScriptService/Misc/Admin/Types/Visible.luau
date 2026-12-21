local List = {
	"visible",
	"invisible",
}

return function (registry)
	registry:RegisterType("visible", registry.Cmdr.Util.MakeEnumType("visible", List))
end
