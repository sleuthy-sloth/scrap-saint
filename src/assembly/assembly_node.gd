class_name AssemblyNode
extends RefCounted

var record_id: StringName
var part_id: StringName
var transform: Transform3D
var links: Dictionary[String, StringName] = {}
