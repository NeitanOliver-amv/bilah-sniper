# Entidades do jogo — Bila Sniper (título provisório)

**Integrantes:** [Natanael Bizarria]

Checkpoint 2 · Programação para Jogos I

## **Motor:** Godot 4.7.2 (GDScript). **Estado atual:** uma mesa 2D vista de cima, maior que a tela, com bilas que se lançam por arrasto do mouse, colidem entre si e com as paredes, e um triângulo que detecta e conquista as bilas que saem. Os turnos entre dois jogadores e a câmera que acompanha a bila já funcionam. A IA e a linha de lançamento são **planejadas**. O texto e o código foi feito com auxilio de inteligência artificial, seguindo as regras do sgdd, e verificação humana

## 1. Entidades

- **Bila:** a mesma entidade serve para a bila de lançamento do jogador e para as bilas alvo (`RigidBody2D`).
- **Triângulo:** o desenho no chão que delimita as bilas apostadas e detecta quando elas saem (`Area2D`).
- **Parede:** os limites da mesa; as pedras do cenário entram depois (`StaticBody2D`).
- **Câmera:** segue a bila da vez e pode ser arrastada pelo jogador para olhar em volta (`Camera2D`).
- **Gerenciador de partida:** guarda as regras do Clássico: vez, contagem de bilas e fim da partida (`Node`).

## 2. Propriedades

| Entidade  | Propriedades                                                                                                               |
| --------- | -------------------------------------------------------------------------------------------------------------------------- |
| Bila      | posição, velocidade, raio, cor (futuramente skin), atrito (`linear_damp`), limite de parada, `em_movimento`, `conquistada` |
| Triângulo | posição, lado, pontos do polígono, lista de bilas dentro                                                                   |
| Parede    | posição e forma de colisão                                                                                                 |
| Câmera    | posição, alvo que segue, limites do campo, se pode ser arrastada                                                           |
| Gerenciador de partida | vez atual, bilas coletadas por jogador, conquistas na jogada, se a partida terminou                           |

## 3. Comportamentos

| Entidade  | Comportamentos                                                                                                                                                                                                                         |
| --------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Bila      | a física move e quica; o atrito a desacelera; abaixo do limite de velocidade ela para de vez; atualiza `em_movimento` e emite o sinal `parou`; recebe um impulso ao ser lançada; se desenha; some com fade quando conquistada e parada |
| Triângulo | detecta quando uma bila entra e quando sai por completo e emite `bila_saiu`; calcula as posições das bilas apostadas; se desenha                                                                                                       |
| Parede    | nenhum (é estática); só bloqueia e faz as bilas quicarem                                                                                                                                                                               |
| Câmera    | a cada quadro, vai suavemente até a bila que segue, sem sair do campo; com o botão direito do mouse, solta a bila e se move pelo campo                                                                                                 |
| Gerenciador de partida | soma a conquista ao jogador da vez; ao fim da jogada, repete a vez (conquistou) ou passa (errou); encerra a partida quando não restam bilas alvo e aponta o vencedor ou o empate                                  |

## 4. Colisões

| Quem | Com quem  | O que acontece                                                                           |
| ---- | --------- | ---------------------------------------------------------------------------------------- |
| Bila | Bila      | colisão elástica; empurra a outra                                                        |
| Bila | Parede    | quica                                                                                    |
| Bila | Triângulo | não colide; o triângulo só detecta a sobreposição e avisa quando a bila sai por completo |

**A reação é a mesma para todos os pares?** A física é igual para todas as bilas. O que muda é a **regra**, que fica fora da colisão: uma bila alvo que sai do triângulo é conquistada, enquanto a bila de lançamento do jogador pode sair sem ser conquistada.

## 5. Comunicação

A **mesa** (a cena principal) cria tudo e liga as entidades. As entidades avisam o que aconteceu por **sinais** do Godot e não se chamam entre si. Só o **gerenciador de partida** conhece as regras.

- Mesa → Bila: **direto** (a mesa chama `lancar()` na bila da vez).
- Bila → Mesa: **por sinal** (`parou`); a mesa também lê `em_movimento` de todas as bilas para saber se a jogada acabou.
- Triângulo → Mesa: **por sinal** (`bila_saiu`); a mesa marca a bila como conquistada e avisa o gerenciador.
- Mesa → Gerenciador: **direto** (`registrar_conquista()` e `finalizar_jogada()`).
- Gerenciador → Mesa: **por sinais** (`vez_mudou`, `placar_mudou`, `partida_terminou`).
- Mesa → Câmera e HUD: **direto** (`seguir()` na bila da vez; `atualizar()` no HUD).
- Bila ↔ Bila e Bila ↔ Parede: não se comunicam; só a física do motor atua.

## 6. Falsas entidades

- O **HUD** (placar, vez e resultado), numa camada fixa na tela; só muda quando a mesa manda.
- A mira (linha desenhada enquanto o jogador arrasta).
- O fundo de areia (desenhado pela mesa).

## 7. Repetições

- **Bila de lançamento e bila alvo** são a mesma classe (`Bila`); só mudam a cor e quem a lança.
- **As quatro paredes** são o mesmo tipo de corpo estático, mudando só a posição e o tamanho.
- **Jogador 1 e Jogador 2** têm o mesmo comportamento (arrastar e soltar); muda só a cor da bila e a vez.
