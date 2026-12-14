# Asset Architecture — DON'T DROP THE FOOD!

**Versão:** 1.0  
**Data:** 2026-12-13  
**Status:** Em desenvolvimento — Fase 0

---

## 1. Princípios Arquiteturais

### 1.1 Separação de Responsabilidades

| Camada | Responsabilidade | Tecnologia |
|--------|------------------|------------|
| **Source** | Modelagem, rigging, animação, materiais | Blender (.blend) |
| **Build** | Exportação, validação, otimização, manifest | Python (Blender API) |
| **Runtime** | Carregamento, instanciamento, pooling, mutações | Luau (Roblox) |
| **Content** | Definição de dados (raridades, stats, variants) | Luau Tables (Config) |

### 1.2 Fluxo de Dados

```
┌─────────────┐     ┌─────────────┐     ┌─────────────┐     ┌─────────────┐
│  ARTISTA    │────►│   BUILD     │────►│   RUNTIME   │────►│   PLAYER    │
│  (Blender)  │     │  (Python)   │     │   (Luau)    │     │  (Roblox)   │
└─────────────┘     └─────────────┘     └─────────────┘     └─────────────┘
       │                   │                   │                   │
  .blend files         .glb + manifest    FoodFactory/         Visual +
  Collections          textures            PetFactory/          Gameplay
  Naming convention    validation                                       
                       compression                                       
```

---

## 2. Organização de Assets

### 2.1 Estrutura de Pastas (Source)

```
assets/blender/
├── foods/
│   ├── common/                 # 25 comidas — template paramétrico
│   │   ├── base_meshes.blend   # Primitivas otimizadas (esfera, cubo, cilindro, cone)
│   │   ├── facial_features.blend # Olhos, bocas, sobrancelhas (collections por estilo)
│   │   ├── accessories.blend   # Chapéus, óculos, mochilas (collections)
│   │   └── rig_template.blend  # Armature base: Root + Wobble + Facial
│   ├── unique/                 # 10 épicos + 6 lendários + 3 míticos
│   │   ├── strawberry.blend
│   │   ├── golden_burger.blend
│   │   └── ...
│   └── variants/               # Deltas geométricos por mutação
│       ├── frozen/             # Geometria de gelo/cristais
│       ├── crystal/            # Fragmentos de cristal
│       ├── void/               # Tendrils de vazio
│       └── transcendent/       # Modelos únicos (3 mutações combinadas)
├── pets/
│   ├── rigs/
│   │   ├── quadruped_v01.blend    # 18 bones: Root, Spine×3, Neck, Head, Tail, 4×Leg
│   │   ├── biped_v01.blend        # 22 bones: + Arms, Hands, Facial
│   │   ├── flyer_v01.blend        # 16 bones: + Wings (shoulder, elbow, tip)
│   │   └── swimmer_v01.blend      # 14 bones: + Fins, Dorsal
│   ├── common/                 # 12 — usam rigs base + morphs
│   ├── rare/                   # 8 — head custom + 2 anims custom
│   ├── legendary/              # 3 — modelo + rig semi-custom
│   └── animations/             # 10 clips × 4 rigs = 40 actions
│       ├── idle.blend
│       ├── walk.blend
│       ├── run.blend
│       ├── jump.blend
│       ├── celebrate.blend
│       ├── sleep.blend
│       ├── react_drop.blend
│       ├── react_mutation.blend
│       ├── evolve.blend
│       └── skill_activate.blend
├── environments/
│   ├── supermarket/
│   │   ├── gondolas.blend
│   │   ├── carts.blend
│   │   ├── signage.blend
│   │   └── sector_props.blend
│   ├── restaurants/
│   │   ├── tier_1_barraca.blend
│   │   ├── tier_2_lanchonete.blend
│   │   ├── tier_3_bistro.blend
│   │   ├── tier_4_restaurante.blend
│   │   ├── tier_5_hotel.blend
│   │   └── tier_6_skyScraper.blend
│   └── vip_mezzanine.blend
├── props/
│   ├── hazards/
│   │   ├── gates.blend
│   │   ├── conveyors.blend
│   │   ├── fans.blend
│   │   └── npc_carts.blend
│   └── pedestals.blend
└── templates/
    ├── food_template.blend
    ├── pet_template.blend
    └── prop_template.blend
```

### 2.2 Estrutura de Pastas (Exported — Gerado)

```
assets/exported/
├── foods/
│   ├── common/        # 25 .glb + @idle.glb
│   ├── unique/        # 19 .glb + animações
│   └── variants/      # 15 mutações × deltas geométricos
├── pets/
│   ├── common/        # 12 .glb
│   ├── rare/          # 8 .glb
│   ├── legendary/     # 3 .glb
│   └── animations/    # 40 .glb (uma por clip por rig)
├── environments/
├── props/
└── manifest.json      # Mapa único runtime
```

---

## 3. Convenções Técnicas

### 3.1 Naming Convention (Obrigatório)

```
Pattern: {tipo}_{categoria}_{nome}_{variante}_v{versao}.{ext}

Tipos: food, pet, anim, prop, env
Categorias: common, uncommon, rare, epic, legendary, mythic, unique, variant, base
Variantes: frozen, golden, diamond, rainbow, toxic, cosmic, glacial, electric, glitched, shadow, celestial, infernal, neon, crystal, void, prismatic, transcendent
Versão: v01, v02... (incrementar em mudanças visuais/estruturais)

Exemplos:
food_common_strawberry_v01.glb
food_unique_goldenBurger_v01.glb
food_variant_strawberry_frozen_v01.glb
pet_common_corgi_v01.glb
pet_legendary_phoenix_v01.glb
anim_quadruped_idle_v01.glb
prop_supermarket_gondola_v01.glb
env_restaurant_tier3_v01.glb
```

### 3.2 Collections no Blender (Organização Interna)

Cada `.blend` deve usar collections hierárquicas:

```
Food_Strawberry/
├── Mesh_Strawberry_Body
├── Mesh_Strawberry_Leaf
├── Rig_Strawberry
│   ├── Bone_Root
│   ├── Bone_Wobble
│   └── Bone_Facial
├── StackPoint          # Empty — ponto de empilhamento
├── Collision_Strawberry # Mesh simplificado (opcional)
└── Materials/
    ├── Mat_Strawberry_Base
    └── Mat_Strawberry_Leaf
```

### 3.3 Origin e Escala

| Propriedade | Valor | Razão |
|-------------|-------|-------|
| **Origin** | Base do objeto (centro inferior) | Alinhamento no chão, StackPoint relativo |
| **Escala Blender** | 1 unidade = 1 metro | Padrão Blender |
| **Export Scale** | `global_scale=0.28` OU Scene Unit Scale 0.28 | 1 stud = 0.28m |
| **Y-Up** | `export_yup=True` | Roblox usa Y-Up |
| **Apply Transforms** | `export_apply=True` | Evita offsets no Studio |

---

## 4. Especificações por Tipo de Asset

### 4.1 Comidas (Food)

#### Estrutura Obrigatória

| Componente | Obrigatório | Detalhes |
|------------|-------------|----------|
| **Mesh Base** | ✅ | 1-6 MeshParts (body + parts) |
| **StackPoint** | ✅ | Empty no Blender → `stackPoint` no manifest |
| **Rig (Armature)** | ✅ | Mínimo: Root + Wobble bone |
| **Facial Rig** | Comum+ | Bones para olhos/boca (morph targets alternativo) |
| **Materials** | ✅ | 1-4 slots (Base, Accent, Face, Accessory) |
| **UVs** | ✅ | Não sobrepostos, margem 2px |
| **Collision Mesh** | Opcional | Mesh simplificado `Collision_*` → `CollisionFidelity=Hull` |
| **Animations** | ✅ | Idle (loop) mínimo |

#### Orçamentos por Raridade

| Raridade | Tris Máx | MeshParts | Materiais | Texturas | LOD |
|----------|----------|-----------|-----------|----------|-----|
| Comum | 500 | 1-2 | 2 | 2 | Não |
| Incomum | 800 | 2-3 | 3 | 3 | Não |
| Raro | 1.2k | 3-4 | 4 | 4 | LOD1 (60%) |
| Épico | 2k | 4-5 | 4 | 4 | LOD1 (50%) |
| Lendário | 3k | 5-6 | 5 | 5 | LOD1, LOD2 |
| Mítico | 5k | 6-8 | 6 | 6 | LOD1, LOD2, LOD3 |

#### Physics Profiles (Config Luau)

```lua
PhysicsProfiles = {
    sphere_small = { radius = 0.4, mass = 0.5, comOffset = Vector3.new(0, 0.3, 0) },
    sphere_medium = { radius = 0.6, mass = 1.0, comOffset = Vector3.new(0, 0.5, 0) },
    sphere_large = { radius = 0.8, mass = 1.5, comOffset = Vector3.new(0, 0.7, 0) },
    box_medium = { size = Vector3.new(1, 1, 1), mass = 1.2, comOffset = Vector3.new(0, 0.5, 0) },
    cylinder_medium = { radius = 0.5, height = 1.2, mass = 1.0, comOffset = Vector3.new(0, 0.6, 0) },
    burger_stack = { layers = 5, layerHeight = 0.25, mass = 2.0, comOffset = Vector3.new(0, 0.6, 0) },
    noodle_bowl = { radius = 0.7, height = 0.8, mass = 1.3, comOffset = Vector3.new(0, 0.4, 0), fluid = true },
}
```

### 4.2 Pets

#### Estrutura Obrigatória

| Componente | Obrigatório | Detalhes |
|------------|-------------|----------|
| **Mesh Base** | ✅ | 3-10 MeshParts (body, head, limbs, tail, ears) |
| **Rig Completo** | ✅ | Um dos 4 rigs base (quadruped/biped/flyer/swimmer) |
| **Facial Rig** | Raro+ | Bones ou morph targets para expressões |
| **Materials** | ✅ | 2-5 slots (Body, Accents, Eyes, Accessories) |
| **UVs** | ✅ | Atlas único 1024×1024 preferido |
| **Animations** | ✅ | 10 clips base + custom por raridade |
| **VFX Attachments** | Lendário+ | Empties para particle emitters |

#### Orçamentos por Raridade

| Raridade | Tris Máx | MeshParts | Materiais | Animações | LOD |
|----------|----------|-----------|-----------|-----------|-----|
| Comum | 1.5k | 3-4 | 3 | 8 (base) | LOD1 |
| Incomum | 2k | 4-5 | 3 | 9 (+1 custom) | LOD1 |
| Raro | 2.5k | 4-5 | 4 | 10 (+2 custom) | LOD1, LOD2 |
| Épico | 3.5k | 5-6 | 4 | 12 (+4 custom) | LOD1, LOD2 |
| Lendário | 5k | 6-8 | 5 | 15 (+7 custom) | LOD1, LOD2, LOD3 |
| Mítico | 8k | 8-10 | 6 | 20 (+10 custom) | Full LOD |

#### Rig Specs (Bones Obrigatórios)

**Quadruped (18 bones):**
```
Root
├── Spine_01, Spine_02, Spine_03
├── Neck
├── Head
│   ├── Eye_L, Eye_R
│   ├── Jaw
│   └── Ear_L, Ear_R
├── Tail_01, Tail_02, Tail_03
├── Front_Leg_L (Thigh, Shin, Paw)
├── Front_Leg_R (Thigh, Shin, Paw)
├── Rear_Leg_L (Thigh, Shin, Paw)
└── Rear_Leg_R (Thigh, Shin, Paw)
```

**Biped (22 bones):**
```
Root
├── Spine_01, Spine_02, Spine_03
├── Neck
├── Head
│   ├── Eye_L, Eye_R, Jaw, Brow_L, Brow_R
├── Clavicle_L, Clavicle_R
├── UpperArm_L, LowerArm_L, Hand_L (Finger bones opcional)
├── UpperArm_R, LowerArm_R, Hand_R
├── Thigh_L, Shin_L, Foot_L
└── Thigh_R, Shin_R, Foot_R
```

### 4.3 Props / Environment

| Tipo | Tris | MeshParts | Materiais | Colisão | Instancing |
|------|------|-----------|-----------|---------|------------|
| Gôndola | 800 | 1-2 | 2 | Hull | 50+ |
| Carrinho | 600 | 2-3 | 2 | Hull | 20 |
| Sinalização | 300 | 1 | 1 | Box | 100+ |
| Restaurante (total) | 5k | 10-15 | 5 | Por parte | 8 plots |
| Hazard | 1k | 2-3 | 3 | Hull | 20 ativos |
| Pedestal | 400 | 1 | 2 | Box | 12 |

---

## 5. Sistema de Mutações (Asset Variants)

### 5.1 Estratégia Híbrida

| Tipo de Variação | Implementação | Exemplo |
|------------------|---------------|---------|
| **Material Only** | SurfaceAppearance swap (Luau) | Golden, Diamond, Rainbow, Neon |
| **Color Tint** | `MeshPart.Color` + VertexColor | Toxic (verde), Radioactive |
| **Particles/VFX** | ParticleEmitter/Trail/Beam (Luau) | Cosmic, Electric, Infernal, Neon |
| **Geometry Delta** | Mesh separado anexado (Luau) | Crystal shards, Void tendrils, Frozen ice |
| **Full Replacement** | Modelo completo único | Transcendent, Celestial (raro) |

### 5.2 Manifest Entry para Mutações

```json
"mutationVariants": {
    "Golden": { "type": "material", "surfaceAppearance": "gold_pbr" },
    "Diamond": { "type": "material", "surfaceAppearance": "diamond_pbr" },
    "Frozen": { "type": "geometry", "model": "foods/variants/frozen/strawberry_v01.glb" },
    "Crystal": { "type": "geometry", "model": "foods/variants/crystal/strawberry_v01.glb", "shatter": true },
    "Void": { "type": "geometry", "model": "foods/variants/void/strawberry_v01.glb" },
    "Transcendent": { "type": "full", "model": "foods/variants/transcendent/strawberry_cosmic_void_diamond_v01.glb" }
}
```

---

## 6. Versionamento e Controle de Mudanças

### 6.1 Versionamento Semântico (Assets)

```
vMAJOR.MINOR.PATCH
- MAJOR: Mudança estrutural (rig, mesh base, proportions)
- MINOR: Nova variante, material, animação
- PATCH: Fix de UV, naming, polycount, export settings
```

### 6.2 Git Workflow

```
main
  ├── assets/blender/           # Sempre versionado
  ├── assets/documentation/     # Sempre versionado
  ├── assets/scripts/           # Sempre versionado
  ├── assets/textures/          # Sempre versionado
  └── assets/exported/          # .gitignore (gerado em CI)
```

### 6.3 Changelog (assets/documentation/CHANGELOG.md)

```markdown
## [1.2.0] - 2026-12-13
### Added
- food_common_strawberry_v01.glb
- pet_common_corgi_v01.glb
- anim_quadruped_idle_v01.glb
### Changed
- food_template.blend: StackPoint movido para Y=0.55
### Fixed
- validate_scene.py: checagem de vertex groups para meshes sem rig
```

---

## 7. Integração Runtime (Luau)

### 7.1 AssetManifest (Shared/AssetManifest.luau)

```lua
-- Carregado uma vez no bootstrap
local AssetManifest = require(ReplicatedStorage.Shared.AssetManifest)

-- Uso
local foodModel = AssetManifest.loadFood("strawberry")
local petModel = AssetManifest.loadPet("corgi")
local animationId = AssetManifest.getAnimation("quadruped", "idle")
local variantModel = AssetManifest.getMutationVariant("strawberry", "Frozen")
```

### 7.2 FoodFactory (Integração)

```lua
function FoodFactory.create(foodId, options)
    local manifest = AssetManifest.foods[foodId]
    local model = AssetManifest.loadModel(manifest.model)
    
    -- Aplica mutação
    if options.Mutation and options.Mutation ~= "Normal" then
        local variant = manifest.mutationVariants[options.Mutation]
        if variant then
            if variant.type == "material" then
                applySurfaceAppearance(model, variant.surfaceAppearance)
            elseif variant.type == "geometry" then
                model = applyGeometryVariant(model, variant.model)
            elseif variant.type == "full" then
                model = AssetManifest.loadModel(variant.model)
            end
        end
    end
    
    -- Configura StackPoint
    local stackPoint = model:FindFirstChild("StackPoint")
    if stackPoint then
        -- Alinhamento automático
    end
    
    return model
end
```

### 7.3 PetFactory (Integração)

```lua
function PetFactory.hatch(eggId)
    local petData = AssetManifest.pets[eggId]
    local model = AssetManifest.loadModel(petData.model)
    local rig = model:FindFirstChild("Rig") -- Armature
    
    -- Carrega animações
    local animator = Instance.new("Animator")
    animator.Parent = rig
    
    for animName, animId in pairs(petData.animations) do
        local animation = Instance.new("Animation")
        animation.AnimationId = animId
        local track = animator:LoadAnimation(animation)
        petData.animationTracks[animName] = track
    end
    
    return { model = model, rig = rig, data = petData, animator = animator }
end
```

---

## 8. Performance e Otimização

### 8.1 Compressão (Export)

- **Draco** — Compressão de geometria (ativar sempre)
- **MeshOptimizer** — Otimização de vertex/index buffer (ativar sempre)
- **Texture Compression** — KTX2/Basis Universal (futuro)

### 8.2 Object Pooling (Runtime)

```lua
-- Pool por tipo de comida
local FoodPools = {}
function getPooledFood(foodId)
    local pool = FoodPools[foodId]
    if not pool then pool = {}; FoodPools[foodId] = pool end
    
    for _, obj in ipairs(pool) do
        if not obj.InUse then
            obj.InUse = true
            return obj
        end
    end
    
    local new = FoodFactory.create(foodId)
    new.InUse = true
    table.insert(pool, new)
    return new
end
```

### 8.3 Streaming & Culling

- `StreamingEnabled = true` no Workspace
- `Model.StreamingMode = Enum.ModelStreamingMode.Atomic`
- Culling por distância (já em `FoodIdleController`: 60 studs)
- LOD automático via `Model.LODs` (configurar no Studio)

---

## 9. Checklist de Conformidade (Por Asset)

Antes de considerar um asset "pronto":

- [ ] `.blend` em `assets/blender/` com collections organizadas
- [ ] Naming convention respeitada
- [ ] Origin na base, escala aplicada (1,1,1)
- [ ] Mesh triangulado (polígonos ≤ 3 vértices)
- [ ] UVs válidos (sem overlaps, margem 2px)
- [ ] Materiais PBR (BaseColor, Normal, Roughness, Metallic, Emission opcional)
- [ ] StackPoint (comidas) / Rig completo (pets)
- [ ] Vertex groups se rigged
- [ ] Polycount dentro do orçamento da raridade
- [ ] Export GLB válido (testado no Studio)
- [ ] SurfaceAppearance funcionando no Studio
- [ ] Animações importadas → AnimationIds no manifest
- [ ] Colisão configurada (Box/Hull, não Precise)
- [ ] Manifest.json atualizado
- [ ] Testado em playtest (mobile + desktop)

---

## 10. Referências

- [BLENDER_PIPELINE.md](./BLENDER_PIPELINE.md) — Pipeline de exportação
- [ART_DIRECTION.md](./ART_DIRECTION.md) — Direção de arte, estilo, referências
- [ASSET_PRODUCTION_ROADMAP.md](./ASSET_PRODUCTION_ROADMAP.md) — Cronograma de produção
- [Roblox MeshPart Documentation](https://create.roblox.com/docs/reference/engine/classes/MeshPart)
- [Roblox SurfaceAppearance](https://create.roblox.com/docs/reference/engine/classes/SurfaceAppearance)
- [glTF 2.0 Specification](https://github.com/KhronosGroup/gltf/tree/main/specification/2.0)

---

*Documento vivo — atualizar conforme arquitetura evolui.*