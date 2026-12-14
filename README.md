# 🍔 DON'T DROP THE FOOD!

> **Extraction Tycoon + Caos Brainrot no Roblox** — *Micro-Chefs em uma Cozinha Gigante (escala Toy Story / Ratatouille)!*

Jogadores minúsculos atravessam um **Portal Central Transformável** que alterna entre **9 mundos culinários verticais** sob **6 climas dinâmicos**, coletam comidas Brainrot cada vez mais raras empilhando-as nos braços e precisam **extrair tudo de volta para sua Boutique Patisserie de Vidro** antes que o portal feche — ou antes que um rival dê um tapa e as comidas criem perninhas, saiam correndo e apodreçam em 5 segundos!

---

## 📚 Documentação Principal

- **[📄 Visão Geral, Progresso, O Que Falta & Ideias Futuras](docs/VISAO-GERAL-E-ROADMAP.md)** — **Comece por aqui!** Resumo completo do projeto, o que já está pronto, divisão de tarefas para o que falta fazer e ideias de expansão.
- **[🎨 Direção de Arte & Regras Permanentes](AGENTS.md)** — Regras visuais (zero texturas padrão Roblox, borda preta seletiva, exportação Blender sem Draco) e pilares de engenharia.
- **[📝 Changelog de Entregas](docs/CHANGELOG-IA.md)** — Histórico detalhado das fases e validações.

---

## ⚡ Como Rodar Localmente (Setup em 2 Minutos)

Todos os modelos 3D, texturas estilizadas, ícones de HUD e áudios **já estão hospedados na nuvem do Roblox** e referenciados por `AssetId` em `src/shared/Config/` — você **não precisa baixar centenas de MB de assets** para rodar ou programar o jogo!

### Pré-requisitos
- **[Roblox Studio](https://create.roblox.com/)** + plugin **[Rojo 7.x](https://rojo.space/)** instalado
- **[Rojo CLI](https://rojo.space/docs/v7/getting-started/installation/)** (`rojo --version`)
- **[Node.js 18+](https://nodejs.org/)** (para validação Luau e scripts de upload)
- *(Opcional — só para modelagem 3D)* **Blender 5.3+**

### Passos
```bash
# 1. Clone o repositório
git clone <URL-DO-SEU-REPO>
cd dont-drop-the-food

# 2. Valide toda a sintaxe Luau
npm run validate

# 3. Gere o arquivo .rbxlx OU inicie o sync ao vivo com o Studio
npm run build   # gera DontDropTheFood.rbxlx (abra no Roblox Studio)
npm run serve   # conecta ao vivo via plugin Rojo (localhost:34872)
```

No Roblox Studio:
1. Abra `DontDropTheFood.rbxlx` (ou conecte o plugin **Rojo** em `localhost:34872`).
2. Dê **Play (`F5`)** — você entra direto no Lobby da Cozinha Gigante em frente à sua Boutique Patisserie!
3. *(Opcional)* Para rodar os 34 testes automatizados de sistema na Command Bar do Studio (em modo Play → aba Server):
   ```lua
   require(game.ServerScriptService.server.GameSystemsTest).RunAllTests()
   ```

---

## 🗂️ Estrutura de Pastas

```text
.
├── src/
│   ├── server/                 # Autoridade do servidor (Hub, Portais, Bases, Perfis, Economia, Pets)
│   │   ├── Boot.server.luau
│   │   ├── ServerMain.luau
│   │   ├── HubBuilder.luau     # Cozinha Gigante, 9 portais, Boutiques de Vidro, Clima 3D
│   │   ├── PortalManager.luau  # Rotação de mundos, climas e bônus público final (10%)
│   │   ├── BaseManager.luau    # Trava owner-exempt, anti-intruso, comidas soltas 3D, Rebirth
│   │   ├── Leaderboard3D.luau  # Mural 3D e pódios Top 3 no Lobby
│   │   └── ...                 # ProfileStoreCore, RemoteGateway, PetSystem, HazardSystem, etc.
│   ├── client/                 # Experiência do jogador (HUD, VFX, Áudio, Animações)
│   │   ├── Boot.client.luau
│   │   ├── ClientMain.luau
│   │   ├── WeatherVisuals.luau     # Flocos 6-pontas, vinheta gelo V2, sunbeams volumétricos
│   │   ├── PortalTransformFX.luau  # Vórtice 4 camadas 60 FPS + transição com anéis ocos
│   │   ├── BaseFoodHabitat.luau    # Animação 60 FPS das comidas soltas na Boutique
│   │   ├── SoundManager.luau       # BGM longa (204s) + SFX + Mute instantâneo
│   │   └── ui/                     # UIController, UIComponents + telas (HUD, Shop, Pets, etc.)
│   └── shared/                 # Configurações e módulos compartilhados (Server + Client)
│       ├── Config/             # WorldCatalog, Config, StylizedTextures, KitchenKitAssets, UIIconAssets, SoundCatalog
│       └── Components/         # BalanceModel, FoodBuilder, MutationSystem
├── assets/
│   ├── scripts/
│   │   ├── blender/            # Scripts Python (Blender 5.3) para gerar os 9 portais e kits 3D
│   │   └── roblox/             # Uploaders Open Cloud (texturas V2, KitchenKit, HubKit)
│   ├── stylized_textures/      # Texturas estilizadas V1 + sprites de clima
│   └── stylized_textures_v2/   # Texturas pintadas à mão V2, vórtices, feixes de luz e ícones HUD
├── tools/
│   └── validate_luau.js        # Validador de sintaxe Luau (também roda no GitHub Actions)
├── docs/
│   ├── VISAO-GERAL-E-ROADMAP.md
│   ├── CHANGELOG-IA.md
│   └── archive/                # Relatórios históricos das fases iniciais
├── Inspiração/                 # Referências visuais da direção de arte
├── AGENTS.md                   # Regras permanentes de arte, Blender e engenharia
├── default.project.json        # Configuração do Rojo
└── package.json                # Atalhos npm (validate, build, serve, uploads)
```

---

## 🔒 Segurança & Fluxo de Trabalho em Equipe

- **NUNCA commite chaves de API** (`.env` e `test_key.txt` já estão bloqueados no `.gitignore`). Use `.env.example` como modelo caso precise subir novos assets via Open Cloud.
- **Trabalhem em branches** (`git checkout -b feat/nome-da-feature`) e abram Pull Requests para `main` — o workflow `.github/workflows/validate.yml` valida automaticamente a sintaxe Luau.
- **NUNCA publique direto no Roblox** sem combinar com o dono do projeto.
- **Ao exportar GLB no Blender:** sempre usar `export_draco_mesh_compression_enable = False` e embutir textura PNG (ver [AGENTS.md](AGENTS.md)).
