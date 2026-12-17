# DON'T DROP THE FOOD! — Arquitetura do Código

> Como o código deve ser organizado para que adicionar conteúdo seja simples. As regras do jogo estão em [funcionalidades](funcionalidades/).
>
> **Situação:** proposta, ainda não implementada. **Última atualização:** 14/12/2026

---

## 1. Objetivo

**Facilitar a manutenção por meio da modularização:** corrigir ou mudar uma parte do jogo sem quebrar as outras.

Isso vale também para o crescimento. Adicionar um **mob, item, atributo, mundo, clima, evento ou nível de rebirth** deve significar, na maioria dos casos, **criar um arquivo de definição**, sem mexer nos sistemas que já funcionam.

## 2. Princípios

1. **Conteúdo é dado, sistema é código.** Os sistemas leem definições; não há `if comida == "morango"` espalhado.
2. **Um módulo, uma responsabilidade.** Cada sistema cuida de uma coisa. Comportamentos que variam (habilidade de pet, efeito de clima, reação de mob) seguem um mesmo contrato, cada um no seu módulo, sem o sistema precisar saber qual é.
3. **O servidor decide.** O cliente envia intenções ("tentei pegar", "dei tapa") e o servidor valida.
4. **Números em configuração.** Balanceamento nunca fica fixo dentro da lógica.
5. **Sistemas conversam por interfaces.** Um sistema chama funções públicas ou escuta sinais de outro, sem acessar o estado interno.
6. **Identificadores estáveis.** Cada conteúdo tem um `id` que nunca muda depois de salvo em um jogador.

## 3. Estrutura de pastas (Rojo)

```text
src/                         (ainda vazio)
├── shared/                  → ReplicatedStorage
│   ├── Content/             # Definições: um arquivo por item de conteúdo
│   │   ├── Foods/
│   │   ├── Worlds/
│   │   ├── Stats/
│   │   ├── Items/
│   │   ├── Weathers/
│   │   ├── Events/
│   │   └── TrainingStations/
│   ├── Config/              # Números gerais (base, tapa, rebirth, XP)
│   ├── Loader.luau          # Carrega módulos e roda Init/Start
│   ├── Registry.luau        # Carrega Content/, valida e entrega por id
│   └── Net.luau             # Declaração de todos os remotes em um só lugar
├── server/                  → ServerScriptService
│   ├── Boot.server.luau     # Inicia os serviços em ordem
│   └── Services/
└── client/                  → StarterPlayerScripts
    ├── Boot.client.luau
    ├── Controllers/         # Entrada, câmera, minigame, efeitos
    └── UI/                  # Criada quando houver interface
```

Todo serviço e controlador segue o mesmo formato: `Init()` (prepara, sem depender dos outros já rodando) e `Start()` (começa a funcionar).

## 4. Sistemas

| Serviço (servidor) | Responsabilidade |
|---|---|
| `DataService` | Carregar e salvar o perfil do jogador |
| `StatService` | Atributos, pontos e bônus somados |
| `ProgressionService` | Experiência, nível e rebirth |
| `WorldService` | Rotação de mundos, clima e viagem pelo portal |
| `FoodService` | Surgimento, comportamento e captura dos mobs |
| `StackService` | Pilha, limite, queda e comida no chão |
| `SlapService` | Tapa, recarga, arremesso e ragdoll |
| `BaseService` | Comidas na base, renda e coleta |
| `TrainingService` | Estruturas de treino |
| `PetService` | Pets e habilidades |
| `ShopService` | Compras com dinheiro e com Robux |
| `EventService` | Eventos de servidor |

No cliente, o principal é o `BalanceController` (minigame). **Ponto de atenção:** o minigame roda no cliente por precisar responder na hora, mas o servidor precisa conseguir recusar resultados impossíveis. Isso deve ser resolvido no protótipo.

## 5. Como adicionar conteúdo

Exemplo ilustrativo de uma comida (`shared/Content/Foods/Strawberry.luau`):

```lua
return {
    id = "strawberry",
    name = "Morango",
    rarity = "common",
    captureSeconds = 3,
    tiers = { "normal", "gold" },
    worlds = { "fruit" },
    requiredStrength = 1,
    speed = 12,
    incomePerSecond = 2,
    experience = 5,
    model = "Strawberry",
    petAbility = nil,
}
```

Criar o arquivo basta: o `Registry` o encontra e confere os campos obrigatórios, ids repetidos e referências a mundos e atributos, e derruba o servidor na inicialização se algo estiver errado. Atributos, mundos e itens seguem a mesma ideia. Comportamentos realmente novos (uma habilidade de pet inédita, por exemplo) são um módulo próprio, apontado pela definição.

## 6. Dados do jogador

- Uma chave por jogador, no formato `User_{UserId}`.
- Perfil com **número de versão** e migração quando o formato mudar.
- Guardar só ids e quantidades, nunca cópias das definições.
- Atributos guardados por origem (treino, pontos, Robux), para permitir rebirth e rebalanceamento.
- Compras com Robux confirmadas e registradas antes de entregar, para não perder nem duplicar.

## 7. Decisões técnicas antes de codar

| Tema | Recomendação | Por quê |
|---|---|---|
| **Entrada** | Usar o **Input Action System** | É o padrão atual e cobre teclado, controle e toque. |
| **Autoridade do servidor** (`AuthorityMode = Server`) | **Testar no protótipo** antes de decidir | Ajuda a manter o PvP justo, mas muda como o código de jogo é escrito, e `Tools` ainda não são totalmente suportadas (afeta o item de tapa). Decidir cedo evita retrabalho. |
| **Character Controller Library** | **Testar**, sem depender dela ainda | O Roblox a recomenda para jogos novos, mas está em beta. |
| **Ragdoll** | Usar as juntas atuais (`AnimationConstraint`) | Tutoriais antigos que trocam `Motor6D` deixaram de valer para avatares R15. |

### Modo debug

- ✅ O jogo terá um **modo debug**, ativado por um comando específico, para facilitar os testes durante o desenvolvimento (por exemplo, aumentar e reduzir atributos).
- ✅ É **só para desenvolvimento**: jogadores comuns não podem ter acesso.
- ✅ Abre e fecha digitando `/debug` no chat. É liberado no Studio e para os UserIds listados em `src/server/Config/DebugAccess.luau`, e o servidor confere a permissão em toda ação.
- ✅ Cada sistema novo acrescenta os próprios controles ao painel: `DebugController.AddSection` no cliente e `DebugService.RegisterAction` no servidor.

## 8. O protótipo existente

O código anterior às definições atuais está em `prototipo/`, apenas para consulta e para reaproveitar modelos e sons. O Rojo não o sincroniza. O código novo começa em `src/`, hoje vazio, seguindo esta arquitetura.



## 9. Regras de trabalho

- **Não escrever código** na fase de documentação. Implementar só quando o dono do projeto pedir explicitamente.
- **Gráficos por último:** blocos e interface simples até as mecânicas funcionarem. Adiantar só sobre uma funcionalidade concluída (testada no Studio e aprovada).
- **Nunca publicar o jogo** no Roblox sem autorização explícita do dono do projeto.
- **Nunca commitar chaves de API** (usar `.env`, a partir de `.env.example`).
- Trabalhar em branches e abrir Pull Request para `main`.
- Validar com `npm run validate` e testar no Studio.
- Mudou uma regra do jogo? Atualizar o arquivo dela em [funcionalidades](funcionalidades/) junto com o código. Cada regra mora em um só lugar.

## 10. Ferramentas

| Comando | O que faz |
|---|---|
| `npm run validate` | Confere a sintaxe Luau |
| `npm run build` | Gera o arquivo do place (`.rbxlx`) com o Rojo |
| `npm run serve` | Sincroniza o código com o Roblox Studio pelo plugin Rojo |
