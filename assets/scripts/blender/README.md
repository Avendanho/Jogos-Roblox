# Scripts do Blender — geração de comidas

Scripts Python para criar novas comidas no **Blender 5.3+** e exportar para o Roblox. O visual esperado está no [Estilo Visual](../../../docs/ESTILO-VISUAL.md) e as regras das comidas em [Comidas](../../../docs/funcionalidades/comidas.md).

> ⚠️ Estes scripts vêm do protótipo e **não foram testados** contra as definições atuais. Ver as pendências no fim.

## O que uma comida precisa ter
- Olhos expressivos, sobrancelhas, boca e **pernas** (ela corre quando é derrubada).
- **Contorno preto**.
- Texturas cartunizadas e cores saturadas.

## Scripts úteis para comidas
| Script | Para que serve |
|---|---|
| `create_food_template.py` | Cria um arquivo base com rosto animável e pontos de empilhamento |
| `create_component_library_batch.py` | Gera olhos, bocas e acessórios reutilizáveis |
| `phase1_food_factory.py` | Gera comidas em lote por raridade (`common` a `mythic`) |
| `hubkit/hubkit_lib.py` | Biblioteca com importação de modelos dos kits e **contorno preto** (`add_outline`) |
| `validate_scene.py` | Confere nomes, malha, UVs, rig e número de triângulos |
| `export_all.py` | Exporta os `.blend` para `.glb` |

## Como usar
Os comandos partem desta pasta, com o `blender` no PATH (no Windows, normalmente `C:\Program Files\Blender Foundation\Blender 5.3\blender.exe`).

```bash
# Arquivo base de comida
blender --background --python create_food_template.py -- --output <saida>/food_template.blend

# Comidas em lote (ver "Pendências" antes)
blender --background --python phase1_food_factory.py -- --tier common --count 5

# Validar um arquivo
blender --background --python validate_scene.py -- --file <comida>.blend --category foods --output validacao.json

# Exportar
python export_all.py --input <pasta_dos_blend> --output <pasta_de_saida> --manifest <pasta_de_saida>/manifest.json
```

## Regras de exportação para o Roblox
- **Compressão Draco desligada**, ou o modelo vira um cubo invisível.
- **Textura PNG embutida** no `.glb`, ou o modelo aparece cinza.
- Aplicar as transformações antes de exportar (`Ctrl+A → All Transforms`).
- Toda malha com mapa UV.
- Animações em 30 FPS, osso raiz chamado `root`.
- Depois de importar no Studio, conferir tamanho, textura e contorno.

## Pendências antes de produzir comidas
- **Caminhos fixos:** `phase1_food_factory.py` e `create_component_library_batch.py` apontam para uma pasta de outro computador (`C:\Users\adrie\...`). Precisam usar caminho relativo.
- **Contorno:** a fábrica de comidas não aplica o contorno preto; integrar o `add_outline`.
- **Pernas:** o rig das comidas tem rosto, mas não tem pernas.
- **Kits:** a fábrica modela as comidas do zero; falta um fluxo que parta do Kenney Food Kit.
- **Textura:** confirmar que a exportação gera PNG embutido (a configuração cita WebP).
