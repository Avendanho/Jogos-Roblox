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

🟡 Valor inicial: 1 de força e 1 de velocidade.

## Como evoluir ✅
| Forma | Como funciona |
|---|---|
| **Treino** | Estruturas aumentam um atributo (esteira → velocidade, supino → força). |
| **Robux** | Compra direta de aumento de atributo ([loja](economia-e-itens.md)). |
| **Nível** | Cada nível dá **um ponto** para distribuir no atributo que quiser. |

## Experiência ✅
- O jogador ganha experiência ao **consumir** [comidas](comidas.md): entrega a comida para virar experiência em vez de deixá-la rendendo dinheiro.
- A comida consumida deixa de existir.

## Rebirth
- ✅ Existe e aumenta o limite de comidas na [base](base.md).

## 🎨 Gráficos pendentes
Do status do personagem. Para a etapa de gráficos:

- [ ] Interface dos atributos (hoje é só texto à esquerda da tela)
- [ ] Ícone de cada atributo
- [ ] Efeito visual ou sonoro quando um atributo aumenta

O painel do `/debug` não entra: é só para desenvolvimento.

## Em aberto
- ❓ Onde e como se consome a comida (balcão, máquina, chef NPC)?
- ❓ Comidas raras dão mais experiência?
- ❓ O que o rebirth exige, o que ele zera e que outros bônus dá?
- ❓ Quanto cada treino aumenta e se há teto.
- ❓ Outros atributos.
