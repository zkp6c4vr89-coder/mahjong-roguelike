extends RefCounted
## Start volumes (dB) per sound FAMILY or exact file name, applied after every file is normalised to a -1 dB peak.
## Tune by ear. Exact file names win over family names.

const LEVELS := {
	"paper1": -18.0, "card": -8.0, "cardFan2": -10.0, "cardSlide": -10.0, "whoosh": -10.0,
	"chips": -8.0, "multhit1": -6.0, "multhit2": -6.0, "slice1": -8.0, "highlight1": -4.0,
	"highlight2": -8.0, "generic1": -12.0, "button": -8.0, "cancel": -8.0, "other1": -10.0,
	"coin": -8.0, "gold_seal": -6.0, "tarot": -8.0, "magic_crumple": -8.0, "crumple": -10.0,
	"crumpleLong": -10.0, "glass": -6.0, "foil": -8.0, "holo1": -8.0, "polychrome1": -8.0,
	"negative": -6.0, "explosion": -4.0, "explosion1": -4.0, "explosion_buildup1": -4.0,
	"explosion_release1": -4.0, "gong": -4.0, "timpani": -4.0, "voice": -10.0,
	"ambientFire1": -14.0, "ambientFire2": -14.0, "ambientFire3": -14.0, "ambientOrgan1": -18.0,
	"splash_buildup": -6.0, "introPad1": -6.0, "win": -6.0, "whoosh_long": -8.0,
}

## Which bus each sound plays on (default SFX).
const BUS := {
	"ambientFire1": "Ambience", "ambientFire2": "Ambience", "ambientFire3": "Ambience", "ambientOrgan1": "Ambience",
	"splash_buildup": "Music", "introPad1": "Music", "voice": "Voice",
}
