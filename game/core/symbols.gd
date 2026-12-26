class_name Symbols
## Everything that can sit on a reel. Values are tuned with tools/sim.gd.

const DATA := {
	"herring": {"name": "Herring", "value": 5, "text": "Plain, honest fish."},
	"starfish": {"name": "Starfish", "value": 4, "text": "+1 mult when it scores."},
	"anchor": {"name": "Anchor", "value": 12, "text": "Worth double on the bottom row."},
	"lantern": {"name": "Lantern", "value": 8, "text": "+2 mult on the middle row."},
	"nautilus": {"name": "Nautilus", "value": 6, "text": "Grows by 4 for good, every time it scores."},
	"doubloon": {"name": "Doubloon", "value": 5, "text": "Pays 1 doubloon when it scores."},
	"pearl": {"name": "Pearl", "value": 25, "text": "Simply worth a lot."},
	"mine": {"name": "Sea Mine", "value": 10, "text": "Blows up touching Barnacles for +25 each. They stay gone."},
	"eye": {"name": "Kraken Eye", "value": 10, "text": "Wild. Matches anything."},
	"barnacle": {"name": "Barnacle", "value": 0, "text": "Worthless. For now."},
}
const STARTING_STRIP := ["herring", "herring", "starfish", "anchor", "herring", "barnacle", "starfish", "lantern"]
const CRATES := ["starfish", "anchor", "lantern", "nautilus", "doubloon", "pearl", "mine", "eye"]
const CRATE_PRICE := {"starfish": 3, "anchor": 3, "lantern": 4, "nautilus": 4, "doubloon": 4, "pearl": 6, "mine": 3, "eye": 8}


static func make(id: String) -> Dictionary:
	return {"id": id, "bonus": 0}
