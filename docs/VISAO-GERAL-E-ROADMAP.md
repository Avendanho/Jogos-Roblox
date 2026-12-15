# 🗺️ Visão Geral e Roadmap

> ✅ definido · 🟡 a confirmar · ❓ em aberto
>
> **Última atualização:** 14/12/2026

## 1. O jogo ✅

O jogador é um **chef em miniatura** em uma cozinha gigante. Ele entra no **portal principal**, vai para um mundo onde as **comidas são mobs**, captura essas comidas vencendo um **minigame de equilíbrio**, **empilha** e corre de volta ao portal até a sua **base**. No caminho, outros jogadores podem dar um **tapa** e derrubar tudo.

```text
 LOBBY (seguro)                         MUNDO (PvP)
 base ──► portal ──────────────► caçar ──► equilibrar ──► empilhar
  ▲                                                          │
  └──────── corre até o portal com a pilha ◄─────────────────┘
                     (outros podem dar tapa)

 Na base, cada comida pode:
   • gerar dinheiro   → coletado no ponto de coleta
   • ser consumida    → experiência → nível → ponto de atributo
   • virar pet        → habilidade utilitária
```

- **Jogadores por servidor:** 8.
- **Plataforma:** PC em primeiro lugar, com versão para celular.
- **Tempo do mundo:** se acabar, o jogador volta ao lobby e perde o que carregava.

**Objetivo do jogador:** trazer comidas cada vez mais raras, aumentar a renda e evoluir o personagem.

As regras de cada parte estão em [funcionalidades](../README.md#-documentação).

## 2. Onde estamos

**Etapa inicial: definições e documentação.** Ainda não estamos codando.

O **protótipo** gerado antes desta fase está em `prototipo/`, apenas para consulta. Ele não foi revisado e não representa funcionalidades prontas. A pasta `src/` está vazia, à espera do código novo.

## 3. Perguntas em aberto para o protótipo

1. ❓ O que acontece ao falhar no minigame? ([pilha](funcionalidades/pilha-e-equilibrio.md))
2. ❓ Com pilha maior que 1, cada captura tem seu minigame? ([pilha](funcionalidades/pilha-e-equilibrio.md))

O primeiro mundo será escolhido pela equipe quando o desenvolvimento dele começar.

## 4. Roadmap

### Fase 1 — Definir (atual)
- [x] Ideia central e loop principal
- [x] Regras básicas de tapa, base, atributos, mundos e pets
- [x] Proposta de arquitetura
- [x] Captura, retorno, fim do tempo, jogadores por servidor e plataforma
- [ ] Responder as perguntas acima
- [ ] Definir os primeiros valores (tempos, recarga, limites)
- [x] Contorno preto nas comidas ([estilo](ESTILO-VISUAL.md))

### Fase 2 — Protótipo do loop principal
A menor versão jogável, para testar se é divertido:
- [ ] Estrutura base do código
- [ ] Um portal e **um** mundo
- [ ] 3 comidas com pesos e velocidades diferentes
- [ ] Pegar, empilhar e minigame de equilíbrio
- [ ] Tapa com item provisório, ragdoll e comida fujona
- [ ] Base com limite, renda e ponto de coleta
- [ ] Força e velocidade com uma estrutura de treino para cada

### Fase 3 — Progressão
- [ ] Salvamento
- [ ] Consumir comida, experiência, nível e pontos
- [ ] Rebirth
- [ ] Pets
- [ ] Compras com Robux

### Fase 4 — Conteúdo e lançamento
- [ ] Demais mundos, mundo secreto, rotação e clima
- [ ] Itens utilitários e placares
- [ ] Versão para celular
- [ ] Testes com vários jogadores e segurança

### Fase 5 — Gráficos
Por último. Só se adianta sobre uma funcionalidade já concluída.
- [ ] Modelos, texturas, efeitos visuais e polimento da interface
