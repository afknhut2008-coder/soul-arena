shader_type spatial;
render_mode unshaded, cull_back;

uniform vec4 edge : source_color;
uniform float flash;
uniform vec3 impact_light=vec3(0.);
uniform sampler2D tone_ramp : filter_linear, repeat_disable;
uniform float flare;
uniform float blink;
uniform float focus;
uniform float exhale;
uniform float pain;
uniform float shout;
uniform sampler2D eye_art : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D iris_map : source_color, filter_linear_mipmap, repeat_disable;
uniform float mood;
uniform int style;
uniform vec2 look;
uniform vec2 angle;

float cover(float d, float aa){return 1.-smoothstep(-aa,aa,d);}
float oval(vec2 p,vec2 size){
	vec2 d=p/size;
	return exp(-dot(d,d));
}
// Two live reflections move over the baked 512px iris independently.
vec3 cornea(vec2 d,vec2 reflection,float aa,vec3 iris,float side,float shade){
	float r=length(d);
	vec3 color=texture(iris_map,clamp(.5+.5*d,.0,1.)).rgb;
	// Preserve the animated opening and gaze. Sample the iris inside the
	// supplied full eye, excluding its fixed sclera and lash silhouette.
	vec2 center_uv=vec2(.505,.515);
	vec4 art=texture(eye_art,center_uv+vec2(d.x,-d.y)*vec2(.195,.171));
	if (OUTPUT_IS_SRGB) {
		color=pow(color,vec3(2.2));
		art.rgb=pow(art.rgb,vec3(2.2));
	}
	color=mix(color,art.rgb,.69*art.a*(1.-smoothstep(.78,.975,r)));
	float pupil=.436+.037*mood-.075*focus+.029*shout;
	color=mix(color,vec3(.003,.001,.012),cover(length(d*vec2(1.04,.95))-pupil,aa));
	color+=iris*flare*.74*cover(abs(r-.575)-.063,aa);
	float ignition=shout*focus*flare;
	color+=ignition*(iris*1.58+vec3(.09))*(1.-smoothstep(.45,.94,r))*smoothstep(.31,.48,r);
	color*=.49+.51*shade;
	color*=1.-.57*smoothstep(.79,.995,r);
	color+=iris*.36*oval(d-vec2(.08,-.63),vec2(.47,.13));
	color+=iris*(.25+.19*flare)*smoothstep(.08,.67,-d.y)*(1.-smoothstep(.69,.97,r));
	vec2 v=d-reflection;
	color+=vec3(.082,.10,.156)*oval(v-vec2(0.,.43),vec2(.76,.305));
	color+=vec3(2.64,2.5,2.45)*cover(length((v-vec2(-.36*side,.322))*vec2(1.08,.91))-.162,aa);
	color+=vec3(1.42,1.51,1.79)*cover(length(v-vec2(.45*side,-.43))-.085,aa);
	return color;
}

void fragment() {
	vec2 p=vec2((UV.x-.5)*340.,UV.y*400.);
	float side=sign(p.x);
	p.x=abs(p.x);
	bool fem=style==1 || style==3 || style==5;
	float aa=clamp(fwidth(p.x)*.55,.38,4.);
	vec3 n=normalize(NORMAL);
	vec3 key=normalize(vec3(-.81,.51,.47));
	float lambert=dot(n,key);
	float grazing=1.-clamp(dot(n,VIEW),0.,1.);
	// Hide tiny nose and lip normal variations inside broad painted planes.
	// Let the sculpt carry cheek and jaw volume through a turn.
	float field=mix(lambert,.36+angle.x*side*.26,.65*(1.-smoothstep(39.,118.,p.x)));
	float feather=clamp(fwidth(field)*1.25,.045,.11);
	float soft=smoothstep(-.14-feather,-.14+feather,field);
	float bright=smoothstep(.218-feather,.218+feather,field);
	float occlusion=mix(UV2.x,UV2.y,smoothstep(-.15,.89,angle.x));
	float edge_light=grazing*grazing*smoothstep(-.5,.62,n.x+n.y*.4);
	vec3 tone=mix(vec3(.73,.395,.396),vec3(.995,.787,.716),soft);
	vec3 warm = texture(tone_ramp,vec2(.58+.46*field,.5)).rgb;
	vec3 skin=COLOR.rgb*mix(mix(tone,vec3(1.135,1.072,1.018),bright),warm,.23);
	float cheek=oval(p-vec2(77.,109.),vec2(35.,18.));
	skin=mix(skin,vec3(.94,.155,.132),cheek*(fem?.232:.144));
	float bangs=smoothstep(.22,.41,occlusion);
	skin*=mix(vec3(1.),vec3(.82,.636,.645),bangs);
	skin*=mix(vec3(.89,.79,.81),vec3(1.),smoothstep(11.,85.,p.y));
	float bounce=smoothstep(.07,.73,-n.y);
	skin*=mix(vec3(1.),vec3(.86,.69,.73),bounce*.52);
	skin+=vec3(.185,.26,.397)*edge_light;
	float flush=oval(p-vec2(72.,108.),vec2(25.,8.));
	skin+=vec3(.062,.009,.014)*flush*(.58+.42*cos(p.x*1.02+p.y*.58));
	skin+=vec3(.057,.019,.007)*oval(p-vec2(.5,96.),vec2(9.,5.));
	vec3 sunset=vec3(.164,.054,.027)*grazing*grazing*max(0.,-n.x);
	skin+=sunset;
	// Fringe shadow rolls off before the jaw, even at profile angles.
	skin*=1.-vec3(.053,.10,.12)*smoothstep(155.,227.,p.y);
	skin+=vec3(.070,.032,.021)*oval(p-vec2(47.,103.),vec2(27.,9.));
	vec3 paint=skin;
	if (style==3 && side>0.)
		paint=mix(paint,vec3(.069,.024,.034),cover(length(p-vec2(83.,113.))-1.48,aa));
	if (p.x<121. && p.y<222. && p.y>19.) {
		vec3 ink=vec3(.019,.006,.015);
		vec3 cocoa=vec3(.25,.062,.052);
		vec3 iris=vec3(.014,.295,.53);
		if (style==1) iris=vec3(.63,.185,.027);
		if (style==2) iris=vec3(.015,.413,.32);
		if (style==3) iris=vec3(.28,.086,.618);
		if (style==4) iris=vec3(.012,.45,.34);
		if (style==5) iris=vec3(.09,.28,.64);
		float span=fem?71.:66.;
		float x=(p.x-21.)/span;
		float u=clamp(x,0.,1.);
		float curve=pow(max(0.,4.*u*(1.-u)),.83);
		float tilt=style==0?6.5:(style==1?4.:(style==2?4.5:(style==3?8.:(style==4?7.2:5.2))));
		float baseline=139.+tilt*u;
		float height=style==1?21.8:(style==3?21.2:(style==5?20.6:(style==0?16.8:(style==4?17.4:18.2))));
		float bot=baseline-curve*((fem?15.4:11.42)-focus*1.85);
		float top=baseline+curve*(height-3.65*focus+(u-.5)*(style==0?7.:4.));
		float closed=baseline-curve*6.;
		top=mix(top,closed,blink);
		bot=mix(bot,closed,blink);
		float mask=cover(max(-x,x-1.)*span,aa);
		float inside=mask*cover(max(p.y-top,bot-p.y),aa);
		float socket=oval(p-vec2(56.,151.),vec2(41.,21.));
		paint*=1.-socket*vec3(.19,.37,.36);
		paint*=1.-oval(p-vec2(29.,145.),vec2(14.,25.))*vec3(.14,.24,.26);
		float lid=p.y-top;
		float water=p.y-bot;
		paint=mix(paint,vec3(.32,.047,.062),curve*(fem?.39:.22)*exp(-abs(lid)*.102));
		paint=mix(paint,cocoa,.46*curve*cover(abs(lid-7.5+.91*u)-.65,aa+.94));
		paint+=vec3(.08,.038,.032)*curve*cover(abs(lid-5.)-1.34,aa+1.4);
		paint*=1.-vec3(.15,.27,.27)*curve*oval(vec2(water+2.,0.),vec2(3.7,1.));
		float shade=1.-smoothstep(-13.,.36,lid);
		vec3 white=mix(vec3(.245,.18,.233),vec3(1.,.96,.94),shade);
		white*=.72+.28*curve;
		white=mix(white,vec3(.6,.18,.117),.33*(1.-smoothstep(0.,.17,u)));
		vec2 center=vec2((fem?55.6:53.3)-focus*.64+side*look.x,144.73+focus*.13+look.y);
		vec2 d=(p-center)/(fem?vec2(21.6,24.3):vec2(17.1,18.64));
		vec2 reflection=vec2(side*(angle.x*.49-look.x*.035),angle.y*.38-look.y*.026);
		float fade=aa/18.;
		vec3 lens=cornea(d,reflection,fade,iris,side,shade);
		white=mix(white,lens,cover(length(d)-1.,fade));
		if(fem){
			float cast=1.-smoothstep(.0,16.,max(0.,-lid));
			white*=mix(vec3(1.),vec3(.47,.38,.55),cast);
		}
		white*=1.-.24*occlusion;
		paint=mix(paint,white,inside*(1.-smoothstep(.72,.99,blink)));
		float b=clamp((p.x-17.)/80.,0.,1.);
		float arc=pow(max(0.,4.*b*(1.-b)),.64);
		float brow=172.+(fem?5.3:0.)+tilt*b+arc*(fem?7.7:6.4)-14.*focus*(1.-b)-11.*pain*b+4.*pain*(1.-b)+2.1*side*b+mood*(2.+side*2.8);
		float width=(fem?2.85:4.39)*sqrt(arc)*(1.4-b);
		float fibres=sin((p.y-brow)*2.56-p.x*(.5-.34*b));
		float eyebrow=cover(abs(p.y-brow)-width,aa+1.04)*smoothstep(0.,.13,arc);
		paint=mix(paint,mix(ink,iris,style==2?.12:.018),eyebrow*(.88+.086*fibres));
		float lashes=cover(abs(lid-.77)-curve*(fem?3.03:2.26)*(.55+u),aa)*mask;
		paint=mix(paint,cocoa,.71*cover(abs(water)-.72,aa)*curve);
		paint+=vec3(.17,.104,.092)*curve*cover(abs(water+1.8)-.63,aa)*(1.-blink);
		float wing=cover(abs(p.y-(139.+tilt+(.52*(p.x-span-21.))))-2.8*(1.-smoothstep(.0,9.,p.x-span-21.)),aa)*smoothstep(span+18.,span+21.,p.x)*(1.-smoothstep(span+25.,span+30.,p.x));
		paint=mix(paint,ink,max(wing,lashes));
		// A small wedge for the nose and a painted mouth with a curved tooth line.
		vec2 nose=vec2(side*p.x-3.,p.y-100.);
		float wedge=cover(abs(nose.y-.53*nose.x)-1.06,aa)*cover(abs(nose.x)-4.,aa);
		float nose_shade=oval(vec2(side*p.x-7.,p.y-102.),vec2(7.9,12.));
		paint*=1.-vec3(.12,.23,.22)*nose_shade;
		paint=mix(paint,vec3(.33,.095,.079),wedge*.75);
		paint+=vec3(.17,.109,.083)*oval(p-vec2(0.,106.),vec2(3.7,4.8));
		float m=p.x/((fem?27.:30.)+6.*shout);
		float w=clamp(1.-m*m,.0,1.);
		float smile=(style==0?-1.8:(style==3?2.1:(style==1?4.:(style==4?0.8:(style==5?2.6:1.4)))))-focus*4.3+mood*2.8;
		float lip=62.+smile*m*m+.64*side*m+.47*cos(7.*m);
		float z=p.y-lip+6.*shout+pain*3.;
		float gap=(.92*exhale+15.4*shout+4.*pain)*sqrt(w);
		float mouth=cover(max((m-1.)*30.,abs(z)-gap-1.26*w-.43),aa);
		vec3 inside_mouth=mix(vec3(.125,.018,.033),vec3(.215,.048,.05),1.-w);
		float teeth=smoothstep(3.,7.,gap)*smoothstep(gap-6.,gap-3.,z);
		vec3 tongue=vec3(.81,.135,.141)*smoothstep(2.,8.,gap)*cover(z+gap*.62+5.*m*m,aa);
		inside_mouth=mix(inside_mouth+tongue,vec3(.99,.914,.834),teeth);
		paint=mix(paint,vec3(.78,.16,.156),.22*oval(vec2(p.x,z+gap+2.),vec2(24.,3.7)));
		paint=mix(paint,inside_mouth,mouth);
		paint*=1.-.17*oval(vec2(p.x,z+gap+9.),vec2(12.,2.65));
		paint+=vec3(.091,.053,.039)*oval(vec2(p.x-4.,z+gap+4.),vec2(9.,1.48));
	}
	paint+=edge.rgb*flare*(.018+.47*edge_light);
	paint+=impact_light*(.08+.36*edge_light+.075*max(0.,n.y));
	paint=mix(paint,vec3(1.42,1.49,1.61),flash*(.28+.45*edge_light));
	ALBEDO=OUTPUT_IS_SRGB ? pow(max(paint,vec3(0.)),vec3(.45455)) : paint;
}
