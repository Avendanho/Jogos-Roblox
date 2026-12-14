# Art Direction — DON'T DROP THE FOOD!

**Versão:** 1.0  
**Data:** 2026-12-13  
**Status:** Em desenvolvimento — Fase 0

---

## 1. Visão Artística

### 1.1 Pillars Visuais

| Pilar | Descrição | Referência |
|-------|-----------|------------|
| **Personalidade em Cada Comida** | Silhueta única, expressão facial, acessório característico — reconhecível em 50px | *Animal Crossing*, *Splatoon* |
| **Contraste Lúdico** | Comidas "fofas" em situações caóticas (equilíbrio, perigos, quedas cômicas) | *Fall Guys*, *Moving Out* |
| **Progressão Visual Clara** | Raridade = investimento artístico visível (comum → mítico) | *Pokémon*, *Genshin Impact* |
| **Identidade de Marca** | Paleta, mascote, iconografia consistentes — thumbnail reconhecível | *Among Us*, *Roblox top games* |
| **Acessibilidade Visual** | Alto contraste, telegraphs claros, colorblind-safe, reduce motion | *The Last of Us Part II* standards |

### 1.2 Moodboard Conceitual

```
ESTILO: "Toy Commercial Aesthetic" + "Saturday Morning Cartoon"

CORES: Saturadas, quentes, acolhedoras
FORMA: Arredondada, suave, "apertável" (squishy)
EXPRESSÃO: Olhos grandes, bocas expressivas, sobrancelhas móveis
DETALHE: Textura "plush" ou "vinyl toy" — não fotorrealista
ANIMAÇÃO: Squash & stretch, anticipation, follow-through, personality
```

---

## 2. Paleta de Cores (Brand Colors)

### 2.1 Cores Primárias (6 — Identidade da Marca)

| Nome | Hex | RGB | Uso |
|------|-----|-----|-----|
| **Foodie Orange** | `#FF6B35` | 255, 107, 53 | Botões primários, highlights, mascote |
| **Fresh Green** | `#2ECC71` | 46, 204, 113 | Sucesso, renda, natureza, "SALVOU!" |
| **Sky Blue** | `#3498DB` | 52, 152, 219 | UI secundária, água, gelo, velocidade |
| **Berry Pink** | `#E91E63` | 233, 30, 99 | Acentos, raridade Épica, pets fofos |
| **Golden Yellow** | `#F39C12` | 243, 156, 18 | Raridade Lendária, moedas, "MELHOR VALOR" |
| **Deep Navy** | `#1A2538` | 26, 37, 56 | Fundos, texto primário, sombras |

### 2.2 Cores Semânticas (Sistema)

| Função | Cor | Hex |
|--------|-----|-----|
| **Sucesso** | Fresh Green | `#2ECC71` |
| **Aviso** | Golden Yellow | `#F39C12` |
| **Erro/Perigo** | `#E74C3C` | 231, 76, 60 |
| **Info** | Sky Blue | `#3498DB` |
| **Raro** | `#9B59B6` | 155, 89, 182 |
| **Épico** | `#E91E63` | 233, 30, 99 |
| **Lendário** | `#F39C12` | 243, 156, 18 |
| **Mítico** | `#FF6B35` + `#9B59B6` (gradiente) | — |

### 2.3 Cores Neutras (UI)

| Nome | Hex | Uso |
|------|-----|-----|
| **Surface** | `#161D2D` | Cards, painéis |
| **Surface Elevated** | `#1E273B` | Modais, popups |
| **Surface Border** | `#2D3A52` | Bordas sutis |
| **Text Primary** | `#F0F4F8` | Texto principal |
| **Text Muted** | `#8899B3` | Texto secundário |
| **Text Dark** | `#0A0F1A` | Sobre fundos claros |

### 2.4 Gradientes de Marca

```lua
Gradientes = {
    Primary = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromHex("#FF6B35")),
        ColorSequenceKeypoint.new(1, Color3.fromHex("#F39C12"))
    }),
    Success = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromHex("#2ECC71")),
        ColorSequenceKeypoint.new(1, Color3.fromHex("#27AE60"))
    }),
    Legendary = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromHex("#F39C12")),
        ColorSequenceKeypoint.new(0.5, Color3.fromHex("#FF6B35")),
        ColorSequenceKeypoint.new(1, Color3.fromHex("#E74C3C"))
    }),
    Mythic = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromHex("#9B59B6")),
        ColorSequenceKeypoint.new(0.5, Color3.fromHex("#FF6B35")),
        ColorSequenceKeypoint.new(1, Color3.fromHex("#3498DB"))
    })
}
```

---

## 3. Tipografia

### 3.1 Fontes (Roblox Native)

| Uso | Fonte | Weight | Tamanho Base |
|-----|-------|--------|--------------|
| **Display/Logo** | `FredokaOne` | Regular | 32-48px |
| **Títulos UI** | `BuilderSans` | ExtraBold | 22-28px |
| **Subtítulos** | `BuilderSans` | SemiBold | 16-20px |
| **Corpo** | `BuilderSans` | Medium | 14-16px |
| **Legendas/Small** | `BuilderSans` | Medium | 12-13px |
| **Números (Moedas/Stats)** | `BuilderSans` | ExtraBold | 18-26px |

### 3.2 Escala Tipográfica (Responsiva)

```lua
-- Base: 14px @ 1080p
-- Mobile (< 720p): 0.85x
-- Tablet (720-1080p): 0.95x
-- Desktop (> 1080p): 1.0x
-- TV/Ultrawide: 1.15x
```

---

## 4. Iconografia

### 4.1 Princípios

- **Spritesheet único** — 512×512, grid 32×32 (256 icons)
- **Estilo "Outline + Fill"** — 2px stroke, cantos arredondados 4px
- **Consistência visual** — Mesmo peso de linha, mesma linguagem de forma
- **Acessibilidade** — Funcionam em 16×16px (legíveis)

### 4.2 Ícones Core (Obrigatórios)

| Categoria | Ícones | Exemplos |
|-----------|--------|----------|
| **Nav** | 5 | Índice (📋), Upgrades (⬆), Shop (🛒), Missões (📜), Config (⚙) |
| **Comidas** | 80+ | Silhueta simplificada de cada comida |
| **Pets** | 40+ | Headshot estilizado |
| **Mutações** | 17 | Símbolo único por mutação |
| **Hazards** | 5 | Gate, Conveyor, Wet, Fan, Cart |
| **UI States** | 20 | Check, X, Alert, Star, Heart, Coin, Gem, Lock, Unlock, New, Sale, Hot, VIP |
| **Raridades** | 7 | Common, Uncommon, Rare, Epic, Legendary, Mythic, Secret |

### 4.3 Spritesheet Layout

```
512x512 @ 32x32 grid = 16x16 = 256 slots

Row 0-1: Navigation (10)
Row 2-6: Foods (80) — silhuetas
Row 7-9: Pets (40) — headshots
Row 10: Mutations (17)
Row 11: Hazards (5)
Row 12-13: UI States (20)
Row 14: Rarities (7)
Row 15: Reserved (34)
```

---

## 5. Mascote: "Chef Pimenta" (Chef Pepper)

### 5.1 Design

```
ESPÉCIE: Pimenta vermelha antropomórfica
PERSONALIDADE: Entusiasmada, ligeiramente caótica, encorajadora
SILHUETA: Corpo arredondado, haste verde (chapéu de chef), olhos grandes expressivos
```

### 5.2 Variações

| Variante | Uso |
|----------|-----|
| **Neutro** | Loading screen, menu principal |
| **Feliz** | Sucesso, "SALVOU!", compra |
| **Preocupado** | Perigo alto, quase queda |
| **Celebrando** | Rebirth, conquista, mutação rara |
| **Dormindo** | Idle prolongado, tela de espera |
| **Fantasma** | Game over, comida caiu |

### 5.3 Expressões (Blend Shapes / Bones)

| Expressão | Parâmetros |
|-----------|------------|
| Neutro | Olhos abertos, boca relaxada |
| Sorriso | Olhos semicerrados, boca aberta curva ↑ |
| Riso | Olhos fechados, boca bem aberta |
| Surpresa | Olhos bem abertos, boca O, sobrancelhas ↑ |
| Preocupação | Olhos inclinados ↓ interna, boca reta |
| Determinação | Sobrancelhas ↓, olhos focados, boca firme |

---

## 6. Estilo de Modelagem (Blender)

### 6.1 Princípios Geométricos

| Princípio | Aplicação |
|-----------|-----------|
| **Formas Primárias Claras** | Silhueta legível → esferas, cubos, cilindros, cones compostos |
| **Arredondamento Universal** | Bevel 0.02-0.05m em TODAS arestas (shader ou geom) |
| **Proporções "Chibi"** | Cabeça 1/3 a 1/2 do corpo, olhos grandes, membros curtos |
| **Asymmetry Controlada** | Leve assimetria orgânica (não simétrico perfeito) |
| **Negative Space** | Silhueta legível com buracos/entradas (ex: donut, hambúrguer) |

### 6.2 Materiais PBR (Blender → Roblox)

#### Shader Base (Principled BSDF)

| Parâmetro | Valor Padrão | Variação por Material |
|-----------|--------------|----------------------|
| **Base Color** | Cor da comida | Texture ou cor sólida |
| **Metallic** | 0.0 (não-metal) | 1.0 para Golden/Diamond |
| **Roughness** | 0.7 (mate) | 0.1-0.3 para shiny |
| **Specular** | 0.5 (padrão) | Não exportado (Roblox calcula) |
| **Transmission** | 0.0 | 0.8-0.9 para Crystal/Glass |
| **Emission** | 0.0 | >0 para Neon/Radioactive/Cosmic |
| **Subsurface** | 0.0 | 0.1-0.3 para orgânicos (frutas, carnes) |
| **Clearcoat** | 0.0 | 0.5-1.0 para glazed/wet look |

#### Texture Maps (Bake → PNG 1024×1024)

| Map | Sufixo | Canais | Compressão |
|-----|--------|--------|------------|
| Base Color | `_BaseColor` | RGB | sRGB |
| Normal | `_Normal` | RGB (OpenGL) | Linear |
| Roughness | `_Roughness` | R | Linear |
| Metallic | `_Metallic` | R | Linear |
| Emission | `_Emission` | RGB | sRGB |
| AO (Ambient Occlusion) | `_AO` | R | Linear (bake) |

> **Atlas:** Múltiplos objetos pequenos compartilham atlas 1024×1024 (UV packing)

### 6.3 Geometria por Categoria

#### Comidas — Exemplos de Construção

```
MORANGO (Comum)
├── Body: UV Sphere (segments=16, rings=8) → scale Y=1.2
├── Seeds: DupliVerts em faces superiores (geom) OU Normal map
├── Leaf: Cone (radius=0.3, depth=0.5) → rotacionado
├── Face: Eye_RoundExpressive + Mouth_SmileSimple (components)
└── Rig: Root + Wobble (1 bone)

HAMBÚRGUER DOURADO (Lendário)
├── Bun_Top: Cylinder + Torus (sesame seeds = geom ou texture)
├── Patty: Cylinder (scale Z=0.3) → bevel edges
├── Cheese: Plane + bevel → "melt" shape keys
├── Lettuce: Plane + displace modifier (ruído)
├── Tomato: Cylinder (scale Z=0.15)
├── Bun_Bottom: Cylinder
├── Arms: 2× Cylinder (bicep) + Sphere (hand) → rig biped simplificado
├── Face: Eye_AlmondCool + Glasses_Aviator + Mouth_GrinMischievous
├── Accessory: Hat_Chef (toggleável)
└── Rig: Biped simplificado (12 bones) + facial (4 bones)

RAMEN ASSOMBRADO (Mítico)
├── Bowl: Cylinder (open top) → thickness 0.05
├── Broth: Cylinder (scale Z=0.6) → material translúcido + emission sutil
├── Noodles: Curve + bevel profile (12 strands) → rig "noodle" (12 bones)
├── Toppings: Egg (slice), Pork (slice), Green Onion (curves)
├── Ghost_Effect: Particle system (Blender) → export mesh animado OU Roblox VFX
├── Face: Eye_Hollow + Mouth_Wail (expressão fantasmagórica)
└── Rig: Custom (bowl root + noodle bones + ghost particles)
```

---

## 7. Animação — Princípios

### 7.1 12 Principles Applied

| Princípio | Aplicação em Comidas/Pets |
|-----------|---------------------------|
| **Squash & Stretch** | Wobble ao andar, impacto ao cair, "squish" ao empilhar |
| **Anticipation** | Inclinar antes de mover, "wind up" antes de pular |
| **Staging** | Silhueta clara em cada pose-chave |
| **Straight Ahead / Pose to Pose** | Pose-to-pose para idles, straight-ahead para partículas |
| **Follow Through** | Orelhas, cauda, chapéu continuam movendo após parar |
| **Slow In/Out** | Easing natural (cubic/quad) — nunca linear |
| **Arcs** | Movimentos em arcos, não linhas retas |
| **Secondary Action** | Piscar enquanto anda, cauda balançando |
| **Timing** | 60fps base — idle 60 frames, walk 30 frames |
| **Exaggeration** | Expressões faciais 1.5x, reações 2x |
| **Solid Drawing** | Volumes mantidos em 3D (rig mantém forma) |
| **Appeal** | Design carismático — "quero apertar" |

### 7.2 Especificações Técnicas

| Parâmetro | Valor |
|-----------|-------|
| **Frame Rate** | 60 FPS (Roblox padrão) |
| **Idle Loop** | 60-120 frames (1-2s) — seamless |
| **Walk/Run Cycle** | 30 frames (0.5s) — seamless |
| **One-shots** | 20-60 frames (0.33-1s) |
| **Root Motion** | OFF — Roblox move o character |
| **Keyframe Interpolation** | Bezier (auto) → bake to linear no export |
| **Bone Naming** | PascalCase: `Bone_Root`, `Bone_Head`, `Bone_Eye_L` |

---

## 8. Efeitos Visuais (VFX) — Mutações

### 8.1 Por Mutação (Blender vs Roblox)

| Mutação | Blender (Geo/Mat) | Roblox (Runtime) |
|---------|-------------------|------------------|
| **Normal** | Base | — |
| **Dourada** | Material Gold PBR | Highlight + ParticleEmitter (sparkles) |
| **Diamante** | Material Diamond (transmission=0.8) | Highlight (refração) + Trail |
| **Arcoíris** | Emission animada (HSV) | Color cycle script + Trail rainbow |
| **Radioativa** | Neon Green + Emission | ParticleEmitter (glow) + ScreenEffect |
| **Cósmica** | Starfield texture + Emission | ParticleEmitter (stars) + Magnetism script |
| **Gélida** | Ice material (normal map) | SurfaceAppearance + Physics modifier |
| **Elétrica** | Energy material + Emission | Beam/Trail (arcs) + Stun VFX |
| **Glitched** | — | ViewportFrame shader (RGB shift) |
| **Sombria** | Vantablack material | Alpha cutoff + Invisibility script |
| **Celestial** | Opalescent + Orbiters (geo) | Orbiters (MeshParts) + Gravity modifier |
| **Infernal** | Lava material + Emission | ParticleEmitter (fire) + ScreenEffect |
| **Neon** | Neon PBR + Emission pulse | Emission pulse script + Trail |
| **Cristal** | Glass (transmission=0.9) | Shatter geometry (delta) + Fragment VFX |
| **Vazio** | Vantablack + Distortion geo | Shader distortion + Swallow script |
| **Prismática** | Chromatic material | PostEffect (chromatic aberration) |
| **Transcendente** | Custom model (3 mutações) | Custom VFX combo |

### 8.2 Particle Systems (Referência Blender)

```
Golden Sparkles:
  - Type: Halo
  - Count: 20
  - Lifetime: 0.5-1.5s
  - Color: Gold → White
  - Size: 0.05-0.15
  - Physics: Brownian (0.1)

Cosmic Stars:
  - Type: Mesh (ico sphere ico 1)
  - Count: 30
  - Lifetime: 2-4s
  - Color: White → Blue → Purple
  - Size: 0.03-0.08
  - Physics: Orbital (slow)

Infernal Fire:
  - Type: Mesh (plane + flame texture)
  - Count: 40
  - Lifetime: 0.3-1s
  - Color: Red → Orange → Yellow
  - Size: 0.1-0.3
  - Physics: Wind (upward) + Turbulence
```

---

## 9. UI/UX Visual Standards

### 9.1 Componentes (Style Guide)

| Componente | Especificação |
|------------|---------------|
| **Botão Primário** | Gradiente Primary, raio 12px, sombra 4px, hover +3% scale, press -2% |
| **Botão Secundário** | Surface Elevated, border 2px Primary, raio 12px |
| **Card** | Surface Elevated, raio 16px, border 1px Surface Border |
| **Modal** | Surface, raio 20px, backdrop 48% Navy, animação spring 0.22s |
| **Barra de Progresso** | Track Navy, Fill Primary, raio 999px (pill), animação 0.1s |
| **Badge/Notificação** | Vermelho vibrante, raio 999px, pop spring 0.22s |
| **Tooltip** | Navy 90%, texto branco, raio 8px, delay 0.5s |

### 9.2 Motion Design

| Interação | Animação |
|-----------|----------|
| **Botão Hover** | Scale 1.03, 0.12s ease-out |
| **Botão Press** | Scale 0.96, 0.08s ease-out |
| **Modal Open** | Scale 0.9 → 1.0, Back ease-out, 0.22s |
| **Toast/Notification** | Slide down + fade, 0.3s |
| **"SALVOU!" Banner** | Scale 0.72 → 1.0, Back ease-out, 0.24s + hold 1.8s |
| **Floating Numbers** | Up 46px + fade, 0.85s quad ease-out |
| **Tab Switch** | Cross-fade 0.15s |
| **Loading** | Pulse 1.0 → 1.1 → 1.0, 1.5s loop |

### 9.3 Acessibilidade Visual

| Requisito | Implementação |
|-----------|---------------|
| **Contraste WCAG AA** | Texto: 4.5:1, UI: 3:1 — todas cores validadas |
| **Colorblind Safe** | Paleta testada (Protanopia, Deuteranopia, Tritanopia) — ícones + texto sempre |
| **Reduce Motion** | Desativa: shake, pop scales, banner springs, floating numbers — mantém: fades, slides |
| **Text Scale** | UI escala com `TextScaled` + `UITextSizeConstraint` (min 12, max 32) |
| **High Contrast Mode** | Toggle: Surface → Pure Black, Text → Pure White, Borders → 3px White |
| **Screen Reader** | `ScreenReader` labels em todos botões/icon buttons |

---

## 10. Referências Visuais (Moodboard)

### 10.1 Jogos de Referência

| Jogo | Elemento | Por que |
|------|----------|---------|
| **Animal Crossing** | Character design, expressões, "apertável" | Personalidade, fofura funcional |
| **Splatoon** | Silhuetas, cor, style, VFX | Identidade visual forte, legibilidade |
| **Fall Guys** | Física cômica, falha divertida | Equilíbrio como gameplay central |
| **Pokémon** | Raridade visual, evolução, coleção | Progressão colecionável clara |
| **Genshin Impact** | Elementos/mutações, VFX, UI | Sistema de reações visuais |
| **Among Us** | Silhueta icônica, thumbnail | Marca reconhecível instantaneamente |
| **Roblox: Pet Simulator** | Pets, ovos, hatch, raridade | Loop de coleta comprovado |

### 10.2 Artistas/Estilos

- **Toy Design:** Kidrobot, Funko Pop (proporções, vinyl look)
- **Character Design:** Yoshitaka Amano (silhuetas), Akira Toriyama (expressões)
- **Animation:** Disney 12 Principles, Studio Ghibli (follow-through, appeal)
- **VFX:** Steven Wong (League of Legends), Riot VFX style guide

---

## 11. Checklist de Qualidade Artística (Por Asset)

Antes de aprovar um asset:

- [ ] **Silhueta** — Reconhecível em 50×50px (thumbnail)
- [ ] **Personalidade** — Tem expressão, acessório ou detalhe único
- [ ] **Paleta** — Usa cores da marca (Foodie Orange, Fresh Green, etc.)
- [ ] **Materiais** — PBR consistente (Roughness/Metallic corretos)
- [ ] **Rig** — Deforma bem, sem stretching extremo
- [ ] **Animações** — Loop seamless, timing 60fps, appeal
- [ ] **Raridade** — Investimento visual proporcional (comum < lendário)
- [ ] **Mutação** — Variantes funcionam (material/geo/VFX)
- [ ] **Performance** — Polycount dentro do orçamento
- [ ] **Acessibilidade** — Legível com colorblind, high contrast, reduce motion

---

## 12. Entregáveis de Arte (Fase 0)

| Asset | Status | Responsável |
|-------|--------|-------------|
| Paleta de cores (Brand) | ✅ Definida | Art Direction |
| Tipografia | ✅ Definida | Art Direction |
| Spritesheet icons (base) | ⏳ Pendente | Artist |
| Mascote "Chef Pimenta" | ⏳ Pendente | Artist |
| Food template.blend | ⏳ Pendente | Tech Artist |
| Pet rigs (4 base) | ⏳ Pendente | Tech Artist |
| Component library (eyes, mouths, accessories) | ⏳ Pendente | Artist |
| Mutation material library (15) | ⏳ Pendente | Tech Artist |
| VFX reference particles | ⏳ Pendente | VFX Artist |

---

*Documento vivo — atualizar conforme direção de arte evolui.*