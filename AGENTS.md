---
description: Direção de arte cartoonesca, inventário de kits 3D baixados e regras permanentes do projeto DON'T DROP THE FOOD!
---

# DON'T DROP THE FOOD! — Memória Principal & Direção de Arte

## 1. Estética & Conceito Obrigatórios: Micro-Chefs na Cozinha Gigante (Escala Toy Story / Ratatouille)
- **REGRA DE OURO VISUAL (APROVADA PELO USUÁRIO):**
  - **ZERO texturas padrão do Roblox (`Grass`, `Cobblestone`, `Slate`, `Sand`, `WoodPlanks`, `Brick`), ZERO `MaterialVariant`s ruidosos gerados por IA e ZERO ilhas de grama no Lobby!**
  - **Cenário em Escala Pequena (Micro-Chefs):** o jogador é minúsculo dentro de cenários culinários gigantes!
    - **Lobby Principal:** uma **Bancada de Cozinha / Restaurante Gigante fechada** (tampo de bancada, armários e prateleiras colossais, potes de tempero gigantes, fogão/geladeira gigantes ao fundo, luminárias pendentes e um **Janelão Panorâmico** mostrando o céu e o **Clima Rotativo 3D** mudando ao vivo).
    - **1 Portal Central Transformável:** no centro da bancada, o portal principal **se transforma fisicamente** a cada rotação de mundo (vira Geladeira/Freezer Gigante para Sorvetes, Mesa Xadrez Italiana para Massas, Churrasqueira em Brasa para Churrasco, Forno de Padaria, Fruteira, Bandeja Fast Food, Balcão Ramen Neon, Tábua de Queijos ou Micro-ondas Cósmico).
    - **Bases dos Jogadores (Zero círculos no chão!):** vitrines/bistrôs de bancada com **6 Vitrines de Vidro (Cloches de Restaurante)** em cima de balcões elegantes, **Caixa Registradora 3D** com coleta automática, trava de vitrine e **Liquidificador/Composteira embutido no balcão**.
    - **Leaderboard Visual 3D:** mural e pódios 3D com estátuas dos Top 3 diretamente na parede principal do Lobby (sem precisar pisar em círculos).
  - **Borda Preta Seletiva (OBRIGATÓRIA):**
    - **CENÁRIO, PAREDES, PISOS, MÓVEIS, PORTAIS E VITRINES:** Low-Poly Flat-Color limpo e vibrante **SEM borda preta** (`outline = 0`, zero z-fighting!).
    - **COMIDAS BRAINROT COLECIONÁVEIS & PERSONAGENS/PETS:** mantêm a **borda preta cartoon** para se destacarem instantaneamente no cenário!
  - **Colisão 100% Real:** TODOS os móveis, paredes, balcões, eletrodomésticos, vitrines, portais (laterais/molduras) e props sólidos DEVEM ter colisão real ativa (`CanCollide = true` / colisores exatos). NUNCA deixar props atravessáveis.
  - **Mundos de Extração em Escala Pequena:** interior de Freezer gigante (Sorvetes), Mesa de Jantar Xadrez gigante (Massas), Grelha de Churrasqueira gigante (Churrasco), Forno/Padaria gigante, Fruteira/Feira gigante, Cozinha Fast Food gigante, Balcão Ramen Neon, Despensa/Queijos gigante e Micro-ondas Cósmico.
- **Fluxo de Entrada, Áudio & HUD:**
  - **NÃO mostrar `MainMenu` antes de entrar!** Entrar direto no jogo nascendo em frente à própria Base.
  - **Músicas longas (`60s–180s`)** leves e agradáveis (NUNCA loops curtos de 4s!) + botão de Mute no HUD.
  - **HUD e Inventário limpos, responsivos e 100% PT-BR**, sem textos cortados e respeitando o Topbar do Roblox.

## 2. Kits 3D Já Baixados no Projeto (Usar e MODIFICAR!)
O usuário já baixou os kits 3D profissionais dentro de `assets/`:
- **Kenney Food Kit (200 modelos `.glb`):** `assets/Models/GLB format/` (texturas em `assets/Models/Textures/`, também há `FBX format/`, `GLTF format/`, `Previews/`).
- **KayKit Restaurant Bits 1.0 FREE (~144 modelos `.gltf`/`.fbx`):** `assets/KayKit_Restaurant_Bits_1.0_FREE/Assets/gltf/` (também `fbx/` e `textures/`).

### Regra Obrigatória de Customização dos Kits (Blender 5.3 + Studio)
- **NÃO usar os modelos dos kits crus sem modificar!** Sempre adaptar e estilizar os assets para a identidade **Cartoon / Brainrot** do jogo:
  1. **Comidas:** partir das silhuetas profissionais do Kenney/KayKit no **Blender 5.3** e customizar com **olhinhos expressivos, sobrancelhas, boca e perninhas cartoonescas** (para correrem quando caem), além de criar variantes **Gigante/Colossal**, **Derretida**, **Cristalizada** e **Podre** (verde + moscas/fumaça).
  2. **Cenários & Móveis:** combinar props modificados do **KayKit Restaurant Bits** (mesas, cadeiras, balcões, pratos, fornos, barracas) com **texturas/padrões temáticos** (ex: toalha xadrez nas mesas do mundo de massas, toldos listrados na sorveteria) + `generate_mesh`, `generate_texture` e `search_asset` do Roblox Studio MCP para peças hero.
  3. **Exportação GLB para Roblox (CRÍTICO):** **SEMPRE** exportar com **`export_draco_mesh_compression_enable = False`** (Roblox Open Cloud ignora `KHR_draco_mesh_compression` e transforma malhas em cubos invisíveis de `0.001` stud) e **SEMPRE** com textura de imagem PNG embutida no GLB (evitar depender só de `baseColorFactor` sem textura, que fica cinza no Roblox).

## 3. Pilares Permanentes de Gameplay & Engenharia
- **Mundos Rotativos Verticais:** todos os 8 mundos alimentam a mesma economia universal (`$/s` na Base); o Portal Central alterna mundos com cronômetro global; bônus de extração nos últimos 10% do tempo total vale **apenas em servidores públicos** (`game.PrivateServerId == ""` e `#Players >= 2`).
- **Extração Difícil & Caos Brainrot:** quanto mais fundo no mundo, mais raras e difíceis as comidas; se a pilha cair, as comidas **espalham, criam perninhas e saem correndo**, e **apodrecem em 5 segundos** se não forem pegas; **tapa com knockback** joga jogadores para longe.
- **Clima × Mundo Dinâmico:** 6 climas afetam comidas positiva e negativamente (ex: Calor derrete sorvete mas deixa churrasco/padaria crocante; Frio cristaliza sorvete mas esfria massas; Chuva deixa frutas mais suculentas/gigantes mas encharca pães/fritas).
- **Economia Equilibrada + Rebirth (*Steal a Brainrot*):** upgrades e Gears ativos divertidos sem ser absurdamente OP (velocidade com teto, Jetpack de voo curto `2.5s` penalizado por comida Gigante, Caixa Térmica, Tapa/Frigideira, Escudo, Buzina); Rebirth expande andares físicos da base, multiplicador permanente e trava de base.
- **Regras Técnicas:** Servidor é a autoridade; todos os números de balanceamento vivem em `src/shared/Config/` (`Config.luau` / `WorldCatalog.luau`); validar com `lune` + testes no Studio; **NUNCA publicar o jogo no Roblox sem autorização explícita do usuário**.
