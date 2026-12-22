shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float tick;
uniform vec3 center;
uniform vec3 travel;
varying float fade;
varying float type;
varying float idx;
mat2 turn(float v){return mat2(vec2(cos(v),sin(v)),vec2(-sin(v),cos(v)));}
void vertex(){
	float t=tick;
	int mode=int(round(UV2.x));
	type=float(mode);
	float seed=UV2.y;
	idx=seed;
	float strike=smoothstep(.64,.74,t);
	float expand=1.-pow(1.-smoothstep(.682,.97,t),3.);
	fade=smoothstep(.265,.37,t)*(1.-smoothstep(.72,.96,t));
	vec3 v=VERTEX-center;
	if(mode>=13){
		float charge=smoothstep(.41+.076*seed,.644+.032*seed,t);
		float after=smoothstep(.70,.997,t);
		fade=charge*(1.-smoothstep(.72,.97,t));
		if(mode==13){
			VERTEX.xy=vec2(0.,1.38)+(VERTEX.xy-vec2(0.,1.38))*(.43+.57*charge+.56*expand);
			VERTEX.y+=.064*sin(32.*UV.x+56.*t);
			fade*=.72+.28*sin(t*60.+seed*31.);
		}else if(mode==14){
			VERTEX.xz=center.xz+turn((1.-charge)*.59+after*.62)*v.xz*(.25+.62*charge+.42*expand);
			VERTEX.y=.08+(VERTEX.y-.08)*(charge+.34*expand)+after*.56;
		}else if(mode==15){
			VERTEX=center+v*(.64+.43*charge-.75*strike+expand*1.37);
			VERTEX.yz=center.yz+turn(.63*t+after)*(VERTEX.yz-center.yz);
		}else{
			float slash=smoothstep(.542+.126*seed,.62+.11*seed,t);
			VERTEX=center+v*(.21+.8*slash+.24*expand);
			VERTEX.y+=after*(seed-.35)*2.1;
			fade*=slash;
		}
	}else if(mode==1){
		float step_t=smoothstep(.30+.17*seed,.53+.19*seed,t);
		VERTEX.xy=(VERTEX.xy-vec2(0.,1.38))*(.13+.87*step_t)+vec2(0.,1.38);
		VERTEX.z*=step_t;
		fade*=step_t;
	}else if(mode==2){
		float d=smoothstep(.43,.69,t);
		VERTEX.z=mix(.67,VERTEX.z,d);
		fade*=d;
	}else if(mode==3){
		fade*=.52*(1.-expand);
	}else if(mode==4){
		float f=smoothstep(.41,.70,t);
		VERTEX.y+=4.55*(1.-f*f);
		VERTEX.xz=center.xz+turn((1.-f)*.76)*v.xz;
		fade*=1.-expand;
	}else if(mode==5){
		fade*=smoothstep(.34,.54,t);
		VERTEX.xz=center.xz+turn(seed*t)*v.xz*(.48+.52*smoothstep(.28,.51,t)+expand*.72);
	}else if(mode==6){
		float r=fract(seed+t*1.75);
		v.yz=turn(r*2.3)*v.yz;
		VERTEX=center+v*(1.-r);
		fade*=sin(r*3.14159)*(1.-strike);
	}else if(mode==7){
		float p=smoothstep(.32+.27*seed,.405+.27*seed,t);
		fade*=p*(1.-smoothstep(.405+.27*seed,.565+.27*seed,t));
		VERTEX=center+v*(.34+.69*p);
	}else if(mode==8){
		VERTEX.xz=center.xz+turn(t*3.)*v.xz;
		VERTEX=center+(VERTEX-center)*(.42+.58*smoothstep(.34,.63,t)+expand*.73);
		fade*=smoothstep(.37,.62,t);
	}else if(mode==9){
		VERTEX=center+v*(.07+.96*expand);
		fade=strike*(1.-smoothstep(.75,.94,t));
	}else if(mode==10){
		float fly=smoothstep(.64+.05*seed,1.,t);
		VERTEX+=TANGENT*fly*(1.3+seed*3.85);
		VERTEX.y-=fly*fly*1.32;
		fade=strike*(1.-smoothstep(.77,.994,t));
	}else if(mode==11){
		VERTEX.xz=center.xz+v.xz*(.06+expand);
		fade=strike*(1.-smoothstep(.77,.96,t));
	}else if(mode==12){
		fade*=smoothstep(.56,.72,t);
		VERTEX=center+v*(.02+.35*strike+.69*expand);
	}
	float link=1.;
	if(mode==1 || mode==2 || mode==13){
		link=clamp((VERTEX.z-.55)/max(.1,center.z-.55),0.,1.);
	}
	VERTEX+=travel*link;
}
void fragment(){
	float r=abs(UV.y);
	float core=1.-smoothstep(.02,.115+min(fwidth(UV.y)*.3,.29),r);
	float halo=(1.-r)*(1.-r)*(1.-r);
	float stripe=type==1.?.71:1.;
	if(type==2.) stripe=.67+.45*cos(UV.x*28.-tick*52.+idx*7.);
	if(type==8.) stripe=.31+.32*step(.28,fract(UV.x*11.+tick*6.+idx*.57));
	if(type==3.) stripe=.47;
	ALBEDO=COLOR.rgb*(1.66*core+1.18*halo)+vec3(.70,.77,.97)*core*core;
	if(type>=13.){
		float edge=1.-smoothstep(.1,.76,r);
		float trail=fract(UV.x-tick*1.65+idx);
		float pulse=1.-smoothstep(.0,.16,abs(trail-.42));
		ALBEDO=COLOR.rgb*(1.2*edge+.55*halo+.83*pulse*edge)+vec3(.51,.71,.96)*core;
		if(type==15.) stripe*=.72;
		if(type==14.) ALBEDO=mix(ALBEDO,vec3(1.65,.69,.1)*(edge+core),UV.x*.77);
		if(type==16.) stripe*=.29+.48*step(.29,fract(11.*trail+floor(UV.y*5.)*.63));
	}
	ALPHA=clamp(fade*stripe*COLOR.a,0.,1.);
}
