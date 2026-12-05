#include "core.h"

namespace army {
namespace {
constexpr int CONTACTS[]={1,3,4,2};
// Standalone native fixtures use the same level-one clocks; live kits supply the art-derived values.
constexpr double TIMINGS[]={.663,6*.663/13,0,0,0,0, .510+19.0/60,5*.034,7*.034,10*.034,0,0,
    32.0/60,0,8.0/60,16.0/60,24.0/60,2.5, 11.0/30+10.0/60+7.0/30,11.0/30,11.0/30+10.0/60,0,0,0};
}

void Combat::release_element(Crowd& crowd,Unit& u,int element){
    Vec3 foot;if(!target(crowd,u,foot)||element<1||element>4)return;
    if(!u.target_handle)if(const auto* external=external_target(u))foot=external->foot;
    Projectile shot;shot.id=next_projectile_++;shot.source_id=u.logical_id;shot.source_handle=u.handle;
    shot.owner_kind=u.kind;shot.effect_kind=ELEMENT_PROJECTILE+element;shot.source_team=0;
    shot.target_handle=u.target_handle;shot.target_kind=u.external_kind;shot.target_id=u.external_target;
    shot.damage=100.0/CONTACTS[element-1];shot.position=foot;
    shot.origin=u.position+Vec3{0,1.5f,0};shot.direction=normalized(foot+Vec3{0,1,0}-shot.origin);
    const auto* timing=(data_.element_timings.empty()?TIMINGS:data_.element_timings.data())+(element-1)*6;
    shot.life=timing[0];shot.scale=1;shot.speed=30;
    if(element==ELEMENT_WIND){shot.position=shot.origin;shot.life+=timing[5];}
    projectiles_.push_back(shot);
    Event event;event.kind=STATUS_EVENT;event.unit_kind=u.kind;event.source_id=u.logical_id;
    event.action_index=ENEMY_ELEMENT_RELEASE;event.position=shot.position;event.amount=element;
    event.projectile_id=shot.id;emit(event);
}

bool Combat::advance_element(Crowd& crowd,Projectile& shot,double delta){
    auto* owner=crowd.unit(shot.source_handle);
    if(!owner||owner->hp<=0)return false;
    Unit lock;lock.target_handle=shot.target_handle;lock.external_kind=shot.target_kind;lock.external_target=shot.target_id;
    Vec3 foot;if(!target(crowd,lock,foot))return false;
    if(!shot.target_handle)if(const auto* external=external_target(lock))foot=external->foot;
    auto* victim=shot.target_handle?crowd.unit(shot.target_handle):nullptr;
    if(victim&&victim->team==shot.source_team)return false;
    const int element=shot.effect_kind-ELEMENT_PROJECTILE;
    const auto* timing=(data_.element_timings.empty()?TIMINGS:data_.element_timings.data())+(element-1)*6;
    shot.age+=delta;
    if(element==ELEMENT_WIND){
        if(shot.element_impact<0){
            Vec3 aim=foot+Vec3{0,1,0};
            if(victim)aim=enemy_contact(*victim,shot.position);
            else if(const auto* external=external_target(lock);external&&external->body_bounds())
                aim={std::clamp(shot.position.x,external->minimum.x,external->maximum.x),std::clamp(shot.position.y,external->minimum.y,external->maximum.y),std::clamp(shot.position.z,external->minimum.z,external->maximum.z)};
            Vec3 offset=aim-shot.position;const float distance=length(offset);
            shot.direction=normalized(offset);
            const Vec3 next=distance<=shot.speed*delta+.48?aim:shot.position+shot.direction*float(shot.speed*delta);
            if(!crowd.terrain.ray_clear(shot.position,next))return false;
            shot.position=next;
            if(distance>shot.speed*delta+.48)return shot.age<timing[5];
            shot.element_impact=0;shot.origin=shot.position-foot;shot.power=true;
        }else shot.element_impact+=delta;
        shot.position=foot+shot.origin;
    }else shot.position=foot;
    const double clock=element==ELEMENT_WIND?shot.element_impact:shot.age;
    while(shot.element_pulse<CONTACTS[element-1]&&clock+1e-8>=timing[1+shot.element_pulse]){
        ++shot.element_pulse;
        if(!crowd.terrain.ray_clear(owner->position+Vec3{0,1,0},foot+Vec3{0,1,0}))continue;
        const Vec3 direction=normalized(foot-owner->position);
        if(victim){
            if(victim->hp<=0||victim->avatar_left>0)continue;
            Hit strike;strike.amount=shot.damage;strike.magical=true;strike.source_id=shot.source_id;strike.direction=direction;
            hit(crowd,victim->handle,strike);
        }else{
            Event event;event.kind=EXTERNAL_DAMAGE;event.unit_kind=shot.owner_kind;event.source_id=shot.source_id;
            event.target_id=shot.target_id;event.external_kind=shot.target_kind;event.position=owner->position;
            event.amount=shot.damage;event.magical=true;event.direction=direction;event.action_index=ENEMY_ELEMENT_HIT;
            external_hit(crowd,event);
        }
        Event cue;cue.kind=STATUS_EVENT;cue.unit_kind=shot.owner_kind;cue.source_id=shot.source_id;
        cue.action_index=ENEMY_ELEMENT_HIT;cue.amount=element;cue.position=shot.position;cue.source_tick=shot.element_pulse;emit(cue);
    }
    return clock+1e-8<timing[0];
}
}
