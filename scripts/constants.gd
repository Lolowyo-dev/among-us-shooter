class_name Constants
extends RefCounted

const GROUP_PLAYER: StringName = &"player"
const GROUP_ENEMIES: StringName = &"enemies"
const GROUP_PICKUPS: StringName = &"pickups"

const BASE_SPRITE_RADIUS: float = 16.0
const BASE_EXPLOSION_RADIUS: float = 32.0

const LAYER_WORLD: int = 1

const SHOOT_ANIM_HALF_RATIO: float = 0.45
const SHOOT_ANIM_MAX_HALF_TIME: float = 0.25
const GLOW_INITIAL_ALPHA: float = 0.75
const GLOW_FADE_DURATION: float = 0.4

const DEFAULT_SPAWN_MARGIN: float = 32.0
const ENEMY_SPAWN_MARGIN: float = 100.0
const ENEMY_SPAWN_MIN_PLAYER_DIST: float = 140.0
const PICKUP_SPAWN_MARGIN: float = 64.0
const PICKUP_SPAWN_MIN_PLAYER_DIST: float = 80.0
const PICKUP_SPAWN_ANIM_TIME: float = 0.35
const SPAWN_MAX_ATTEMPTS: int = 10
const END_SCREEN_DELAY: float = 0.8
const MEDKIT_SPAWN_CHANCE: float = 0.4
