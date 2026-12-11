#version 440
layout(location=0) in vec2 qt_TexCoord0;
layout(location=0) out vec4 fragColor;
layout(std140,binding=0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 geometry; // size, cover
    vec4 interaction; // pointer, presence, reach
};
layout(binding=1) uniform sampler2D picture;

float hash(vec2 p) {
    vec3 q=fract(vec3(p.xyx)*.1031);
    q+=dot(q,q.yzx+33.33);
    return fract((q.x+q.y)*q.z);
}
vec4 art(vec2 uv,float lod) {
    vec2 t=clamp((uv-.5)*geometry.zw+.5,vec2(0),vec2(1));
    return textureLod(picture,t,lod);
}
void main() {
    vec2 uv=qt_TexCoord0;
    vec4 original=art(uv,0.);
    vec2 size=max(geometry.xy,vec2(1));
    vec2 px=uv*size;
    vec2 d=px-interaction.xy*size;
    float reach=max(1.,interaction.w);
    float field=interaction.z*exp(-dot(d,d)/(reach*reach)*1.65);
    if(field<.008) {
        fragColor=vec4(0.);
        return;
    }

    // A print of the original, not a fluid warp. Detail breaks into a fine
    // stochastic halftone over a low-frequency optical veil.
    float pitch=clamp(min(size.x,size.y)*.012,2.6,4.6);
    vec2 cell=floor(px/pitch);
    vec2 f=fract(px/pitch)-.5;
    float seed=hash(cell);
    float seed2=hash(cell+vec2(19.,37.));
    float angle=seed2*6.2831853;
    vec2 jitter=vec2(cos(angle),sin(angle));
    float edge=length(original.rgb-art(uv,2.5).rgb);
    float breakup=field*(.56+.24*clamp(edge*2.5,0.,1.));
    float release=smoothstep(1.-breakup-.05,1.-breakup+.06,seed)*field;
    vec4 veil=art(uv,3.4);
    vec3 quiet=mix(original.rgb,veil.rgb,field*.40);
    float hole=1.-smoothstep(.17,.55,length(f-jitter*.10));
    vec3 under=mix(quiet,veil.rgb*.79,release*hole*.86);

    // Re-sample detached ink at a cell's origin. No displacement of the
    // underlying image, no animated noise and no extra render target.
    vec2 outward=d/(length(d)+18.);
    vec2 from=(cell+.5)*pitch-(outward*(.5+seed)+jitter*.62)*reach*.20*field;
    vec3 fragment=art(from/size,0.7).rgb;
    float lum=max(fragment.r,max(fragment.g,fragment.b));
    float r=mix(.12,.32,seed2);
    float grain=1.-smoothstep(.47,.90,seed);
    float spot=1.-smoothstep(r*.60,r+.12,length(f-jitter*.17));
    float dust=spot*grain*field*(.55+.65*lum);
    vec3 ink=mix(fragment,fragment*1.15+vec3(.05),.32);
    vec3 c=mix(under,ink,dust*.83);
    float glow=(1.-smoothstep(.16,.60,length(f-jitter*.17)))*grain*field*lum*.06;
    c=clamp(c+fragment*glow,0.,1.);
    // A missing or not-yet-uploaded texture cannot cover the real image.
    // The unmodified image remains beneath this local premultiplied overlay.
    float energy=max(max(length(original.rgb),length(veil.rgb)),length(fragment));
    float alpha=smoothstep(.008,.18,field)*original.a*smoothstep(0.,.025,energy);
    fragColor=vec4(c*alpha,alpha)*qt_Opacity;
}
