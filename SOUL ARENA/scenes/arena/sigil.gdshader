shader_type spatial;
render_mode blend_add,cull_disabled,unshaded,depth_draw_never;
uniform int mode;
uniform float clock;
uniform vec4 tint:source_color;
void vertex(){
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
float edge(float v,float k){return 1.-smoothstep(k,k+.028,abs(v));}
void fragment(){
	vec2 p=UV*2.-1.;
	float a=0.;
	vec3 ink=vec3(1.65,.38,.04);
	if(mode==2){
		// Deadline (<30% HP): blazing crimson-school rising anime aura flames
		float y_up=clamp(1.-UV.y,0.,1.);
		float f=abs(p.x)+.042*sin(17.*p.y+clock*8.)+.038*sin(p.y*9.-clock*5.);
		f+=.075*sin(21.*p.x+19.*p.y+clock*9.);
		float shell=pow(max(0.,1.-abs(f-.48)*2.35),2.)*(1.-smoothstep(.24,.96,abs(p.y)));
		float rise=pow(max(0.,sin(p.x*15.+sin(p.y*7.+clock*9.)*1.8)*.5+.5),2.2)*smoothstep(0.,.22,y_up)*(1.-smoothstep(.52,.98,y_up));
		ink=mix(tint.rgb,vec3(1.45,.28,.16),.45);
		a=(shell*.68+rise*.36)*(.44+.14*sin(clock*12.));
	}else if(mode==3){
		// 100% Rage Ready: golden-school rising energy sheath + upward sparks
		float y_up=clamp(1.-UV.y,0.,1.);
		float wave=sin(p.x*11.+clock*4.5)*.08+sin(p.y*14.+clock*9.5)*.09;
		float shell=exp(-pow((abs(p.x)-(.43+.16*y_up)+wave)*4.2,2.));
		float flames=pow(max(0.,sin(p.x*16.-sin(p.y*6.+clock*7.)*2.2)*.5+.5),2.5);
		float v_env=smoothstep(0.,.20,y_up)*(1.-smoothstep(.48,.98,y_up));
		float spark=pow(max(0.,sin(p.x*38.+p.y*12.)*sin(p.y*28.+clock*14.)),14.)*v_env;
		a=(shell*(.42+.58*flames)*v_env+spark*.95)*(.60+.18*sin(clock*9.));
		ink=mix(tint.rgb,vec3(1.15,.88,.34),.46+.34*flames);
	}else if(mode==0){
		float d=max(abs(p.x),abs(p.y));
		a=edge(d-.67,.066)+edge(d-.49,.018)+edge(p.x,.05)*step(abs(p.y),.45)+edge(abs(p.y)-.21,.046)*step(abs(p.x),.32);
		a+=.32*(1.-smoothstep(.62,.97,d));
	}else{
		vec2 u=abs(p);
		ink=vec3(.72,.08,1.67);
		float d=max(u.x*.86+u.y*.5,u.y);
		a=edge(d-.67,.066)+edge(u.x,.052)*step(u.y,.61)+edge(u.y-.22,.05)*step(u.x,.56);
		a+=.28*(1.-smoothstep(.54,.93,d));
	}
	ALBEDO=ink+vec3(.29,.16,.05);
	ALPHA=clamp(a,0.,1.);
}
