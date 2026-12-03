#include "pet_skills_fixture.h"
#include "instance_buffers.h"
#include <iostream>

static KitData casting(){
 auto data=kits();data.hound_casts=data.hound_attacks;
 for(size_t i=0;i<data.hound_casts.size();i+=HOUND_TIMELINE_STRIDE){
  std::fill_n(data.hound_casts.data()+i,HOUND_TIMELINE_STRIDE,0.f);
  data.hound_casts[i]=60;data.hound_casts[i+1]=2;
  data.hound_casts[i+2]=15;data.hound_casts[i+3]=20154;
  data.hound_casts[i+4]=54;data.hound_casts[i+5]=10000;
 }
 return data;
}
int main(){
 int checks=0;
 for(int hz:{20,30,60}){
  Crowd c;auto pet=setup(c);auto data=casting();
  assert(c.combat.configure(data)&&c.set_pet_skills(pet,{3,0,0}));
  int casts=0,contacts=0,sounds=0;
  for(int tick=0;tick<hz*3;++tick){
   c.step(1.0/hz);
   for(const auto& event:c.combat.events()){
    if(event.kind==PET_SKILL_STARTED){assert(event.amount==1);++casts;}
    if(event.kind==PET_SKILL_CONTACT){assert(event.source_tick==1.8&&event.amount==1);++contacts;}
    if(event.kind==STATUS_EVENT&&event.action_index==654){assert(event.source_tick==15&&event.source_sound);++sounds;}
   }
   c.combat.clear_events();
  }
  assert(casts==1&&contacts==1&&sounds==1);++checks;
  auto invalid=data;invalid.hound_casts.pop_back();assert(!valid_kit_data(invalid));++checks;
  invalid=data;invalid.hound_casts[2]=60;assert(!valid_kit_data(invalid));++checks;
 }
 {
  Crowd c;auto pet=setup(c);assert(c.combat.configure(casting())&&c.set_pet_skills(pet,{3,0,0}));
  c.step(.1);assert(c.unit(pet)->pet_skill==3);c.combat.clear_events();
  const double phase=c.unit(pet)->phase_tick;c.unit(pet)->frozen=1;
  for(int i=0;i<30;++i)c.step(1.0/60);
  assert(c.unit(pet)->phase_tick==phase);
  for(const auto& event:c.combat.events())assert(event.kind!=PET_SKILL_CONTACT);
  c.combat.clear_events();int releases=0;
  for(int i=0;i<150;++i){
   c.step(1.0/60);
   for(const auto& event:c.combat.events())if(event.kind==PET_SKILL_CONTACT){assert(event.source_tick==1.8);++releases;}
   c.combat.clear_events();
  }
  assert(releases==1);++checks;
 }
 for(int order:{HOUND_HOLD,HOUND_RETURN}){
  Crowd c;auto pet=setup(c);assert(c.combat.configure(casting())&&c.set_pet_skills(pet,{3,0,0}));
  c.step(.1);assert(c.unit(pet)->pet_skill==3);c.combat.clear_events();
  ExternalTarget hero;hero.id=7;hero.hp=10000;c.combat.set_targets({hero},0,0,order,1);
  // Prevent a new valid cast after the command cancels the original one.
  assert(c.set_pet_skill_ready(pet,0));
  for(int i=0;i<180;++i)c.step(1.0/60);
  for(const auto& event:c.combat.events())assert(event.kind!=PET_SKILL_CONTACT);
  assert(c.unit(pet)->pet_skill==0);++checks;
 }
 {
  Crowd c;auto pet=setup(c);auto data=casting();
  for(size_t i=0;i<data.hound_casts.size();i+=HOUND_TIMELINE_STRIDE){data.hound_casts[i+1]=1;data.hound_casts[i+2]=0;data.hound_casts[i+3]=10000;}
  assert(c.combat.configure(data)&&c.set_pet_skills(pet,{3,0,0}));c.step(1.0/60);
  int releases=0;for(const auto& event:c.combat.events())if(event.kind==PET_SKILL_CONTACT){assert(event.source_tick==0);++releases;}
  assert(releases==1);++checks;
  c.despawn(pet);assert(c.unit(pet)==nullptr);c.combat.clear_events();
  for(int i=0;i<180;++i)c.step(1.0/60);
  for(const auto& event:c.combat.events())assert(event.kind!=PET_SKILL_CONTACT);
  ++checks;
 }
 for(bool frozen:{false,true}){
  InstanceRow row;row.kind=HOUND_KIND;row.team=1;row.pose_row=0;
  row.action=PET_SOURCE_CAST;row.index=5;row.render_time=.8;row.status=frozen?1:0;
  auto result=instance_buffers({row},{});assert(result.valid&&result.submitted==1);
  int state=int(result.batches[0].buffer[13]);
  assert(frozen?state%8==3&&state<512:state==512+5*16+2);++checks;
 }
 {
  Crowd c;auto pet=setup(c);auto data=casting();
  data.hound_casts[HOUND_TIMELINE_STRIDE+2]=12;
  assert(c.combat.configure(data));c.step(.1);
  assert(c.unit(pet)->action_active&&c.unit(pet)->pet_skill==0&&c.unit(pet)->hound_attack_direction==-1);
  ++checks;
 }
 std::cout<<"PET_SOURCE_CAST_RESULT checks="<<checks<<" failures=0\n";
}
