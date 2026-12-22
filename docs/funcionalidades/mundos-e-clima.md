# 🌀 Portal, Mundos e Clima

> ✅ definido · 🟡 a confirmar · ❓ em aberto

## Portal e mundos
- ✅ Existe **um portal principal** no lobby, que leva ao mundo ativo.
- ✅ O plano completo é de **8 mundos + 1 secreto**, que aparece raramente. O jogo começa com **3**.
- ✅ Os mundos **rotacionam** por um cronômetro global e o portal se transforma.
- ✅ Cada mundo tem um portal, por onde o jogador chega. Para voltar ao lobby, ele precisa **correr até esse portal**.
- ✅ Se o tempo acabar, o jogador volta ao lobby e **perde a comida** que carregava.
- ✅ Sem bônus de fim de tempo por enquanto.

| Mundo | Cenário 🟡 | Portal 🟡 |
|---|---|---|
| Sorvetes | Freezer gigante | Geladeira/freezer |
| Massas | Mesa de jantar xadrez | Mesa italiana |
| Churrasco | Grelha de churrasqueira | Churrasqueira em brasa |
| Padaria | Forno e bancada | Forno de padaria |
| Frutas | Fruteira/feira | Fruteira |
| Fast food | Cozinha fast food | Bandeja |
| Feira noturna | Balcão ramen neon | Balcão ramen |
| Queijos | Despensa | Tábua de queijos |
| **Secreto** | Micro-ondas cósmico | Micro-ondas |

## Formato dos mundos: passarela ✅
> **Ainda não está no código**, que usa uma única área de teste.

Todo mundo é um **corredor longo dividido em seções**, com paredes altas dos lados. O portal fica em uma ponta.

- ✅ Quanto **mais perto do portal**, mais baratas e comuns são as comidas. Quanto **mais fundo**, mais dinheiro elas geram e mais raras são.
- ✅ **Cada seção tem comidas de todas as raridades.** A Lendária da primeira seção é pior que as comidas da última.
- ✅ Cada seção tem um cenário próprio (exemplo: gramado, depois deserto).
- ✅ Cada mundo tem **5 seções**, com **1 comida por raridade em cada uma**. O jogo começa com **3 mundos**, 90 comidas ([catálogo](catalogo-comidas.md)).
- ✅ Na entrada de cada seção há uma **placa com o nível recomendado** de força e velocidade. Ela orienta sobre a seção; o jogo continua sem mostrar o que cada comida exige.
- ✅ Cada mundo tem **detalhes só dele**, para ter personalidade.
- ✅ O iniciante consegue **pegar algumas Lendárias**: as da primeira seção.

### Seções 🟡
Números provisórios. A exigência de uma comida depende da seção e, dentro dela, da raridade:

| Seção | Força exigida (Comum a Aura Maxxing) | Multiplicador do valor |
|---|---|---|
| 1 | 1 a 20 | ×1 |
| 2 | 15 a 50 | ×3 |
| 3 | 40 a 90 | ×9 |
| 4 | 75 a 140 | ×27 |
| 5 | 120 a 200 | ×81 |

- As faixas se sobrepõem de propósito: o jogador escolhe entre dominar a seção atual ou avançar.
- A velocidade das comidas segue a mesma lógica.
- As chances de raridade são as mesmas em todas as seções ([tabela](comidas.md#chances-)).
- Cada seção tem as próprias vagas de comida, e a comida selvagem não sai da seção dela.
- O jogador fraco pode entrar em qualquer seção. Ele só não consegue pegar.
- Os mundos em rotação têm dificuldade parecida: são alternativas, não degraus.

## Clima
- ✅ O clima afeta as [comidas](comidas.md), para o bem ou para o mal, conforme o mundo.
- 🟡 Exemplo: calor derrete sorvete e deixa o churrasco crocante.
- ❓ Quantos climas e quais efeitos.

## Em aberto
- ❓ Duração de cada mundo e chance do secreto.
- ❓ Quando entram os outros 5 mundos e o secreto: por atualização, depois do lançamento?
- ❓ O detalhe próprio de cada mundo.
