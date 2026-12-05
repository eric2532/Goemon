#include "core.h"
#include <algorithm>
#include <chrono>
#include <condition_variable>
#include <mutex>
#include <thread>
#include <functional>

namespace army {
// Only plain simulation state is touched here. Godot objects, variants, physics
// queries, callbacks and presentation remain on the scene thread after finish.
class CrowdWorker {
    Crowd& crowd_;
    std::mutex mutex_;
    std::condition_variable ready_,done_;
    bool stopping_=false,pending_=false,working_=false;
    double delta_=0;
    std::thread thread_;
    void run(){
        std::unique_lock<std::mutex> lock(mutex_);
        for(;;){
            ready_.wait(lock,[&]{return stopping_||pending_;});
            if(stopping_)return;
            double delta=delta_;pending_=false;working_=true;
            lock.unlock();crowd_.step(delta);lock.lock();
            working_=false;done_.notify_all();
        }
    }
public:
    explicit CrowdWorker(Crowd& crowd):crowd_(crowd),thread_([this]{run();}){}
    void finish(){std::unique_lock<std::mutex> lock(mutex_);done_.wait(lock,[&]{return !pending_&&!working_;});}
    void begin(double delta){
        finish();{std::lock_guard<std::mutex> lock(mutex_);delta_=delta;pending_=true;}ready_.notify_one();
    }
    ~CrowdWorker(){
        finish();{std::lock_guard<std::mutex> lock(mutex_);stopping_=true;}ready_.notify_one();thread_.join();
    }
};
class MovementWorker {
    std::mutex mutex_;
    std::condition_variable ready_,done_;
    bool stopping_=false,pending_=false,working_=false;
    std::function<void()> job_;
    std::thread thread_;
    void run(){
        std::unique_lock<std::mutex> lock(mutex_);
        for(;;){
            ready_.wait(lock,[&]{return stopping_||pending_;});
            if(stopping_)return;
            auto job=std::move(job_);pending_=false;working_=true;
            lock.unlock();job();lock.lock();
            working_=false;done_.notify_all();
        }
    }
public:
    MovementWorker():thread_([this]{run();}){}
    void finish(){std::unique_lock<std::mutex> lock(mutex_);done_.wait(lock,[&]{return !pending_&&!working_;});}
    void begin(std::function<void()> job){
        finish();{std::lock_guard<std::mutex> lock(mutex_);job_=std::move(job);pending_=true;}ready_.notify_one();
    }
    ~MovementWorker(){
        finish();{std::lock_guard<std::mutex> lock(mutex_);stopping_=true;}ready_.notify_one();thread_.join();
    }
};
Crowd::Crowd()=default;
Crowd::~Crowd(){finish_step();worker_.reset();}
bool Crowd::begin_step(double delta){
    finish_step();if(!std::isfinite(delta)||delta<=0)return false;
    if(!worker_)worker_=std::make_unique<CrowdWorker>(*this);
    worker_->begin(delta);return true;
}
void Crowd::finish_step(){if(worker_)worker_->finish();}
namespace {
constexpr float CELL=8;
bool bounded(Vec3 p){return finite(p)&&std::abs(p.x)<1e8&&std::abs(p.y)<1e8&&std::abs(p.z)<1e8;}
uint64_t key(int x,int z){return (uint64_t(uint32_t(x))<<32)|uint32_t(z);}
int cell(float v){return int(std::floor(v/CELL));}
bool overlaps(const Unit& u,Vec3 a,Vec3 b){
    return u.position.x+u.radius>=a.x&&u.position.x-u.radius<=b.x&&
           u.position.y+u.radius>=a.y&&u.position.y-u.radius<=b.y&&
           u.position.z+u.radius>=a.z&&u.position.z-u.radius<=b.z;
}
}
void Crowd::configure(int capacity,int limit){
    clear();units_.assign(std::clamp(capacity,0,4000),{});
    visited_.assign(units_.size(),0);visit_=0;free_.clear();
    for(size_t i=units_.size();i>0;--i)free_.push_back(uint32_t(i-1));
    team_limit_=std::clamp(limit,0,2000);
}
Handle Crowd::spawn(int64_t id,int team,int kind,Vec3 p,double hp,double radius){
    if(team<0||team>1||counts_[team]>=team_limit_||free_.empty()||ids_.count(id)||
       !bounded(p)||!std::isfinite(hp)||hp<=0||!std::isfinite(radius)||radius<0||radius>=1e7)return 0;
    uint32_t generation=generation_.take();if(!generation)return 0;
    uint32_t slot=free_.back();free_.pop_back();auto& u=units_[slot];u={};
    u.handle=Handle((uint64_t(generation)<<32)|slot);u.logical_id=id;u.team=team;u.kind=kind;
    u.position=p;u.hp=u.max_hp=hp;u.radius=float(radius);u.alive=true;
    combat.spawned(u);
    ids_[id]=slot;++counts_[team];dirty_=true;++pose_revision_;return u.handle;
}
bool Crowd::set_survival_balance(Handle h,const std::vector<float>& values){
    auto u=unit(h);
    if(!u||u->team!=0||(values.size()!=6&&values.size()!=7)||
       std::any_of(values.begin(),values.end(),[](float value){return !std::isfinite(value);}))return false;
    u->survival_defense=std::clamp(values[0],0.f,.99f);
    u->survival_move=std::clamp(values[1],.05f,5.f);
    u->survival_chase_delta=std::clamp(values[2],-10.f,10.f);
    u->survival_acceleration=std::clamp(values[3],0.f,5.f);
    u->survival_windup=std::clamp(values[4],.1f,5.f);
    u->survival_recovery=std::clamp(values[5],.1f,5.f);
    u->survival_attack_speed=values.size()==7?std::clamp(values[6],.1f,5.f):1.f;
    return true;
}
bool Crowd::set_enemy_scaling(Handle h,double health_scale,double damage_scale){
    auto u=unit(h);
    if(!u||u->team!=0||!std::isfinite(health_scale)||health_scale<=0||!std::isfinite(damage_scale)||damage_scale<=0)return false;
    // Spawn HP is already scaled; retain its multiplier for later form changes.
    u->enemy_health_scale=health_scale;u->enemy_damage_scale=damage_scale;return true;
}
bool Crowd::set_body_scale(Handle h,float scale){
    auto u=unit(h);
    if(!u||!((u->team==0&&(pet_skin_count(u->kind)>0||u->kind==18))||(u->team==1&&u->kind==HOUND_KIND))||!std::isfinite(scale)||scale<=0||scale>2)return false;
    u->radius*=scale/u->body_scale;u->body_scale=scale;
    combat.include_body_bounds(*u);dirty_=true;++pose_revision_;
    return true;
}
bool Crowd::set_enemy_escort(Handle h,Handle leader,int slot){
    auto u=unit(h);auto owner=unit(leader);
    if(!u||!owner||h==leader||u->team!=0||owner->team!=0||owner->body_scale!=2||owner->escort_leader||slot<0||slot>=5)return false;
    u->escort_leader=leader;u->escort_slot=slot;u->escort_refresh=0;u->think_left=0;
    return true;
}
bool Crowd::set_boss_reactions(Handle h,double dodge,double counter){
    auto u=unit(h);
    if(!u||(u->team!=0&&!escort_kind(u->kind))||!std::isfinite(dodge)||dodge<0||dodge>1||!std::isfinite(counter)||counter<0||counter>1)return false;
    u->dodge_chance=dodge;u->counter_chance=counter;
    u->patrol_counter=false;u->patrol_counter_bag=0;u->patrol_counter_cooldown=0;
    if(dodge==0){u->dodge_left=u->dodge_cooldown=0;u->dodge_direction={};}
    if(counter==0)u->counter_pending=u->counter_active=false;
    return true;
}
bool Crowd::set_patrol_counter(Handle h){
    auto u=unit(h);
    if(!u||u->team!=0||u->guard_radius<=0)return false;
    if(!set_boss_reactions(h,0,.20))return false;
    u->patrol_counter=true;
    return true;
}
bool Crowd::valid(Handle h) const{
    if(h<=0)return false;
    uint32_t slot=uint32_t(h);
    return slot<units_.size()&&units_[slot].alive&&units_[slot].handle==h;
}
Unit* Crowd::unit(Handle h){return valid(h)?&units_[uint32_t(h)]:nullptr;}
const Unit* Crowd::unit(Handle h) const{return valid(h)?&units_[uint32_t(h)]:nullptr;}
void Crowd::despawn(Handle h){
    // Grid candidates revalidate liveness. Removing a victim need not rebuild
    // the whole grid for every subsequent projectile in the same battle step.
    if(auto u=unit(h)){if(u->team==0&&u->kind==4)combat.retired(h);u->alive=false;--counts_[u->team];ids_.erase(u->logical_id);free_.push_back(uint32_t(h));}
}
void Crowd::set_pose(Handle h,Vec3 position,float yaw){if(auto u=unit(h);u&&bounded(position)&&std::isfinite(yaw)){u->position=position;u->yaw=yaw;u->support_layer=-1;u->approach_ready=false;dirty_=true;++pose_revision_;}}
void Crowd::clear(){
    combat.clear();
    for(auto& u:units_)u.alive=false;
    free_.clear();for(size_t i=units_.size();i>0;--i)free_.push_back(uint32_t(i-1));
    counts_={};ids_.clear();grid_.clear();movement_cells_.clear();for(auto& rows:overflow_)rows.clear();dirty_=true;++pose_revision_;
}
std::vector<Unit> Crowd::snapshot() const{
    std::vector<Unit> result;result.reserve(ids_.size());
    for(const auto& u:units_)if(u.alive)result.push_back(u);
    return result;
}
void Crowd::rebuild_grid(){
    if(!dirty_)return;
    // Reuse occupied buckets; each query only traverses its requested team.
    for(auto& entry:grid_)for(auto& rows:entry.second)rows.clear();
    for(auto& rows:overflow_)rows.clear();
    for(uint32_t i=0;i<units_.size();++i){
        const auto& u=units_[i];if(!u.alive)continue;
        int x0=cell(u.position.x-u.radius),x1=cell(u.position.x+u.radius);
        int z0=cell(u.position.z-u.radius),z1=cell(u.position.z+u.radius);
        if(int64_t(x1-x0+1)*(z1-z0+1)>256){overflow_[u.team].push_back(i);continue;}
        for(int x=x0;x<=x1;++x)for(int z=z0;z<=z1;++z)grid_[key(x,z)][u.team].push_back(i);
    }
    for(auto it=grid_.begin();it!=grid_.end();){
        if(it->second[0].empty()&&it->second[1].empty())it=grid_.erase(it);else ++it;
    }
    dirty_=false;
}
std::vector<Handle> Crowd::query(Vec3 a,Vec3 b,int team,bool ordered){
    std::vector<Handle> result;
    if(!finite(a)||!finite(b)||a.x>b.x||a.y>b.y||a.z>b.z||team<0||team>1)return result;
    ++query_calls[team];
    auto add=[&](uint32_t i){
        const auto& u=units_[i];
        if(u.alive&&u.team==team){++query_candidates[team];if(overlaps(u,a,b))result.push_back(u.handle);}
    };
    // Only X/Z are converted into grid coordinates. A tall query must not
    // disable the spatial index merely because its finite Y interval is large.
    if(std::abs(a.x)>=1e8||std::abs(a.z)>=1e8||std::abs(b.x)>=1e8||std::abs(b.z)>=1e8||double(b.x-a.x+CELL)*double(b.z-a.z+CELL)>4096*CELL*CELL){
        for(uint32_t i=0;i<units_.size();++i)add(i);
    }else{
        rebuild_grid();if(++visit_==0){std::fill(visited_.begin(),visited_.end(),0);visit_=1;}
        auto once=[&](uint32_t i){if(visited_[i]!=visit_){visited_[i]=visit_;add(i);}};
        for(auto i:overflow_[team])once(i);
        for(int x=cell(a.x);x<=cell(b.x);++x)for(int z=cell(a.z);z<=cell(b.z);++z){
            auto it=grid_.find(key(x,z));if(it!=grid_.end())for(auto i:it->second[team])once(i);
        }
    }
    if(ordered){query_sorted_items[team]+=result.size();
        std::sort(result.begin(),result.end(),[&](Handle x,Handle y){return units_[uint32_t(x)].logical_id<units_[uint32_t(y)].logical_id;});
    }
    return result;
}
void Crowd::set_navigation(NavigationData data){
    NavigationData friendly=data;
    if(data.friendly_navigation){friendly.obstacle_min=std::move(friendly.friendly_obstacle_min);friendly.obstacle_max=std::move(friendly.friendly_obstacle_max);}
    // Both domains change together; release the sibling before updating shared geometry.
    if(allied_terrain.air_==terrain.air_)allied_terrain.air_=std::make_shared<Terrain::AirGeometry>();
    terrain.configure(std::move(data));
    allied_terrain.configure(std::move(friendly),&terrain);
    for(auto& u:units_){u.support_layer=-1;u.routing=false;u.approach_ready=false;}
}
void Crowd::rest_allies(){
    combat.clear();
    for(auto& u:units_)if(u.alive){
        if(u.team==0){despawn(u.handle);continue;}
        if(u.pet_skill==PET_BEE_FLURRY)combat.finish_pet_flurry(*this,u);
        Unit old=std::move(u);u={};u.handle=old.handle;u.logical_id=old.logical_id;u.team=old.team;u.kind=old.kind;u.hp=old.hp;u.max_hp=old.max_hp;u.radius=old.radius;u.position=old.position;u.yaw=old.yaw;u.guard_post=old.guard_post;u.guard_radius=old.guard_radius;u.alive=true;if(old.shelter_mode==2){u.shelter_mode=2;u.shelter_id=old.shelter_id;u.shelter_exit=old.shelter_exit;}combat.spawned(u);
        if(pet_skin_count(u.kind))u.pose_row=old.pose_row;
        u.pet_mana=old.pet_mana;u.pet_mana_bonus=old.pet_mana_bonus;
        u.pet_defense=old.pet_defense;u.pet_health_bonus=old.pet_health_bonus;u.pet_damage_bonus=old.pet_damage_bonus;
        u.pet_move_multiplier=old.pet_move_multiplier;u.pet_attack_multiplier=old.pet_attack_multiplier;
        if(escort_kind(u.kind)){u.dodge_chance=old.dodge_chance;u.counter_chance=old.counter_chance;}
        u.bodyguard_level=old.bodyguard_level;u.bodyguard_bag=old.bodyguard_bag;
        u.pet_skills=old.pet_skills;u.pet_cooldowns=old.pet_cooldowns;u.pet_ready_mask=7;
        u.pet_group_mask=old.pet_group_mask;u.pet_skill_bag=old.pet_skill_bag;
        u.pet_cast_serial=old.pet_cast_serial;u.pet_combo_limit=old.pet_combo_limit;if(u.kind==HOUND_KIND)u.action_hits.reserve(std::max(32,u.pet_combo_limit));
        // Prepared hero bodies and their action leases survive between waves.
        u.mirror_actions=old.mirror_actions;u.mirror_speed=old.mirror_speed;u.mirror_reach=old.mirror_reach;u.mirror_spell_reach=old.mirror_spell_reach;u.mirror_approach=old.mirror_approach;u.mirror_busy=old.mirror_busy;
    }
    combat.clear_events();
    dirty_=true;++pose_revision_;
}
void Crowd::set_guard(Handle h,Vec3 point,float radius){if(auto u=unit(h);u&&bounded(point)&&std::isfinite(radius)&&radius>=0){u->guard_post=point;u->guard_radius=radius;u->think_left=0;}}
bool Crowd::set_pet_bodyguard_level(Handle h,int level){
    auto u=unit(h);if(!u||u->team!=1||u->kind!=HOUND_KIND||level<1||level>30)return false;
    if(u->bodyguard_level!=level){u->bodyguard_level=level;u->bodyguard_bag=0;}
    return true;
}
bool Crowd::set_pet_skills(Handle h,const std::vector<int32_t>& skills,int combo_limit){
    auto u=unit(h);if(!u||u->team!=1||u->kind!=HOUND_KIND||skills.size()!=3||combo_limit<1||combo_limit>128)return false;
    std::array<int,3> next{};
    for(size_t i=0;i<3;++i){
        if(skills[i]<0||skills[i]>PET_SKILL_COUNT||(skills[i]>PET_BEE_FLURRY&&skills[i]!=PET_BODYGUARD))return false;
        for(size_t j=0;j<i;++j)if(skills[i]&&skills[j]==skills[i])return false;
        next[i]=skills[i];
    }
    u->pet_combo_limit=combo_limit;u->action_hits.reserve(std::max(32,combo_limit));
    if(next==u->pet_skills)return true;
    if(u->pet_skill){
        if(u->pet_skill==PET_BEE_FLURRY)combat.finish_pet_flurry(*this,*u);
        u->pet_skill=0;u->pet_combo_left=0;u->action_active=false;u->action_time=0;u->action=0;u->action_hits.clear();
    }
    u->pet_skills=next;u->pet_ready_mask=7;u->pet_group_mask=0;u->pet_skill_bag=0;return true;
}
bool Crowd::set_pet_skill_groups(Handle h,int mask){
    auto u=unit(h);if(!u||u->team!=1||u->kind!=HOUND_KIND||mask<0||mask>7)return false;
    u->pet_group_mask=mask;return true;
}
bool Crowd::set_pet_mana(Handle h,double mana){
    auto u=unit(h);
    if(!u||u->team!=1||!escort_kind(u->kind)||!std::isfinite(mana)||mana<0||mana>combat.pet_max_mana()+u->pet_mana_bonus)return false;
    u->pet_mana=mana;return true;
}
bool Crowd::set_pet_balance(Handle h,const std::vector<double>& v,bool heal){
    auto u=unit(h);
    if(!u||u->team!=1||u->kind!=HOUND_KIND||v.size()!=6||
       std::any_of(v.begin(),v.end(),[](double x){return !std::isfinite(x);})||
       v[0]<=0||v[1]<0||v[2]<0||v[2]>1030||v[3]<.1||v[3]>11||v[4]<0||v[5]<1||v[5]>6)return false;
    u->pet_health_bonus=v[0]-combat.hound_health();u->pet_damage_bonus=v[1]-combat.hound_damage();
    u->set_max_hp(v[0]);
    const double mana_bonus=v[2]-combat.pet_max_mana();
    u->pet_mana=std::clamp(u->pet_mana+mana_bonus-u->pet_mana_bonus,0.,v[2]);u->pet_mana_bonus=mana_bonus;
    u->pet_attack_multiplier=v[3];u->pet_defense=v[4];u->pet_move_multiplier=v[5];
    if(heal)u->hp=u->max_hp;
    return true;
}
bool Crowd::set_pet_growth(Handle h,double health_bonus,double damage_bonus){
    auto u=unit(h);
    const auto maximum=combat.hound_health()+health_bonus;
    if(!u||u->team!=1||u->kind!=HOUND_KIND||!std::isfinite(maximum)||maximum<=0||
       health_bonus<0||!std::isfinite(damage_bonus)||damage_bonus<0)return false;
    u->pet_health_bonus=health_bonus;u->pet_damage_bonus=damage_bonus;
    u->set_max_hp(maximum);
    return true;
}
bool Crowd::set_pet_training(Handle h,double movement,double attack,double mana_bonus,bool heal){
    auto u=unit(h);
    if(!u||u->team!=1||u->kind!=HOUND_KIND||!std::isfinite(movement)||movement<1||movement>6||
       !std::isfinite(attack)||attack<1||attack>11||!std::isfinite(mana_bonus)||mana_bonus<0||mana_bonus>980)return false;
    u->pet_move_multiplier=movement;u->pet_attack_multiplier=attack;
    u->pet_mana=std::clamp(u->pet_mana+mana_bonus-u->pet_mana_bonus,0.,combat.pet_max_mana()+mana_bonus);
    u->pet_mana_bonus=mana_bonus;
    if(heal)u->hp=u->max_hp;
    return true;
}
bool Crowd::set_pet_skill_ready(Handle h,int mask){
    auto u=unit(h);if(!u||u->team!=1||u->kind!=HOUND_KIND||mask<0||mask>7)return false;
    u->pet_ready_mask=mask;return true;
}
bool Crowd::set_mirror(Handle h,int actions,float speed,float reach,Vec3 approach){
    auto u=unit(h);
    // Recovered heroes reuse pooled bodies; character 41 remains retired.
    if(!u||u->team!=1||u->kind<101||u->kind>155||u->kind==141||actions<1||actions>7||!std::isfinite(speed)||speed<0||speed>200||!std::isfinite(reach)||reach<=0||reach>200)return false;
    if(!bounded(approach))return false;
    // A zero approach opts into ranged attacks from the current position.
    bool ranged=dot(approach,approach)==0;
    approach.y=0;if(!ranged&&length(approach)<.001f)return false;
    u->mirror_approach=normalized(approach)*(reach*.8f);
    u->mirror_actions=actions;u->mirror_speed=speed;u->mirror_reach=reach;u->mirror_wait=.15+double(u->rng%500)/1000;u->mirror_busy=false;
    return true;
}
void Crowd::set_goal(Handle handle,Vec3 goal,float speed){
    auto u=unit(handle);if(!u||!bounded(goal)||!std::isfinite(speed)||speed<0)return;
    if(u->team==1&&u->kind==HOUND_KIND)speed*=float(u->pet_move_multiplier);
    // Mercenary approach offsets are horizontal; routes need the destination's ground height.
    if(u->team==1&&u->guard_radius>0){goal.y=float(allied_terrain.height(goal.x,goal.z,std::max(0,u->support_layer)));if(!finite(goal))return;}
    if(length(goal-u->goal)>3){
        // Retargeting beside a cliff must keep the detour instead of restarting direct steering.
        auto& ground=u->team==1?allied_terrain:terrain;
        int layer=u->support_layer<0?ground.choose_layer(u->position):u->support_layer;
        u->routing=!ground.segment(u->position,goal,u->radius,layer);
    }
    u->goal=goal;u->move_speed=speed*u->survival_move;u->has_goal=true;
}
void Crowd::step(double delta){
    if(!std::isfinite(delta)||delta<=0)return;
    int steps=int(std::ceil(delta*60));double tick=delta/steps;float dt=float(tick);
    using Clock=std::chrono::steady_clock;
    auto started=timing.enabled?Clock::now():Clock::time_point{};auto previous=started;
    auto mark=[&](double& phase){if(timing.enabled){auto now=Clock::now();phase+=std::chrono::duration<double,std::milli>(now-previous).count();previous=now;}};
    std::vector<Vec3> next(units_.size());
    for(int step=0;step<steps;++step){
        rebuild_grid();mark(timing.grid);
        for(auto& u:units_)u.live_delta=tick;
        combat.before_move(*this,tick);rebuild_grid();mark(timing.decisions);
        // Units in one cell share the same ordered, deduplicated neighbourhood.
        // Publish immutable geometry before either movement thread starts.
        for(auto& entry:movement_cells_){entry.second.ready={};for(auto& rows:entry.second.neighbors)rows.clear();}
        for(const auto& u:units_){
            if(!u.alive||u.live_delta<=0||u.stun>0||!u.has_goal||u.move_speed<=0)continue;
            int cx=cell(u.position.x),cz=cell(u.position.z);auto& cached=movement_cells_[key(cx,cz)];
            if(cached.ready[u.team])continue;cached.ready[u.team]=true;
            if(++visit_==0){std::fill(visited_.begin(),visited_.end(),0);visit_=1;}
            auto& rows=cached.neighbors[u.team];
            for(int x=cx-1;x<=cx+1;++x)for(int z=cz-1;z<=cz+1;++z){
                auto found=grid_.find(key(x,z));if(found==grid_.end())continue;
                for(auto index:found->second[u.team]){
                    if(visited_[index]==visit_)continue;visited_[index]=visit_;
                    const auto& other=units_[index];rows.push_back({other.position,other.radius,other.logical_id,other.team,index});
                }
            }
        }
        for(auto it=movement_cells_.begin();it!=movement_cells_.end();){
            if(!it->second.ready[0]&&!it->second.ready[1])it=movement_cells_.erase(it);else ++it;
        }
        auto move_team=[&](int team){
        const auto& spatial=movement_cells_;
        for(uint32_t i=0;i<units_.size();++i){
            auto& u=units_[i];if(team>=0&&u.team!=team)continue;next[i]=u.position;
            if(!u.alive||u.live_delta<=0)continue;
            float live=float(u.live_delta);Terrain& ground=u.team==1?allied_terrain:terrain;
            if(combat.move_special(*this,u,live,next[i]))continue;
            if(length(u.knockback)>.1f){
                next[i]=ground.move(u.position,u.position+u.knockback*live,length(u.knockback),live,u.radius,u.support_layer,u.routing);
                u.knockback=u.knockback*std::exp(-u.knockback_decay*live);continue;
            }
            Vec3 impulse=u.team==1?u.motion_impulse:Vec3{};
            if(u.team==1)u.motion_impulse=u.motion_impulse*std::exp(-12*live);
            if(u.stun>0||!u.has_goal||u.move_speed<=0){
                if(length(impulse)>.001f)next[i]=ground.move(u.position,u.position+impulse*live,length(impulse),live,u.radius,u.support_layer,u.routing);
                continue;
            }
            // Peel around nearby attackers before planting for a swing.
            const bool pet_approach=u.team==1&&(u.kind==HOUND_KIND||u.kind==BEAR_KIND)&&u.target_handle;
            const bool assault=pet_approach||(u.team==0&&!u.base_marching&&(u.target_handle||u.external_kind>=0)&&u.kind!=4&&u.kind!=17&&u.kind!=18);
            Vec3 avoidance{};int considered=0;
            auto found=spatial.find(key(cell(u.position.x),cell(u.position.z)));
            if(found!=spatial.end())for(const auto& other:found->second.neighbors[u.team]){
                if(other.slot==i||other.team!=u.team||std::abs(other.position.y-u.position.y)>2)continue;
                Vec3 offset=u.position-other.position;offset.y=0;float distance=length(offset),reach=u.radius+other.radius;
                if(assault)reach*=1.25f;
                if(distance>=reach||reach<=0)continue;
                if(distance<.001f){
                    float angle=float((std::min(u.logical_id,other.logical_id)*2654435761ull)&1023)*.006135923f;
                    float sign=u.logical_id<other.logical_id?1.0f:-1.0f;
                    distance=.001f;offset={std::sin(angle)*distance*sign,0,std::cos(angle)*distance*sign};
                }
                avoidance=avoidance+offset*((reach-std::min(distance,reach))/std::max(.01f,reach*distance));
                if(++considered>=12)break;
            }
            Vec3 sidestep{};
            if(assault&&considered>0){
                Vec3 forward=u.goal-u.position;forward.y=0;forward=normalized(forward);
                Vec3 side{-forward.z,0,forward.x};
                float blocked=std::max(0.f,-dot(avoidance,forward));
                float passing_side=((uint64_t(u.logical_id)*11400714819323198485ull)>>63)?1.f:-1.f;
                side=side*passing_side;
                avoidance=(avoidance+side*blocked)*3;
                float burst=pet_approach?0.f:std::clamp((blocked-.25f)*8,0.f,u.move_speed*u.slow_factor*1.15f);
                sidestep=side*burst;
            }
            float avoidance_limit=u.move_speed*(assault?.75f*u.slow_factor:.25f);
            float strength=length(avoidance);if(strength>0)avoidance=avoidance*(std::min(strength,avoidance_limit)/strength);
            const Vec3 goal=u.confusion_left>0?u.position-(u.goal-u.position):u.goal;
            if(length(impulse)>.001f){
                Vec3 toward=goal-u.position;toward.y=0;float gap=length(toward);Vec3 normal=normalized(toward)*std::min(u.move_speed*u.slow_factor,gap/std::max(.000001f,live));Vec3 combined=normal+impulse;
                next[i]=ground.move(u.position,u.position+combined*live,length(combined),live,u.radius,u.support_layer,u.routing,avoidance);
            }else{
                // Stable lanes share the original flow field; blocked shoulders
                // squeeze back onto its safe route instead of building new flows.
                uint64_t hash=uint64_t(u.logical_id)*11400714819323198485ull;hash^=hash>>32;
                float lane=u.team==0&&u.external_kind==2?(float(hash%7)-3)*u.radius*.65f:0;
                next[i]=ground.move(u.position,goal,u.move_speed*u.slow_factor,live,u.radius,u.support_layer,u.routing,avoidance,lane,sidestep);
            }
        }
        };
        // Movement reads pre-commit positions. Teams own separate mutable terrain
        // caches; all pose commits and attacks wait.
        if(parallel_movement_enabled&&counts_[0]>0&&counts_[1]>0&&ids_.size()>=256){
            if(!movement_worker_)movement_worker_=std::make_unique<MovementWorker>();
            movement_worker_->begin([&]{move_team(0);});move_team(1);movement_worker_->finish();
            if(timing.enabled)++timing.movement_jobs;
        }else move_team(-1);
        for(uint32_t i=0;i<units_.size();++i){auto& u=units_[i];if(!u.alive)continue;u.velocity=(next[i]-u.position)*(1/dt);u.position=next[i];}
        dirty_=true;++pose_revision_;mark(timing.movement);
        combat.after_move(*this,tick);mark(timing.combat);
        combat.animation_step(*this,tick);mark(timing.animation);
        if(timing.enabled)++timing.steps;
    }
    if(timing.enabled)timing.total+=std::chrono::duration<double,std::milli>(Clock::now()-started).count();
}
}
