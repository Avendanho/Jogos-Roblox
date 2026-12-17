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

### Raridade e sorteio
- ✅ A **raridade** é a faixa do sorteio: cada faixa agrupa um conjunto de comidas.
- 🟡 Faixas: Comum, Incomum, Rara, Épica e Lendária.

Como o sorteio funciona 🟡:

1. O gerador sorteia um número.
2. O número cai em uma **faixa** (raridade), e cada faixa contém um grupo de comidas.
3. Sorteia-se um segundo número, dentro da quantidade de comidas da faixa: ele é o **índice** da comida que aparece.
4. Tier e tamanho são sorteados do mesmo jeito.

- ❓ As larguras das faixas (chances), e se há proteção contra azar.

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

| Comida | Raridade | Velocidade | Foge? | Força base |
|---|---|---|---|---|
| Banana | Comum | 8 | não | 1 |
| Maçã | Comum | 10 | não | 1 |
| Morango | Incomum | 14 | não | 5 |
| Kiwi | Rara | 24 | sim | 20 |
| Abacaxi | Épica | 32 | sim | 60 |

- ✅ **Força exigida** = força base × multiplicador do tier × multiplicador do tamanho (arredondado para cima). O jogador começa com 1 de força, então Banana e Maçã comuns, pequenas ou médias, não exigem treino.
- ✅ O **valor** (dinheiro) usa a mesma ideia, com a raridade no lugar da força base.
- 🟡 Os multiplicadores, as chances de cada faixa e a **proteção contra azar** (se passar 120 s sem nascer comida Rara ou melhor, a próxima sorteada é no mínimo Rara; nunca vale para o tier) estão nas definições em `src/shared/Content/` e em `src/shared/Config/Foods.luau`.
- ✅ O debug tem a seção **Comidas**: criar uma comida escolhida, limpar todas e simular o sorteio para ver as chances.

Nesta fase as comidas são **blocos placeholder** com o nome em cima.

## 🎨 Gráficos pendentes
Código e testes concluídos até aqui (falta a fuga e os pop-ups, nas próximas etapas). Para a etapa de gráficos:

- [ ] Modelos cartoon das 5 comidas, com olhos, sobrancelhas, boca, pernas e contorno preto
- [ ] Visual de cada tier (hoje só muda a cor do bloco)
- [ ] Evitar que os nomes das comidas fiquem sobrepostos quando elas estão juntas
- [ ] Animação de andar e de correr/fugir
- [ ] Efeito de nascer
- [ ] Perninhas da comida que foge (hoje são duas peças simples)
- [ ] Fumaça ao escapar ou desaparecer (hoje é uma nuvem branca simples)
- [ ] Animação de tentar levantar sem força (hoje é uma pose de agachar; a pilha atravessa os braços)

## Aparência
- ✅ Cartoon, com olhos, sobrancelhas, boca, pernas e **contorno preto**. Ver [Estilo Visual](../ESTILO-VISUAL.md).
- 🟡 Variantes: Gigante, Derretida, Cristalizada e Podre.

## Em aberto
- ❓ Lista de comidas, raridades e valores.
