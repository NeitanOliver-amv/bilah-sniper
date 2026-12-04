# Entidades do jogo — Bila Sniper (título provisório)

**Integrantes:** [Natanael Bizarria]

Checkpoint 2 · Programação para Jogos I

## **Motor:** Godot 4.7.2 (GDScript). **Estado atual:** uma mesa 2D vista de cima, maior que a tela, com bilas que se lançam por arrasto do mouse, colidem entre si e com as paredes, e um triângulo que detecta e conquista as bilas que saem. Os turnos entre dois jogadores, a câmera que acompanha a bila, a disputa de ordem pela linha de lançamento e a IA do Jogador 2 já funcionam. O texto e o código foram feitos com auxílio de inteligência artificial, seguindo as regras da SGDD, e foram verificados por humanos.

## 1. Entidades

- **Bila:** a mesma entidade serve para a bila de lançamento do jogador e para as bilas alvo (`RigidBody2D`).
- **Triângulo:** o desenho no chão que delimita as bilas apostadas e detecta quando elas saem (`Area2D`).
- **Parede:** os limites da mesa; as pedras do cenário entram depois (`StaticBody2D`).
- **Câmera:** segue a bila da vez e pode ser arrastada pelo jogador para olhar em volta (`Camera2D`).
- **Gerenciador de partida:** guarda as regras do Clássico: disputa de ordem, vez, contagem de bilas e fim da partida (`Node`).
- **Controlador da IA:** decide como o Jogador 2 lança (`Node`).
- **Jogador:** representa o participante da partida e guarda sua cor, seu nome e suas bilas conquistadas (`Node` ou classe de dados).
- **Banco de dados:** armazena as informações persistentes das partidas e dos jogadores (`Resource` ou serviço externo).
- **Menu principal:** permite iniciar uma partida, acessar configurações e consultar o histórico (`Control`).
- **Menu de configurações:** permite ajustar opções gráficas e sonoras da partida (`Control`).
- **Sistema de efeitos sonoros:** reproduz sons das ações e da interface (`Node`).

## 2. Propriedades

| Entidade | Propriedades |
| --- | --- |
| Bila | posição, velocidade, raio, cor (futuramente skin), atrito (`linear_damp`), limite de parada, `em_movimento`, `conquistada` |
| Triângulo | posição, lado, pontos do polígono, lista de bilas dentro |
| Parede | posição e forma de colisão |
| Câmera | posição, alvo que segue, limites do campo, se pode ser arrastada |
| Gerenciador de partida | fase (disputa ou partida), ordem dos jogadores, vez atual, bilas coletadas por jogador, conquistas na jogada, se a partida terminou |
| Controlador da IA | erro máximo na direção, erro máximo na força |
| Jogador | nome, cor, tipo (humano ou IA), pontuação ou quantidade de bilas conquistadas |
| Banco de dados | jogadores cadastrados, partidas realizadas, resultados e estatísticas |
| Menu principal | opções disponíveis, estado selecionado |
| Menu de configurações | volume geral, volume de efeitos, opções gráficas |
| Sistema de efeitos sonoros | volume, biblioteca de efeitos, efeito atualmente reproduzido |

## 3. Comportamentos

| Entidade | Comportamentos |
| --- | --- |
| Bila | a física move e quica; o atrito a desacelera; abaixo do limite de velocidade ela para de vez; atualiza `em_movimento` e emite o sinal `parou`; recebe um impulso ao ser lançada; se desenha; some com fade quando conquistada e parada |
| Triângulo | detecta quando uma bila entra e quando sai por completo e emite `bila_saiu`; calcula as posições das bilas apostadas; se desenha |
| Parede | nenhum (é estática); só bloqueia e faz as bilas quicarem |
| Câmera | a cada quadro, vai suavemente até a bila que segue, sem sair do campo; com o botão direito do mouse, solta a bila e se move pelo campo |
| Gerenciador de partida | na disputa, guarda onde cada bila parou e define a ordem (quem parou mais perto da linha, sem passar, joga primeiro); na partida, soma a conquista ao jogador da vez, repete a vez (conquistou) ou passa (errou) e encerra quando não restam bilas alvo, apontando o vencedor ou o empate |
| Controlador da IA | na disputa, calcula um lançamento para parar um pouco antes da linha; na partida, escolhe a bila alvo mais fácil de empurrar para fora do triângulo e calcula direção e força, com um pequeno erro; só devolve o impulso, quem lança é a mesa |
| Jogador | identifica suas propriedades e registros; recebe conquistas durante a partida; alterna entre controle humano e controle pela IA conforme o tipo |
| Banco de dados | salva jogadores e partidas concluídas; consulta o histórico e calcula estatísticas |
| Menu principal | inicia uma partida, abre as configurações e solicita consultas ao banco de dados |
| Menu de configurações | altera opções visuais e sonoras e informa os demais sistemas sobre as mudanças |
| Sistema de efeitos sonoros | recebe eventos do jogo e reproduz o efeito correspondente |

## 4. Colisões

| Quem | Com quem | O que acontece |
| --- | --- | --- |
| Bila | Bila | colisão elástica; empurra a outra |
| Bila | Parede | quica |
| Bila | Triângulo | não colide; o triângulo só detecta a sobreposição e avisa quando a bila sai por completo |
| Bila | Câmera | nenhuma; a câmera não participa da física |

**A reação é a mesma para todos os pares?** A física é igual para todas as bilas. O que muda é a **regra**, que fica fora da colisão: uma bila alvo que sai do triângulo é conquistada, enquanto a bila de lançamento do jogador pode sair sem ser conquistada.

## 5. Comunicação

A **mesa** (a cena principal) cria tudo e liga as entidades. As entidades avisam o que aconteceu por **sinais** do Godot e não se chamam entre si. Só o **gerenciador de partida** conhece as regras.

- Mesa → Bila: **direto** (a mesa chama `lancar()` na bila da vez).
- Bila → Mesa: **por sinal** (`parou`); a mesa também lê `em_movimento` de todas as bilas para saber se a jogada acabou.
- Triângulo → Mesa: **por sinal** (`bila_saiu`); a mesa marca a bila como conquistada e avisa o gerenciador.
- Mesa → Gerenciador: **direto** (`registrar_lancamento_ordem()`, `registrar_conquista()` e `finalizar_jogada()`).
- Gerenciador → Mesa: **por sinais** (`vez_mudou`, `placar_mudou`, `ordem_definida`, `partida_terminou`); com `ordem_definida`, a mesa leva os jogadores para trás da linha e recoloca as bilas do triângulo.
- Mesa → Controlador da IA: **direto** (`decidir_disputa()` e `decidir_partida()`); ele devolve o impulso e a mesa faz o lançamento, igual ao do jogador.
- Mesa → Câmera e HUD: **direto** (`seguir()` na bila da vez; `atualizar()` no HUD).
- Mesa → Sistema de efeitos sonoros: **direto** (solicita reprodução dos sons de lançamento, colisão e conquista).
- Sistema de efeitos sonoros → Mesa: **por sinal** (informa quando um efeito termina, quando necessário).
- Mesa → Banco de dados: **direto** (registra o início e o fim da partida).
- Banco de dados → Mesa: **direto** (retorna jogadores e histórico cadastrados).
- Menu principal → Mesa: **por sinais** (inicia nova partida, abre configurações ou abre o histórico).
- Mesa → Menu principal: **direto** (atualiza opções ou informações disponíveis).
- Menu de configurações → Sistema de efeitos sonoros: **direto** (altera o volume dos efeitos).
- Bila ↔ Bila e Bila ↔ Parede: não se comunicam; só a física do motor atua.

## 6. Falsas entidades

- O **HUD** (placar, vez e resultado), numa camada fixa na tela; só muda quando a mesa manda.
- A mira (linha desenhada enquanto o jogador arrasta).
- O fundo de areia e a **linha de lançamento** (fixa; é só uma posição no campo desenhada pela mesa).

## 7. Repetições

- **Bila de lançamento e bila alvo** são a mesma classe (`Bila`); só mudam a cor e quem a lança.
- **As quatro paredes** são o mesmo tipo de corpo estático, mudando só a posição e o tamanho.
- **Jogador 1 e Jogador 2** têm o mesmo comportamento (arrastar e soltar); muda só a cor da bila e a vez.
- **Jogador e IA** repetem o mesmo contrato de lançamento: os dois produzem direção e força e a mesa lança; muda só quem decide (o mouse ou o controlador da IA).
- Os efeitos sonoros podem ser aplicados ao mesmo sistema para diferentes eventos da partida.
- Os registros de jogadores e partidas seguem o mesmo modelo de persistência no banco de dados.
