class_name Palette
extends RefCounted
## Cores provisórias do jogo (RV01, RV04 e RV05).
##
## Os tons vêm da paleta Okabe-Ito, que continua distinguível nos tipos mais comuns de
## daltonismo. Cada tipo de elemento usa sempre a mesma cor.

const PLAYER := Color("0072b2")
const PLAYER_INVULNERABLE := Color("9ad0f5")
const PLAYER_CROUCHED := Color("004a75")
const PLAYER_AIM := Color("f5f5f5")
const PLAYER_TRAIL := Color("56b4e9", 0.55)
const PLAYER_DEAD := Color("4b5563")
## Rastro do golpe: mais forte quando acerta alguém.
const PLAYER_SWING := Color("f5f5f5", 0.35)
const PLAYER_SWING_HIT := Color("f5f5f5", 0.8)
const PLAYER_CHARGE := Color("56b4e9")
const PLAYER_CHARGE_READY := Color("f5f5f5")
const ALLY := Color("009e73")
const ALLY_DOWNED := Color("0a4f3c")
const ALLY_MARK := Color("f5f5f5")
const ALLY_SWING := Color("9be8d0", 0.6)
const ENEMY := Color("d55e00")
const ENEMY_DOWNED := Color("7a3a0a")
const ENEMY_MARK := Color("2a1200")
## Área do ataque de um infectado, mostrada enquanto ele se prepara.
const ENEMY_TELEGRAPH := Color("ff9a52", 0.5)
## Clarão de quem acabou de levar um golpe (CB06).
const HIT_FLASH := Color("ffffff")
const ITEM := Color("f0e442")
const INTERACTABLE := Color("cc79a7")
## Ponto de descanso (SB11): uma cor quente própria, para achar de longe.
const REST_POINT := Color("e8a87c")
const NOISE := Color("e69f00")

const FLOOR := Color("1d2026")
const FLOOR_GRID := Color("2b3038")
const WALL := Color("6b7280")
const OBSTACLE_VAULT := Color("a3855a")
const OBSTACLE_CRAWL := Color("5a7fa3")
const OBSTACLE_CLIMB := Color("8a6aa8")
const DUST := Color("c9c2b5", 0.8)
const TEXT := Color("f5f5f5")
const TEXT_OUTLINE := Color("000000")
const PANEL_BACKGROUND := Color("0b0d10", 0.78)
## Fundo da caixa de diálogo: quase opaco, porque o jogo pausa nela e letreiros do cenário
## atrás do texto atrapalham a leitura.
const DIALOGUE_BACKGROUND := Color("0b0d10", 0.95)
## HUD e menus.
const HUD_BACK := Color("0b0d10", 0.7)
const HUD_HEALTH := Color("f5f5f5")
const HUD_HEALTH_LOW := Color("d55e00")
const HUD_DIM := Color("f5f5f5", 0.6)
const MENU_BACKDROP := Color("05070a", 0.72)
const MENU_PANEL := Color("12161c")
const MENU_SELECTED := Color("f5f5f5", 0.12)
const MENU_ACCENT := Color("e69f00")
