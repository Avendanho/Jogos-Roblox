# Asset Production Roadmap — DON'T DROP THE FOOD!

**Versão:** 1.0  
**Data:** 2026-12-13  
**Fase Atual:** 0 — Fundação & Validação  
**Status:** Planejamento aprovado — Iniciando execução

---

## 1. Visão Geral das Fases

| Fase | Nome | Duração | Foco Principal | Entregável Chave |
|------|------|---------|----------------|------------------|
| **0** | Fundação & Pipeline | 3-4 sem | Docs, scripts, templates, protótipo 6 assets | Pipeline validado end-to-end |
| **1** | Food Factory | 6 sem | 80 comidas (comum → mítico) | FoodLibrary completa + variants |
| **2** | Pet Factory | 5 sem | 40 pets + rigs + animações | PetLibrary completa |
| **3** | Mutation Factory | 2 sem | 15 mutações (mat/geo/VFX) | MutationLibrary + VFX |
| **4** | Environment & Polish | 3 sem | Supermercado, restaurantes, hazards | World assets completos |
| **5+** | Integração & Live | Conforme roadmap original | Gameplay, LiveOps, Monetization | Jogo jogável |

---

## 2. Fase 0 — Fundação & Pipeline (ATUAL — 3-4 Semanas)

### Semana 1: Documentação & Estrutura ✅ EM ANDAMENTO

| Task | Status | Arquivos |
|------|--------|----------|
| Criar estrutura `assets/` | ✅ Concluído | Pastas criadas |
| `BLENDER_PIPELINE.md` | ✅ Concluído | `assets/documentation/` |
| `ASSET_ARCHITECTURE.md` | ✅ Concluído | `assets/documentation/` |
| `ART_DIRECTION.md` | ✅ Concluído | `assets/documentation/` |
| `ASSET_PRODUCTION_ROADMAP.md` | 🔄 Em progresso | `assets/documentation/` |

### Semana 2: Scripts de Automação & Templates

| Task | Status | Arquivo |
|------|--------|---------|
| `export_all.py` | ⏳ Pendente | `assets/scripts/blender/` |
| `validate_scene.py` | ⏳ Pendente | `assets/scripts/blender/` |
| `generate_manifest.py` | ⏳ Pendente | `assets/scripts/blender/` |
| `create_food_template.py` | ⏳ Pendente | `assets/scripts/blender/` |
| `create_pet_template.py` | ⏳ Pendente | `assets/scripts/blender/` |
| `create_prop_template.py` | ⏳ Pendente | `assets/scripts/blender/` |
| `food_template.blend` | ⏳ Pendente | `assets/blender/templates/` |
| `pet_template.blend` (4 rigs) | ⏳ Pendente | `assets/blender/templates/` |
| `prop_template.blend` | ⏳ Pendente | `assets/blender/templates/` |

### Semana 3: Component Library & Protótipo

| Task | Status | Detalhes |
|------|--------|----------|
| Facial features library | ⏳ Pendente | Olhos, bocas, sobrancelhas (12+ variants) |
| Accessories library | ⏳ Pendente | Chapéus, óculos, mochilas (15+) |
| Protótipo: Morango (comum) | ⏳ Pendente | Silhueta, face, rig, idle, variants |
| Protótipo: Hambúrguer Dourado (lendário) | ⏳ Pendente | Multicamada, rig facial, acessórios |
| Protótipo: Corgi (pet comum) | ⏳ Pendente | Rig quadruped, 8 animações |
| Protótipo: Gôndola modular | ⏳ Pendente | Peças encaixáveis, LOD |

### Semana 4: Validação End-to-End

| Task | Status | Critério de Aceite |
|------|--------|-------------------|
| Export all → manifest.json | ⏳ Pendente | Script roda sem erros, manifest válido |
| Import no Roblox Studio | ⏳ Pendente | 6 assets importados corretamente |
| Materiais (SurfaceAppearance) | ⏳ Pendente | Maps funcionando no Studio |
| Animações → AnimationIds | ⏳ Pendente | 10+ AnimationIds válidos no manifest |
| StackPoint alignment | ⏳ Pendente | Morango empilha perfeitamente no StackController |
| Pet follow player | ⏳ Pendente | Corgi segue, animações transicionam |
| Performance test (mobile) | ⏳ Pendente | 60 FPS com 20 instâncias |
| Reduce motion / Accessibility | ⏳ Pendente | Toggles funcionam |
| **Apresentação Fase 0** | ⏳ Pendente | Demo + relatório para aprovação |

---

## 3. Fase 1 — Food Factory (6 Semanas)

### Meta: 80 Comidas Únicas

| Raridade | Quantidade | Método | Semanas |
|----------|------------|--------|---------|
| Comum | 25 | Template paramétrico + componentes | 1 |
| Incomum | 20 | Template + customização moderada | 1 |
| Raro | 15 | Semi-custom (base única + acessórios) | 1 |
| Épico | 10 | Modelo exclusivo + rig facial | 1 |
| Lendário | 6 | Modelo exclusivo + rig + efeitos | 1 |
| Mítico | 3 | Obra-prima + animações únicas | 1 |
| Secreto | 1-2 | Event-only | Contínuo |

### 3.1 Cronograma Detalhado

#### Semana 1-2: Comuns (25)
```
Dia 1-2:  Setup component library (eyes, mouths, accessories)
Dia 3-5:  Batch 10 frutas (morango, maçã, banana, uva, laranja, kiwi, manga, abacaxi, melancia, mirtilo)
Dia 6-8:  Batch 8 legumes (cenoura, brócolis, tomate, pepino, pimentão, berinjela, abobrinha, milho)
Dia 9-10: Batch 7 doces/snacks (donut, cookie, cupcake, sorvete, pipoca, chocolate, bala)
```
**Validação:** Export all 25 → manifest → import Studio → playtest stack

#### Semana 3: Incomuns (20)
```
Carnes (5): hambúrguer, salsicha, bacon, frango, almôndega
Laticínios (4): queijo, leite, iogurte, manteiga
Padaria (5): pão, croissant, bagel, pretzel, rosca
Bebidas (6): refrigerante, suco, café, chá, milkshake, água
```
**Diferencial:** Acessório único por comida (chapéu, óculos, expressão)

#### Semana 4: Raros (15)
```
Pratos compostos (15): pizza, taco, sushi, ramen, lasanha, feijoada, paella, curry, pho, tacos, burrito, quesadilla, nachos, chili, stew
```
**Técnica:** Multi-mesh (3-4 partes), rig facial básico, 1 animação custom

#### Semana 5: Épicos (10)
```
Especiais (10): Bolo de aniversário, Torre de donuts, Sundae gigante, Pizza de 1m, Hambúrguer de 5 carnes, Sushi boat, Ramen dragão, Feijoada completa, Paella valenciana, Bolo de casamento
```
**Técnica:** Modelo exclusivo, rig facial completo (4 bones), 2-3 animações custom, acessórios múltiplos

#### Semana 6: Lendários (6) + Míticos (3)
```
Lendários (6):
1. Hambúrguer Dourado (fisiculturista, óculos aviator)
2. Pizza Prismática (fatias flutuantes, aura)
3. Sushi Imperador (peixes nadando, coroa)
4. Sorvete Galáctico (orbita planetas, cauda cometa)
5. Bolo Caótico (camadas instáveis, expressão maníaca)
6. Donut Transcendente (buraco = portal, glitch)

Míticos (3):
1. Fênix Culinária (renasce das cinzas = re-spawn stack)
2. Ramen Primordial (caldo = universo, noodles = tempo)
3. Feijoada Cósmica (feijões = estrelas, linguiça = nebulosas)
```

### 3.2 Mutation Variants (Paralelo Semanas 4-6)

| Mutação | Tipo | Comidas Afetadas |
|---------|------|------------------|
| Golden | Material | Todas (swap SurfaceAppearance) |
| Diamond | Material | Todas |
| Rainbow | Shader/VFX | Todas |
| Toxic | Material + VFX | Todas |
| Frozen | Geometry Delta | 20 comidas (líquidas/sólidas) |
| Electric | VFX | 15 comidas (metálicas/energéticas) |
| Cosmic | VFX + Geometry | 10 comidas (temáticas) |
| Glitched | Shader | 5 comidas (digitais) |
| Shadow | Material + Script | 8 comidas (escuras) |
| Celestial | Geometry (orbiters) | 5 comidas (míticas) |
| Infernal | VFX (fire) | 10 comidas (quentes/picantes) |
| Neon | Shader + Pulse | 8 comidas (modernas) |
| Crystal | Geometry (shards) | 10 comidas (frígidas/geométricas) |
| Void | Geometry + Shader | 5 comidas (eldritch) |
| Prismatic | Shader + VFX | 3 comidas (míticas) |
| Transcendent | Full Model | 3 combos únicos (lendário×3) |

---

## 4. Fase 2 — Pet Factory (5 Semanas)

### Meta: 40 Pets Únicos

| Raridade | Qtd | Rig | Customização |
|----------|-----|-----|--------------|
| Comum | 12 | Base (4 rigs) | Cor + 1 acessório |
| Incomum | 10 | Base + morfologia | Orelhas/cauda únicas + 1 anim custom |
| Raro | 8 | Base + head custom | Face expressiva + 2 anims custom |
| Épico | 6 | Semi-custom | Modelo único + rig facial + efeitos |
| Lendário | 3 | Custom | Modelo + rig + anims + partículas |
| Mítico | 1 | Obra-prima | Fênix — ciclo completo |

### 4.1 Cronograma

#### Semana 1: Rigs Base + Animações Base (CRÍTICO)
```
Dia 1-2:  quadruped_v01.blend (18 bones) — test deform
Dia 3-4:  biped_v01.blend (22 bones) — test facial
Dia 5:    flyer_v01.blend (16 bones) — test wings
Dia 6:    swimmer_v01.blend (14 bones) — test fins
Dia 7-10: Animações base (10 clips × 4 rigs = 40 actions)
          idle, walk, run, jump, celebrate, sleep, react_drop, react_mutation, evolve, skill_activate
```
**Validação:** Import no Studio → AnimationController → transitions suaves

#### Semana 2: Comuns (12) + Incomuns (10)
```
Quadrupeds (8): Corgi, Shiba, Golden Retriever, Husky, Fox, Cat, Rabbit, Raccoon
Bipeds (6): Monkey, Penguin, Meerkat, Bear, Panda, Koala
Flyers (4): Parrot, Owl, Bat, Butterfly
Swimmers (4): Goldfish, Axolotl, Dolphin, Turtle
```
**Pipeline:** Rig base → morph head/body → 1 accessory → export

#### Semana 3: Raros (8) + Épicos (6)
```
Raros (8): 
  - Corgi Real (crown, cape, custom walk)
  - Fox Kitsune (9 tails morph, glow eyes)
  - Cat Ninja (shuriken accessory, vanish anim)
  - Dragon Whelp (flyer rig + fire breath VFX)
  - Robot Dog (metallic mat, mechanical sounds)
  - Ghost Cat (translucent, float anim)
  - Crystal Fox (crystal geo, prismatic VFX)
  - Void Raven (void geo, swallow anim)

Épicos (6):
  - Phoenix Chick (fire trail, revive anim)
  - Cerberus Pup (3 heads, shared rig)
  - Kitsune Elder (9 tails animated, illusions)
  - Dragon Adolescent (flyer + fire breath skill)
  - Gryphon Cub (flyer + pounce skill)
  - Unicorn Foal (trail, heal aura VFX)
```

#### Semana 4: Lendários (3) + Mítico (1)
```
Lendários (3):
  - Phoenix Adult (full fire rig, cycle day/night visual, revive stack skill)
  - Ancient Dragon (custom rig, multiple breath types, territory VFX)
  - Celestial Gryphon (star trail, gravity skill, constellation VFX)

Mítico (1):
  - PHOENIX PRIME (mítico) — Renasce stack completa, ciclo vida/morte visual, aura única
```

#### Semana 5: Integração & Polish
```
- PetFactory Luau integration (hatch, equip 3, skills, evolve)
- Egg system (ovos por raridade, hatch animation)
- Skill system (passive + active, cooldowns, VFX sync)
- Evolution paths (comum → incomum → raro → épico → lendário)
- Pet UI (collection, stats, skills, equip)
- Performance test (10 pets no mapa)
```

---

## 5. Fase 3 — Mutation Factory (2 Semanas)

### Meta: 15 Mutações Completas (Material + Geometry + VFX)

| Semana | Foco |
|--------|------|
| **1** | SurfaceAppearances (15) + Particle configs + Shader prototypes |
| **2** | Geometry variants (Frozen, Crystal, Void, Transcendent) + Integration |

### 5.1 Entregáveis por Mutação

| Mutação | SurfaceAppearance | Geometry Delta | VFX/Script | Status |
|---------|-------------------|----------------|------------|--------|
| Normal | Base | — | — | Base |
| Golden | Gold PBR (metallic=1, rough=0.1) | — | Sparkles | ⏳ |
| Diamond | Diamond PBR (transmission=0.8) | — | Refraction highlight | ⏳ |
| Rainbow | Emission HSV cycle | — | Rainbow trail | ⏳ |
| Toxic | Neon green + emission | — | Gas particles | ⏳ |
| Frozen | Ice normal map | Ice crystals (geo) | Frost shader + physics mod | ⏳ |
| Electric | Energy emission | — | Arcs/beams + stun | ⏳ |
| Cosmic | Starfield texture | — | Orbit stars + magnetism | ⏳ |
| Glitched | — | — | RGB shift shader | ⏳ |
| Shadow | Vantablack | — | Invisibility + silhouette | ⏳ |
| Celestial | Opalescent | Orbiters (geo) | Gravity -40% | ⏳ |
| Infernal | Lava emission | — | Fire particles + burn | ⏳ |
| Neon | Neon PBR + pulse | — | Pulse sync music | ⏳ |
| Crystal | Glass (trans=0.9) | Shards (geo) | Shatter + fragment rescue | ⏳ |
| Void | Vantablack + distortion | Tendrils (geo) | Swallow adjacent | ⏳ |
| Prismatic | Chromatic | — | Chromatic aberration | ⏳ |
| Transcendent | Custom (3 mutações) | Custom model | Custom VFX combo | ⏳ |

---

## 6. Fase 4 — Environment & Polish (3 Semanas)

### 6.1 Supermercado (Semana 1)

| Asset | Qtd | Tris | LOD | Instancing |
|-------|-----|------|-----|------------|
| Gôndola base | 1 | 800 | LOD1 | 50+ |
| Gôndola canto | 1 | 600 | LOD1 | 20 |
| Prateleira modular | 4 | 300 | Não | 200+ |
| Carrinho mercado | 2 | 600 | LOD1 | 20 |
| Sinalização setor | 8 | 300 | Não | 50 |
| Props setor (caixas, sacolas) | 20 | 200 | Não | 100+ |
| Decoração teto (luminárias) | 10 | 400 | Não | 30 |
| Mezanino VIP | 1 | 2000 | LOD1,2 | 1 |

### 6.2 Restaurantes (Semana 2)

| Tier | Nome | Tris (ext) | Tris (int) | Peças Modulares |
|------|------|------------|------------|-----------------|
| 1 | Barraquinha | 1.5k | 800 | 5 |
| 2 | Lanchonete | 2.5k | 1.5k | 8 |
| 3 | Bistrô | 3.5k | 2.5k | 12 |
| 4 | Restaurante | 5k | 3.5k | 15 |
| 5 | Hotel Gourmet | 7k | 5k | 20 |
| 6 | Arranha-céu | 10k | 8k | 30 |

### 6.3 Hazards & Polish (Semana 3)

| Hazard | Variantes | Tris | VFX |
|--------|-----------|------|-----|
| Gates | Rotativo, Pistão, Cortina, Blindada | 800 | Telegraph glow |
| Conveyors | Reversível, Magnético, Gelado | 600 | Direction arrows |
| Wet Floor | Sabão, Óleo, Gelo | 400 | Ripple shader |
| Fans | Turbina, Industrial, Jet | 800 | Wind particles |
| NPC Carts | Compras, Bebê, Empilhadeira, Drone | 1k | Path preview |

---

## 7. Recursos Necessários

### 7.1 Equipe Mínima Recomendada

| Role | Fases | Dedicação |
|------|-------|-----------|
| **Tech Artist (Lead)** | 0-4 | 100% — Pipeline, rigs, shaders, integração |
| **3D Artist (Foods)** | 1 | 100% — 80 comidas |
| **3D Artist (Pets)** | 2 | 100% — 40 pets + rigs |
| **3D Artist (Env/Props)** | 3-4 | 100% — Mundo |
| **VFX Artist** | 3 | 50% — Mutações, skills, ambient |
| **Animator** | 1-2 | 50% — Animações pets/comidas |
| **Luau Developer** | 0-5 | 100% — Factories, integração, gameplay |

### 7.2 Ferramentas & Infra

| Item | Status |
|------|--------|
| Blender 5.3.1 | ✅ Instalado |
| Python 3.13 (interno) | ✅ |
| Roblox Studio | ✅ |
| VS Code + Rojo + MCP | ✅ |
| Git + GitHub | ✅ |
| CI/CD (GitHub Actions) | ⏳ Configurar na Semana 2 |
| Asset Manager (Roblox) | ✅ Para upload de texturas/AnimationIds |

---

## 8. Riscos e Mitigação

| Risco | Probabilidade | Impacto | Mitigação |
|-------|---------------|---------|-----------|
| **Scope creep Food/Pet** | Alta | Atraso 4+ sem | Templates rígidos, quotas por semana, revisão semanal |
| **Rig deformation issues** | Média | Retrabalho pets | Testar rigs no Studio ANTES de produzir pets (Semana 1 Fase 2) |
| **Animation import failures** | Média | Atraso pets | Validar 1 rig completo no Studio antes de batch |
| **Texture upload limits** | Baixa | Atraso materiais | Atlas textures, priorizar BaseColor+Normal, compressão |
| **Mobile performance** | Média | FPS < 30 | Pooling, culling, LODs, polycount budgets rígidos |
| **Blender version drift** | Baixa | Pipeline break | Fixar Blender 5.3.1 no CI, documentar breaking changes |
| **Roblox API changes** | Baixa | Runtime break | Testar no Studio semanalmente, versionar manifest |

---

## 9. Métricas de Sucesso (KPIs)

### Fase 0
- [ ] 4 docs completos
- [ ] 5 scripts automação funcionando
- [ ] 3 templates .blend versionados
- [ ] 6 assets protótipo importados no Studio
- [ ] 60 FPS mobile (20 instâncias)
- [ ] Manifest.json válido + completo

### Fase 1 (Food Factory)
- [ ] 80 comidas únicas no manifest
- [ ] 100% comidas têm idle animation
- [ ] 100% comidas têm StackPoint
- [ ] 15 mutações funcionais (material/geo/VFX)
- [ ] 0 comidas > budget polycount
- [ ] Import batch < 30 min (script)

### Fase 2 (Pet Factory)
- [ ] 4 rigs base validados no Studio
- [ ] 40 animações base (10×4) importadas
- [ ] 40 pets únicos no manifest
- [ ] Hatch → equip → skill loop funcional
- [ ] Evolution paths definidos
- [ ] 10 pets simultâneos no mapa @ 60 FPS

### Fase 3 (Mutation Factory)
- [ ] 15 SurfaceAppearances uploadadas
- [ ] 15 particle configs no manifest
- [ ] 4 geometry variants testadas
- [ ] Transcendent combo funcional

### Fase 4 (Environment)
- [ ] Supermercado completo (setores, hazards, pedestais)
- [ ] 6 restaurantes tiers visuais distintos
- [ ] 5 hazards com 4 variantes cada
- [ ] StreamingEnabled funcional
- [ ] LODs configurados

---

## 10. Checklist de Entrega por Fase

### Fase 0 — PRONTO PARA APROVAÇÃO QUANDO:
- [ ] `BLENDER_PIPELINE.md` completo
- [ ] `ASSET_ARCHITECTURE.md` completo
- [ ] `ART_DIRECTION.md` completo
- [ ] `ASSET_PRODUCTION_ROADMAP.md` completo
- [ ] `export_all.py` roda sem erro → gera manifest
- [ ] `validate_scene.py` detecta erros conhecidos
- [ ] `generate_manifest.py` consolida metadata
- [ ] `food_template.blend` + `pet_template.blend` + `prop_template.blend` versionados
- [ ] Component library (eyes, mouths, accessories) versionada
- [ ] **6 assets protótipo** importados e testados no Studio:
  - Morango (comum)
  - Hambúrguer Dourado (lendário)
  - Corgi (pet comum)
  - Gôndola modular (prop)
  - Idle animation (comida)
  - Frozen variant (mutation geometry)
- [ ] Performance validado: 60 FPS mobile, streaming OK, pooling OK
- [ ] Relatório final apresentado

---

## 11. Próximos Passos Imediatos (Esta Semana)

| Prioridade | Task | Responsável | Estimativa |
|------------|------|-------------|------------|
| **1** | Criar `export_all.py` | Tech Artist | 4h |
| **2** | Criar `validate_scene.py` | Tech Artist | 3h |
| **3** | Criar `generate_manifest.py` | Tech Artist | 2h |
| **4** | Criar `create_food_template.py` → `food_template.blend` | Tech Artist | 4h |
| **5** | Criar `create_pet_template.py` → `pet_template.blend` (quadruped) | Tech Artist | 6h |
| **6** | Criar `create_pet_template.py` → `biped`, `flyer`, `swimmer` rigs | Tech Artist | 8h |
| **7** | Modelar Morango (protótipo comum) | 3D Artist | 2h |
| **8** | Modelar Hambúrguer Dourado (protótipo lendário) | 3D Artist | 8h |
| **9** | Modelar Corgi (protótipo pet comum) | 3D Artist | 4h |
| **10** | Modelar Gôndola modular (protótipo prop) | 3D Artist | 3h |
| **11** | Testar import Studio (todos 6) | Tech Artist + Dev | 4h |
| **12** | Corrigir issues → validar pipeline | Tech Artist | 4h |

**Total estimado:** ~52h (~1.5 semana com foco total)

---

*Roadmap vivo — ajustar conforme validação da Fase 0.*