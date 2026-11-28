class_name PuzzleFactory
extends RefCounted
## Mechanic name -> control. One place to add puzzle families.


static func create(mechanic: String) -> PuzzleBase:
	match mechanic:
		"rotate-grid":
			return RotateGridPuzzle.new()
		"sequence-entry":
			return SequenceEntryPuzzle.new()
		"sliders":
			return SlidersPuzzle.new()
		"light-mix":
			return LightMixPuzzle.new()
		"valve-network":
			return ValveNetworkPuzzle.new()
		"sequence-match":
			return SequenceMatchPuzzle.new()
		"rotate-rings":
			return RotateRingsPuzzle.new()
		"timing":
			return TimingPuzzle.new()
		_:
			return null
