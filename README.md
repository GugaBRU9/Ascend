# Fragmentos

RPG de mundo aberto, offline, para Windows e Linux, feito em Godot 4. Os requisitos e o
roteiro do prólogo estão nos documentos "Requisitos do RPG" e "Fragmentos: Prólogo jogável".

## Estado atual

Etapas 1 a 5 da ordem de construção:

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

O jogo abre no menu principal. "Novo jogo" leva a uma sala de testes, não ao mundo do
jogo. Nela, o protagonista começa com Caio e Lia ao lado, e uma leva de três infectados
comuns, dois cães e uma horda de doze vaga pela sala; quando todos morrem, vem outra
leva. O carro no fundo da sala tem um alarme, para distrair os infectados, e o quadro de
avisos pode ser examinado. A sala dá três objetivos em sequência (falar com o Caio, ligar
o alarme e acabar com a leva), para conferir a linha do objetivo e a seta até ele.

Do menu principal, Continuar, Carregar e Importar ou exportar save aparecem apagados até
o salvamento existir (etapa 9). As abas do Personagem mostram só o que o jogo já tem: a
arma, o grupo e o objetivo; mochilas, evolução, mapa e catálogo entram nas etapas deles.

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
| Interagir (ligar o alarme, examinar, falar) | E | Y |
| Levantar um companheiro caído | Segurar E por 2 s | Segurar Y por 2 s |
| Diálogo: avançar e confirmar | E, botão esquerdo do mouse ou Enter | Y ou X |
| Diálogo: trocar de opção | W e S, ou as setas | Analógico esquerdo |
| Personagem (um toque abre o menu; segurar mostra o objetivo e a seta) | Tab | Select |
| Mapa direto | M | Pelo menu Personagem |
| Pausa | Esc | Start |
| Menus: escolher | W e S, ou as setas | Analógico esquerdo ou direcional |
| Menus: mudar um valor | A e D, ou as setas | Analógico esquerdo ou direcional |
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
| `src/hud` | HUD contextual: as regras de quando cada elemento aparece e os elementos |
| `src/menus` | Menu principal, Pausa, Opções, Personagem e as peças comuns dos menus |
| `src/settings` | Opções do jogo: valores, validação, aplicação e gravação |
| `src/dialogue` | Diálogos: dados, leitura dos arquivos e condução da conversa |
| `src/enemies` | Infectados: dados, comportamento, corpo, aparência, hordas e o campo que os guarda |
| `src/noise` | Barulho: raios de cada ação, o ponto por onde os avisos passam, os anéis na tela e as fontes de barulho do cenário |
| `src/navigation` | Mapa de células e campos de fluxo para os infectados contornarem obstáculos |
| `src/interaction` | Áreas de interação, interações de segurar e pontos de interesse |
| `data` | Arquivos de dados: armas, tipos de infectado, companheiros e diálogos |
| `src/player` | O protagonista e a aparência provisória dele |
| `src/camera` | Câmera que segue o personagem |
| `src/world` | Sala de testes e obstáculos |
| `src/ui` | Painel de depuração, caixa de diálogo, aviso de interação e balões de fala |
| `tests` | Executor, testes unitários (`tests/unit`) e testes de fluxo (`tests/flow`) |
