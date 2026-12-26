class_name Trinkets
## Charms sit in five berths and fire left to right, so order matters.
## kind: when it fires. "line" = once per line, "cell" = per scored symbol, "end" = after all lines,
## "passive" = read directly by RunState.

const DATA := {
	"hook": {"name": "Rusty Hook", "price": 4, "text": "+5 mult for each Herring line."},
	"pump": {"name": "Bilge Pump", "price": 4, "text": "+15 points for every Barnacle in view."},
	"bolts": {"name": "Loose Bolts", "price": 5, "text": "One more safe shove every spin."},
	"sealegs": {"name": "Sea Legs", "price": 5, "text": "+3 mult for each shove this spin."},
	"compass": {"name": "Cracked Compass", "price": 6, "text": "x2 mult if you didn't shove."},
	"helmet": {"name": "Diving Helmet", "price": 6, "text": "+1 spin every dive."},
	"ring": {"name": "Black Pearl Ring", "price": 6, "text": "x1.4 mult for each Pearl that scores."},
	"bottle": {"name": "Last Message", "price": 5, "text": "x3 mult on the last spin of a dive."},
	"bell": {"name": "Ship's Bell", "price": 6, "text": "The first line scores twice."},
	"map": {"name": "Treasure Map", "price": 5, "text": "+1 mult for every 2 doubloons you hold."},
	"lighthouse": {"name": "Lighthouse", "price": 5, "text": "+4 mult for each Lantern that scores."},
	"cannonballs": {"name": "Cannonballs", "price": 4, "text": "+20 points for each Anchor that scores."},
	"crown": {"name": "Coral Crown", "price": 7, "text": "x2 mult for each line of 4 or more."},
	"shipbottle": {"name": "Ship in a Bottle", "price": 5, "text": "+6 mult for every line after the first."},
	"roger": {"name": "Jolly Roger", "price": 7, "text": "x0.5 more mult for every broken rule."},
	"inkpot": {"name": "Inkpot", "price": 7, "text": "Copies the charm to its right."},
}
const BERTHS := 5


static func sell_price(id: String) -> int:
	return maxi(1, DATA[id].price / 2)
