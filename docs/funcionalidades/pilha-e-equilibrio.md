# ⚖️ Pilha e Equilíbrio

> ✅ definido · 🟡 a confirmar · ❓ em aberto

## Fluxo de captura ✅
1. O jogador se aproxima de uma [comida](comidas.md), tendo os atributos necessários, e aperta **E**.
2. Começa o **minigame de equilíbrio**, como a pesca do Stardew Valley.
3. Ele precisa equilibrar a comida por um tempo, que **varia com a raridade**.
4. O jogador **pode andar** durante o minigame.
5. Vencendo, o minigame termina e ele **corre normalmente** com a comida na mão até o [portal](mundos-e-clima.md) e depois à [base](base.md).

Equilibrar é uma etapa da **captura**. Depois de vencer, não há minigame na volta.

## Pilha ✅
- O jogador empilha as comidas que capturou.
- A pilha tem um limite, que começa em **1** e aumenta com upgrades.

## Como o minigame aparece 🟡

```text
      ├──────────[▓▓▓▓▓ zona verde ▓▓▓▓▓]──────────┤
                         ▲ comida balançando

      progresso  [████████░░░░░░░░]
```

Como na pesca do Stardew Valley: a comida balança sozinha pela barra, o jogador move a zona verde para mantê-la dentro e uma barra de progresso enche enquanto consegue. Os controles no PC e no celular ainda serão definidos.

## Implementação atual
- ✅ O [tapa](tapa.md) derruba a pilha inteira.
- ✅ O limite da pilha pode ser mudado pelo [modo debug](../ARQUITETURA.md#modo-debug).
- ✅ Quando a captura não termina em vitória (falha, tapa ou morte), a comida **cai no lugar onde o jogador estava**, e não onde ele apertou E. Qualquer um pode pegá-la, e o ponto original renasce com outra comida.
- 🟡 **Falhar no minigame** cancela a captura e a pilha atual é mantida.
- 🟡 Com pilha maior que 1, **cada captura tem o seu minigame**.
- 🟡 **Levar um tapa durante o minigame** cancela a captura. Durante o minigame, o jogador não dá tapa.
- 🟡 **Comida caída no chão** também exige o minigame e some 15 s depois de cair. Errar o minigame não renova o prazo.
- 🟡 **Morrer ou sair do jogo** derruba a pilha.
- Os números estão em `src/shared/Config/Stack.luau` e `Balance.luau`. Os blocos de teste, em `Placeholders.luau` (**desligar antes de publicar**).

## 🎨 Gráficos pendentes
Código e testes concluídos. Para a etapa de gráficos:

- [ ] Modelos das comidas no lugar dos blocos de teste
- [ ] Animação ou pose do personagem segurando a pilha (hoje ela flutua à frente dele)
- [ ] Balanço da pilha ao correr
- [ ] Interface do minigame (hoje são barras simples) e do contador da pilha
- [ ] Sons e efeitos de começar, vencer e falhar no minigame
- [ ] Efeito da pilha caindo e da comida sumindo no chão

## Em aberto
- ❓ Limite máximo da pilha.
- ❓ A força deixa o equilíbrio mais fácil?
