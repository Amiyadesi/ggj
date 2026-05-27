shader_type canvas_item;

uniform sampler2D screen_texture: hint_screen_texture;
uniform float percent:hint_range(0.0, 1.0, 0.01);
uniform vec2 start_point = vec2(0.5);
uniform vec2 viewport_size = vec2(1920,1080);
uniform float radius:hint_range(0.0, 1.0, 0.01);
uniform bool is_grey;
uniform vec2 tiling = vec2(1);

void vertex() {
	// Called for every vertex the material is visible on.
}

float sdCircle(vec2 uv, float r, vec2 _start_point){ 
	uv.x *= viewport_size.x / viewport_size.y; 
	_start_point.x *= viewport_size.x / viewport_size.y;
	return length(uv - start_point) - r;
}

void fragment() {
	vec2 uv = vec2(SCREEN_UV.x*tiling.x,SCREEN_UV.y*tiling.y);
	
	vec4 origin_color = texture(screen_texture,fract(uv));
	float grey = (origin_color.r + origin_color.b + origin_color.g) / 3.0;
	float d1 = sdCircle(uv,radius,start_point);
	d1 = step(0.,d1);
	if(is_grey){
		COLOR = mix(origin_color,vec4(vec3(grey), origin_color.a),percent);
	}
	else{
		COLOR = mix(origin_color,mix(origin_color,vec4(1.-origin_color.r,1.-origin_color.g,1.-origin_color.b,origin_color.a),percent),d1);;
	}
}

//void light() {
//	// Called for every pixel for every light affecting the CanvasItem.
//	// Uncomment to replace the default light processing function with this one.
//}
