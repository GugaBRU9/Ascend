# Fragmentos

RPG de mundo aberto, offline, para Windows e Linux, feito em Godot 4. Os requisitos e o
roteiro do prólogo estão nos documentos "Requisitos do RPG" e "Fragmentos: Prólogo jogável".

## Estado atual

As 11 etapas da ordem de construção:

1. Movimentação, câmera e controles (MV01 a MV12, UI08 e UI09).
2. Combate com dois tipos de infectado, o comum e o cão (CB01, CB02, CB05, CB06, CB09 e
   o comportamento base do RF07.6).
3. Barulho, reação dos infectados e hordas (SB01 a SB03, RF07.6, RF07.7 e CD13): cada
   ação faz um barulho com raio, mostrado na tela por um anel; os infectados vão até a
   origem; as hordas se movem juntas e contornam paredes por campos de fluxo.
4. Companheiros e diálogos (CP01 a CP05, CB08 e RF14.1 a RF14.4): Caio e Lia seguem o
   protagonista, copiam o modo de movimento dele, nunca fazem barulho e só lutam contra
   quem já está atrás do grupo; sem vida, caem e esperam ser levantados. Falar com um
   deles abre a caixa de diálogo, que pausa o jogo; as escolhas ficam registradas e mudam
   a confiança, que muda as falas e as opções seguintes.
5. HUD e menus (UI01 a UI08): o HUD é contextual, cada elemento só aparece quando é útil
   e some sozinho (vida, cargas da esquiva, arma, ícones dos companheiros, alerta de
   ameaça na borda da tela, objetivo atual e avisos). O jogo abre no menu principal; a
   Pausa (com as Opções de vídeo, controles e idioma) e o Personagem (4 abas) abrem com um
   botão, pausam o jogo e não passam de dois níveis.
6. Mochilas, ferimentos, cura, água e comida (SB04 a SB08, CP06 e UI03): cada pessoa do
   grupo tem uma mochila de 12 espaços; os itens do chão vão para a do protagonista e,
   sem espaço, para as dos companheiros. Um golpe de infectado pode deixar um ferimento
   (costas distendidas, corte, queimadura ou arranhão), que piora uma coisa até ser
   tratado com os itens certos. A aba Mochila mostra as mochilas e os ferimentos de todos
   e, para cada item, as ações: usar em alguém, passar, pôr num atalho e largar. Quatro
   atalhos usam um item sem abrir o menu. Descansar gasta 1 de água e 1 de comida por
   pessoa e devolve a vida.
7. Crafting da cozinha e engaste (CR01 a CR11 e UI03). Na cozinha da cena 1, a geladeira
   e o armário dão os ingredientes; o fogão e o balcão abrem a tela de crafting, onde se
   escolhem até 4 itens e se combina. Não há lista de receitas: dá certo ou o
   protagonista diz por que não deu. No engaste, a bancada encaixa fragmentos no núcleo
   da arma; cada fragmento tem um dos 9 tipos, um gatilho e um poder. O que dá certo nos
   dois vai para o catálogo de descobertas, no Diário.
8. Evolução (RF04, RF05, RF05.1, RF09, RF12, RF12.1, RF12.4, CB07 e UI03): matar
   infectados dá experiência; cada nível dá pontos, que se põem livremente nos 9 tipos
   pela aba Evolução. Cada tipo melhora uma coisa, com ganho que diminui a cada ponto, e
   6 deles liberam uma habilidade com 3 pontos. Duas habilidades ficam em uso, com Q e F,
   e aparecem no HUD só em combate, com a recarga. Tirar pontos custa experiência e só
   vale num ponto de descanso.
9. Salvamento, pontos de descanso e morte (RF10, RF10.1, RF11 a RF11.3, SB08, SB11, SB12,
   CB09, UI03 e UI05): 3 espaços de salvamento; Interagir num ponto de descanso abre o
   menu dele (Salvar, Descansar, Bancada, Redistribuir pontos e Viajar). O jogo também
   salva sozinho ao começar e a cada marco da história. Morrer volta ao último save; no
   permadeath, apaga o save. Os saves podem ser exportados e importados por uma pasta,
   sem internet.

10. Prólogo jogável e o bairro aberto. Prontas as cenas 1 a 11, o prólogo inteiro, e o
    bairro depois dele:
    - Cena 1, o apartamento: o crafting do café da manhã.
    - Cena 2, o caminho: a conversa com a Dona Zélia, com escolha, e o ônibus que chega
      ao ponto.
    - Cena 3, o instituto: o Caio entra no grupo e guia até a sala de prova; se o
      protagonista se afasta do caminho, ele chama. Sentar, virar a prova e responder
      levam ao clarão.
    - Cena 4, a queda: o resgate do professor ou da Lia, com o pé de cabra para quem o
      jogador decidir (quem resgata sem ele se machuca), o primeiro infectado, o teto que
      cai no corredor (esquiva), os escombros para passar por baixo e a decisão do
      professor na porta corta-fogo. Descer pela escada principal antes de ajudar alguém
      é sair sozinho.
    - Cena 5, o estacionamento: o portão tomado, a moça da cantina e o buraco na grade.
    - Cena 6, a avenida: o infectado de perna torta (correr não cansa), o homem de terno
      que vira, a Lia que tosse, o pé de cabra devolvido, a escolha do ônibus (o alarme de
      um carro tira os infectados de perto dele) e a mulher de avental, que precisa de dois
      golpes.
    - Cena 7, a volta para casa: a buzina que puxa o bando e a furtividade pelas ruas de
      trás, o homem no carro capotado (ajudar dá uma lanterna), o Pipoca até o portão, a
      Dona Zélia (o ataque não sai) e a barricada com o sofá, a mesa e a geladeira.
    - Cena 8, a primeira noite: encher de água tudo o que der até a torneira secar, o
      jantar de pão com manteiga para três, a conversa no chão, a mancha no braço, as
      batidas na porta e o amanhecer.
    - Cena 9, a farmácia: o corredor e a rua de manhã (três infectados no ponto, pelo
      outro lado), a coleta com mochilas limitadas, os saqueadores (entregar uma mochila,
      negociar, com a confiança do Caio decidindo o que levam, ou resistir, que traz a
      horda mais cedo e maior), a fuga pelo estoque e o Caio arranhado no beco.
    - Cena 10, o cerco: contra o fluxo de infectados na rua de casa, a porta do 202, a
      geladeira de volta na porta, a cura com o que sobrou (sem remédio, o ferimento
      fica), a conversa do Caio, o portão que cede, o surto contra a Dona Zélia (câmera
      lenta, o protagonista mais rápido) e a escada segurada contra a horda.
    - Cena 11, o terraço: a cidade vista do alto, o anoitecer e a mancha no braço, que abre
      a tela de evolução pela primeira vez.
    - O bairro aberto, na manhã do dia 2: a missão da comida no supermercado, com o
      Açougueiro no açougue dos fundos (o chefe: cutelada, investida que o deixa tonto se
      bater na parede e berro que chama mais infectados; fase 2 abaixo da metade da
      vida), e três missões secundárias: a insulina para a igreja, a bateria para a
      oficina e a água para a escola. A passageira do ônibus e o homem do carro voltam se
      foram ajudados; senão, outras pessoas pedem, e o homem do carro anda virado no posto
      de gasolina (RF13). Três pontos de descanso, o sino da igreja para distrair, a aba
      Mapa com o desenho do lugar e o Diário com as missões e as pessoas.

11. Otimização final (CD01, CD02, CD10, CD11 e CD13): o campo de fluxo de um destino novo
    é calculado em fatias de até 2000 células por passo de física, para um mapa grande
    (a avenida tem 11 440 células) não travar um quadro. Os testes medem o quadro com 50
    infectados perseguindo, o tempo de carga de cada lugar (limite de 5 s) e a memória
    no bairro com uma horda de 50 (limite de 1 GB), e mostram os números no log. Os
    scripts não dependem uns dos outros em ciclo, e o CI falha se a engine avisar de
    objetos ou recursos presos na memória ao fechar o jogo, os testes ou as capturas.

O jogo abre no menu principal. "Novo jogo" começa o prólogo no apartamento, às 6h40 do
dia 0: a tela abre no escuro, com a data, e o objetivo é tomar café da manhã. Comer algo
preparado e tentar fazer o café (o pote está vazio), em qualquer ordem, libera a porta de
saída. Cada lugar é uma cena própria, e passar por uma porta leva o grupo como está
(vida, mochilas e história) para o lugar seguinte.

A sala de testes continua no projeto, fora da história, para conferir os sistemas de
perto. Ela abre direto pelo editor (`src/world/test_arena.tscn`, F6) ou por `make sala`.
O protagonista começa com Caio e Lia ao lado, e uma leva de três infectados comuns, dois
cães e uma horda de doze vaga pela sala; quando todos morrem, vem outra leva. O carro no
fundo da sala tem um alarme, para distrair os infectados, e o quadro de avisos pode ser
examinado. A sala dá três objetivos em sequência (falar com o Caio, ligar o alarme e
acabar com a leva).

No lado direito da sala há itens no chão, a fogueira e uma torneira, para encher os
recipientes; no lado esquerdo, a barraca. A fogueira e a barraca são os pontos de
descanso da sala. Junto à parede de cima fica uma cozinha de testes, em que a geladeira e
o armário nunca esvaziam. Abaixo da fogueira ficam a bancada, uma caixa com fragmentos de
vários tipos e uma caixa de sucata para desmontar.

"Novo jogo" pede um dos 3 espaços e o modo (normal ou permadeath); "Continuar" carrega o
save mais recente, e "Carregar" mostra os 3 espaços. As abas do Personagem mostram só o
que o jogo já tem: a arma, as mochilas, os ferimentos, a evolução, o objetivo e o
catálogo de descobertas e, na aba Mapa, o desenho do lugar.

## Lugares

Cada lugar do jogo é uma cena feita à mão no editor, em `src/places`, com o script
`GameLevel` (ou um que o estende) na raiz. O `GameLevel` monta o que todo lugar tem
(protagonista, grupo, infectados, barulho, caminhos, itens, HUD, menus, diálogos,
salvamento e os momentos sem controle) e liga as peças que estão na cena:

| Peça | O que é |
| --- | --- |
| `Block` | Parede, móvel, carro, árvore, grade, entulho ou prédio: um retângulo sólido. Móveis baixos e grades deixam ver por cima |
| `Ground` | Um pedaço de chão de cor própria, sem colisão |
| `EntryPoint` | Onde o grupo aparece ao chegar; "inicio" é o de quem começa no lugar |
| `Exit` | Porta, escada ou ônibus: leva o grupo a uma entrada de outro lugar; pode pedir um marco da história |
| `Npc` | Pessoa ou bicho do cenário que não luta: abre um diálogo ou comenta, numa conversa |
| `TriggerZone` | Área invisível que avisa o roteiro quando o protagonista entra |
| `FallingDebris` | Um pedaço do teto que cai: a sombra avisa antes, e a esquiva na hora certa passa ilesa |
| `PushableFurniture` | Móvel pesado: encostar e segurar a direção empurra a 1 m/s, mais rápido com companheiros por perto (MV09) |
| `Barricade` | A área diante de uma porta: pronta quando os móveis dentro dela somam o peso pedido, e aguenta pelo peso (SB10) |
| `PointOfInterest`, `SupplyCache`, `CraftStation`, `Workbench`, `WaterTap`, `RestPoint`, `NoiseSource` | Examinar, pegar itens, cozinhar, a bancada, a torneira, o ponto de descanso e o alarme |
| `WorldLabel` | Um texto curto no cenário |

O roteiro de cada lugar fica no script dele, nos ganchos `_setup` (antes de aplicar o
save) e `_start` (depois). Os momentos sem controle usam a `Cutscene`: escurecer e
clarear, o letreiro com a data e a hora, esperar e tirar os botões do jogador. Um
companheiro pode guiar (`Companion.guide_to`): vai até um ponto e espera lá, e a seta do
objetivo mostra o caminho. Toda fala da história é uma conversa na caixa de diálogo, que
para o jogo (no estilo de Silksong): o roteiro chama `say` com as falas (`you`, `from` e
`line`) e espera com `await`; a `ConversationQueue` põe na fila o que chega com outra
conversa aberta. Comentários de objetos, portas e armazéns também abrem a caixa, na hora
da interação; não há falas de fundo por cima da cena. Nos lugares de paz
(em casa, na faculdade antes do clarão), o protagonista não ataca. Um save
guarda o nome do lugar, e só `Places` sabe qual cena cada nome abre, então um save não
aponta para arquivo nenhum. Saves de antes dos lugares voltam para a sala de testes.

## Salvamento e pontos de descanso

Interagir num ponto de descanso abre o menu dele, que pausa o jogo e marca o ponto como
descoberto:

| Linha | O que faz |
| --- | --- |
| Salvar | Grava o jogo no espaço da partida |
| Descansar | Gasta 1 de água e 1 de comida por pessoa e devolve a vida de todos; sem elas, a vida não volta, mas o jogo salva do mesmo jeito |
| Bancada | Abre o engaste |
| Redistribuir pontos | Abre a aba Evolução com a troca de pontos liberada |
| Viajar | Leva o grupo a outro ponto já descoberto, gastando água e comida como um descanso |

O jogo salva sozinho ao começar uma partida nova e a cada marco da história (na sala:
falar com o Caio, ligar o alarme e acabar com a leva), com o aviso "Jogo salvo". O save
guarda a história e o objetivo, os pontos descobertos, o nível e os pontos, os atalhos e,
de cada pessoa do grupo, a vida, os ferimentos, a mochila e o núcleo da arma. Um
companheiro que estava caído volta de pé com um quarto da vida. Os infectados e os itens
no chão ainda não são salvos: a sala os põe de novo ao carregar.

Ao morrer, a tela diz o que acontece: o jogo volta ao último save e o que não foi salvo
se perde. No permadeath, o save é apagado na hora da morte e o jogo volta ao menu
principal. Sair pela Pausa pede confirmação, porque o que não foi salvo se perde.

Os saves ficam em `user://saves`, um JSON por espaço, só com dados: são lidos com limite
de tamanho e conferidos campo a campo. A gravação é atômica (o arquivo novo é escrito ao
lado e só então troca o antigo). "Importar ou exportar save" copia um espaço para
`Documentos/Fragmentos` e lê de lá os arquivos `.json` para outro computador; só nomes
com letras, números, espaço, ponto, traço e sublinhado são aceitos.

## Itens, ferimentos e descanso

Cada item é um arquivo em `data/items`, só com dados. Remédios tratam ferimentos, o
curativo devolve 25 de vida, e água e comida são gastas ao descansar. Garrafas e
isotônicos são consumidos; a panela (3 porções) e o balde (6) são recipientes, que
guardam quanto ainda têm e podem ser enchidos de novo.

| Ferimento | Efeito | Tratamento |
| --- | --- | --- |
| Costas distendidas | Esquiva recarrega 50% mais devagar | Analgésico ou anti-inflamatório |
| Corte | Ataque 20% mais fraco | Gaze e atadura |
| Queimadura | Golpe carregado 50% mais lento | Pomada para queimadura |
| Arranhão | Vida máxima 10% menor | Soro e atadura |

O infectado comum deixa um arranhão em 10% dos golpes, e o cão, um corte em 15%. Em um
companheiro, as costas distendidas diminuem o passo dele e a queimadura atrasa o golpe.
O tratamento pode usar itens de qualquer mochila do grupo. Os atalhos só usam itens da
mochila do protagonista, nele mesmo.

## Crafting

Cada livro de receitas é um arquivo JSON em `data/crafting`, só com dados. A cozinha
(`cozinha.json`) tem duas estações: o fogão, que pede a frigideira em alguma mochila do
grupo e nunca a gasta, e o balcão. As regras são conferidas nesta ordem:

1. Recusas por conter um item (o pote de café vazio, a frigideira no balcão, o ovo cru
   no balcão): nada é gasto, e a do café deixa um marco na história.
2. Falta da ferramenta da estação.
3. Combinações exatas, na ordem do arquivo: receitas (fazem um item) e erros conhecidos
   (com a fala do protagonista).
4. Qualquer outra mistura: "Acho que isso não vai virar nada."

Um padrão pode usar uma marca no lugar de um item: `#pao` vale para pão, torrada e
pão com manteiga. Uma receita gasta uma unidade de cada ingrediente e põe o prato na
mochila do protagonista ou, sem espaço, na de um companheiro; sem espaço em nenhuma, nada
é gasto. Fora de uma área de tutorial, um erro gasta os ingredientes (CR10). O arquivo é
conferido por inteiro: campo, estação, item ou resultado desconhecido faz o livro ser
recusado, com os problemas no log.

Comer um prato não devolve vida (SB04). O catálogo de descobertas ainda não é salvo.

## Engaste

A arma do protagonista tem um núcleo com encaixes em fileira. A raridade diz quantos
encaixes e quanta energia ele tem; cada fragmento gasta tanta energia quanto o seu poder.

| Raridade | Encaixes | Energia |
| --- | --- | --- |
| Comum | 3 | 5 |
| Incomum | 4 | 7 |
| Raro | 5 | 9 |
| Lendário | 6 | 12 |

O gatilho diz quando o fragmento age: Passivo é um bônus fixo (ou um efeito em cada
golpe que acerta); Ao atacar, Ao receber dano e Periódico (a cada 6 s em combate) soltam
um pulso, com tempo de espera.

| Tipo | Passivo | Pulso |
| --- | --- | --- |
| Velocidade | +4% de movimento e de ataque por poder | 4 s de +12% por poder |
| Força | +6% de dano por poder | 4 s de +15% de dano por poder |
| Vigor | -5% de dano recebido por poder | Recupera 5 de vida por poder |
| Mente | Esquiva recarrega 8% mais rápido por poder | Devolve uma carga de esquiva |
| Fogo | Golpes queimam (2 de dano/s por poder, 3 s) | Queima quem está a até 2,5 m |
| Energia | Golpes saltam para outro infectado (25% do dano por poder) | Atordoa quem está a até 2,5 m |
| Água | Golpes deixam o alvo 15% mais lento por poder | Cura e deixa quem está perto mais lento |
| Terra | -4% de dano recebido e golpes empurram | Empurra quem está a até 2,5 m |
| Ar | +0,12 m de alcance por poder | 4 s de alcance a mais |

Fragmentos em encaixes vizinhos combinam: Fogo com Ar espalha a queimadura para quem
está perto do alvo; Água com Energia solta um choque a cada 4 golpes; Terra com Força
faz o golpe carregado derrubar também quem está perto. Todos os encaixes com o mesmo
tipo ativam a ressonância, que multiplica os efeitos dele por 1,5. Os bônus têm limites
(por exemplo, no máximo +40% de velocidade e -50% de dano recebido). Tirar um
fragmento custa um poder; um de poder 1 se desfaz. Os números ficam em
`data/crafting/fragmentos.tres`.

O infectado comum deixa fragmentos de Força ou Vigor (35% das vezes), e o cão, de
Velocidade ou Ar (50%). O isqueiro, o rádio quebrado e a bússola se desmontam, pela aba
Mochila, em fragmentos de Fogo, Energia e Mente.

## Evolução

O nível máximo desta versão é 10 (o requisito vai a 100, em 10 estágios; os números já
aceitam isso). Do nível n para o n+1 são precisos 20·n^1,4 de experiência (20, 53, 93,
139...). O infectado comum dá 12 e o cão, 20. O protagonista começa com 3 pontos e
ganha 2 por nível.

| Tipo | O que os pontos dão | Habilidade com 3 pontos |
| --- | --- | --- |
| Velocidade | Passo mais rápido e golpe que se recupera mais rápido | Disparada: corre bem mais rápido por 3 s |
| Força | Dano maior | Pancada: golpe à frente que derruba |
| Vigor | Vida máxima e menos dano recebido | |
| Mente | Recarga das habilidades menor | |
| Fogo | | Labareda: queima quem está num cone à frente |
| Energia | | Descarga: atordoa e fere quem está em volta |
| Água | | Maré: cura o protagonista e deixa lentos os infectados perto |
| Terra | Menos dano recebido | Tremor: derruba quem está em volta |
| Ar | Esquiva que recarrega mais rápido e golpe que alcança mais | |

Os pontos num tipo também aumentam a força da habilidade dele. Todo ganho segue
`teto · pontos / (pontos + 5)`: cresce rápido no começo e nunca passa do teto. Tirar um
ponto custa 15% da experiência do nível atual e só vale num ponto de descanso; as
habilidades que perdem os pontos saem do atalho. Os números ficam em
`data/evolution/evolucao.tres` e as habilidades, em `data/evolution/habilidades`. O
Catalisador do nível 50 e os itens que passam de estágio ficam para depois do nível 10.

## Opções

O jogo abre em tela cheia, na resolução nativa do monitor: com o modo de esticar
`canvas_items`, tudo é desenhado nítido nela, seja 1080p ou 1440p. Com a tela cheia
desligada, vale a resolução escolhida para a janela; se ela não couber na área livre da
tela (por exemplo, 1920 x 1080 num monitor de 1080p, com a barra de tarefas), a janela
usa a maior resolução da lista que cabe.

As opções ficam em `user://opcoes.json` e são gravadas a cada mudança. O arquivo é só
dados: é lido com limite de tamanho e conferido campo a campo, e um valor fora das listas
do jogo volta ao padrão.

## Diálogos

Cada diálogo é um arquivo JSON em `data/dialogues`, só com dados: nada nele é executado.
O arquivo é conferido por inteiro ao ser lido, e qualquer campo desconhecido, tipo errado
ou trecho que não existe faz o diálogo ser recusado, com a lista dos problemas no log. O
formato está descrito no começo de `src/dialogue/dialogue_loader.gd`.

## Como jogar sem o Godot

Cada verificação do GitHub gera os executáveis, já conferidos: na aba Actions, abra a
execução mais recente e baixe `Fragmentos-windows` ou `Fragmentos-linux` em Artifacts.

- Windows: extraia e dê dois cliques em `Fragmentos.exe`. Se aparecer "O Windows protegeu
  o computador", clique em "Mais informações" e em "Executar assim mesmo" (o arquivo não
  tem assinatura digital).
- Linux: extraia e rode `./Fragmentos.x86_64`.

Um arquivo só, sem instalação. `--verificar` faz o jogo passar sozinho por todos os
lugares, ler todos os dados e fechar, com "VERIFICAÇÃO: OK" no fim (o CI faz isso no
Linux e num Windows de verdade, com e sem janela).

## Como abrir

1. Instale o Godot 4.7 estável (versão padrão, sem .NET).
2. Abra a pasta do repositório no Godot e aperte F5, ou rode `make run`.

Se o executável do Godot não se chamar `godot`, informe o caminho:
`make run GODOT=/caminho/para/o/godot`.

## Comandos

| Comando | O que faz |
| --- | --- |
| `make run` | Abre o jogo no menu principal |
| `make sala` | Abre direto a sala de testes |
| `make test` | Roda os testes unitários e os de fluxo sem abrir janela |
| `make capturas` | Passa pelo menu principal, joga a sala de testes sozinho e visita os lugares do prólogo, salvando capturas de tela em `build/capturas` |
| `make lint` | Verifica sintaxe, estilo e formatação do GDScript (gdtoolkit) e procura ciclos de dependência entre os scripts |
| `make format` | Formata o GDScript |
| `make exportar` | Gera os executáveis do Linux e do Windows em `build/` (precisa dos modelos de exportação do Godot 4.7) |
| `make verificar` | Exporta e roda a autoverificação no executável do Linux |

## Controles

A tabela completa também aparece no jogo, em Opções > Controles.

| Ação | Teclado e mouse | Controle |
| --- | --- | --- |
| Mover | W A S D | Analógico esquerdo |
| Andar devagar | Segurar Alt | Inclinar pouco o analógico |
| Agachar | C | B |
| Esquiva | Espaço | A |
| Mirar | Cursor do mouse | Analógico esquerdo |
| Golpe (até 3 em sequência) | Botão esquerdo do mouse | X |
| Golpe carregado | Segurar o botão esquerdo e soltar | Segurar X e soltar |
| Interagir (ligar o alarme, examinar, falar, abrir a geladeira, usar o fogão, a bancada ou um ponto de descanso) | E | Y |
| Levantar um companheiro caído | Segurar E por 2 s | Segurar Y por 2 s |
| Diálogo: avançar e confirmar | E, botão esquerdo do mouse ou Enter | Y ou X |
| Diálogo: trocar de opção | W e S, ou as setas | Analógico esquerdo |
| Item rápido (atalhos 1 a 4) | 1, 2, 3 e 4 | Direcional |
| Habilidades em uso | Q e F | LB e RB |
| Personagem (um toque abre o menu; segurar mostra o objetivo e a seta) | Tab | Select |
| Mapa direto | M | Pelo menu Personagem |
| Pausa | Esc | Start |
| Menus: escolher | W e S, ou as setas | Analógico esquerdo ou direcional |
| Menus: mudar um valor ou andar pela mochila | A e D, ou as setas | Analógico esquerdo ou direcional |
| Menus: confirmar | Enter, Espaço ou clique | A |
| Menus: voltar um nível | Esc | B |
| Menus: trocar de aba | Q e E | LB e RB |
| Painel de depuração (começa escondido) | F3 | |

## Organização

| Pasta | Conteúdo |
| --- | --- |
| `src/core` | Escala, cores provisórias, log, o dono da pausa e o caminho das cenas |
| `src/input` | Esquema de controles, dispositivo ativo, buffer de comandos, nomes dos botões, toque ou segurar e a tabela de controles |
| `src/movement` | Regras de movimento, sem dependência de cena |
| `src/combat` | Regras de combate: arma, ataque, vida, geometria do golpe e a base de quem luta |
| `src/companions` | Companheiros: dados, comportamento, corpo, aparência e o grupo |
| `src/story` | O que a história guarda: marcos, escolhas, confiança e o objetivo atual |
| `src/items` | Itens: dados, pilhas, mochila, catálogo, atalhos, uso, os itens no chão e os lugares que guardam itens |
| `src/crafting` | Crafting da cozinha (livro de receitas, estações) e engaste (fragmentos, núcleo, efeitos em jogo) |
| `src/evolution` | Os 9 tipos, a curva de experiência, os pontos, os bônus, as habilidades e o efeito delas no mundo |
| `src/survival` | Ferimentos, a ficha de cada pessoa do grupo, a regra do descanso e os pontos de descanso |
| `src/save` | Salvamento: o save, os 3 espaços no disco, a partida em curso e o salvamento dentro da cena |
| `src/hud` | HUD contextual: as regras de quando cada elemento aparece e os elementos |
| `src/menus` | Menu principal, espaços de salvamento, Pausa, Opções, Personagem, ponto de descanso, a tela de crafting, a bancada e as peças comuns dos menus |
| `src/settings` | Opções do jogo: valores, validação, aplicação e gravação |
| `src/dialogue` | Diálogos: dados, leitura dos arquivos, condução da conversa e a fila das conversas |
| `src/enemies` | Infectados: dados, comportamento, corpo, aparência, hordas e o campo que os guarda |
| `src/noise` | Barulho: raios de cada ação, o ponto por onde os avisos passam, os anéis na tela e as fontes de barulho do cenário |
| `src/navigation` | Mapa de células e campos de fluxo para os infectados contornarem obstáculos |
| `src/interaction` | Áreas de interação, interações de segurar e pontos de interesse |
| `data` | Arquivos de dados: armas, tipos de infectado, companheiros, diálogos, itens e receitas |
| `src/player` | O protagonista e a aparência provisória dele |
| `src/camera` | Câmera que segue o personagem |
| `src/world` | A base dos lugares (`GameLevel`), as peças do cenário, os momentos sem controle, a lista dos lugares e a sala de testes |
| `src/places` | Os lugares do jogo, feitos à mão: apartamento, corredor do prédio, rua de casa, instituto, sala de prova, o instituto depois do clarão e o estacionamento |
| `src/ui` | Painel de depuração, caixa de diálogo, aviso de interação e tela da morte |
| `tests` | Executor, testes unitários (`tests/unit`) e testes de fluxo (`tests/flow`) |
