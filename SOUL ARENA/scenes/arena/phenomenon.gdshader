shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float tick;
uniform bool seal;
float stroke(float v,float w){return 1.-smoothstep(w,w+.009,abs(v));}
void fragment(){
	vec2 p=(UV-.5)*2.;
	float t=tick;
	vec3 col;
	float a;
	if(seal){
		vec2 u=abs(p);
		float l=max(u.x,u.y);
		float gold=stroke(l-.962,.019)+stroke(l-.89,.006)+stroke(l-.771,.024);
		// Interlocking seal-script strokes in a gilt border.
		vec2 b=abs(u-vec2(.40,.40));
		gold+=stroke(max(b.x,b.y)-.294,.036);
		gold+=stroke(b.y-.128,.037)*step(b.x,.198)+stroke(p.x,.034)*step(u.y,.78);
		gold+=stroke(u.x-.552,.036)*step(b.y,.14);
		float flare=pow(max(.0,cos(5.*p.x+3.*p.y+14.*t)),12.);
		float bevel=stroke(l-.86,.024)+stroke(l-.995,.015);
		float jade=.46+.47*max(0.,dot(NORMAL,normalize(vec3(-.52,.65,.73))));
		col=mix(vec3(.35,.006,.022)*jade+vec3(.18,.02,.016)*flare,vec3(1.83,.72,.095)*jade+vec3(.76,.55,.17)*flare,clamp(gold,0.,1.));
		col+=vec3(.98,.48,.06)*bevel*jade;
		a=.95*smoothstep(.30,.46,t)*(1.-smoothstep(.693,.78,t));
	}else{
		// Edge-on accretion disk, lens ring, and a fully opaque event horizon.
		p.y+=.25*p.x;
		float r=length(p);
		float angle=atan(p.y,p.x);
		float band=abs(length(vec2(p.x,p.y*5.6))-.64);
		float lens=abs(r-.354);
		vec3 hue=.55+.48*cos(vec3(.1,2.16,4.32)+angle*2.+r*14.-t*12.);
		float flow=.54+.46*cos(63.*r+3.*angle-t*27.);
		float light=.044/(.014+lens)+.022/(.021+band)*flow;
		col=hue*light+vec3(.04,.82,1.)*.017/(.011+band)+vec3(stroke(lens,.009));
		col*=smoothstep(.29,.352,r);
		// Light from the far side curls above the event horizon.
		float arch=sqrt(max(0.,.175-p.x*p.x));
		float ring=abs(p.y+.038-.23*p.x*p.x-.88*arch);
		float disk=.038/(ring+.011)*(.55+.39*cos(ring*128.+p.x*4.+t*24.))*(1.-smoothstep(.68,.96,abs(p.x)));
		disk*=.68+.32*smoothstep(.28,.44,r);
		col+=disk*mix(vec3(.35,.17,1.4),vec3(.02,.99,1.28),smoothstep(-.57,.41,p.x));
		col+=.34*vec3(.54,.82,.94)*(1.-smoothstep(.06,.24,lens))*smoothstep(.33,.45,r)*flow;
		a=(1.-smoothstep(.72,1.,r))*clamp(light+disk+.12+step(r,.35),.0,1.);
		a*=smoothstep(.25,.40,t)*(1.-smoothstep(.65,.73,t));
	}
	ALBEDO=col;
	ALPHA=a;
}
