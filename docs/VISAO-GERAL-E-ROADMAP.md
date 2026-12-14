# 📖 DON'T DROP THE FOOD! — Visão Geral, Status Real, O Que Falta & Ideias Futuras

> Documento de onboarding e planejamento vivo para desenvolvimento colaborativo no GitHub.
> **Última atualização:** Dezembro/2026 — **Etapa 1 + HUD/Áudio concluídos e aprovados em QA (`9,4 / 10`)**.

---

## 1. Conceito & Identidade do Jogo

**DON'T DROP THE FOOD!** é um **Extraction Tycoon + Caos Brainrot** no estilo dos maiores hits do Roblox (*Steal a Brainrot*, *Adopt Me!*, *Pet Simulator 99*, *Grow a Garden*), com identidade 100% original:

- **Escala *Micro-Chefs* (Toy Story / Ratatouille):** você é um chef minúsculo dentro de cenários culinários gigantes! O Lobby principal é uma **Cozinha/Restaurante Gigante fechada** (tampo de bancada Terrazzo, tábuas Honey-Oak, eletrodomésticos colossais nos cantos, janelão panorâmico com céu/nuvens e clima 3D ao vivo).
- **Mundos Verticais Rotativos:** todos os mundos alimentam a mesma economia universal (`$/s` na Base). A cada ciclo, o **Portal Central se transforma fisicamente** em um dos **9 temas** (Sorvetes, Massas, Churrasco, Padaria, Frutas, Fast Food, Feira Noturna Ramen, Fortaleza dos Queijos e Micro-ondas Cósmico secreto).
- **Extração de Alto Risco & Caos Brainrot:** quanto mais fundo você vai no mundo aberto pelo portal, mais raras e valiosas são as comidas — e mais difícil fica voltar carregando a pilha! Se você tropeçar ou levar um **tapa com knockback** de outro jogador, as comidas **espalham, criam perninhas, saem correndo e apodrecem em 5 segundos** se não forem pegas.
- **Clima × Mundo Dinâmico:** 6 climas rotativos alteram visualmente o mapa e aplicam bônus/penalidades reais nas comidas (ex.: Calor derrete sorvete mas deixa churrasco/pão crocante; Frio cristaliza sorvete mas esfria massas; Chuva aumenta frutas suculentas mas encharca pães/fritas).
- **Economia Equilibrada + Rebirth:** o dinheiro gerado na sua **Boutique Patisserie de Vidro** compra upgrades com teto justo e Gears ativos divertidos (sem ser absurdamente OP); o **Rebirth** expande andares físicos da Boutique, aumenta multiplicador permanente e estende a trava de segurança.

### Regras de Ouro de Arte & Engenharia (Resumo de `AGENTS.md`)
1. **Zero texturas padrão feias do Roblox** (`Grass`, `Brick`, `Slate`, `Cobblestone`, etc.) e zero ilhas de grama no Lobby.
2. **Borda preta cartoon seletiva:** **APENAS** nas comidas Brainrot coletáveis e Pets — **ZERO** borda preta em cenário, paredes, pisos, móveis, portais ou boutiques.
3. **Colisão 100% real** em todas as paredes, móveis, molduras de portal e estruturas sólidas.
4. **Servidor é a autoridade**; todos os números de balanceamento ficam centralizados em `src/shared/Config/` (`WorldCatalog.luau`, `Config.luau`).
5. **Modelos 3D (Blender 5.3 → Roblox):** sempre exportar `.glb` com **`export_draco_mesh_compression_enable = False`** e **textura PNG embutida** (nunca depender só de `baseColorFactor`).

---

## 2. O Que JÁ Foi Realizado ✅

### 2.1. Lobby "A Grande Bancada do Chef" & Texturas V2 (Nota QA: 9,4/10)
- **Cozinha Gigante fechada** em escala Micro-Chef ([HubBuilder.luau](../src/server/HubBuilder.luau)):
  - 19 texturas/sprites estilizados V2 pintados à mão com AO embutido ([StylizedTextures.luau](../src/shared/Config/StylizedTextures.luau)): piso `FloorTerrazzoCafe`, pedra `FloorCafeCheckerStone`, tábuas `WoodHoneyPlanks` com nós/pregos, boiserie `WallWainscotingCream`, papel de parede `WallpaperPatisserieMotif`, pisos temáticos de cada portal e vinheta de gelo V2 restrita às bordas.
  - **Auditoria AABB automatizada ao vivo:** `425` peças arquitetônicas verificadas → **`0` pares coplanares de z-fighting**.
  - Eletrodomésticos gigantes nos 4 cantos (geladeira, fogão, forno), prateleiras com potes/panelas colossais, 3 balcões de serviço no sul (`Loja de Gears`, `Chocadeira de Pets`, `Rebirth & Andares`) e janelão panorâmico com céu real, `Terrain.Clouds` e colinas estilizadas.
  - **Mural Leaderboard Visual 3D** na parede norte com 3 placares (`Mais Ricos`, `Maior $/s`, `Mais Rebirths`) + pódios Top 3 com estátuas ([Leaderboard3D.luau](../src/server/Leaderboard3D.luau)).

### 2.2. 9 Portais Esculpidos + Vórtice Giratório + Transição Gradual
- Todos os **9 portais temáticos** modelados em Blender 5.3 (silhuetas não-quadradas, `< 2.750` tris cada, sem Draco) e publicados no Roblox ([KitchenKitAssets.luau](../src/shared/Config/KitchenKitAssets.luau)):
  1. `portal_ice_cream` — Arco de Gelo com estalactites, casquinha e picolé gigantes
  2. `portal_pasta` — Arco de Garfos gigantes envoltos em espaguete + tomates/manjericão
  3. `portal_bbq` — Churrasqueira vulcânica com grelha, tampa vermelha e braseiros
  4. `portal_bakery` — Forno a lenha em pedra arqueada com chaminé e croissant
  5. `portal_fruit` — Cesta de vime trançada de pomar com barris e flores
  6. `portal_fastfood` — Arco retrô anos 50 (Googie) com hambúrguer duplo
  7. `portal_nightmarket` — Portal Torii curvo (Myojin) com tigela de ramen, hashis e lanternas
  8. `portal_cheese` — Fortaleza de Queijo Suíço esculpido com fondue derretido
  9. `portal_cosmic` — Stargate Cósmico com anel de Saturno e painel neon
- **Vórtice 4 camadas** com espirais contra-rotativas em 60 FPS + partículas temáticas jorrando da boca do portal.
- **Transição coreografada de 1,25s** ([PortalTransformFX.luau](../src/client/PortalTransformFX.luau), [PortalManager.luau](../src/server/PortalManager.luau)): crossfade dual-slot `A/B` do piso do círculo, onda radial de props descendo/subindo, beam volumétrico e anéis ocos curvos + pré-carregamento via `ContentProvider:PreloadAsync`.
- Lógica pronta para **bônus de extração nos últimos 10% do tempo** restrito a servidores públicos (`game.PrivateServerId == ""` e `#Players >= 2`).

### 2.3. Bases "Glass Patisserie Boutique" + Trava Owner-Exempt + Habitat Livre
- 8 bases estilo **Boutique Patisserie de Vidro** ([BaseManager.luau](../src/server/BaseManager.luau)) com cobertura arqueada moderna (`base_boutique_roof`), paredes de vidro até o teto e claraboia sólida (impossível pular por cima ou cair dentro).
- **Trava `LaserGate` com `PhysicsService` (`BaseOwner_1..8` × `BaseBarrier_1..8`):** o dono atravessa a própria porta trancada livremente enquanto outros jogadores batem na barreira + varredura anti-intruso no servidor a cada `0,25s`.
- **Santuário Mágico de Comidas Soltas (`MagicalFoodSanctuary`):** 3 comidas 3D reais (`roaming_burger`, `roaming_cupcake`, `roaming_ice_cream` como **✨ GIGANTE (Miniatura) 6x** com aura mágica) andam e saltitam em 60 FPS por setores separados ([BaseFoodHabitat.luau](../src/client/BaseFoodHabitat.luau)), com olhinhos, perninhas, pílula de nome compacta e **borda preta cartoon seletiva**.
- Caixa Registradora 3D com coleta automática ao pisar/interagir + Composteiro Liquidificador.

### 2.4. Clima Dinâmico 3D & Áudio Longo
- **6 climas 3D** ([WeatherVisuals.luau](../src/client/WeatherVisuals.luau)):
  - **Nevasca (`blizzard`):** flocos 6-pontas reais girando, `BlizzardFrostTex` direto no piso (0 z-fighting), 36 montes de neve, 14 estalactites na janela e vinheta de gelo V2 delicada restrita às bordas da tela.
  - **Onda de Calor (`heatwave`):** 4 `Beam` volumétricos suaves (`SunbeamSoftShaft`) + `SunRaysEffect` + brasas douradas (zero cubos Neon).
  - **Tempestade (`storm`), Arco-Íris (`rainbow`), Ventania (`windstorm`) e Névoa Tóxica (`toxic_fog`)** também com partículas, iluminação, nuvens e VFX dedicados.
- **Áudio longo agradável** ([SoundCatalog.luau](../src/shared/Config/SoundCatalog.luau), [SoundManager.luau](../src/client/SoundManager.luau)): músicas APMOfficial de **112s a 207s** (`204,4s` confirmados no Hub), SFX estilizados e botão de **Mute** instantâneo no HUD + sliders integrados em `Settings.luau`.

### 2.5. HUD Flagship & Sistemas Base Testados
- **Novo HUD completo** ([HUD.luau](../src/client/ui/screens/HUD.luau)) com 5 clusters responsivos (`UIScale` sem recorte), ícones PNG próprios ([UIIconAssets.luau](../src/shared/Config/UIIconAssets.luau)), botões 3D bevel com gloss, toast compacto de `42px` ([UIComponents.luau](../src/client/ui/UIComponents.luau)) e botão `✕ FECHAR` compartilhado em todas as modais ([UIController.luau](../src/client/ui/UIController.luau)).
- Módulos de fundação já existentes e validados (`GameSystemsTest`: **34/34 passou**, `validate_luau.js`: **52/52 passou**, 0 erros no Studio): `ProfileStoreCore`, `RemoteGateway`, `WorldCatalog`, `Config`, `BalanceModel`, `MutationSystem`, `FoodBuilder`, `PetSystem`, `RestaurantTycoon`, `HazardSystem`, `MultiplayerSync`.

---

## 3. O Que AINDA Precisa Ser Feito 🛠️

Abaixo está o roteiro dividido por etapas — ótimo para vocês dividirem tarefas entre **Gameplay/Servidor**, **UI/Cliente** e **Cenários/Assets 3D**!

### 🔥 Etapa 3 — Mundos de Extração Verticais & Core Loop (PRIORIDADE MÁXIMA!)
> *Hoje o portal rotaciona visualmente no Lobby, mas ainda exibe um aviso ao pressionar `E`. Esta é a próxima grande entrega!*

- [ ] **Gerador/Construtor dos 8+1 Mundos de Extração em Escala Micro-Chef (`src/server/WorldBuilder.luau`):**
  - Interior de **Freezer Gigante** (Sorvetes — plataformas de picolé, gelo escorregadio, ventilador gelado)
  - **Mesa de Jantar Xadrez Italiana** (Massas — pratos gigantes, rolos de massa, panelas de molho)
  - **Grelha de Churrasqueira** (Churrasco — grelhas quentes com jatos de brasa/fumaça)
  - **Forno & Bancada de Padaria** (Padaria — rolos de massa, esteiras, farinha)
  - **Fruteira / Caixotes de Feira** (Frutas — rampas de madeira, suco escorregadio)
  - **Bandeja Fast Food** (Fast Food — caixas de batata, refrigerante gigante)
  - **Balcão Ramen Neon** (Tokyo Night Market — tigelas fumegantes, hashis como pontes)
  - **Tábua de Queijos / Despensa** (Fortaleza dos Queijos — rampas de queijo suíço, fondue)
  - **Micro-ondas Cósmico** (Mundo Secreto — gravidade baixa e prato giratório!)
  - *Dica de arquitetura:* usar zonas de profundidade (Zona Rasa = Comum/Incomum → Zona Média = Raro/Épico → Zona Profunda = Lendário/Mítico/Brainrot) para aumentar risco × recompensa.
- [ ] **Teleporte Real pelo Portal + Retorno Automático ao Fim do Tempo:**
  - Conectar `EnterPortalPrompt` em [PortalManager.luau](../src/server/PortalManager.luau) ao spawn do mundo ativo.
  - Garantir extração ao voltar pelo portal de saída (e teleportar todos de volta ao Lobby quando o cronômetro zerar, aplicando o bônus público dos últimos 10%).
- [ ] **Sistema de Pilha de Comidas, Desequilíbrio & Queda Caótica (`src/server/ExtractionService.luau`):**
  - Empilhar comidas fisicamente nos braços/acima da cabeça do personagem conforme coleta (usando `BalanceModel` + limite de carga e peso de comidas Gigantes).
  - Ao cair/derrubar a pilha: **comidas espalham pelo chão, ganham perninhas, saem correndo em pânico e apodrecem em 5 segundos** se não forem recapturadas!
  - Comidas podres podem ser levadas ao **Liquidificador Composteiro** da Boutique para gerar **+Sorte** temporária.
- [ ] **Sistema de Tapa (Slap) com Knockback + Escudo + Gears Ativos:**
  - Ferramenta **Tapa / Frigideira** com cooldown e knockback que derruba a pilha de rivais dentro dos mundos de extração (nunca no Lobby seguro!).
  - Gears equilibrados da Loja: **Tênis de Velocidade** (com teto justo), **Jetpack Curto** (`2,5s`, penalizado ao carregar comida Gigante), **Caixa Térmica** (protege sorvetes/quentes do clima), **Escudo** (bloqueia 1 tapa), **Buzina**.
- [ ] **Aplicação Real da Matriz Clima × Mundo nas Comidas:**
  - Comidas spawnadas e carregadas ganham estados/mutações dinâmicas conforme o clima ativo (ex.: *Derretido*, *Cristalizado*, *Crocante*, *Suculento Gigante*, *Encharcado*, *Radioativo*) com efeito visual e multiplicador de `$/s`.
- [ ] **Conectar Comidas Extraídas à Boutique (`BaseManager.SyncRoamingFoods`):**
  - Substituir os 3 mascotes fixos iniciais (`STARTER_MASCOTS`) pelas comidas reais que o jogador extraiu e colocou no Santuário Mágico (salvando no `ProfileStoreCore`), calculando `$/s` real + bônus de tamanho/mutação/Rebirth!

### 🎨 Etapa 2 (Conclusão) — Polimento das Telas Secundárias & Multi-Andar do Rebirth
- [ ] **Redesign Visual das Telas Modais** (`Shop.luau`, `Inventory.luau`, `PetUI.luau`, `RestaurantUI.luau`, `Leaderboards.luau`, `Settings.luau`) no mesmo estilo 3D glossy cartoon do novo `HUD.luau` (hoje ainda usam o estilo dark flat antigo).
- [ ] **Conectar Compras Reais da Loja de Gears, Pets e Rebirth** aos handlers do servidor com feedback sonoro/toast e persistência.
- [ ] **Corrigir Multi-Andar do Rebirth 2+ em `BaseManager.BuildRebirthFloors`:**
  - Subir `base_boutique_roof` e `BaseSkylightSeal` dinamicamente para o último andar (hoje o telhado fica em `Y = 12.2` atravessando o `Floor_2` em `Y = 13`).
  - Adicionar escada/elevador interno, paredes frontal/traseira no 2º+ andar e manter `UpperGlass` em `CollisionGroup = "Default"` (não `BaseBarrier_i`, para o dono não atravessar a parede e cair!).
- [ ] **Sistema de Roubo / Defesa de Base (estilo *Steal a Brainrot*):**
  - Permitir tentar pegar comidas de Boutiques **destrancadas** de rivais, ativando alerta + corrida de volta para a própria Boutique (enquanto a trava `LaserGate` garante 100% de proteção).

### 🧹 Backlog de Polimento (Achados P2 do Relatório de QA)
- [ ] **Portal Massas (`portal_pasta`):** destacar mais os dentes prateados dos garfos acima do arco de espaguete em `assets/scripts/blender/kitchenkit/build_kitchenkit.py`.
- [ ] **Inspeção visual dos outros 5 portais no Studio:** `bakery`, `fruit`, `fastfood`, `cheese` e `cosmic` (os 4 primeiros já foram validados em screenshots: `ice_cream`, `pasta`, `bbq`, `nightmarket`).
- [ ] **Quadros de parede (`WallArtPoster`) e braseiros do BBQ:** trocar formas geométricas simples por arte culinária 2D/props customizados.
- [ ] **Higiene de código:** remover `Notifications:CreateToastContainer()` (código morto em `src/client/ui/screens/Notifications.luau:67-95`).
- [ ] **Catálogo de Comidas 3D Customizadas no Blender:** expandir os modelos estilizados de comida (usando Kenney Food Kit + olhinhos/bocas/perninhas + variantes *Gigante*, *Derretida*, *Cristalizada* e *Podre* com moscas).

### 📱 Etapa 4 — Mobile, Retenção, LiveOps & Monetização Ética
- [ ] **Polimento Mobile & Tablet:** testar layout touch (botões de Tapa, Jetpack, Largar Pilha, Interagir com `ProximityPrompt`) em telas pequenas (iPhone SE / Android 16:9).
- [ ] **Onboarding nos Primeiros 60 Segundos:** seta guia 3D suave no chão ("Entre no Portal" → "Pegue sua 1ª comida" → "Volte para a Boutique" → "Colete sua renda"), sem menus bloqueantes.
- [ ] **Retenção Diária:** recompensas diárias, missões rápidas (ex.: *"Extraia 3 comidas na Nevasca"*), Álbum/Índice de Comidas com recompensas por coleção completa.
- [ ] **Monetização Ética (Zero Pay-to-Win):**
  - Gamepasses de conveniência/estilo (Auto-Coleta na Base, VIP cosmético + tag, +2 Slots de Pet, Carrinho/Mochila extra balanceada, Skins exclusivas da Boutique).
  - Produtos de servidor divertidos (ex.: *Chuva de Arco-Íris* no servidor por 5 min, *Evento Comida Gigante* para todos!).
- [ ] **Testes de Carga Multiplayer & Segurança:** testar com 4–8 jogadores simultâneos (Server + múltiplos Clients no Studio), validar anti-exploit em todos os `RemoteEvents` e ativar DataStore em jogo de teste antes de qualquer publicação.

---

## 4. Ideias Futuras & Expansões 💡

Ideias para transformar o jogo em um hit viral de longo prazo após o lançamento do MVP:

1. **Eventos Globais de Servidor ("Hora do Rush do Chef!"):** a cada 30 min, um evento especial acontece no Lobby/Portal — ex.: *Chuva de Comidas Douradas*, *Chef Gigante Dormindo* (entrar na área sem fazer barulho!) ou *Batalha de Food Trucks*.
2. **Fusão / Cozinha de Receitas Secretas (Crafting Brainrot):** combinar 3 comidas raras de mundos diferentes no fogão da Boutique para criar **Pratos Lendários Híbridos** (ex.: *Pizza de Sorvete Radioativo*, *Ramen de Churrasco Cósmico*).
3. **Pets Ajudantes com Sinergias Temáticas:** pets que realmente andam ao seu lado e dão habilidades divertidas — ex.: *Pinguim Gelado* impede sorvetes de derreterem no Calor; *Cão Salsicha* corre atrás de comidas que caíram no chão e traz de volta antes dos 5 segundos!
4. **Eventos Sazonais & Mundos Limitados:** *Mesa de Natal Gigante* (Panetone/Rabanada), *Festa Junina Gigante* (Milho/Paçoca/Canjica), *Halloween Doce ou Travessura* (Caldeirão de Doces).
5. **Sistema de Trocas (Trading) & Clãs de Chefs:** o módulo `TradingUI.luau` já tem base pronta; evoluir para sala de trocas segura com verificação anti-scam e ranking semanal de Cozinhas/Clãs.
6. **Personalização da Boutique Patisserie:** trocar paleta de cores, papel de parede, vitrines, música ambiente da própria loja e iluminação usando moedas ganhas jogando.
7. **Boss Fight Culinário Cooperativo:** ocasionalmente o portal secreto abre o *Micro-ondas Cósmico* com um **Boss Comida Colossal** (ex.: *Lasanha Suprema*) que o servidor inteiro precisa derrubar com tapas/objetos para todos coletarem pedaços míticos!

---

## 5. Sugestão de Divisão de Tarefas (2 Devs)

Para trabalharem em paralelo sem conflitos de merge no Git:

| Frente | Foco Principal | Pastas Principais |
|---|---|---|
| **Dev 1 — Gameplay & Sistemas** | Mundos de extração (`WorldBuilder`), pilha/queda/corrida/apodrecimento (`ExtractionService`), Tapa/Gears, Clima × Comida, Rebirth multi-andar | `src/server/`, `src/shared/Config/` |
| **Dev 2 — UI, VFX & Assets 3D** | Redesign das modais (`Shop`, `Inventory`, `PetUI`, `RestaurantUI`), novos modelos de comida Brainrot no Blender (Kenney + olhinhos/perninhas), polimento dos portais e Mobile UX | `src/client/ui/`, `assets/scripts/blender/` |

---

## 6. Comandos Úteis & Dicas de Git

```bash
# Validar sintaxe Luau antes de todo commit
npm run validate

# Sincronizar em tempo real com o Roblox Studio
npm run serve

# Gerar arquivo .rbxlx para abrir direto no Studio
npm run build

# Fluxo recomendado de branch
git checkout -b feat/mundo-extracao-sorvetes
# ... faça suas edições ...
npm run validate
git add .
git commit -m "feat: adiciona mundo de extração Reino dos Sorvetes"
git push -u origin feat/mundo-extracao-sorvetes
```

> **Sobre Assets Locais Pesados:** Se o segundo dev quiser editar modelos no Blender, basta baixar gratuitamente o **Kenney Food Kit** (`assets/Models/`) e o **KayKit Restaurant Bits 1.0 FREE** (`assets/KayKit_Restaurant_Bits_1.0_FREE/`). Para programar, testar e jogar no Studio, **nada disso é necessário** — tudo já carrega da nuvem do Roblox!
