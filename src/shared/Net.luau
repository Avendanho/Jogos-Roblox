-- Todos os RemoteEvents do jogo são declarados aqui. O servidor cria, o cliente espera.

local RunService = game:GetService("RunService")

-- Acrescente o nome de cada evento novo nesta lista.
local EVENTS: { string } = {
	"RagdollLaunch",
	"SlapSwing",
	"SlapHit",
	"DebugToggle", -- servidor → cliente: abre/fecha o painel debug (só para quem tem permissão)
	"DebugAction", -- cliente → servidor: (nomeDaAção, ...argumentos), validado no servidor
	"CaptureStart", -- servidor → cliente: (sessão, { captureSeconds, itemName }) começa o minigame
	"CaptureResult", -- cliente → servidor: (sessão, venceu) resultado do minigame, validado no servidor
	"CaptureEnd", -- servidor → cliente: (sessão, resultado) fecha o minigame ("won", "failed", "cancelled")
	"StackNotice", -- servidor → cliente: (texto) aviso curto na tela
	"FoodStruggle", -- servidor → todos: (personagem, segundos) anima a tentativa de levantar sem força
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
