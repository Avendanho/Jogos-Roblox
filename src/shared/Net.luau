-- Todos os RemoteEvents do jogo são declarados aqui. O servidor cria, o cliente espera.

local RunService = game:GetService("RunService")

-- Acrescente o nome de cada evento novo nesta lista.
local EVENTS: { string } = {
	"RagdollLaunch",
	"SlapSwing",
	"SlapHit",
	"DebugToggle", -- servidor → cliente: abre/fecha o painel debug (só para quem tem permissão)
	"DebugAction", -- cliente → servidor: (nomeDaAção, ...argumentos), validado no servidor
}

local Net = {}

function Net.Setup()
	assert(RunService:IsServer(), "Net.Setup só roda no servidor")
	for _, name in EVENTS do
		local remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = script
	end
end

function Net.Event(name: string): RemoteEvent
	assert(table.find(EVENTS, name), `Evento não declarado: {name}`)
	return script:WaitForChild(name) :: RemoteEvent
end

return Net
