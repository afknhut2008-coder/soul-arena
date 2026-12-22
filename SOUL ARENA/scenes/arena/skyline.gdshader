shader_type spatial;
render_mode unshaded;
uniform bool gallery;
varying vec3 world;
varying vec3 extent;
varying vec3 local;
varying float seed;
varying float facing;
void vertex() {
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	local=VERTEX;
	extent=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	seed=fract(MODEL_MATRIX[3].x*.263+MODEL_MATRIX[3].z*.729);
	facing=abs(NORMAL.x);
}
float hash(vec2 p) {
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return fract(52.982*fract(dot(p,vec2(.06711,.00584))));
	#else
	vec3 p3=fract(p.xyx*.1031);
	p3+=dot(p3,p3.yzx+33.33);
	return fract((p3.x+p3.y)*p3.z);
	#endif
}
uniform float mood=0.;
uniform vec4 wash:source_color;
uniform int stage_theme=0;
uniform float deadline=0.;
void fragment() {
	float haze=smoothstep(19.,53.,length(world.xz));
	float x=mix(local.x,local.z,facing);
	float w=mix(extent.x,extent.z,facing);
	float y=(.5-local.y)*extent.y;
	float floors=y*(2.13+seed*.67);
	vec2 uv=vec2((x+.5)*ceil(w*(3.1+1.8*seed)),floors);
	vec2 cell=floor(uv);
	vec2 q=fract(uv);
	float light=hash(cell+seed*93.);
	float row=hash(vec2(cell.y,seed));
	float accent=smoothstep(.63,.74,seed);
	vec3 tower=mix(vec3(.008,.015,.051),vec3(.055,.04,.105),haze);
	tower*=1.-.39*facing;
	tower+=vec3(.023,.026,.043)*smoothstep(.02,.83,row)*.44;
	tower+=vec3(.036,.042,.086)*smoothstep(.31,.98,hash(vec2(cell.x,seed)))*.58;
	float window=smoothstep(.09,.22,q.x)*(1.-smoothstep(.85,.97,q.x))*smoothstep(.16,.29,q.y)*(1.-smoothstep(.65,.81,q.y));
	float occupancy=smoothstep(.26,.90,light)*step(.32,hash(floor(cell/vec2(3,2))+seed));
	occupancy=max(occupancy,accent*step(.72,row)*.86);
	vec3 tint=mix(vec3(.14,.5,.92),vec3(1.,.51,.18),step(.59,hash(vec2(cell.y+seed,seed))));
	tower+=tint*window*occupancy*(.18+.39*row)*(1.-.62*haze);
	float trim=(1.-smoothstep(.026,.048,abs(y-.18)))+step(.468,abs(x))*.24;
	tower+=mix(vec3(.029,.35,.85),vec3(.92,.19,.43),step(.5,seed))*trim*accent*.77;
	if (extent.x<.19) {
		tower=vec3(.021,.032,.074)+vec3(2.,.09,.015)*(1.-smoothstep(.051,.13,y));
	}
	if (gallery) {
		// Soften distant window detail during portrait inspection only.
		vec2 tile=uv*.54;
		float key=hash(floor(tile)+seed);
		float radius=length(fract(tile)-.5);
		float soft=1.-smoothstep(.19,.47,radius);
		vec3 city=mix(vec3(.017,.024,.061),vec3(.127,.067,.13),.38+.56*haze);
		vec3 glow=mix(vec3(.056,.174,.34),vec3(.48,.198,.059),step(.935,key));
		tower=mix(tower,city,.84)+glow*soft*smoothstep(.76,.98,key)*.49;
	}
	tower+=vec3(.09,.033,.064)*haze*smoothstep(-5.,6.,world.y);
	ALBEDO=OUTPUT_IS_SRGB ? pow(tower,vec3(.5)) : tower;
	if(stage_theme==1){
		ALBEDO=ALBEDO*vec3(1.22,.82,.64)+vec3(.16,.07,.04)*haze;
	}else if(stage_theme==2){
		ALBEDO=ALBEDO*vec3(.66,1.08,1.32)+vec3(.02,.07,.14)*(1.-haze);
	}
	if(deadline>0.001){
		ALBEDO=mix(ALBEDO,ALBEDO*vec3(1.18,.68,.62)+vec3(.14,.02,.02),deadline*.52);
	}
	if(mood>0.){
		float lum=dot(ALBEDO,vec3(.23,.64,.13));
		ALBEDO=mix(ALBEDO,ALBEDO*.42+wash.rgb*lum*.06,mood);
	}
}
