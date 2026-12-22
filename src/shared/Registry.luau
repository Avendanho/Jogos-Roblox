-- Lê as definições de Content/, valida e entrega por id.
-- Nova categoria: criar a pasta em Content/ e acrescentar uma linha em SCHEMAS.
-- Regras além do tipo dos campos (ex.: faixa de força) ficam em ContentRules.

local Loader = require(script.Parent.Loader)
local ContentRules = require(script.Parent.ContentRules)

-- Campos obrigatórios de cada categoria e o tipo (typeof) de cada um.
local SCHEMAS: { [string]: { [string]: string } } = {
	Items = { id = "string", name = "string" },
	Stats = { id = "string", name = "string", order = "number", color = "Color3", real = "table" },
	Rarities = {
		id = "string",
		name = "string",
		order = "number",
		weight = "number",
		baseValue = "number",
		minStrength = "number",
		maxStrength = "number",
		captureSeconds = "number",
		color = "Color3",
	},
	Tiers = {
		id = "string",
		name = "string",
		order = "number",
		weight = "number",
		valueMultiplier = "number",
	},
	Sizes = {
		id = "string",
		name = "string",
		order = "number",
		weight = "number",
		scale = "number",
		valueMultiplier = "number",
	},
	Foods = {
		id = "string",
		name = "string",
		rarity = "string",
		speed = "number",
		strength = "number",
		behaviors = "table",
		scale = "number",
		color = "Color3",
	},
}

-- Campos que apontam para ids de outra categoria (um id ou uma lista deles).
-- Ex.: { category = "Mobs", field = "worlds", target = "Worlds" }
local REFERENCES: { { category: string, field: string, target: string } } = {
	{ category = "Foods", field = "rarity", target = "Rarities" },
}

local Registry = {}

local content: { [string]: { [string]: any } }? = nil

local function loadCategory(folder: Instance, schema: { [string]: string })
	local entries = {}
	for _, module in Loader.GetModules(folder) do
		local definition = (require :: any)(module)
		for field, expected in schema do
			local actual = typeof(definition[field])
			assert(actual == expected, `{folder.Name}/{module.Name}: campo "{field}" deveria ser {expected}, é {actual}`)
		end
		assert(not entries[definition.id], `{folder.Name}/{module.Name}: id repetido "{definition.id}"`)
		entries[definition.id] = definition
	end
	return entries
end

-- Falha cedo se uma definição aponta para algo que não existe.
local function checkReferences(loaded: { [string]: { [string]: any } })
	for _, reference in REFERENCES do
		for id, definition in loaded[reference.category] do
			local value = definition[reference.field]
			for _, targetId in if type(value) == "table" then value else { value } do
				assert(loaded[reference.target][targetId], `{reference.category}/{id}: "{targetId}" não existe`)
			end
		end
	end
end

-- Falha cedo se uma definição quebra uma regra da categoria dela.
local function checkRules(loaded: { [string]: { [string]: any } })
	for category, rule in ContentRules do
		for id, definition in loaded[category] do
			local ok, err = pcall(rule, definition, loaded)
			assert(ok, `{category}/{id}: {err}`)
		end
	end
end

local function getContent()
	if not content then
		local folder = script.Parent:FindFirstChild("Content")
		assert(folder, "Pasta Content não encontrada")
		local loaded = {}
		for category, schema in SCHEMAS do
			local categoryFolder = folder:FindFirstChild(category)
			loaded[category] = if categoryFolder then loadCategory(categoryFolder, schema) else {}
		end
		checkReferences(loaded)
		checkRules(loaded)
		content = loaded
	end
	return content :: { [string]: { [string]: any } }
end

-- Carrega e valida tudo de uma vez; chamado na inicialização.
function Registry.Load()
	getContent()
end

function Registry.GetAll(category: string): { [string]: any }
	local entries = getContent()[category]
	assert(entries, `Categoria desconhecida: {category}`)
	return entries
end

function Registry.Get(category: string, id: string): any
	local definition = Registry.GetAll(category)[id]
	assert(definition, `{category}: id "{id}" não existe`)
	return definition
end

return Registry
