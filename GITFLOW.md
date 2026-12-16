# 🌿 Gitflow

Como o projeto é desenvolvido, do começo ao fim. Vale para pessoas e para IAs.

## O fluxo

```text
main (sempre funcionando)
 │
 ├──► feat/tapa
 │      1. cria a branch a partir da main atualizada
 │      2. implementa
 │      3. testa no Studio
 │      4. deu problema? corrige e volta ao 3
 │      5. passou? commit, push e Pull Request
 │◄──── 6. revisão e merge na main
 │
 ├──► feat/base    (mesmo caminho, e assim até o fim do projeto)
```

## Nome das branches

`tipo/nome-curto`, em minúsculas, sem acento e com hífen entre as palavras.

| Tipo | Para quê | Exemplo |
|---|---|---|
| `feat/` | Mecânica ou funcionalidade | `feat/tapa` |
| `fix/` | Correção de bug | `fix/pilha-nao-cai` |
| `art/` | Modelos, texturas, efeitos e polimento | `art/tapa` |
| `docs/` | Só documentação | `docs/regras-de-pets` |
| `chore/` | Configuração e ferramentas | `chore/setup` |

## Regras

1. **A `main` sempre funciona.** Só entra o que foi testado, e sempre por Pull Request.
2. **Uma mecânica por branch.** Bug de outra coisa vai em uma `fix/` própria.
3. **Branch curta.** Mecânica grande é quebrada em partes (`feat/captura`, `feat/minigame`).
4. **Gráficos só depois da mecânica aprovada,** na mesma branch ou em uma `art/`.
5. **Regra do jogo mudou, o `docs/` muda no mesmo PR.**

## Quem faz o quê

- **Quem implementa** (pessoa ou IA): cria a branch, escreve o código, testa e abre o PR dizendo o que foi e o que não foi testado.
- **Responsável pelo código:** revisa, joga, aprova e faz o merge.
- **Quem não programa:** testa, aponta bugs, dá ideias e define regras e números. Se implementar com IA, segue o mesmo fluxo e o PR passa pela revisão.
- **IA:** faz commit, push e PR quando pedirem. Não faz merge sem pedirem.

## Cuidados no Roblox

O Git só guarda o que está na pasta do projeto. O código em `src/` vai para o Git; mapa, partes e modelos feitos no Studio **ficam só no place**, e trocar de branch não os troca.

- Edite código pelos arquivos, nunca direto no Studio: o Rojo sobrescreve.
- Combine quem mexe no mapa e nos modelos, ou exporte-os como `.rbxm` para dentro do projeto.
- **Desconecte o Rojo antes de trocar de branch** e reconecte depois.
