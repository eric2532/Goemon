#include "pet_skills_fixture.h"
#include "instance_buffers.h"
#include <iostream>
#include <set>

static KitData element_kits(int mask){
 auto data=kits();data.soldier_profiles[1]=.05f;
 data.soldier_kinds.push_back(SLIME_KIND);data.soldier_profiles.insert(data.soldier_profiles.end(),{60000,.05f,10,4.3f,5,1.65f});
 data.slime_attacks.assign(data.hound_attacks.begin(),data.hound_attacks.begin()+SLIME_SKINS*8*HOUND_TIMELINE_STRIDE);
 for(size_t i=0;i<data.slime_attacks.size();i+=HOUND_TIMELINE_STRIDE)data.slime_attacks[i+5]=135;
 data.enemy_elements.resize(HOUND_SKINS+SLIME_SKINS);data.enemy_elements[0]=mask;
 return data;
}
int main(){
 int checks=0;
 for(int hz:{20,30,60})for(int element=1;element<=4;++element){
  Crowd c;c.configure(64,64);c.set_navigation({});assert(c.combat.configure(element_kits(1<<(element-1))));
  auto caster=c.spawn(1,0,HOUND_KIND,{0,0,0},10000,.5);
  double damage=0;int contacts=0,casts=0;bool melee_first=false;
  for(int tick=0;tick<hz*3;++tick){
   ExternalTarget hero;hero.hp=10000;hero.foot={float(7*std::sin(tick*1.0/hz*1.5)),0,8};c.combat.set_targets({hero});
   c.step(1.0/hz);
   for(const auto& e:c.combat.events()){
    if(e.kind==STATUS_EVENT&&e.action_index==ENEMY_ELEMENT_CAST){assert(e.amount==element);++casts;}
    if(e.kind==MELEE&&!casts)melee_first=true;
    if(e.kind==EXTERNAL_DAMAGE&&e.action_index==ENEMY_ELEMENT_HIT){assert(e.magical);damage+=e.amount;++contacts;}
   }
   c.combat.clear_events();
  }
  assert(casts==1&&!melee_first&&std::abs(damage-100)<1e-6&&contacts==(element==1?1:element==2?3:element==3?4:2));checks+=4;
  assert(c.combat.active_projectiles().empty());++checks;
  c.despawn(caster);
 }
 for(bool ruby:{false,true}){
  Crowd c;c.configure(64,64);c.set_navigation({});auto data=element_kits(0);data.ruby_boss=ruby;data.cursed_guardian=ruby?0:2;assert(c.combat.configure(data));
  auto boss=c.spawn(1,0,SLIME_KIND,{0,0,0},60000,.5);c.unit(boss)->pose_row=ruby?0:2;
  // Ruby must cast with all five blades alive, before the old enrage gate.
  if(ruby)for(int i=0;i<5;++i){auto blade=c.spawn(10+i,0,SLIME_KIND,{float(20+i),0,0},10000,.5);c.unit(blade)->pose_row=1;c.unit(blade)->frozen=1000;}
  c.combat.set_targets({ExternalTarget{0,0,{0,0,8},10000,true}});
  std::set<int> spells;
  for(int tick=0;tick<60*24;++tick){
   c.step(1.0/60);
   for(const auto& e:c.combat.events())if(e.kind==STATUS_EVENT&&e.action_index==ENEMY_ELEMENT_CAST&&e.source_id==1){
    const int element=int(e.amount);assert(!spells.count(element));spells.insert(element);
    if(spells.size()==size_t(ruby?2:4))break;
   }
   c.combat.clear_events();if(spells.size()==size_t(ruby?2:4))break;
  }
  assert(spells==(ruby?std::set<int>{ELEMENT_ICE,ELEMENT_METEOR}:std::set<int>{1,2,3,4}));++checks;
 }
 {
  Crowd c;c.configure(64,64);c.set_navigation({});assert(c.combat.configure(element_kits(1)));
  auto caster=c.spawn(1,0,HOUND_KIND,{0,0,0},10000,.5);c.unit(caster)->enemy_damage_scale=15;
  c.combat.set_targets({ExternalTarget{0,0,{0,0,1.8f},10000,true}});
  int first=0;double damage=0;
  for(int tick=0;tick<120;++tick){
   c.step(1.0/60);
   for(const auto& e:c.combat.events()){
    if(!first&&(e.kind==MELEE||(e.kind==STATUS_EVENT&&e.action_index==ENEMY_ELEMENT_CAST)))first=e.kind==MELEE?1:ENEMY_ELEMENT_CAST;
    if(e.kind==EXTERNAL_DAMAGE&&e.action_index==ENEMY_ELEMENT_HIT)damage+=e.amount;
   }c.combat.clear_events();
  }
  assert(first==ENEMY_ELEMENT_CAST&&damage==100);checks+=2;
 }
 for(int mode=0;mode<4;++mode){
  Crowd c;c.configure(64,64);c.set_navigation({});assert(c.combat.configure(element_kits(1)));
  auto caster=c.spawn(1,0,HOUND_KIND,{0,0,0},10000,.5);c.combat.set_targets({ExternalTarget{0,0,{0,0,8},10000,true}});
  for(int tick=0;tick<30;++tick)c.step(1.0/60);c.combat.clear_events();
  if(mode==0)c.despawn(caster);
  if(mode==1)c.unit(caster)->frozen=10;
  if(mode==2)c.combat.set_targets({});
  if(mode==3){NavigationData nav;nav.ray_min={{-20,-1,3}};nav.ray_max={{20,20,4}};c.set_navigation(nav);}
  for(int tick=0;tick<120;++tick)c.step(1.0/60);
  for(const auto& e:c.combat.events())assert(!(e.kind==EXTERNAL_DAMAGE&&e.action_index==ENEMY_ELEMENT_HIT));++checks;
 }
 {
  Crowd c;c.configure(64,64);c.set_navigation({});assert(c.combat.configure(element_kits(2)));
  auto caster=c.spawn(1,0,HOUND_KIND,{0,0,0},10000,.5);
  auto victim=c.spawn(2,1,HOUND_KIND,{0,0,8},1000,.5);c.unit(victim)->frozen=1000;
  for(int tick=0;tick<45;++tick)c.step(1.0/60);
  assert(!c.combat.active_projectiles().empty());c.despawn(victim);
  auto replacement=c.spawn(2,1,HOUND_KIND,{0,0,8},1000,.5);c.unit(replacement)->frozen=1000;
  for(int tick=0;tick<120;++tick)c.step(1.0/60);
  assert(c.unit(replacement)->hp==1000&&c.combat.active_projectiles().empty());++checks;
  c.despawn(caster);auto fresh=c.spawn(1,0,HOUND_KIND,{0,0,0},10000,.5);
  assert(c.unit(fresh)->element_left==0&&c.unit(fresh)->element_bag==0);++checks;
 }
 {
  auto data=element_kits(1);data.enemy_elements.pop_back();assert(!valid_kit_data(data));++checks;
  data=element_kits(16);assert(!valid_kit_data(data));++checks;
  data=element_kits(1);data.element_timings={1};assert(!valid_kit_data(data));++checks;
  for(int kind:{HOUND_KIND,SLIME_KIND}){
   InstanceRow row;row.kind=kind;row.team=0;row.pose_row=0;row.action=ENEMY_ELEMENT_CAST;row.render_time=.3;
   auto packed=instance_buffers({row},{});assert(packed.valid&&packed.submitted==1&&int(packed.batches[0].buffer[13])>=1024);++checks;
  }
 }
 std::cout<<"ENEMY_ELEMENTS_RESULT checks="<<checks<<" failures=0\n";
}
