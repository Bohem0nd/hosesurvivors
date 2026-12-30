shader_type canvas_item;
// Rings and puddles for RingField, one quad each, so all of them batch into a single
// draw call. RingField packs the line width (whole pixels, 0 = filled) into UV.x:
// UV.x runs from 2 * width to 2 * width + 1 across the quad.
varying flat float line_width;

void vertex() {
	line_width = floor(UV.x * 0.5 + 0.001);
	UV.x -= line_width * 2.0;
}

void fragment() {
	float radius = 0.5 / max(abs(dFdx(UV.x)), 0.0001);   // in pixels
	float dist = length(UV - vec2(0.5)) * 2.0 * radius;
	float inside = step(dist, radius);
	float hole = line_width > 0.5 ? step(dist, radius - line_width) : 0.0;
	COLOR.a *= inside * (1.0 - hole);
}
