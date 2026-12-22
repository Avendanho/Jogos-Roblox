# 🎨 Estilo Visual e Experiência

> ✅ definido · 🟡 a confirmar · ❓ em aberto
>
> Referências em [`Inspiração/`](../Inspiração/). Elas orientam **estilo e legibilidade**; não copiamos mapas, personagens ou artes de outros jogos.

## 1. Identidade
- ✅ **Micro-chefs em uma cozinha gigante** (escala Toy Story / Ratatouille): o jogador é minúsculo.
- ✅ Texturas **cartunizadas** e saturação um pouco alta.
- ✅ Blocos com **pinos (studs)**, típicos do Roblox, no chão, paredes e estruturas.
- ✅ Sem texturas realistas padrão do Roblox (`Grass`, `Cobblestone`, `Slate`, `Sand`, `WoodPlanks`, `Brick`), sem texturas ruidosas geradas por IA e sem ilhas de grama no lobby.

## 2. Referências
| Imagem | O que aproveitar |
|---|---|
| `referencia-chao-e-estilo-visual` | Piso com studs, cores vivas. |
| `referencia-mapa` | Bases lado a lado, placa com o dono, zona de coleta marcada no chão. |
| `Referencia-de-estruturas-interagiveis` | Portal e barracas chamativos, com nome flutuante. |
| `referencia-de-mob` | Criaturas grandes e simples, com nome, raridade e `$/s` acima. |
| `referencia-estilo-de-fonte` | Texto grosso e arredondado, branco com contorno preto. |

## 3. Cenários
- ✅ **Lobby:** bancada de cozinha gigante e fechada, com armários, prateleiras, potes, fogão, geladeira, luminárias e um janelão que mostra o céu e o clima atual.
- ✅ **Portal:** um só, no centro, que se transforma fisicamente a cada [mundo](funcionalidades/mundos-e-clima.md).
- ✅ **Bases:** espaços abertos, com ponto de coleta visível. Ver [Base](funcionalidades/base.md).
- ✅ Todo objeto sólido tem **colisão real**; nada atravessável.
- ✅ Sem peças sobrepostas piscando (z-fighting).

## 4. Comidas e personagens
- ✅ Comidas com olhos expressivos, sobrancelhas, boca e pernas.
- ✅ **Contorno preto** em comidas, personagens e pets, nunca no cenário. É a identidade visual do projeto.

## 5. Interface e áudio
- ✅ O jogador entra **direto no jogo**, sem menu inicial, na frente da própria base.
- ✅ Interface limpa, responsiva, 100% em português, sem texto cortado e sem cobrir a barra superior do Roblox.
- ✅ Toda a interface é **chamativa, com ícones e cores**, para dar vontade de evoluir ou de gastar com Robux.
- ✅ **Prioridade: retorno visual.** Pegar algo raro ou progredir sempre tem uma resposta forte na tela.
- ✅ Músicas longas (60 a 180 s), leves, com botão de silenciar.

## 6. Modelos 3D
Há dois kits gratuitos em `assets/`: **Kenney Food Kit** e **KayKit Restaurant Bits**.

- ✅ Os modelos dos kits são sempre **adaptados** ao estilo do jogo (Blender 5.3 ou Studio), nunca usados crus.
- ✅ Ao exportar `.glb` para o Roblox:
  - **desligar a compressão Draco** (`export_draco_mesh_compression_enable = False`), ou o modelo vira um cubo invisível;
  - **embutir a textura PNG**, ou o modelo aparece cinza.
- ❓ Testar se os kits combinam com o estilo de studs.
