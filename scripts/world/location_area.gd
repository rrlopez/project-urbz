class_name LocationArea
extends Node3D
## Scene marker for one data/locations/<district>.json entry (data_templates.md
## section 9). Children are Marker3D nodes, each named exactly after one of
## the location's data `anchors` entries. Collected by LocationService.register_areas().

## The data/locations location id this area represents (e.g. "poso").
@export var location_id: String = ""
