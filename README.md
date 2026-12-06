# Fragmentos

RPG de mundo aberto, offline, para Windows e Linux, feito em Godot 4. Os requisitos e o
roteiro do prólogo estão nos documentos "Requisitos do RPG" e "Fragmentos: Prólogo jogável".

## Estado atual

Etapas 1 e 2 da ordem de construção:

1. Movimentação, câmera e controles (MV01 a MV12, UI08 e UI09).
2. Combate com dois tipos de infectado, o comum e o cão (CB01, CB02, CB05, CB06, CB09 e
   o comportamento base do RF07.6).

A cena principal é uma sala de testes, não o mundo do jogo. Nela, uma leva de três
infectados comuns e dois cães vaga pela sala; quando todos morrem, vem outra leva.

## Como abrir

1. Instale o Godot 4.7 estável (versão padrão, sem .NET).
2. Abra a pasta do repositório no Godot e aperte F5, ou rode `make run`.

Se o executável do Godot não se chamar `godot`, informe o caminho:
`make run GODOT=/caminho/para/o/godot`.

## Comandos

| Comando | O que faz |
| --- | --- |
| `make run` | Abre o jogo na sala de testes |
| `make test` | Roda os testes unitários e os de fluxo sem abrir janela |
| `make capturas` | Joga a sala de testes sozinho e salva capturas de tela em `build/capturas` |
| `make lint` | Verifica sintaxe, estilo e formatação do GDScript (gdtoolkit) |
| `make format` | Formata o GDScript |

## Controles da sala de testes

| Ação | Teclado e mouse | Controle |
| --- | --- | --- |
| Mover | W A S D | Analógico esquerdo |
| Andar devagar | Segurar Alt | Inclinar pouco o analógico |
| Agachar | C | B |
| Esquiva | Espaço | A |
| Mirar | Cursor do mouse | Analógico esquerdo |
| Golpe (até 3 em sequência) | Botão esquerdo do mouse | X |
| Golpe carregado | Segurar o botão esquerdo e soltar | Segurar X e soltar |
| Painel de depuração | F3 | |

## Organização

| Pasta | Conteúdo |
| --- | --- |
| `src/core` | Escala, cores provisórias e log |
| `src/input` | Esquema de controles, dispositivo ativo e buffer de comandos |
| `src/movement` | Regras de movimento, sem dependência de cena |
| `src/combat` | Regras de combate: arma, ataque, vida e geometria do golpe |
| `src/enemies` | Infectados: dados, comportamento, corpo, aparência e o campo que os guarda |
| `data` | Arquivos de dados: armas e tipos de infectado |
| `src/player` | O protagonista e a aparência provisória dele |
| `src/camera` | Câmera que segue o personagem |
| `src/world` | Sala de testes e obstáculos |
| `src/ui` | Painel de depuração |
| `tests` | Executor, testes unitários (`tests/unit`) e testes de fluxo (`tests/flow`) |
