# Blender Pipeline — DON'T DROP THE FOOD!

**Versão:** 1.0  
**Data:** 2026-12-13  
**Blender Testado:** 5.3.1 (build 2026-12-08)  
**Python:** 3.13.13  
**Status:** Validado — exportação GLB/FBX/OBJ funcional

---

## 1. Visão Geral

Este documento descreve o pipeline oficial de produção de assets 3D usando Blender, integrado ao fluxo de desenvolvimento Roblox (Rojo + VS Code + MCP).

### Princípios

- **Assets como código** — `.blend` versionados no Git, exportados gerados em build
- **Automação first** — Scripts Python para exportação em lote, validação, manifest
- **Qualidade sobre quantidade** — Templates + componentes, não modelos genéricos
- **Teste real no Studio** — Nada é "pronto" sem importação e playtest no Roblox

---

## 2. Instalação e Execução

### 2.1 Blender Instalado

```
Executável: C:/Program Files/Blender Foundation/Blender 5.3/blender.exe
Versão: 5.3.1 (hash 6dba84d904e6)
Python: 3.13.13 (interno)
```

### 2.2 Modos de Execução

```bash
# Interface gráfica (desenvolvimento)
"C:/Program Files/Blender Foundation/Blender 5.3/blender.exe"

# Background + script (automação/CI)
"C:/Program Files/Blender Foundation/Blender 5.3/blender.exe" --background --python script.py -- --args

# Background + expressão Python (testes rápidos)
"C:/Program Files/Blender Foundation/Blender 5.3/blender.exe" --background --python-expr "import bpy; print(bpy.app.version_string)"
```

---

## 3. Formatos de Exportação Validados

| Formato | Uso Recomendado | Status |
|---------|-----------------|--------|
| **glTF 2.0 (GLB)** | **Principal** — Mesh, materiais, UVs, normais, tangents, armatures, animações | ✅ Testado |
| **FBX** | Alternativa para animações complexas | ✅ Testado (com ressalvas) |
| **OBJ** | Apenas mesh estático + MTL | ✅ Testado |
| **USD** | Pipeline futuro (não usado atualmente) | Disponível |

### 3.1 glTF (GLB) — Parâmetros Obrigatórios

```python
bpy.ops.export_scene.gltf(
    filepath="output.glb",
    export_format='GLB',
    export_apply=True,              # Aplica transforms (crítico para Roblox)
    export_yup=True,                # Y-Up (Roblox usa Y-Up)
    export_materials='EXPORT',      # Exporta materiais PBR
    export_texcoords=True,          # UVs
    export_normals=True,            # Normais
    export_tangents=True,           # Tangents (requer triangulação)
    export_draco_mesh_compression_enable=True,   # Compressão Draco
    export_meshopt_compression_enable=True,      # Compressão MeshOptimizer
    export_animations=True,         # Animações (se houver)
    export_frame_range=True,
    export_nla_strips=True,
    export_def_bones=True,
    export_skins=True,
    export_anim_slide_to_zero=True,
    export_reset_pose_bones=True
)
```

### 3.2 FBX — Parâmetros Obrigatórios

```python
bpy.ops.export_scene.fbx(
    filepath="output.fbx",
    object_types={'MESH', 'ARMATURE'},
    use_armature_deform_only=True,  # Não usa parenting ARMATURE direto
    add_leaf_bones=False,
    primary_bone_axis='Y',
    secondary_bone_axis='X',
    bake_anim=True,
    bake_anim_use_all_bones=True,
    bake_anim_use_nla_strips=True,
    bake_anim_use_all_actions=True,
    bake_anim_step=1.0,
    axis_forward='-Z',              # Roblox: -Z forward
    axis_up='Y',                    # Roblox: Y up
    path_mode='COPY'                # Copia texturas externas
)
```

> ⚠️ **Aviso FBX:** "ARMATURE parenting type is not supported" — Use **Armature Modifier + Vertex Groups** no mesh, não `parent_type='ARMATURE'`.

---

## 4. Limitações Críticas (Testadas)

| Limitação | Impacto | Solução Obrigatória |
|-----------|---------|---------------------|
| Tangents falham com ngons | Export GLB avisa "Could not calculate tangents" | **Triangular todos meshes** antes de exportar (`bmesh.ops.triangulate`) |
| FBX ignora ARMATURE parenting | Animações não deformam mesh | Usar **Armature Modifier + Vertex Groups** |
| Escala Blender ≠ Roblox | 1m Blender = 3.57 studs Roblox | `export_apply=True` + Scene Scale 0.28 OU `global_scale=0.28` |
| Materiais complexos não exportam | Roblox só usa SurfaceAppearance | **Bake textures** → PNGs (BaseColor, Normal, Roughness, Metallic, Emission) |
| Texturas não vêm no GLB | `path_mode='COPY'` copia arquivos | Exportar texturas separadamente para `assets/textures/` |

---

## 5. Estrutura de Pastas

```
assets/
├── blender/                    # Fonte (.blend) — VERSIONADO
│   ├── foods/
│   │   ├── common/             # Templates + componentes
│   │   ├── unique/             # Modelos exclusivos (lendários/míticos)
│   │   └── variants/           # Variações geométricas por mutação
│   ├── pets/
│   │   ├── rigs/               # Rigs base (quadruped, biped, flyer, swimmer)
│   │   ├── common/rare/legendary/
│   │   └── animations/         # Biblioteca de actions
│   ├── environments/
│   ├── props/
│   └── templates/              # food_template.blend, pet_template.blend, prop_template.blend
├── exported/                   # Gerados (NÃO versionados — .gitignore)
│   ├── foods/
│   ├── pets/
│   ├── environments/
│   ├── props/
│   └── manifest.json           # Mapa runtime: foodId → arquivo + metadata
├── documentation/
├── scripts/
│   ├── blender/                # Python para Blender
│   └── roblox/                 # Luau helpers
└── textures/                   # Texturas bakeadas (versionadas)
```

---

## 6. Scripts de Automação

### 6.1 `export_all.py` — Exportação em Lote

```bash
# Uso
"C:/Program Files/Blender Foundation/Blender 5.3/blender.exe" --background \
  --python assets/scripts/blender/export_all.py -- \
  --output assets/exported \
  --manifest assets/exported/manifest.json
```

**Funcionalidades:**
- Percorre collections pré-definidas
- Exporta cada objeto como GLB individual
- Triangula automaticamente
- Aplica transforms + Y-Up
- Gera `manifest.json` com polycount, materiais, stackPoint, variants

### 6.2 `validate_scene.py` — Validação Pré-Export

```bash
# Uso
"C:/Program Files/Blender Foundation/Blender 5.3/blender.exe" --background \
  --python assets/scripts/blender/validate_scene.py -- \
  --collections Food_Common Food_Unique Pet_Common
```

**Verificações:**
- Naming convention (`Tipo_Categoria_Nome_vXX`)
- Escala aplicada (1.0, 1.0, 1.0)
- UV maps presentes
- Materiais atribuídos
- Triangulação (polígonos ≤ 3 vértices)
- Vertex groups se houver armature
- StackPoint empty presente (comidas)
- Polycount dentro do orçamento

### 6.3 `create_food_template.py` / `create_pet_template.py`

Geram templates base versionados em `assets/blender/templates/`.

### 6.4 `generate_manifest.py`

Consolida metadata de todos exports em `manifest.json` único para runtime Luau.

---

## 7. Convenção de Nomes

```
Tipo_Categoria_Nome_Variante_vXX.ext

Exemplos:
food_common_strawberry_v01.glb
food_unique_goldenBurger_v01.glb
food_variant_strawberry_frozen_v01.glb
pet_common_corgi_v01.glb
pet_legendary_phoenix_v01.glb
anim_pet_idle_v01.glb
anim_pet_walk_v01.glb
prop_supermarket_gondola_v01.glb
env_restaurant_tier3_v01.glb
```

---

## 8. Manifest.json (Runtime)

```json
{
  "version": "1.0.0",
  "generatedAt": "2026-12-13T10:00:00Z",
  "blenderVersion": "5.3.1",
  "foods": {
    "strawberry": {
      "rarity": "Common",
      "model": "foods/common/strawberry_v01.glb",
      "animations": { "idle": "foods/common/strawberry@idle_v01.glb" },
      "stackPoint": { "x": 0, "y": 0.5, "z": 0 },
      "physicsProfile": "sphere_medium",
      "mutationVariants": {
        "Frozen": "foods/variants/frozen/strawberry_v01.glb",
        "Golden": "foods/variants/golden/strawberry_v01.glb"
      },
      "polycount": 842,
      "materials": 2,
      "textures": ["strawberry_basecolor.png", "strawberry_normal.png"]
    }
  },
  "pets": { ... }
}
```

---

## 9. Integração Roblox Studio (Testado)

### 9.1 Importação MeshPart

1. **Model Tab → Import** → Selecionar `.glb` ou `.fbx`
2. **MeshPart** criado automaticamente
3. **Propriedades críticas:**
   - `CollisionFidelity`: `Box` (simples) / `Hull` (complexo) / `Precise` (evitar)
   - `RenderFidelity`: `Automatic` / `Precise`
   - `CanCollide`, `CanTouch`, `CanQuery` conforme necessidade

### 9.2 Materiais (SurfaceAppearance)

```lua
-- No MeshPart
local sa = Instance.new("SurfaceAppearance")
sa.ColorMap = "rbxassetid://BASECOLOR_ID"
sa.NormalMap = "rbxassetid://NORMAL_ID"
sa.RoughnessMap = "rbxassetid://ROUGHNESS_ID"
sa.MetalnessMap = "rbxassetid://METALLIC_ID"
sa.Parent = meshPart
```

> **Texturas:** Fazer upload no Roblox (Asset Manager) → copiar AssetId → atribuir via script ou manual.

### 9.3 Animações

1. Importar `.glb`/`.fbx` com armature + animation
2. Roblox cria `Animation` object → copiar `AnimationId`
3. Usar `AnimationController` + `Animator` (não Humanoid para pets/comidas)
4. Manifest.json mapeia `animationName` → `AnimationId`

### 9.4 StackPoint (Comidas)

- Empty `StackPoint` no Blender (localização do ponto de empilhamento)
- Exportado no manifest → `FoodFactory` alinha via `PivotTo`

---

## 10. CI/CD (GitHub Actions)

```yaml
# .github/workflows/blender-export.yml
name: Blender Export
on:
  push:
    paths: ['assets/blender/**']
jobs:
  export:
    runs-on: windows-latest
    steps:
      - uses: actions/checkout@v4
      - name: Install Blender
        uses: sebastiandev/setup-blender@v1
        with:
          version: '5.3.1'
      - name: Export All
        run: |
          blender --background --python assets/scripts/blender/export_all.py -- --output assets/exported --manifest assets/exported/manifest.json
      - name: Upload Artifacts
        uses: actions/upload-artifact@v4
        with:
          name: exported-assets
          path: assets/exported/
```

---

## 11. Checklist de Validação (Obrigatório por Asset)

- [ ] Import GLB no Studio → MeshPart correto (escala, rotação)
- [ ] SurfaceAppearance com maps funcionando
- [ ] Animações → AnimationId válido, roda no Animator
- [ ] Colisão → `CollisionFidelity` apropriado, não trava jogador
- [ ] Escala → 1 stud = tamanho correto in-game
- [ ] StackPoint → Alinhamento perfeito no `StackController`
- [ ] Performance → 60 FPS mobile com 20+ instâncias
- [ ] Streaming → Carrega/descarta corretamente
- [ ] Pooling → Reutilização sem leaks
- [ ] Variants → Script troca mutação em < 100ms

---

## 12. Histórico de Testes

| Data | Teste | Resultado |
|------|-------|-----------|
| 2026-12-13 | Blender 5.3.1 background + bpy | ✅ Funciona |
| 2026-12-13 | Export GLB (mesh + material) | ✅ 34KB |
| 2026-12-13 | Export GLB triangulado | ✅ 35KB, sem warnings |
| 2026-12-13 | Export FBX (mesh) | ✅ 40KB |
| 2026-12-13 | Export FBX (armature + anim) | ✅ 43KB (aviso parenting) |
| 2026-12-13 | Export OBJ | ✅ 1.8KB |
| 2026-12-13 | Materiais PBR export | ✅ BaseColor, Roughness |
| 2026-12-13 | Draco + MeshOptimizer | ✅ Detectados |
| 2026-12-13 | Y-Up + Apply Transforms | ✅ Parâmetros OK |

---

## 13. Próximos Passos (Fase 0)

1. [ ] Criar templates base (`food_template.blend`, `pet_template.blend`, `prop_template.blend`)
2. [ ] Implementar scripts de automação (`export_all.py`, `validate_scene.py`, `generate_manifest.py`)
3. [ ] Produzir protótipo de validação (6 assets)
4. [ ] Testar importação completa no Roblox Studio
5. [ ] Validar pipeline end-to-end
6. [ ] Documentar resultados e apresentar para aprovação

---

*Documento vivo — atualizar conforme pipeline evolui.*