# 👋 Tapa (PvP)

> ✅ definido · 🟡 a confirmar · ❓ em aberto

## Regras
- ✅ O tapa derruba **a pilha inteira** ([o que acontece com a comida](comidas.md#comida-derrubada)).
- ✅ O jogador atingido é **arremessado**, cai em **ragdoll** e demora um tempo para levantar.
- ✅ O tapa tem tempo de recarga configurável.
- ✅ O **lobby é zona segura**: o tapa só funciona nos mundos.
- ✅ Usa um **item** dedicado, que **todo jogador já começa tendo**. O atual é provisório (um bloco na mão).
- ✅ O tapa sai ao **clicar com o botão esquerdo** segurando o item, com outro jogador por perto.
- ✅ Quem bate faz uma **animação de golpe cômica e exagerada**, e o acerto toca um **som de soco**.
- ✅ O arremesso é uma **parábola não muito grande**, como um golpe de desenho animado.
- 🟡 Alcance, ângulo, tamanho da parábola, tempo no chão e recarga têm valores provisórios em `src/shared/Config/Slap.luau`, para ajustar jogando.

## Ragdoll
É o efeito de "boneco mole": as juntas do personagem deixam de ser rígidas, a física assume, aplicamos um empurrão e, passado o tempo, o personagem volta a ficar de pé.

## 🎨 Gráficos pendentes
Código e testes concluídos. Para a etapa de gráficos:

- [ ] Modelo e textura do item do tapa (hoje é um bloco cor de pele na mão)
- [ ] Ícone do item na barra de itens (hoje não tem)
- [ ] Efeito visual de impacto no acerto (hoje só tem o som)
- [ ] Polimento da animação de golpe (hoje é feita por poses em código, em `src/client/Animation/SlapSwing.luau`)
- [ ] Trocar o som de soco por um de origem garantida antes de lançar (o atual é de um usuário da loja do Roblox)

## Em aberto
- ❓ Força do arremesso, tempo no chão e tempo de recarga.
- ❓ Quem não carrega nada pode levar tapa?
- ❓ Há proteção depois de levantar, para não apanhar em sequência?
