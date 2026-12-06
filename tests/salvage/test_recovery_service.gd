class_name TestRecoveryService
extends RefCounted


static func run(t: TestCase) -> void:
	var wreck: Array[StringName] = [
		&"heart_1", &"beam_1", &"capsule_1", &"beacon_1",
		&"left_track", &"right_track", &"rivet_1", &"scrap_cell_0",
	]
	var heart: StringName = &"heart_1"
	var recovered: Array[StringName] = RecoveryService.recover(wreck, heart, 445)

	t.check(recovered.has(heart), "the heart should always be recovered")

	var seen: Dictionary[StringName, bool] = {}
	for record_id: StringName in recovered:
		t.check(wreck.has(record_id), "%s should come from the wreck" % record_id)
		seen[record_id] = true
	t.equal(seen.size(), recovered.size(), "recovery should not duplicate any record id")

	var others: int = wreck.size() - 1
	var kept: int = recovered.size() - 1
	t.check(
		kept >= floori(0.4 * others) and kept <= ceili(0.7 * others),
		"between 40 and 70 percent of the other parts should be recovered, got %d of %d" % [kept, others]
	)

	t.equal(str(RecoveryService.recover(wreck, heart, 445)), str(recovered), "the same seed should recover the same parts")

	var distinct: Dictionary[String, bool] = {}
	for seed_value: int in range(1, 21):
		distinct[str(RecoveryService.recover(wreck, heart, seed_value))] = true
	t.check(distinct.size() > 1, "different seeds should recover different parts")
