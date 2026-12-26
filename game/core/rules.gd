class_name Rules
## The House Rules. Each one is a real limit in Scorer/RunState, and each can be broken.

const ORDER := ["left", "three", "straight", "barnacle", "once", "tilt"]
const DATA := {
	"left": {"rule": "LINES START ON THE LEFT", "broken": "LINES START ANYWHERE", "tip": "A match can begin on any reel."},
	"three": {"rule": "THREE TO MAKE A LINE", "broken": "PAIRS PAY", "tip": "Two in a row is enough."},
	"straight": {"rule": "STRAIGHT LINES ONLY", "broken": "CROOKED LINES PAY", "tip": "Four zigzag lines join the three rows."},
	"barnacle": {"rule": "BARNACLES ARE WORTHLESS", "broken": "BARNACLES ARE WILD", "tip": "They match anything and pay 5."},
	"once": {"rule": "A SYMBOL PAYS ONCE", "broken": "PAID IN EVERY LINE", "tip": "A symbol shared by lines pays in each."},
	"tilt": {"rule": "TILT AND YOU LOSE THE SPIN", "broken": "TILT PAYS DOUBLE", "tip": "Shove until it breaks: score x2."},
}
const BOSSES := {
	"grip": {"name": "THE GRIP", "text": "A tentacle holds the middle reel. You can't shove it."},
	"ink": {"name": "THE INK", "text": "Four symbols are inked over until they score."},
	"mend": {"name": "THE LANDLORD", "text": "One rule you broke is nailed back up for this dive."},
}
