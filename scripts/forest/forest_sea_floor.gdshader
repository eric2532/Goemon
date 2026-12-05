shader_type spatial;
render_mode cull_back;
uniform sampler2D source_floor : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D stone : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 stone_tint : source_color = vec4(.47,.58,.64,1.0);
varying vec3 stone_point;
varying vec3 stone_normal;
void vertex(){
 stone_point=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
 stone_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
 vec3 weights=pow(abs(normalize(stone_normal)),vec3(4.0));weights/=max(dot(weights,vec3(1.0)),.0001);
 vec3 grain=texture(stone,stone_point.zy*.75).rgb*weights.x+texture(stone,stone_point.xz*.75).rgb*weights.y+texture(stone,stone_point.xy*.75).rgb*weights.z;
 float wear=dot(grain,vec3(.2126,.7152,.0722));
 // Keep the original tile's broad wear, with continuous stone grain across joins.
 float source_wear=dot(textureLod(source_floor,UV,1.0).rgb,vec3(.2126,.7152,.0722));
 ALBEDO=stone_tint.rgb*(.78+wear*.72)*clamp(.78+source_wear*2.0,.78,1.12);
 float relief=wear*.035;
 vec3 dx=dFdx(VERTEX);vec3 dy=dFdy(VERTEX);
 vec3 across=cross(dy,NORMAL);vec3 down=cross(NORMAL,dx);
 float determinant_=dot(dx,across);
 vec3 gradient=sign(determinant_)*(dFdx(relief)*across+dFdy(relief)*down)/max(abs(determinant_),.000001);
 NORMAL=normalize(NORMAL-gradient);
 ROUGHNESS=.94;SPECULAR=.16;
}
