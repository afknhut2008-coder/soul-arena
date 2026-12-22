shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled;

uniform float time;
uniform float force;
uniform int style;

float stroke(float d,float w) {
	float aa=clamp(fwidth(d)*.62,.001,.026);
	return 1.-smoothstep(w-aa,w+aa,abs(d));
}
float line(vec2 p,vec2 a,vec2 b){
	vec2 d=b-a;
	return length(p-a-d*clamp(dot(p-a,d)/dot(d,d),0.,1.));
}
float hex(vec2 p) {
	p=abs(p);
	return max(dot(p,vec2(.866,.5)),p.y);
}
mat2 turn(float a){return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));}
vec3 prism(float hue) {return .5+.5*cos(TAU*(hue+vec3(.0,.66,.33)));}

void fragment() {
	vec2 p=(UV-.5)*2.;
	float r=length(p);
	float angle=atan(p.y,p.x+.000001);
	vec3 c=vec3(0.);
	float f=force;
	float body=.0;
	float ink=0.;
	float glint=.0;
	if(style==0){
		float h=hex(p.yx);
		body=.12*(1.-smoothstep(.72,.75,h));
		ink=stroke(h-.744,.011)+stroke(h-.693,.004);
		float tick=step(.57,fract(angle*5.73+.5));
		ink+=tick*stroke(h-.617,.031);
		vec2 a=vec2(abs(p.x),p.y);
		float d=min(line(a,vec2(.042,.0),vec2(.49,.0)),line(vec2(a.x,abs(a.y)),vec2(.49,.0),vec2(.29,.2)));
		ink+=stroke(d,.026)*(.65+.35*sin(time*7.)+f*2.);
		glint=.014/(.024+abs(h-.73));
		c=vec3(.014,.66,1.16);
	} else if(style==1) {
		body=.12*stroke(r-.61,.19)+.05*stroke(r,.78);
		ink=stroke(r-.812,.008)+stroke(r-.759,.005)+stroke(r-.523,.008);
		float rot=angle+time*.68;
		vec2 q=vec2((fract(rot*1.91+.5)-.5)*2.1,(r-.64)*9.);
		float glyph=stroke(line(q,vec2(-.54,-.55),vec2(.54,-.55)),.065);
		glyph+=stroke(line(q,vec2(-.46,.05),vec2(.52,.05)),.072);
		glyph+=stroke(line(q,vec2(-.02,-.74),vec2(-.06,.66)),.081);
		glyph+=stroke(line(vec2(abs(q.x),q.y),vec2(.01,.14),vec2(.47,.68)),.062);
		ink+=glyph*.77;
		vec2 a=turn(-.33*time)*p;
		ink+=stroke(max(abs(a.x),abs(a.y))-.282,.019);
		ink+=stroke(length(abs(a)-.106)-.102,.014);
		c=mix(vec3(1.,.045,.026),vec3(1.,.61,.09),.5+.5*sin(rot*3.+7.*r));
		glint=.018/(.031+abs(r-.8));
	} else if(style==2) {
		vec2 q=turn(.17*sin(time*1.8))*p;
		float d=abs(q.x)*1.23+abs(q.y);
		float edges=hex(q);
		body=(1.-smoothstep(.74,.77,edges))*(.10+.095*step(.0,cos(6.*angle))+.075*step(.62,d));
		ink=stroke(edges-.754,.009)+stroke(d-.57,.011);
		ink+=stroke(sin(3.*angle)*r,.004)*step(edges,.75);
		glint=.013/(.02+abs(d-.57));
		c=mix(vec3(.13,.93,.99),prism(angle/TAU+.19*time+r*.27),.62+.36*f);
	} else if(style==4) {
		// UTH Maritime Logistics Radar + Container Lock Shield
		float sweep=fract((angle-time*2.2)/TAU);
		body=.11*smoothstep(.82,.45,r)+.18*pow(1.-sweep,6.)*step(r,.78);
		ink=stroke(r-.78,.012)+stroke(r-.52,.007)+stroke(r-.26,.006);
		float tick=step(.62,fract(angle*3.82+.5));
		ink+=tick*stroke(r-.70,.04);
		vec2 q=abs(p);
		ink+=stroke(line(q,vec2(.12,.0),vec2(.44,.0)),.016)+stroke(line(q,vec2(.0,.12),vec2(.0,.44)),.016);
		ink+=stroke(max(q.x,q.y)-.62,.014)*step(.32,min(q.x,q.y));
		glint=.014/(.022+abs(r-.78));
		c=mix(vec3(.0,.86,.64),vec3(1.0,.48,.14),step(.58,max(q.x,q.y)));
	} else if(style==5) {
		// UEL Scales of Justice + Ascending Financial Market Shield
		body=.11*(1.-smoothstep(.74,.78,r));
		ink=stroke(r-.78,.012)+stroke(r-.71,.005);
		// Scales of Justice centerpiece
		ink+=stroke(line(p,vec2(.0,-.42),vec2(.0,.36)),.020);
		ink+=stroke(line(p,vec2(-.42,.22),vec2(.42,.22)),.020);
		ink+=stroke(line(p,vec2(-.22,-.42),vec2(.22,-.42)),.022);
		vec2 qa=vec2(abs(p.x)-.38,p.y);
		ink+=stroke(line(qa,vec2(.0,.22),vec2(-.12,-.08)),.011)+stroke(line(qa,vec2(.0,.22),vec2(.12,-.08)),.011);
		ink+=stroke(line(qa,vec2(-.14,-.08),vec2(.14,-.08)),.018);
		// Rising candlestick bars around lower rim
		float bar=step(abs(p.x),.58)*step(.72,fract(p.x*5.+.5))*step(p.y,-.16+p.x*.32)*step(-.48,p.y);
		body+=bar*.22;
		glint=.014/(.024+abs(r-.77));
		c=mix(vec3(.18,.50,1.15),vec3(1.12,.72,.18),step(.0,p.y+.12)+bar*.5);
	} else {
		float d=max(abs(p.x),abs(p.y)*.81);
		vec2 size=vec2(1.732,1.);
		vec2 a=mod(p*5.,size)-size*.5;
		vec2 b=mod(p*5.+size*.5,size)-size*.5;
		vec2 cell=dot(a,a)<dot(b,b)?a:b;
		vec2 id=p*5.-cell;
		float code=step(.5,fract(dot(id,vec2(.47,.57))+floor(time*7.)*.17));
		float number=mix(stroke(max(abs(cell.x)*1.7,abs(cell.y))-.18,.031),stroke(cell.x,.031)*step(abs(cell.y),.18),code);
		float scan=pow(max(0.,cos(7.*p.y-time*4.)),9.);
		ink=(stroke(hex(cell)-.455,.024)+number*(.4+scan))*(1.-smoothstep(.49,.75,d));
		ink+=stroke(d-.697,.01)*step(.18,fract(angle*2.546));
		body=(.092+.13*scan)*step(d,.7);
		glint=.006/(.018+abs(d-.69));
		c=mix(vec3(.55,.086,1.5),vec3(.26,.74,1.),scan);
	}
	ALBEDO=(c*(body+ink*.91+glint*.6)+vec3(.42)*ink*ink)*(1.+f*1.67);
	ALPHA=.84;
}
