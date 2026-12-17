# 🍓 Comidas (mobs)

> ✅ definido · 🟡 a confirmar · ❓ em aberto

## Regras
- ✅ As comidas são **mobs** que ficam andando pelos [mundos](mundos-e-clima.md).
- ✅ Cada comida tem sua **velocidade** e **dificuldade de captura**.
- ✅ Comidas mais **pesadas** exigem mais força; comidas mais **rápidas** exigem mais velocidade ([atributos](atributos-e-progressao.md)).
- ✅ Para pegar: com os atributos necessários, o jogador se aproxima, aperta **E** e vence o [minigame de equilíbrio](pilha-e-equilibrio.md).
- ✅ **Somente as comidas rápidas fogem** quando o jogador se aproxima. As outras não fogem.
- ✅ Quanto mais fundo no mundo, mais rara a comida.
- ✅ O [clima](mundos-e-clima.md) afeta as comidas conforme o mundo.
- ✅ Na base, uma comida pode [render dinheiro](base.md), [virar experiência](atributos-e-progressao.md) ou [virar pet](pets.md).


## Atributo insuficiente ✅
O jogo **nunca mostra quanto é preciso** para pegar uma comida. O jogador descobre jogando.

- **Sem velocidade:** não há aviso. Ele simplesmente não consegue alcançar a comida.
- **Sem força:** ao apertar **E**:
  1. Toca uma animação dele **segurando a comida e não conseguindo levantar**.
  2. Aparece um texto na tela dizendo que ele **não tem força suficiente**.
  3. Durante a animação, ninguém pode **dar tapa nele** nem **tentar roubar a comida**.
  4. A comida **sai correndo**. A partir daí, tapa e roubo voltam a valer.

## Escalas ✅
Toda comida que aparece é a combinação de **três escalas**:

| Escala | Valores, do menos para o mais valioso |
|---|---|
| **Comida** (raridade) | Qual comida é. Exemplo: banana vale menos, kiwi vale mais. |
| **Tier** | Comum → Dourado → Diamante → Rubi → Arco-íris |
| **Tamanho** | Pequeno → Comum → Grande → Colossal. Quanto maior, mais vale. |

O **valor** de cada comida é calculado a partir das três: raridade, tier e tamanho.

- ✅ Para pegar uma comida, o jogo exige **somente os atributos** do jogador. Não se compra a comida nem se gasta nada. O tier não deixa o minigame mais difícil.
- ✅ Os **atributos exigidos** seguem a mesma lógica do valor: são calculados a partir de raridade, tier e tamanho.
- ✅ No começo do jogo há **comidas que não exigem atributo nenhum**.
- ✅ Quando aparece uma comida **Arco-íris**, surge um **aviso bem chamativo na tela**, para os jogadores correrem atrás dela.
- ❓ A fórmula do valor e os multiplicadores de cada escala.

### Sorteio 🟡
Ideia inicial, com faixas e chances ainda por definir:

1. O gerador sorteia um número.
2. O número cai em uma **faixa**, e cada faixa contém um grupo de comidas (por exemplo, a banana está na faixa de 0 a 10).
3. Sorteia-se um segundo número, dentro da quantidade de comidas da faixa: ele é o **índice** da comida que aparece.

- ❓ As faixas, e como tier e tamanho são sorteados.

## Comida derrubada
- ✅ Depois de um [tapa](tapa.md), ela fica disponível para outros jogadores pegarem.
- ✅ É **fujona**: cria perninhas e sai correndo.
- ✅ **Some** se ninguém pegar em X segundos.
- ❓ Valor de X.
- ❓ O dono anterior pode pegar de volta?

## Aparência
- ✅ Cartoon, com olhos, sobrancelhas, boca, pernas e **contorno preto**. Ver [Estilo Visual](../ESTILO-VISUAL.md).
- 🟡 Variantes: Gigante, Derretida, Cristalizada e Podre.

## Em aberto
- ❓ Lista de comidas, raridades e valores.
