#include "pet_skills_fixture.h"
#include <limits>
#include <iostream>
int main(){
 Crowd c;auto pet=setup(c);auto data=kits();data.hound_hp=150;data.hound_damage=50;data.pet_mana=50;
 assert(c.combat.configure(data));assert(c.set_pet_mana(pet,50));auto* u=c.unit(pet);
 assert(c.set_pet_balance(pet,{80,20,15,.5,100,1},true));
 assert(u->hp==80&&u->max_hp==80&&u->pet_mana==15&&u->pet_mana_bonus==-35&&u->pet_damage_bonus==-30&&u->pet_attack_multiplier==.5);
 Hit hit;hit.amount=20;assert(c.combat.hit(c,pet,hit).accepted);assert(u->hp==70);
 c.rest_allies();u=c.unit(pet);assert(u->pet_defense==100&&u->pet_attack_multiplier==.5&&u->pet_mana_bonus==-35);
 assert(c.set_pet_balance(pet,{100,25,20,.6,150,1},false));assert(u->hp==90&&u->pet_mana==20);
 for(int i=0;i<1000;++i)assert(c.set_pet_balance(pet,{100,25,20,.6,150,1},false));
 assert(u->hp==90&&u->pet_mana==20);
 for(int field=0;field<6;++field){
  std::vector<double> v={100,25,20,.6,150,1};v[field]=std::numeric_limits<double>::quiet_NaN();assert(!c.set_pet_balance(pet,v,false));
  v[field]=-1;assert(!c.set_pet_balance(pet,v,false));
 }
 assert(!c.set_pet_balance(pet,{100,25,1031,.6,150,1},false));
 assert(!c.set_pet_balance(pet,{100,25,20,12,150,1},false));
 assert(!c.set_pet_balance(pet,{100},false));
 const float radius=u->radius;
 for(float size:{.1f,.5f,1.5f,2.f,1.f}){
  for(int i=0;i<1000;++i)assert(c.set_body_scale(pet,size));
  assert(std::abs(u->radius-radius*size)<.00001f&&u->body_scale==size&&u->hp==90&&u->pet_mana==20);
 }
 for(float size:{0.f,-1.f,2.01f,std::numeric_limits<float>::quiet_NaN(),std::numeric_limits<float>::infinity()})assert(!c.set_body_scale(pet,size));
 assert(c.set_body_scale(c.spawn(2,0,HOUND_KIND,{10,0,0},100,.5),1.5f));
 assert(!c.set_body_scale(c.spawn(-3,1,12,{10,0,0},100,.5),1.5f));
 assert(c.set_body_scale(pet,2));
 c.despawn(pet);auto reused=c.spawn(-2,1,HOUND_KIND,{0,0,0},150,.5);
 assert(!c.set_pet_balance(pet,{100,25,20,.6,150,1},false));assert(c.unit(reused)->pet_defense==0);
 assert(c.set_pet_balance(reused,{150,50,50,1,0,1},true));assert(c.unit(reused)->pet_damage_bonus==0);
 assert(c.unit(reused)->body_scale==1&&c.unit(reused)->radius==.5f&&!c.set_body_scale(pet,1.5f));
 std::cout<<"PET_BALANCE_NATIVE_PASS: low/high stats, defense damage, rest, validation and 1000 repeated updates\n";
}
