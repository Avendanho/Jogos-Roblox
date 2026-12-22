# 💪 Atributos e Progressão

> ✅ definido · 🟡 a confirmar · ❓ em aberto

## Atributos
| Atributo | Para que serve |
|---|---|
| **Força** | Pegar comidas mais pesadas. |
| **Velocidade** | Alcançar comidas mais rápidas. |

✅ A lista precisa ser fácil de ampliar.

✅ O status do personagem é implementado **antes das comidas**, com uma interface genérica. No [modo debug](../ARQUITETURA.md#modo-debug), o jogador tem controle total: pode aumentar e reduzir cada atributo.

✅ A interface mostra **somente os atributos atuais** do jogador, nunca quanto uma comida exige ([como ele descobre](comidas.md#atributo-insuficiente-)).

🟡 Quantidade inicial: 0 de força e 0 de velocidade (nível 1, barra vazia).

## Níveis de atributo ✅
> Implementado e testado no Studio. A conta fica em `src/shared/StatLevels.luau` e os números em `src/shared/Config/Stats.luau` e `Content/Stats/`.

Força e velocidade evoluem como a experiência de um RPG: o jogador **acumula quantidade**, e a quantidade faz o atributo **subir de nível**. Cada atributo tem o seu próprio nível.

| Número | O que é | O jogador vê? |
|---|---|---|
| **Quantidade** | O que ele acumula ao evoluir. É o número grande, que está sempre subindo. | ✅ Sim |
| **Nível do atributo** | Sobe quando a quantidade atinge a meta. | ✅ Sim |
| **Valor real** | O que vale no jogo: a velocidade de deslocamento ou a força usada para levantar a comida. | ❌ Nunca |

- ✅ O **valor real só muda ao subir de nível**. Entre um nível e outro, só a quantidade aumenta.
- ✅ Cada nível exige **mais quantidade que o anterior**.
- ✅ Os níveis são **infinitos**, e o valor real sobe um passo fixo em cada um.
- ✅ A regra é a mesma para força e velocidade.
- ✅ Objetivo: o jogador sempre vê o número crescer, sem ficar rápido demais cedo. Evoluir deve dar trabalho, mas ser sempre possível.
- ✅ A quantidade mostrada **nunca diminui** ao subir de nível: é sempre o total que o jogador tem.
- ✅ O progresso para o próximo nível conta **de 0 até o limite daquele nível**. É ele que enche a barra, que zera a cada nível.
- ✅ A força exigida por uma [comida](comidas.md) é comparada com a **força real**, não com a quantidade.

### Ritmo ✅
- Até o nível 50, o jogador acelera **aos pouquinhos**. Só por volta dele começa a se sentir rápido.
- Chegar ao nível 60 deve demorar muito.

### Curva 🟡
Números provisórios, para calibrar jogando:

- **Custo do nível** = 30 × nível^1,5. Cresce sempre, mas sem ficar impossível nos níveis altos.
- **Velocidade real** = 16 no nível 1, mais 0,5 a cada nível seguinte.
- **Força real** = o próprio nível.

| Nível | Quantidade total | Barra até o próximo | Velocidade real | Força real |
|---|---|---|---|---|
| 1 | início | 30 | 16 | 1 |
| 2 | 30 | 85 | 16,5 | 2 |
| 3 | 115 | 156 | 17 | 3 |
| 10 | 3.332 | 949 | 20,5 | 10 |
| 25 | 35.643 | 3.750 | 28 | 25 |
| 50 | 206.856 | 10.607 | 40,5 | 50 |
| 60 | 327.684 | 13.943 | 45,5 | 60 |
| 100 | 1.185.038 | 30.000 | 65,5 | 100 |
| 200 | 6.745.853 | 84.853 | 115,5 | 200 |

Exemplo: com 100 de velocidade, o jogador está no nível 2, com a barra em 70 / 85, e corre a 16,5.

### Interface ✅
- Mostra, para cada atributo, o **nível** e a **quantidade total**, de forma **chamativa, com ícones e cores**, para dar vontade de evoluir ou de comprar com Robux.
- Uma **barra** enche até o próximo nível. Ao completar, ela zera e o nível sobe.
- 🟡 Subir de nível tem uma comemoração na tela.
- O visual final fica para a etapa de gráficos.

## Como evoluir ✅
| Forma | Como funciona |
|---|---|
| **Treino** | Estruturas aumentam um atributo (esteira → velocidade, supino → força). |
| **Robux** | Compra direta de aumento de atributo ([loja](economia-e-itens.md)). |
| **Nível do jogador** | Vem da experiência e é diferente do nível de atributo. Cada nível dá **um ponto** para distribuir no atributo que quiser. |

## Experiência ✅
- O jogador ganha experiência ao **consumir** [comidas](comidas.md): entrega a comida para virar experiência em vez de deixá-la rendendo dinheiro.
- A comida consumida deixa de existir.

## Rebirth
O rebirth é para manter engajado quem já jogou **muito**.

- ✅ Exige um **nível fixo, sempre o mesmo**, em velocidade e em força, e uma **quantia alta de dinheiro**.
- 🟡 O nível exigido é **200** em cada atributo.
- ✅ Cada rebirth dá **+30% de ganho**.
- ✅ Aumenta o limite de comidas na [base](base.md).
- ✅ **Zera** o dinheiro e os níveis de força e velocidade. **Mantém** as comidas.
- 🟡 O ganho vale para a quantidade de força e velocidade, e os bônus se somam: 2 rebirths dão +60%.
- 🟡 Também mantém os pets.
- ❓ Quanto dinheiro exige, e se o preço sobe a cada rebirth.
- ❓ O que acontece com a força e a velocidade compradas com Robux.

## 🎨 Gráficos pendentes
Do status do personagem. Para a etapa de gráficos:

- [ ] Interface chamativa dos atributos (hoje é um cartão simples com nível, quantidade e barra)
- [ ] Ícone de cada atributo
- [ ] Efeito visual ou sonoro quando um atributo aumenta
- [ ] Comemoração ao subir de nível (hoje é só um texto; se dois atributos sobem juntos, aparece um só)

O painel do `/debug` não entra: é só para desenvolvimento.

## Em aberto
- ❓ Onde e como se consome a comida (balcão, máquina, chef NPC)?
- ❓ Comidas raras dão mais experiência?
- ❓ Quanto de quantidade vale o **ponto** ganho no nível do jogador.
- ❓ Quanto cada treino aumenta.
- ❓ Outros atributos.
