shader_type canvas_item;

uniform float percent : hint_range(0.0, 1.0, 0.01);

void vertex() {
	// Called for every vertex the material is visible on.
}

void fragment() {
	vec4 origin_color = texture(TEXTURE,UV);
	
	if (origin_color.r < percent && origin_color.g < percent && origin_color.b < percent){
		COLOR = vec4(0);
	}
	else{
		COLOR = origin_color;
	}
	
}

//void light() {
//	// Called for every pixel for every light affecting the CanvasItem.
//	// Uncomment to replace the default light processing function with this one.
//}
