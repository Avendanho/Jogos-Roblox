-- Carrega os módulos de uma pasta e roda o ciclo de vida: primeiro todos os Init, depois os Start.
-- Módulos cujo nome começa com "_" são ignorados.

local Loader = {}

function Loader.GetModules(folder: Instance): { ModuleScript }
	local modules = {}
	for _, child in folder:GetChildren() do
		if child:IsA("ModuleScript") and string.sub(child.Name, 1, 1) ~= "_" then
			table.insert(modules, child)
		end
	end
	table.sort(modules, function(a, b)
		return a.Name < b.Name
	end)
	return modules
end

function Loader.Run(folder: Instance)
	local loaded = {}
	for _, module in Loader.GetModules(folder) do
		table.insert(loaded, (require :: any)(module))
	end

	for _, module in loaded do
		if module.Init then
			module.Init()
		end
	end

	for _, module in loaded do
		if module.Start then
			task.spawn(module.Start)
		end
	end
end

return Loader
