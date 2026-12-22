# DON'T DROP THE FOOD! — Guia para IA

Leia isto antes de qualquer tarefa. É um resumo; os detalhes e as pendências estão em `docs/`. Se houver diferença, **vale o `docs/`**, e este arquivo deve ser corrigido.

## O projeto
Jogo de **Roblox** feito por um grupo de amigos para aprender a desenvolver com IA. Converse em **português (PT-BR)**; quem pede pode não conhecer Luau nem o Studio.

**Fase atual: desenvolvimento**, uma mecânica por branch. O código está em `src/`. O protótipo antigo em `prototipo/` serve só para consulta: não é padrão de código nem de regra.

## Regras de conduta
- Não escreva nem mova código sem pedirem claramente. Na dúvida se o pedido é de código ou de documento, pergunte.
- Não invente regras. Só ✅ está decidido; 🟡 é a confirmar e ❓ está em aberto.
- Não apague arquivos sem aprovação.
- **Gráficos e efeitos por último;** antes disso, só sobre uma funcionalidade já concluída (testada e aprovada).
- **Ao finalizar uma funcionalidade sem os gráficos, anote o que falta** na seção `## 🎨 Gráficos pendentes` do documento dela em `docs/funcionalidades/`, em checklist. Marque o item quando ele for feito. É dessa lista que sai o trabalho da etapa de gráficos.
- **Nunca publique o jogo** no Roblox sem autorização explícita.
- Nunca commite chaves de API. Trabalhe em branches; commit e push só quando pedirem.

## O jogo
Um **chef em miniatura** em uma cozinha gigante entra pelo portal do lobby em um mundo onde as **comidas são mobs**.

- **Captura:** aperta E perto da comida (se tiver os atributos) e vence um minigame de equilíbrio, como a pesca do Stardew Valley, podendo andar. Depois corre normalmente.
- **Volta:** corre até o portal do mundo. Se o tempo acabar, volta ao lobby e perde o que carregava.
- **Pilha:** começa com limite 1 e aumenta com upgrades.
- **Tapa:** derruba a pilha inteira e joga o jogador em ragdoll. O lobby é zona segura. A comida derrubada foge, pode ser pega por outros e some depois de um tempo.
- **Base:** espaço aberto onde as comidas andam e geram dinheiro, coletado em um ponto. Sem roubo e sem trava.
- **Comida na base:** a cor e o tamanho são revelados na chegada, com animação. Depois rende dinheiro, vira experiência ao ser consumida ou vira pet.
- **Atributos:** força e velocidade, por treino, Robux ou nível do jogador. A quantidade acumulada sobe o nível do atributo, e só o nível muda o valor real, que fica escondido. **Rebirth** aumenta o limite da base.
- **Mundos:** corredores (passarelas) divididos em seções; quanto mais fundo, mais valiosa e difícil a comida, com todas as raridades em cada seção. O jogo começa com 3 (5 seções e 90 comidas no total); o plano é de 8 e mais 1 secreto raro, em rotação, com clima que afeta as comidas.
- **Partida:** 8 jogadores; PC em primeiro lugar, com versão para celular.

## Visual
Texturas cartunizadas, saturação um pouco alta, blocos com pinos (studs), **contorno preto** em comidas, personagens e pets (nunca no cenário). Texto grosso e arredondado, branco com contorno preto.

## Monetização e atualizações
- O jogo vende benefícios por Robux (já definido: aumento de atributos).
- Vai receber eventos, itens, comidas e mundos novos: construa pensando nisso.

## Padrão de código
O objetivo é **facilitar a manutenção por meio da modularização**.

1. **Conteúdo é dado:** cada comida, mundo, item ou atributo é um arquivo de definição; nada de `if nome == "..."`.
2. **Um módulo, uma responsabilidade.** Um serviço por sistema no servidor, um controlador no cliente, todos com `Init()` e `Start()`.
3. **Comportamentos que variam seguem um contrato comum**, cada um no seu módulo.
4. **O servidor decide;** o cliente só envia intenções.
5. **Números em configuração,** nunca fixos na lógica.
6. Módulos conversam por funções públicas ou sinais.
7. O `id` de um conteúdo nunca muda depois de salvo em um jogador.

Ferramentas: Luau e **Rojo** (`default.project.json`). Antes de usar APIs do Roblox, confira a documentação atual.

## Onde ler mais
| Assunto | Arquivo |
|---|---|
| Visão geral, pendências e fases | [docs/VISAO-GERAL-E-ROADMAP.md](docs/VISAO-GERAL-E-ROADMAP.md) |
| Regras de cada funcionalidade | [docs/funcionalidades/](docs/funcionalidades/) |
| Estilo visual, interface, áudio e modelos | [docs/ESTILO-VISUAL.md](docs/ESTILO-VISUAL.md) |
| Arquitetura | [docs/ARQUITETURA.md](docs/ARQUITETURA.md) |
| Branches, testes e Pull Requests | [GITFLOW.md](GITFLOW.md) |

**Leia o arquivo da funcionalidade antes de propor ou alterar algo nela.** Quando uma decisão mudar, atualize o `docs/` e, se ela aparece aqui, este arquivo.
