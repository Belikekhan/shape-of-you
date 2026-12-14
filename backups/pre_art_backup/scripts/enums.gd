extends RefCounted

enum Shape {
	SPHERE,
	SQUARE,
	TRIANGLE,
}

enum MaterialType {
	STEEL,
	WOOD,
	RUBBER,
}

static func shape_name(s: Shape) -> String:
	match s:
		Shape.SPHERE:
			return "Sphere"
		Shape.SQUARE:
			return "Square"
		Shape.TRIANGLE:
			return "Triangle"
	return "Unknown"

static func material_name(m: MaterialType) -> String:
	match m:
		MaterialType.STEEL:
			return "Steel"
		MaterialType.WOOD:
			return "Wood"
		MaterialType.RUBBER:
			return "Rubber"
	return "Unknown"

static func material_colors(m: MaterialType) -> Dictionary:
	match m:
		MaterialType.STEEL:
			return {
				"fill": Color("#7D8894"),
				"border": Color("#414952"),
				"accent": Color("#C6D0DA"),
			}
		MaterialType.WOOD:
			return {
				"fill": Color("#A96F3C"),
				"border": Color("#633B19"),
				"accent": Color("#D1965C"),
			}
		MaterialType.RUBBER:
			return {
				"fill": Color("#EC5053"),
				"border": Color("#9E2326"),
				"accent": Color("#FF9494"),
			}
	return {
		"fill": Color.WHITE,
		"border": Color.BLACK,
		"accent": Color.GRAY,
	}
