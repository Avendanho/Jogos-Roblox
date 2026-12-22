# 🍓 Comidas (mobs)

> ✅ definido · 🟡 a confirmar · ❓ em aberto

## Regras
- ✅ As comidas são **mobs** que ficam andando pelos [mundos](mundos-e-clima.md).
- ✅ Cada comida tem sua **velocidade** e **dificuldade de captura**.
- ✅ Comidas mais **pesadas** exigem mais força; comidas mais **rápidas** exigem mais velocidade ([atributos](atributos-e-progressao.md)).
- ✅ Para pegar: com os atributos necessários, o jogador se aproxima, aperta **E** e vence o [minigame de equilíbrio](pilha-e-equilibrio.md).
- ✅ **Somente as comidas rápidas fogem** quando o jogador se aproxima. As outras não fogem.
- ✅ Quanto mais fundo no [mundo](mundos-e-clima.md#formato-dos-mundos-passarela-), mais valiosa e difícil é a comida. Toda seção tem todas as raridades.
- ✅ O [clima](mundos-e-clima.md) afeta as comidas conforme o mundo.
- ✅ Na base, uma comida pode [render dinheiro](base.md), [virar experiência](atributos-e-progressao.md) ou [virar pet](pets.md).


## Atributo insuficiente ✅
O jogo **nunca mostra quanto é preciso** para pegar uma comida. O jogador descobre jogando. A única pista é a [placa](mundos-e-clima.md#formato-dos-mundos-passarela-) com o nível recomendado da seção.

- **Sem velocidade:** não há aviso. Ele simplesmente não consegue alcançar a comida.
- **Sem força:** ao apertar **E**:
  1. Toca uma animação dele **segurando a comida e não conseguindo levantar**.
  2. Aparece um texto na tela dizendo que ele **não tem força suficiente**.
  3. Durante a animação, ninguém pode **dar tapa nele** nem **tentar roubar a comida**.
  4. A comida **sai correndo**. A partir daí, tapa e roubo voltam a valer.

## Escalas ✅
Toda comida que aparece é a combinação de **três escalas**:

| Escala | Valores, do menos para o mais valioso | Quando se descobre |
|---|---|---|
| **Comida** (raridade) | Qual comida é. Exemplo: banana vale menos, kiwi vale mais. | No mundo |
| **Tier** (cor) | Comum → Dourado → Diamante → Rubi → Arco-íris | **Só na base** |
| **Tamanho** | Pequeno → Comum → Grande → Colossal. Quanto maior, mais vale. | **Só na base** |

O **valor** de cada comida é calculado a partir das três: raridade, tier e tamanho.

- ✅ Para pegar uma comida, o jogo exige **somente os atributos** do jogador. Não se compra a comida nem se gasta nada. O tier não deixa o minigame mais difícil.
- ✅ Os **atributos exigidos** dependem só da comida ([por quê](#revelação-na-base-)).
- ✅ No começo do jogo há **comidas que não exigem atributo nenhum**.
- ❓ A fórmula do valor e os multiplicadores de cada escala.

### Revelação na base ✅
> A **revelação ainda não está no código**: vem com a base. No mundo, a cor e o tamanho já não existem nem são enviados ao jogador.

- ✅ No mundo, o jogador vê **qual comida é**, mas não a cor nem o tamanho.
- ✅ Ao trazer a comida para a [base](base.md), uma **animação bem chamativa** revela a cor, o tamanho e a raridade.
- ✅ Quanto mais raro o resultado, mais forte o retorno visual: o jogador precisa sentir que pegou algo raro e que está progredindo.
- ✅ A animação mostra um **número de raridade que vai crescendo** até parar: "1 em 10… 1 em 5.000… **1 em 1.000.000**".
- ✅ O número é **aleatório, só de efeito**, e muda de formato: "1 em 100", "1 em 1.000.000", "0,008%", "1 em ∞".
- 🟡 Resultados melhores tendem a números maiores, para o número combinar com a comemoração.
- 🟡 Formatos e intervalos ficam em configuração.
- ❗ Se algo que mude o sorteio for vendido por Robux (sorte, caixas), o jogo precisa mostrar as **chances reais**. Este número de efeito não pode aparecer como se fosse a chance.
- 🟡 O servidor sorteia a cor e o tamanho **na entrega**, então ninguém consegue descobrir antes.
- ✅ A **força exigida** depende só da comida. Se dependesse da cor e do tamanho, entregaria a surpresa.
- ✅ O **aviso de Arco-íris** passa a aparecer para o servidor inteiro **na revelação**, com o nome de quem tirou. 🟡 No mundo, o aviso para correr atrás passa a ser das comidas **Aura Maxxing**: com 9% de chance, o de Lendária apareceria o tempo todo.

### Catálogo ✅
- ✅ O jogo começa com **90 comidas**: 1 por raridade, em 5 seções, em 3 mundos. A lista está no [catálogo](catalogo-comidas.md).
- 🟡 A força e a velocidade se espalham do nível 1 ao 200, para sempre haver uma próxima comida para alcançar.

### Raridade e sorteio
- ✅ A **raridade** é a faixa do sorteio: cada faixa agrupa um conjunto de comidas.
- ✅ Faixas: Comum, Incomum, Rara, Épica, Lendária e **Aura Maxxing**.

Como o sorteio funciona 🟡:

1. O gerador sorteia um número.
2. O número cai em uma **faixa** (raridade), e cada faixa contém um grupo de comidas.
3. Sorteia-se um segundo número, dentro da quantidade de comidas da faixa: ele é o **índice** da comida que aparece.
4. Tier e tamanho são sorteados do mesmo jeito, na entrega na base.


### Chances 🟡
> **Ainda não está no código**, que usa 60 / 25 / 10 / 4 / 1.

- ✅ Nada de ultrarraro no dia a dia: **jogando pouco tempo**, o jogador já encontra algumas Épicas e Lendárias.
- ✅ A raridade máxima é a **Aura Maxxing**, a única realmente difícil de encontrar.
- ✅ O jogo faz a comida **parecer mais rara do que é**, com cores, avisos e a revelação na base.

| Raridade | Chance | Média a cada 12 comidas |
|---|---|---|
| Comum | 30% | 3,6 |
| Incomum | 25% | 3,0 |
| Rara | 20% | 2,4 |
| Épica | 14% | 1,7 |
| Lendária | 9% | 1,1 |
| **Aura Maxxing** | 2% | 0,2 |

- 🟡 A proteção contra azar passa a garantir uma Épica ou melhor a cada 120 s.
- Lendária e Aura Maxxing só aparecem quando tiverem pelo menos uma comida cada.
- ✅ O iniciante consegue **pegar algumas Lendárias**: as da primeira [seção](mundos-e-clima.md#formato-dos-mundos-passarela-).

## Comida derrubada
- ✅ Cai da pilha quando o jogador leva um [tapa](tapa.md) ou **falha no minigame**, e fica disponível para outros jogadores pegarem.
- ✅ É **fujona**: cria perninhas e sai correndo.
- ✅ Corre por **X segundos** (valor em configuração). Se ninguém pegar a tempo, ela **escapa**: o objeto é destruído e aparece uma **fumaça animada** no lugar dela.
- ✅ Quando a comida escapa, o jogador que a deixou cair recebe um **pop-up oferecendo aumento de velocidade** por Robux (ver abaixo).
- ✅ A comida que escapa dispara um sinal com o jogador responsável, para o pop-up de oferta (próxima etapa).
- 🟡 Valores em `src/shared/Config/Foods.luau` (`runaway`, `smoke`) e `Stack.luau` (`droppedLifetime`, 15 s, que **não renova** se o jogador errar o minigame de novo).
- 🟡 Toda comida derrubada foge, mesmo as que normalmente não fogem. Quem a derrubou também pode pegá-la de volta.
- 🟡 Uma comida encurralada num canto, com o jogador perto, pode ficar parada: nas paredes ela desliza e contorna.

## Despawn por perseguição ✅
Para as comidas **selvagens** não sobrecarregarem o mapa: quando um jogador fica perto de uma delas, um cronômetro acumula, e ao chegar no limite ela **desaparece com fumaça** e outra nasce no lugar.

- 🟡 "Perto" é a menos de 20 studs; some com 12 s acumulados; o tempo zera se ninguém chegar perto por 6 s (`chase` em `Config/Foods.luau`).
- Não vale enquanto a comida está no minigame, na pilha ou já correndo depois de cair.

## Pop-ups de oferta ✅
Aparecem no **topo-centro da tela**, no mesmo estilo e no mesmo lugar, e oferecem vantagem por Robux. Ao clicar, abre a tela de pagamento do Roblox.

| Quando aparece | Texto | Oferece |
|---|---|---|
| Tenta pegar uma comida e **não tem força suficiente** | Avisa que não teve força suficiente | Aumento de **força** |
| Deixa uma comida **escapar** | Avisa que a comida fugiu | Aumento de **velocidade** |

- ✅ Nunca mostra quanto a comida exigia: o botão oferece "+X de força", não o requisito.
- ✅ Nesta fase a compra é **de mentira** (produto de teste em configuração, nada é cobrado), para podermos testar. Os produtos reais são criados depois, com autorização.
- 🟡 O pop-up some sozinho depois de alguns segundos.

## Primeiras comidas 🟡
Números provisórios, para ajustar jogando. O jogador começa com 16 de velocidade de corrida.

| Comida | Raridade | Velocidade | Foge? | Força exigida | Nível de velocidade para superá-la |
|---|---|---|---|---|---|
| Banana | Comum | 12 | não | 1 | 1 |
| Maçã | Comum | 14 | não | 1 | 1 |
| Morango | Incomum | 18 | não | 10 | 6 |
| Kiwi | Rara | 28 | sim | 30 | 26 |
| Abacaxi | Épica | 40 | sim | 70 | 50 |

- ✅ A **força exigida** é comparada com a [força real](atributos-e-progressao.md#níveis-de-atributo-) do jogador. No nível 1 ele já pega Banana e Maçã.
- ✅ O **valor** (dinheiro) = base da raridade × multiplicador do tier × multiplicador do tamanho.
- 🟡 Os multiplicadores, as chances de cada faixa e a **proteção contra azar** (se passar 120 s sem nascer comida Rara ou melhor, a próxima sorteada é no mínimo Rara; nunca vale para o tier) estão nas definições em `src/shared/Content/` e em `src/shared/Config/Foods.luau`.
- ✅ O debug tem a seção **Comidas**: criar uma comida escolhida, limpar todas e simular o sorteio para ver as chances.

Nesta fase as comidas são **blocos placeholder** com o nome em cima.

**Força exigida** 🟡 depende da [seção do mundo](mundos-e-clima.md#seções-) e, dentro dela, da raridade. Substitui a faixa única por raridade que está no código hoje.

Cada comida pertence a uma seção e a uma raridade.

## 🎨 Gráficos pendentes
Falta implementar os pop-ups, os avisos e a revelação na base. Do que já está pronto, para a etapa de gráficos:

- [ ] Modelos cartoon das 5 comidas, com olhos, sobrancelhas, boca, pernas e contorno preto
- [ ] Visual de cada tier (hoje só muda a cor do bloco)
- [ ] Evitar que os nomes das comidas fiquem sobrepostos quando elas estão juntas
- [ ] Animação de andar e de correr/fugir
- [ ] Efeito de nascer
- [ ] Perninhas da comida que foge (hoje são duas peças simples)
- [ ] Fumaça ao escapar ou desaparecer (hoje é uma nuvem branca simples)
- [ ] Animação de tentar levantar sem força (hoje é uma pose de agachar; a pilha atravessa os braços)
- [ ] Animação de revelação na base, mais forte quanto mais raro o resultado

## Aparência
- ✅ Cartoon, com olhos, sobrancelhas, boca, pernas e **contorno preto**. Ver [Estilo Visual](../ESTILO-VISUAL.md).
- 🟡 Variantes: Gigante, Derretida, Cristalizada e Podre.

## Em aberto
- ❓ Confirmar os nomes e os números do [catálogo](catalogo-comidas.md).
