// Host test for the GPS performance timer: g++ -std=c++17 perf_timer_test.cpp -o t && ./t
#include <cstdio>
#include <cmath>
#include <cstdlib>
#include "../st_gauge/gps_perf.h"
static int fails=0;
#define CHECK(name, got, exp, tol) do{ double g=(got),e=(exp); bool ok=!std::isnan(g)&&fabs(g-e)<=(tol); printf("%-28s got %9.4f exp %9.4f %s\n",name,g,e,ok?"ok":"FAIL"); if(!ok)fails++; }while(0)
#define CHECKB(name, c) do{ bool ok=(c); printf("%-28s %s\n",name,ok?"ok":"FAIL"); if(!ok)fails++; }while(0)

struct Sim { PerfTimer p; int stored=0; PerfRun last; };
static GpsSample mk(uint32_t itow,float v,bool fix=true,float alt=150){ GpsSample s={}; s.iTOW=itow; s.fix=fix?3:0; s.fixOk=fix; s.numSV=12; s.speed=v; s.sAcc=0.15f; s.hAcc=0.5f; s.alt=alt; s.unix=1798000000; return s; }
static void feed(Sim& S,const GpsSample& s){ S.p.feed(s); if(S.p.haveFinished){S.p.haveFinished=false;S.stored++;S.last=S.p.cur;} }

int main(){
  const double g=9.80665, a=0.5*g;
  // ---- Test 1: constant 0.5 g pull, launch 37 ms after a sample, lift at 145 mph, slope 2%
  { Sim S; uint32_t T0=604790000; // near week wrap on purpose
    double tl=2.037; // s
    double vmax=145/2.2369363, tpk=tl+vmax/a, dpk=0.5*a*(tpk-tl)*(tpk-tl);
    for(int i=0;i<400;i++){ double t=i*0.1; double v=t<tl?0:a*(t-tl), d=t<tl?0:0.5*a*(t-tl)*(t-tl);
      if(t>tpk){ double u=t-tpk; v=vmax-3.0*u; d=dpk+vmax*u-1.5*u*u; }
      if(v<0)v=0;
      feed(S,mk((T0+(uint32_t)lround(t*1000))%604800000,(float)v,true,(float)(150+0.02*d))); }
    printf("Test 1: constant 0.5 g, stored=%d end=%d\n",S.stored,S.last.endReason);
    CHECKB("stored one run",S.stored==1);
    double tro=sqrt(2*0.3048/a);
    CHECK("0-30",S.last.t030,13.4112/a,0.005);
    CHECK("0-60",S.last.t060,26.8224/a,0.005);
    CHECK("0-60 rollout",S.last.t060ro,26.8224/a-tro,0.005);
    CHECK("60-130",S.last.t60130,(58.1152-26.8224)/a,0.005);
    double t8=sqrt(2*201.168/a), t4=sqrt(2*402.336/a);
    CHECK("1/8 ET",S.last.t18,t8,0.005);
    CHECK("1/4 ET",S.last.t14,t4,0.005);
    CHECK("1/4 ET rollout",S.last.t14ro,sqrt(2*(402.336+0.3048)/a)-tro,0.005);
    double tt=sqrt(2*(402.336-20.1168)/a); CHECK("1/4 trap mph",S.last.trap14,20.1168/(t4-tt)*2.2369363,0.1);
    CHECK("peak g",S.last.peakG,0.5,0.02);
    CHECK("slope %",S.last.slopePct,2.0,0.1);
    CHECKB("ended by lift",S.last.endReason==2);
  }
  // ---- Test 2: GPS dropout at 3 s into the run
  { Sim S; double tl=2.0; 
    for(int i=0;i<200;i++){ double t=i*0.1; if(t>tl+3.0&&t<tl+4.5){continue;}
      double v=t<tl?0:a*(t-tl); feed(S,mk(1000000+i*100,(float)v)); }
    printf("Test 2: dropout, stored=%d end=%d\n",S.stored,S.last.endReason);
    CHECKB("stored partial run",S.stored==1);
    CHECKB("ended by dropout",S.last.endReason==4);
    CHECK("0-30 kept",S.last.t030,13.4112/a,0.005);
    CHECKB("no 0-60",std::isnan(S.last.t060));
  }
  // ---- Test 3: no fix for 3 s, then fix; must arm and time
  { Sim S; double tl=5.0;
    for(int i=0;i<200;i++){ double t=i*0.1; double v=t<tl?0:a*(t-tl); feed(S,mk(2000000+i*100,(float)v,t>=3.0)); }
    printf("Test 3: no-fix start, stored=%d\n",S.stored);
    CHECK("0-60 after late fix",S.p.cur.t060,26.8224/a,0.005);
  }
  // ---- Test 4: creep forward 2 mph and stop: no run stored
  { Sim S;
    for(int i=0;i<100;i++){ double t=i*0.1; double v=(t>2&&t<4)?0.9:0; feed(S,mk(3000000+i*100,(float)v)); }
    printf("Test 4: creep, stored=%d state=%s\n",S.stored,PerfTimer::stateName(S.p.state));
    CHECKB("nothing stored",S.stored==0);
    CHECKB("re-armed",S.p.state==PERF_READY);
  }
  // ---- Test 5: launch exactly on a sample + 1 late sample (dt 200 ms)
  { Sim S; double tl=2.0; int k=0;
    for(int i=0;i<150;i++){ double t=i*0.1; if(fabs(t-(tl+1.5))<0.01) continue; double v=t<tl?0:a*(t-tl); feed(S,mk(4000000+i*100,(float)v)); k++; }
    printf("Test 5: one late sample\n");
    CHECK("0-60 still right",S.p.cur.t060,26.8224/a,0.005);
    CHECKB("late counted",S.p.cur.lateSamples==1);
  }
  // ---- Test 6: realistic noise (+-0.1 m/s) and a 0.4 m/s spike while parked
  { Sim S; srand(7); double tl=4.0;
    for(int i=0;i<300;i++){ double t=i*0.1; double n=((rand()%2001)-1000)/10000.0;
      double v=t<tl?fabs(n)*0.8:a*(t-tl)+n; if(fabs(t-2.5)<0.01) v=0.4; if(v<0)v=0;
      feed(S,mk(5000000+i*100,(float)v)); }
    printf("Test 6: noise + spike\n");
    CHECK("0-60 with noise",S.p.cur.t060,26.8224/a,0.05);
    CHECK("1/4 with noise",S.p.cur.t14,sqrt(2*402.336/a),0.05);
  }
  printf("\n%s (%d failures)\n",fails?"FAILED":"ALL PASS",fails);
  return fails;
}
