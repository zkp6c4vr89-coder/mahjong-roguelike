extends RefCounted
## Every timing and strength of the scoring show lives here. Tune by editing only this file.

const FIRST_GAP := 0.30          ## seconds before the first scoring step
const GAP_SHRINK := 0.85         ## each step's wait is 15% shorter than the last
const MIN_GAP := 0.12
const TILE_LIFT_PX := 12.0
const POP_SET := 1.15            ## chips box pop scale
const POP_MULT := 1.25
const POP_TIME := 0.18
const POPUP_RISE_PX := 30.0
const POPUP_TIME := 0.6
const SLAM_PAUSE := 0.15
const SLAM_SCALE := 1.6
const SLAM_SETTLE := 0.28
const SHAKE_BASE := 0.2          ## slam shake = SHAKE_BASE + SHAKE_PER_INTENSITY * intensity
const SHAKE_PER_INTENSITY := 0.4
const SHAKE_MAX_PX := 14.0
const SHAKE_DECAY := 1.5         ## trauma lost per second
const TOTAL_COUNT_MIN := 0.4
const TOTAL_COUNT_MAX := 1.0
const CROSS_HITSTOP := 0.12
const FLASH_ALPHA := 0.3
const FLASH_TIME := 0.12
const PITCH_STEP := 1.06         ## every chips or mult step raises chips_add pitch by 6%
const PITCH_CAP := 1.6
const INTENSITY_MAX := 1.5

## Player settings (a settings screen will set these later).
static var shake_scale := 0.7    ## 0 to 1 (screen shake slider)
static var reduced_motion := false  ## no shake, hitstop or flash; count-ups stay
static var muted := false         ## sound off (saved between sessions)
static var speed := 1.0          ## 1, 1.5 or 2: every duration is divided by this


static func t(seconds: float) -> float:
	return seconds / maxf(speed, 0.1)
