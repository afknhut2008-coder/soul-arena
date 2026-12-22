shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;
uniform vec3 points[12];
uniform int last;
uniform int school;
uniform vec4 tint : source_color;
uniform float span;
uniform float life;
varying float weight;

vec3 sample_path(float u) {
	float k=clamp(u,0.,float(last));
	int n=int(floor(k));
	float s=fract(k);
	vec3 p=points[max(n-1,0)], a=points[n], b=points[min(n+1,last)], c=points[min(n+2,last)];
	return a+.5*s*((b-p)+s*(2.*p-5.*a+4.*b-c+s*(3.*(a-b)+c-p)));
}
void vertex(){
	float k=min(UV.x,float(last));
	vec3 p=sample_path(k);
	vec2 tan2=(mat3(VIEW_MATRIX)*(sample_path(k+.38)-sample_path(k-.38))).xy;
	vec2 axis=vec2(-tan2.y,tan2.x)*inversesqrt(max(dot(tan2,tan2),.000001));
	float t=k/max(float(last),1.);
	weight=(1.-smoothstep(.12,1.,t))*life;
	VERTEX=(VIEW_MATRIX*vec4(p,1.)).xyz;
	VERTEX.xy+=axis*UV.y*span*weight*(.64+.44*sin(t*3.14));
}
void fragment(){
	float edge=abs(UV.y);
	float aa=min(.28,fwidth(UV.y)*.45);
	float core=1.-smoothstep(.01,.125+aa,edge);
	float soft=(1.-edge)*(1.-edge);
	float line=1.-smoothstep(.012,.044+.45*aa,abs(edge-.54));
	vec3 hue=tint.rgb;
	if(school==0) line*=step(.25,fract(UV.x*1.2));
	if(school==1) hue=mix(vec3(1.,.60,.045),hue,smoothstep(.1,.57,edge));
	if(school==2) hue=.54+.46*cos(UV.y*4.+UV.x*.35+vec3(.0,2.,4.));
	if(school==3) line+=.51*step(.52,fract(UV.x*.88))*smoothstep(.32,.48,edge)*(1.-smoothstep(.51,.55,edge));
	if(school==4) hue=mix(vec3(1.,.50,.14),hue,smoothstep(.15,.60,edge));
	if(school==5) hue=mix(vec3(1.,.78,.22),hue,smoothstep(.12,.58,edge));
	ALBEDO=hue*(soft*1.37+.64*line)+vec3(1.,.96,.89)*core*1.6;
	// Avoid layering several white trail samples at the wrist.
	float headroom=smoothstep(.05,.29,UV.x);
	ALPHA=smoothstep(.0,.89,weight)*(school==0?.53:.78)*headroom;
}
