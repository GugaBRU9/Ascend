# Fragmentos

RPG de mundo aberto, offline, para Windows e Linux, feito em Godot 4. Os requisitos e o
roteiro do prólogo estão nos documentos "Requisitos do RPG" e "Fragmentos: Prólogo jogável".

## Estado atual

Etapa 1 da ordem de construção: movimentação, câmera e controles (MV01 a MV12, UI08 e UI09).
A cena principal é uma sala de testes, não o mundo do jogo.

## Como abrir

1. Instale o Godot 4.7 estável (versão padrão, sem .NET).
2. Abra a pasta do repositório no Godot e aperte F5, ou rode `make run`.

Se o executável do Godot não se chamar `godot`, informe o caminho:
`make run GODOT=/caminho/para/o/godot`.

## Comandos

| Comando | O que faz |
| --- | --- |
| `make run` | Abre o jogo na sala de testes |
| `make test` | Roda os testes unitários sem abrir janela |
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
| Painel de depuração | F3 | |

## Organização

| Pasta | Conteúdo |
| --- | --- |
| `src/core` | Escala, cores provisórias e log |
| `src/input` | Esquema de controles, dispositivo ativo e buffer de comandos |
| `src/movement` | Regras de movimento, sem dependência de cena |
| `src/player` | O protagonista e a aparência provisória dele |
| `src/camera` | Câmera que segue o personagem |
| `src/world` | Sala de testes e obstáculos |
| `src/ui` | Painel de depuração |
| `tests` | Executor e testes unitários |
