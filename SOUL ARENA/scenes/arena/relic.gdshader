shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform int style;
uniform bool rainbow=false;
uniform float time;
void fragment(){
	float d=abs(dot(VIEW,normalize(NORMAL)));
	float k=1.-d;
	vec3 paint=COLOR.rgb;
	if(style==1){
		paint=mix(vec3(.82,.018,.02),vec3(1.8,.77,.086),pow(abs(UV.y*2.-1.),2.));
		paint+=vec3(1.4,.63,.08)*pow(max(0.,cos(UV.x*19.-time*6.)),12.);
	} else if(style==2){
		paint=rainbow? .7+.67*cos(vec3(.0,2.09,4.18)+UV.x*6.+time*3.):vec3(.05,.92,.81);
		paint*=.79+.31*sin(time*3.+UV.x*6.);
		paint+=vec3(.65,.86,1.)*(.16+k*k*.9+smoothstep(.84,.96,UV.y));
	} else if(style==4){
		vec3 vc = OUTPUT_IS_SRGB ? pow(COLOR.rgb, vec3(2.2)) : COLOR.rgb;
		paint = vc * (.76 + .28 * d + .18 * sin(time * 4.5 + UV.x * 6.));
		paint += mix(vec3(.0,.72,.54), vec3(.95,.42,.10), UV.x) * (k * k * .48);
	} else if(style==5){
		vec3 vc = OUTPUT_IS_SRGB ? pow(COLOR.rgb, vec3(2.2)) : COLOR.rgb;
		paint = vc * (.74 + .30 * d + .15 * sin(time * 3.4 + UV.x * 5.));
		paint += mix(vec3(.14,.38,.95), vec3(.98,.72,.18), UV.x) * (k * k * .45);
	} else {
		paint=mix(vec3(.42,.035,1.23),vec3(1.55,1.14,1.8),pow(UV.y,3.));
		paint+=vec3(.38,.29,.79)*pow(max(0.,cos(UV.x*22.-time*6.)),10.);
	}
	ALBEDO=paint;
}
