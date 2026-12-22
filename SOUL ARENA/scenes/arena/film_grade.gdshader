shader_type canvas_item;
uniform float phase;
uniform vec4 accent:source_color;
uniform int school;
uniform float aspect;
float hash(vec2 p){return fract(sin(dot(floor(p),vec2(25.737,81.637)))*42311.36);}
void fragment(){
	vec2 p=UV-.5;
	float r=length(p);
	float t=phase;
	float init=smoothstep(0.,.095,t)*(1.-smoothstep(.828,1.,t));
	float impact=1.-smoothstep(.0,.076,abs(t-.708));
	float a=atan(p.y,p.x);
	float speed=max(0.,sin(111.*a+7.*sin(17.*a)+t*8.));
	speed*=speed; speed*=speed; speed*=speed*speed;
	float lines=(.1+.9*hash(vec2(a*90.,3.)))*speed*smoothstep(.20,.64,r);
	vec3 tint=accent.rgb;
	vec3 col=tint*.19;
	float mask=.028+smoothstep(.27,.66,r)*.45;
	if(school==1){
		float ink=hash(UV*vec2(270.,970.));
		float stroke=smoothstep(.43,.67,r+.047*sin(17.*a+t*17.)+.051*ink);
		mask+=stroke*.55;
		col=mix(col,vec3(.032,.006,.035),stroke);
	}else if(school==3){
		float glitch=hash(vec2(0.,UV.y*62.+floor(t*42.)));
		float stripe=step(.926,glitch)*step(.42,hash(vec2(UV.x*14.,UV.y*62.+floor(t*42.))));
		col+=stripe*mix(tint,vec3(.05,.58,1.),step(.964,glitch));
		mask+=stripe*.48+.06*step(.65,fract(UV.y*236.));
	}
	float streak=lines*(.56+impact);
	col=mix(col,tint*.56+vec3(.76),min(1.,streak+impact*1.6));
	mask+=streak*.84+impact*.215;
	mask=min(mask,.72);
	if(abs(p.y)>.5-.065*init){
		col=vec3(.008,.013,.037);
		mask=1.;
	}
	COLOR=vec4(col,min(1.,mask)*init);
}
