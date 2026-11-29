class_name HandEval
extends RefCounted
## Poker hand evaluation for 1-5 cards. The hand type sets the damage multiplier.

enum HandType { HIGH_CARD, PAIR, TWO_PAIR, THREE_KIND, STRAIGHT, FLUSH, FULL_HOUSE, FOUR_KIND, STRAIGHT_FLUSH }

## Damage each scoring card deals. The number of scoring cards (= crystals hit) comes from
## scoring_indexes(): only the cards that form the hand score, kickers do nothing.
const DAMAGE := {
	HandType.HIGH_CARD: 1,
	HandType.PAIR: 1,
	HandType.TWO_PAIR: 2,
	HandType.THREE_KIND: 2,
	HandType.STRAIGHT: 2,
	HandType.FLUSH: 2,
	HandType.FULL_HOUSE: 3,
	HandType.FOUR_KIND: 3,
	HandType.STRAIGHT_FLUSH: 4,
}

const NAMES := {
	HandType.HIGH_CARD: "High Card",
	HandType.PAIR: "Pair",
	HandType.TWO_PAIR: "Two Pair",
	HandType.THREE_KIND: "Three of a Kind",
	HandType.STRAIGHT: "Straight",
	HandType.FLUSH: "Flush",
	HandType.FULL_HOUSE: "Full House",
	HandType.FOUR_KIND: "Four of a Kind",
	HandType.STRAIGHT_FLUSH: "Straight Flush",
}


static func evaluate(cards: Array) -> int:
	var n := cards.size()
	if n == 0:
		return HandType.HIGH_CARD
	var counts := {}
	for c in cards:
		counts[c.rank] = counts.get(c.rank, 0) + 1
	var groups: Array = counts.values()
	groups.sort()
	groups.reverse()

	# Straights and flushes need exactly 5 cards.
	var is_flush := false
	var is_straight := false
	if n == 5:
		is_flush = true
		for c in cards:
			if c.suit != cards[0].suit:
				is_flush = false
				break
		is_straight = _is_straight(counts)

	if is_straight and is_flush:
		return HandType.STRAIGHT_FLUSH
	if groups[0] == 4:
		return HandType.FOUR_KIND
	if groups[0] == 3 and groups.size() > 1 and groups[1] == 2:
		return HandType.FULL_HOUSE
	if is_flush:
		return HandType.FLUSH
	if is_straight:
		return HandType.STRAIGHT
	if groups[0] == 3:
		return HandType.THREE_KIND
	if groups[0] == 2 and groups.size() > 1 and groups[1] == 2:
		return HandType.TWO_PAIR
	if groups[0] == 2:
		return HandType.PAIR
	return HandType.HIGH_CARD


static func damage(hand_type: int) -> int:
	return DAMAGE[hand_type]


## Indexes (into cards) of the cards that form the hand and so hit crystals.
## High card: just the highest. Pair/two pair/trips/quads: the matching cards.
## Straight, flush, full house, straight flush: all 5.
static func scoring_indexes(cards: Array) -> Array:
	if cards.is_empty():
		return []
	var hand_type := evaluate(cards)
	var out: Array = []
	match hand_type:
		HandType.STRAIGHT, HandType.FLUSH, HandType.FULL_HOUSE, HandType.STRAIGHT_FLUSH:
			for i in cards.size():
				out.append(i)
		HandType.HIGH_CARD:
			# Floor: the two highest cards score, so even a weak hand hits twice.
			var order: Array = range(cards.size())
			order.sort_custom(func(a, b): return cards[a].rank > cards[b].rank)
			out = order.slice(0, 2)
			out.sort()
		_:
			var counts := {}
			for c in cards:
				counts[c.rank] = counts.get(c.rank, 0) + 1
			var need := 2
			if hand_type == HandType.THREE_KIND:
				need = 3
			elif hand_type == HandType.FOUR_KIND:
				need = 4
			for i in cards.size():
				if counts[cards[i].rank] >= need:
					out.append(i)
	return out


static func _is_straight(counts: Dictionary) -> bool:
	if counts.size() != 5:
		return false
	var ranks: Array = counts.keys()
	ranks.sort()
	if ranks[4] - ranks[0] == 4:
		return true
	# Ace-low straight: A,2,3,4,5
	return ranks == [2, 3, 4, 5, 14]
