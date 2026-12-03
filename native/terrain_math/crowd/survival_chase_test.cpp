#define main pressure_regression_main
#include "crowd_pressure_test.cpp"
#undef main
#include "survival_chase.h"
int main(){
 for(float base:{2.8f,4.6f,6.2f}){
  expect(survival_chase_speed(base,40,2,true)==base);
  expect(survival_chase_speed(base,12,2,true)>base);
  expect(survival_chase_speed(base,4,2,true)>survival_chase_speed(base,12,2,true));
  expect(survival_chase_speed(base,1,2,true)<=10);
  expect(survival_chase_speed(base,4,2,false)==base);
 }
 for(int hz:{20,30,60}){
  auto d=kits();d.survival_chase_speeds.resize(SLIME_SKINS);
  d.survival_chase_speeds[0]=6.2f;d.survival_chase_speeds[4]=2.8f;
  Crowd c;setup(c,d);auto fast=enemy(c,100,{-4,0,34});auto heavy=enemy(c,101,{4,0,34});c.unit(fast)->pose_row=0;c.unit(heavy)->pose_row=4;
  double first_fast=-1,first_heavy=-1;float near_fast=0,near_heavy=0;
  for(int tick=0;tick<hz*20;++tick){
   c.step(1./hz);
   for(auto handle:{fast,heavy}){
    auto u=c.unit(handle);expect(u!=nullptr);float distance=length(u->position);
    expect(u->move_speed<=10.0001f);
    if(distance<16&&!u->action_active){if(handle==fast)near_fast=std::max(near_fast,u->move_speed);else near_heavy=std::max(near_heavy,u->move_speed);}
    if(u->action_active){expect(!u->has_goal);expect(u->position.z>=-1);if(handle==fast&&first_fast<0)first_fast=double(tick)/hz;if(handle==heavy&&first_heavy<0)first_heavy=double(tick)/hz;}
   }
  }
  expect(first_fast>0&&first_heavy>first_fast+1);
  expect(near_fast>6.2f&&near_heavy>2.8f&&near_fast>near_heavy);
  auto normal=kits();Crowd off;setup(off,normal);auto ordinary=enemy(off,200,{0,0,18});off.unit(ordinary)->pose_row=0;off.step(1./hz);expect(off.unit(ordinary)->move_speed<=3.01f);
  auto ranged=d;ranged.soldier_profiles[3]=20;Crowd range;setup(range,ranged);auto archer=enemy(range,201,{0,0,18});range.unit(archer)->pose_row=0;range.step(1./hz);expect(range.unit(archer)->move_speed<=6.2001f);
  auto invalid=d;invalid.survival_chase_speeds[0]=NAN;expect(!valid_kit_data(invalid));
 }
 std::cout<<"SURVIVAL_CHASE_RESULT checks="<<checks<<" failures=0\n";
}
