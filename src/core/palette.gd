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
const ALLY := Color("009e73")
const ENEMY := Color("d55e00")
const ITEM := Color("f0e442")
const INTERACTABLE := Color("cc79a7")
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
