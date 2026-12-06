class_name TestStarterBuild
extends RefCounted


static func run(t: TestCase) -> void:
	var graph: AssemblyGraph = StarterBuild.graph()
	var report: BuildReport = BuildValidator.new(StarterBuild.catalog()).validate(graph)
	t.check(report.blockers.is_empty(), "the starter Saint should have no blockers: %s" % str(report.blockers))
	t.check(report.can_deploy(), "the starter Saint should be deployable")
	t.check(graph.nodes.has(StarterBuild.HEART_ID), "the starter Saint should carry the heart")
	t.check(graph.nodes.has(ExpeditionRun.WEAPON_ID), "the starter Saint should carry the rivet gun")
