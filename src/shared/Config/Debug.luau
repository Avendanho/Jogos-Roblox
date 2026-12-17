-- Modo debug: só para desenvolvimento. Quem pode usar fica em server/Config/DebugAccess.
return {
	command = "/debug", -- digitado no chat, abre e fecha o painel
	maxActionNameLength = 64,
	maxActionsPerSecond = 20, -- o excesso é ignorado, para cliques muito rápidos não pesarem no servidor
}
