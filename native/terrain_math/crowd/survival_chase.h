#pragma once
#include <algorithm>
namespace army {
inline float survival_chase_speed(float base,float distance,float reach,bool charging,float acceleration=1.f){
    if(!charging)return std::min(10.f,base);
    const float t=std::clamp((26.f-distance)/std::max(1.f,26.f-reach),0.f,1.f);
    return std::min(10.f,base*(1.f+.65f*acceleration*t*t*(3.f-2.f*t)));
}
}
