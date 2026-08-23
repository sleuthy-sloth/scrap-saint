class_name WorkshopFixture
extends RefCounted


static func session() -> WorkshopSession:
	var base: AssemblyFixture = AssemblyFixture.emergency_saint()
	var beam_record: PartRecord = PartRecord.new()
	beam_record.record_id = &"beam_9"
	beam_record.part_id = &"beam_short"
	beam_record.condition = &"sound"
	beam_record.story_flag = false
	base.inventory.append(beam_record)
	return WorkshopSession.new(base.graph, base.catalog)
