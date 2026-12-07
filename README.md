# Fragmentos

RPG de mundo aberto, offline, para Windows e Linux, feito em Godot 4. Os requisitos e o
roteiro do prólogo estão nos documentos "Requisitos do RPG" e "Fragmentos: Prólogo jogável".

## Estado atual

Etapas 1 a 6 da ordem de construção e a primeira parte da 7:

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
7. Crafting da cozinha (CR05, CR09 a CR11 e UI03), primeira parte da etapa 7: a geladeira
   e o armário dão os ingredientes da cena 1; o fogão e o balcão abrem a tela de
   crafting, onde se escolhem até 4 itens e se combina. Não há lista de receitas: dá
   certo ou o protagonista diz por que não deu. O que dá certo vai para o catálogo de
   descobertas, no Diário, e os pratos podem ser comidos pela aba Mochila. O encaixe de
   fragmentos nas armas é a segunda parte da etapa 7.

O jogo abre no menu principal. "Novo jogo" leva a uma sala de testes, não ao mundo do
jogo. Nela, o protagonista começa com Caio e Lia ao lado, e uma leva de três infectados
comuns, dois cães e uma horda de doze vaga pela sala; quando todos morrem, vem outra
leva. O carro no fundo da sala tem um alarme, para distrair os infectados, e o quadro de
avisos pode ser examinado. A sala dá três objetivos em sequência (falar com o Caio, ligar
o alarme e acabar com a leva), para conferir a linha do objetivo e a seta até ele.

No lado direito da sala há itens no chão, um colchonete e uma torneira. O colchonete e a
torneira são provisórios: servem para conferir o descanso e os recipientes até os pontos
de descanso existirem (etapa 9). Junto à parede de cima fica a cozinha: geladeira,
armário, fogão e balcão. Na sala, a geladeira e o armário nunca esvaziam e uma
combinação errada não gasta nada.

Do menu principal, Continuar, Carregar e Importar ou exportar save aparecem apagados até
o salvamento existir (etapa 9). As abas do Personagem mostram só o que o jogo já tem: a
arma, as mochilas, os ferimentos, o objetivo e o catálogo de descobertas; evolução e
mapa entram nas etapas deles.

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

Mochilas, ferimentos e atalhos ainda não são salvos: o salvamento é a etapa 9.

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

## Opções

As opções ficam em `user://opcoes.json` e são gravadas a cada mudança. O arquivo é só
dados: é lido com limite de tamanho e conferido campo a campo, e um valor fora das listas
do jogo volta ao padrão.

## Diálogos

Cada diálogo é um arquivo JSON em `data/dialogues`, só com dados: nada nele é executado.
O arquivo é conferido por inteiro ao ser lido, e qualquer campo desconhecido, tipo errado
ou trecho que não existe faz o diálogo ser recusado, com a lista dos problemas no log. O
formato está descrito no começo de `src/dialogue/dialogue_loader.gd`.

## Como abrir

1. Instale o Godot 4.7 estável (versão padrão, sem .NET).
2. Abra a pasta do repositório no Godot e aperte F5, ou rode `make run`.

Se o executável do Godot não se chamar `godot`, informe o caminho:
`make run GODOT=/caminho/para/o/godot`.

## Comandos

| Comando | O que faz |
| --- | --- |
| `make run` | Abre o jogo no menu principal |
| `make test` | Roda os testes unitários e os de fluxo sem abrir janela |
| `make capturas` | Passa pelo menu principal e joga a sala de testes sozinho, salvando capturas de tela em `build/capturas` |
| `make lint` | Verifica sintaxe, estilo e formatação do GDScript (gdtoolkit) |
| `make format` | Formata o GDScript |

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
| Interagir (ligar o alarme, examinar, falar, abrir a geladeira, usar o fogão) | E | Y |
| Levantar um companheiro caído | Segurar E por 2 s | Segurar Y por 2 s |
| Diálogo: avançar e confirmar | E, botão esquerdo do mouse ou Enter | Y ou X |
| Diálogo: trocar de opção | W e S, ou as setas | Analógico esquerdo |
| Item rápido (atalhos 1 a 4) | 1, 2, 3 e 4 | Direcional |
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
| `src/crafting` | Crafting: livro de receitas, regras, estações e a aplicação de uma tentativa às mochilas |
| `src/survival` | Ferimentos, a ficha de cada pessoa do grupo e a regra do descanso |
| `src/hud` | HUD contextual: as regras de quando cada elemento aparece e os elementos |
| `src/menus` | Menu principal, Pausa, Opções, Personagem, a tela de crafting e as peças comuns dos menus |
| `src/settings` | Opções do jogo: valores, validação, aplicação e gravação |
| `src/dialogue` | Diálogos: dados, leitura dos arquivos e condução da conversa |
| `src/enemies` | Infectados: dados, comportamento, corpo, aparência, hordas e o campo que os guarda |
| `src/noise` | Barulho: raios de cada ação, o ponto por onde os avisos passam, os anéis na tela e as fontes de barulho do cenário |
| `src/navigation` | Mapa de células e campos de fluxo para os infectados contornarem obstáculos |
| `src/interaction` | Áreas de interação, interações de segurar e pontos de interesse |
| `data` | Arquivos de dados: armas, tipos de infectado, companheiros, diálogos, itens e receitas |
| `src/player` | O protagonista e a aparência provisória dele |
| `src/camera` | Câmera que segue o personagem |
| `src/world` | Sala de testes e obstáculos |
| `src/ui` | Painel de depuração, caixa de diálogo, aviso de interação e balões de fala |
| `tests` | Executor, testes unitários (`tests/unit`) e testes de fluxo (`tests/flow`) |
