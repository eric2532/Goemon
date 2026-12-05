#include "core.h"
#include <cassert>
#include <iostream>
using namespace army;
static KitData kits(){
 KitData d;d.soldier_kinds={SLIME_KIND};d.soldier_profiles={30000,3.8f,200,2.85f,5,1.7f};
 d.actions={0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16};d.status_bits={1,2,4,8,16,32,64};
 d.phase_ticks={48,10,36,30,30};d.contact_ticks={18.24f,18,18,18};
 d.melee_from={0,1,0};d.melee_to={0,1,-3};d.muzzle={0,1,0};
 d.bullet_speed=12;d.bullet_life=2;d.bullet_tail=.1f;d.bullet_radius=.5f;
 d.slime_attacks.resize(SLIME_SKINS*8*HOUND_TIMELINE_STRIDE);
 for(size_t i=0;i<d.slime_attacks.size();i+=HOUND_TIMELINE_STRIDE){d.slime_attacks[i]=24;d.slime_attacks[i+1]=1;d.slime_attacks[i+2]=12;d.slime_attacks[i+3]=138;}
 d.survival_skin_rules.resize(SLIME_SKINS*3);
 d.survival_skin_rules[7*3]=1;d.survival_skin_rules[7*3+1]=0;
 d.survival_skin_rules[8*3]=64;d.survival_skin_rules[8*3+1]=0;
 d.survival_profiles.resize(SLIME_SKINS*6);
 for(int skin=0;skin<SLIME_SKINS;++skin)for(int i=0;i<6;++i)d.survival_profiles[skin*6+i]=d.soldier_profiles[i];
 d.survival_profiles[7*6+2]=77;d.survival_profiles[8*6+2]=88;
 return d;
}
int main(){
 auto data=kits();assert(valid_kit_data(data));
 auto bad=data;bad.survival_skin_rules.pop_back();assert(!valid_kit_data(bad));
 bad=data;bad.survival_skin_rules[0]=128;assert(!valid_kit_data(bad));
 bad=data;bad.survival_profiles[3]=-1;assert(!valid_kit_data(bad));
 Crowd c;c.configure(32,32);NavigationData nav;nav.bounds_min={-100,0,-100};nav.bounds_max={100,0,100};c.set_navigation(nav);
 assert(c.combat.configure(data));
 auto bear=c.spawn(1,0,SLIME_KIND,{-3,0,0},30000,1);auto ordinary=c.spawn(2,0,SLIME_KIND,{3,0,0},30000,1);
 c.unit(bear)->pose_row=7;c.unit(ordinary)->pose_row=8;
 c.unit(bear)->habaru_phase=1;c.unit(bear)->blocking=true;c.unit(bear)->guard_left=1;
 Hit hit;hit.amount=100;hit.direction={0,0,1};hit.flinch=.3;
 assert(c.combat.hit(c,bear,hit).hp==29975);assert(c.combat.hit(c,ordinary,hit).hp==29900);
 c.unit(bear)->habaru_phase=0;c.unit(bear)->blocking=false;c.unit(bear)->guard_left=0;c.unit(bear)->stun=0;c.unit(ordinary)->stun=0;
 ExternalTarget target;target.id=10;target.kind=0;target.hp=100000;target.foot={0,0,-2};c.combat.set_targets({target});
 bool bear_hit=false,ordinary_hit=false;
 for(int i=0;i<600&&(!bear_hit||!ordinary_hit);++i){
  c.combat.clear_events();c.step(1.0/60);
  for(const auto& event:c.combat.events())if(event.kind==EXTERNAL_DAMAGE){
   if(event.source_id==1){assert(event.amount==77);bear_hit=true;}
   if(event.source_id==2){assert(event.amount==88);ordinary_hit=true;}
  }
 }
 assert(bear_hit&&ordinary_hit);
 Crowd ruby;ruby.configure(32,32);ruby.set_navigation(nav);
 data.survival_skin_rules[7*3]=8;
 data.survival_skin_rules[8*3+1]=1;
 assert(ruby.combat.configure(data));
 auto boss=ruby.spawn(1,0,SLIME_KIND,{0,0,0},30000,1);ruby.unit(boss)->pose_row=7;
 for(int i=0;i<3;++i){auto h=ruby.spawn(10+i,0,SLIME_KIND,{float(i*3+15),0,0},10000,1);ruby.unit(h)->pose_row=8;ruby.unit(h)->frozen=1000;}
 ruby.combat.set_targets({ExternalTarget{0,0,{0,0,10},10000,true}});
 for(int i=0;i<120&&!ruby.unit(boss)->ruby_enraged;++i)ruby.step(1.0/60);
 assert(ruby.unit(boss)->ruby_enraged);
 auto caster=ruby.unit(boss);caster->action=RUBY_GROUP_RECOVER;caster->action_active=true;caster->action_time=.99;
 ruby.combat.clear_events();ruby.step(.02);
 int heals=0;
 for(const auto& event:ruby.combat.events())if(event.kind==STATUS_EVENT&&event.action_index==RUBY_RECOVER_TICK){assert(event.target_id==1);++heals;}
 assert(heals==4);
 std::cout<<"MIXED_SOURCES_RESULT checks=16 failures=0\n";
}
