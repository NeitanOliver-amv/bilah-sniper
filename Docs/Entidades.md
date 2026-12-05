# Entidades do jogo — Bila Sniper (título provisório)

**Integrantes:** [Natanael Bizarria]

Checkpoint 2 · Programação para Jogos I

## **Motor:** Godot 4.7.2 (GDScript). **Estado atual:** uma mesa 2D vista de cima, maior que a tela, com bilas que se lançam por arrasto do mouse, colidem entre si e com as paredes, e um triângulo que detecta e conquista as bilas que saem. Os turnos entre dois jogadores, a câmera que acompanha a bila, a disputa de ordem pela linha de lançamento e a IA do Jogador 2 já funcionam, assim como os modos Velocidade e Tiro ao Alvo, o menu, a tela de resultado e a pausa. O texto e o código foi feito com auxilio de inteligência artificial, seguindo as regras do sgdd, e verificação humana

## 1. Entidades

- **Bila:** a mesma entidade serve para a bila de lançamento do jogador e para as bilas alvo (`RigidBody2D`).
- **Triângulo:** o desenho no chão que delimita as bilas apostadas e detecta quando elas saem (`Area2D`).
- **Parede:** os limites da mesa; as pedras do cenário entram depois (`StaticBody2D`).
- **Câmera:** segue a bila da vez e pode ser arrastada pelo jogador para olhar em volta (`Camera2D`).
- **Gerenciador de partida:** guarda as regras do Clássico: disputa de ordem, vez, contagem de bilas e fim da partida (`Node`).
- **Controlador da IA:** decide como o Jogador 2 lança (`Node`).
- **Regras de modo:** `RegrasVelocidade` e `RegrasTiroAoAlvo` guardam as regras de cada modo, como o gerenciador faz no Clássico (`Node`).

## 2. Propriedades

| Entidade  | Propriedades                                                                                                               |
| --------- | -------------------------------------------------------------------------------------------------------------------------- |
| Bila      | posição, velocidade, raio, cor (futuramente skin), atrito (`linear_damp`), limite de parada, `em_movimento`, `conquistada` |
| Triângulo | posição, lado, pontos do polígono, lista de bilas dentro                                                                   |
| Parede    | posição e forma de colisão                                                                                                 |
| Câmera    | posição, alvo que segue, limites do campo, se pode ser arrastada                                                           |
| Gerenciador de partida | fase (disputa ou partida), ordem dos jogadores, vez atual, bilas coletadas por jogador, conquistas na jogada, se a partida terminou |
| Controlador da IA | erro máximo na direção, erro máximo na força                                                                                  |
| Regras de Velocidade | tempo restante, jogadas restantes, bilas ticadas, total de bilas, se terminou                                              |
| Regras de Tiro ao Alvo | acertos, se terminou                                                                                                      |

## 3. Comportamentos

| Entidade  | Comportamentos                                                                                                                                                                                                                         |
| --------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Bila      | a física move e quica; o atrito a desacelera; abaixo do limite de velocidade ela para de vez; atualiza `em_movimento` e emite o sinal `parou`; recebe um impulso ao ser lançada; se desenha; some com fade quando conquistada e parada |
| Triângulo | detecta quando uma bila entra e quando sai por completo e emite `bila_saiu`; calcula as posições das bilas apostadas; se desenha                                                                                                       |
| Parede    | nenhum (é estática); só bloqueia e faz as bilas quicarem                                                                                                                                                                               |
| Câmera    | a cada quadro, vai suavemente até a bila que segue, sem sair do campo; com o botão direito do mouse, solta a bila e se move pelo campo                                                                                                 |
| Gerenciador de partida | na disputa, guarda onde cada bila parou e define a ordem (quem parou mais perto da linha, sem passar, joga primeiro); na partida, soma a conquista ao jogador da vez, repete a vez (conquistou) ou passa (errou) e encerra quando não restam bilas alvo, apontando o vencedor ou o empate |
| Regras de Velocidade | conta o tempo; registra as bilas ticadas e as jogadas; vence ao ticar todas e perde ao acabar o tempo ou as jogadas |
| Regras de Tiro ao Alvo | ao fim de cada tacada, soma o acerto e pede outro alvo; o primeiro erro encerra a partida |
| Controlador da IA | na disputa, calcula um lançamento para parar um pouco antes da linha; na partida, escolhe a bila alvo mais fácil de empurrar para fora do triângulo e calcula direção e força, com um pequeno erro; só devolve o impulso, quem lança é a mesa |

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
- Mesa → Gerenciador: **direto** (`registrar_lancamento_ordem()` na disputa; `registrar_conquista()` e `finalizar_jogada()` na partida).
- Gerenciador → Mesa: **por sinais** (`vez_mudou`, `placar_mudou`, `ordem_definida`, `partida_terminou`); com `ordem_definida`, a mesa leva os jogadores para trás da linha e recoloca as bilas do triângulo.
- Mesa → Regras do modo: **direto** (`registrar_tique()`, `registrar_acerto()`, `registrar_lancamento()` e `finalizar_jogada()`); as regras avisam a mesa por **sinais** (`estado_mudou`, `terminou`, `novo_alvo_pedido`). A mesa detecta os toques pela distância entre as bilas e sorteia os alvos.
- Mesa → Controlador da IA: **direto** (`decidir_disputa()` e `decidir_partida()`); ele devolve o impulso e a mesa faz o lançamento, igual ao do jogador.
- Mesa → Câmera e HUD: **direto** (`seguir()` na bila da vez; `atualizar()` no HUD).
- Bila ↔ Bila e Bila ↔ Parede: não se comunicam; só a física do motor atua.

## 6. Falsas entidades

- O **HUD** (placar, vez e resultado), numa camada fixa na tela; só muda quando a mesa manda.
- A mira (linha desenhada enquanto o jogador arrasta).
- O **GameState** (modo, skin, aposta e volume escolhidos no menu): uma classe com variáveis estáticas, que faz o papel de estado global sem precisar de nó nem de Autoload.
- A **areia** do campo: um nó que só desenha o fundo, uma vez.
- A **linha de lançamento** (fixa; é só uma posição no campo desenhada pela mesa).

## 7. Repetições

- **Bila de lançamento e bila alvo** são a mesma classe (`Bila`); só mudam a cor e quem a lança.
- **As quatro paredes** são o mesmo tipo de corpo estático, mudando só a posição e o tamanho.
- **Jogador 1 e Jogador 2** têm o mesmo comportamento (arrastar e soltar); muda só a cor da bila e a vez.
- **Os três modos** reaproveitam a mesma mesa, as mesmas bilas, a câmera e o HUD; só mudam as regras.
- **As regras de cada modo** seguem o mesmo contrato: guardam o estado, recebem eventos da mesa e avisam por sinais.
- **Jogador e IA** repetem o mesmo contrato de lançamento: os dois produzem direção e força e a mesa lança; muda só quem decide (o mouse ou o controlador da IA).
