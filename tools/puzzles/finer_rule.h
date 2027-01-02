// The stones' rule with finer stops of the mirror: half steps through the glass, and turns of 45 degrees.
// Places of the mirror are counted in half places: the middle of the glass is at (X/2, Z/2).
#pragma once
#include <bits/stdc++.h>
using namespace std;
struct Mode{bool half,diag;};
const int P=9,N=28,CC=N*N;                 // room round a stage
inline int C(int x,int z){return (z+P)*N+(x+P);}
const int ST[4]={1,-1,N,-N};
typedef bitset<CC> Set;
struct Map{int w,h;vector<string> c;int X,Z,k;};   // k: the way it looks, in turns of 45 degrees, 0 along +z, 2 along +x
struct Pose{int X,Z,k;};
struct Out{int best=-1,states=0,dead=0,poses=0;double tries=0;vector<array<int,2>> way;};
struct World{
  Map m;Mode o;vector<Pose> poses;vector<int> land;vector<char> kind,at;int her=-1,exit_=-1;Set solid,walk;
  vector<Set> gold,pane;vector<char> fine;map<array<int,3>,int> no;
  World(const Map&m_,Mode o_):m(m_),o(o_),at(CC,0){
    for(int z=0;z<m.h;z++)for(int x=0;x<m.w;x++){char c=m.c[z][x];if(c=='.')continue;int q=C(x,z);at[q]=c;solid[q]=1;if(c!='T')walk[q]=1;if(c=='*'||c=='O')exit_=q;if(c=='@'||c=='a')her=q;if(c!='S'&&c!='*'&&c!='a'){land.push_back(q);kind.push_back(c);}}
    for(int Z=-1;Z<=2*m.h-1;Z++)for(int X=-1;X<=2*m.w-1;X++)for(int k=0;k<8;k++)if(stop(X,Z,k)){no[{X,Z,k}]=poses.size();poses.push_back({X,Z,k});}
    for(auto&p:poses)show(p);}
  bool stop(int X,int Z,int k)const{bool ox=X&1,oz=Z&1;if(k&1)return o.diag&&(o.half?ox==oz:ox&&oz);if(k%4==0)return ox&&(oz||o.half);return oz&&(ox||o.half);}
  void show(const Pose&p){Set g,on;bool ok=true;int VX[8]={0,1,1,1,0,-1,-1,-1},VZ[8]={1,1,0,-1,-1,-1,0,1};int vx=VX[p.k],vz=VZ[p.k];
    auto loc=[&](int x,int z){int ax=2*x-p.X,az=2*z-p.Z;return make_pair(ax*vz-az*vx,ax*vx+az*vz);}; // along, out: in half places (times root 2 when slanted)
    int wide=(p.k&1)?3:2; // slanted: |u| <= .75 places = 1.5/sqrt2*... the middles lie at 0 and +-.707: along = 0, +-2 (of 2*sqrt2 each place)
    for(size_t i=0;i<land.size();i++){int x=land[i]%N-P,z=land[i]/N-P;auto [u,v]=loc(x,z);if(abs(u)>=wide||v<=0)continue;int gx,gz;if(p.k&1){gx=x-v*vx/2;gz=z-v*vz/2;}else{gx=x-v*vx;gz=z-v*vz;}
      if(gx<=-P||gz<=-P||gx>=N-P-1||gz>=N-P-1)continue;int c=C(gx,gz);if(solid[c])continue;if(kind[i]!='T')g[c]=1;}
    for(int z=-1;z<=m.h;z++)for(int x=-1;x<=m.w;x++){auto [u,v]=loc(x,z);if(v==0&&abs(u)<((p.k&1)?3:2)){on[C(x,z)]=1;char c=at[C(x,z)];if(c=='T'||c=='*'||c=='S'||c=='a')ok=false;}}
    gold.push_back(g);pane.push_back(on);fine.push_back(ok);}
  // all that she can walk to, and the way there; she may cross the glass on a place that it stands on, but not stop there
  void comp(int p,int c,vector<int>&v,vector<int>*from=nullptr)const{static vector<int> seen(CC,0);static int tick=0;tick++;v={c};seen[c]=tick;if(from)*from={-1};for(size_t i=0;i<v.size();i++){if(v[i]==exit_)continue;for(int s:ST){int t=v[i]+s;if(seen[t]==tick||(!walk[t]&&!gold[p][t]))continue;seen[t]=tick;v.push_back(t);if(from)from->push_back(i);}}}
};
inline Out solve(const World&w,bool play,int cap=99){
  Out o;int np=w.poses.size();o.poses=np;auto it=w.no.find({w.m.X,w.m.Z,w.m.k});if(it==w.no.end()||!w.fine[it->second]||w.pane[it->second][w.her])return o;
  int p0=it->second;vector<int> dist(np*CC,-1),par(np*CC,-1);vector<char> hub(CC,0);vector<int> lev{p0*CC+w.her},nx,v;dist[lev[0]]=0;int goal=-1,D=0;vector<int> all{lev[0]};
  while(!lev.empty()&&D<=cap){nx.clear();vector<pair<int,int>> hubs;
    for(int a:lev){int p=a/CC,c=a%CC;w.comp(p,c,v);for(int t:v){int n=p*CC+t;if(dist[n]<0){dist[n]=D;par[n]=a;all.push_back(n);}if(t==w.exit_){if(goal<0)goal=n;continue;}if(w.walk[t]&&!w.pane[p][t]&&!hub[t]&&dist[n]==D){hub[t]=1;hubs.push_back({t,n});}}}
    if(goal>=0&&!play)break;
    for(auto&h:hubs)for(int q=0;q<np;q++){if(!w.fine[q]||w.pane[q][h.first])continue;int n=q*CC+h.first;if(dist[n]>=0)continue;dist[n]=D+1;par[n]=h.second;all.push_back(n);nx.push_back(n);}
    lev=nx;D++;}
  o.states=all.size();if(goal<0)return o;o.best=dist[goal];for(int a=goal;a>=0;a=par[a])o.way.push_back({a/CC,a%CC});reverse(o.way.begin(),o.way.end());
  if(!play)return o;
  // whether every place to stand still leads out, looked at from the places: a place is good when some mirror opens the way to a good one
  vector<char> good(CC,0);good[w.exit_]=1;for(bool more=true;more;){more=false;for(int c=0;c<CC;c++)if(hub[c]&&!good[c])for(int q=0;q<np&&!good[c];q++)if(w.fine[q]&&!w.pane[q][c]){w.comp(q,c,v);for(int t:v)if(good[t]&&(t==w.exit_||!w.pane[q][t])){good[c]=1;more=true;break;}}}
  for(int c=0;c<CC;c++)if(hub[c])o.dead+=!good[c];
  // someone who only tries: a stop of the mirror at random that opens something new, then a walk to somewhere at random
  mt19937 rng(5);double sum=0;const int T=60;vector<int> u;for(int t=0;t<T;t++){int p=p0,c=w.her,n=0;for(;n<300;n++){w.comp(p,c,v);if(find(v.begin(),v.end(),w.exit_)!=v.end())break;set<int> here(v.begin(),v.end());bool mv=false;for(int q=0;q<200&&!mv;q++){int b=v[rng()%v.size()];if(!w.walk[b]||w.pane[p][b])continue;int r=rng()%np;if(!w.fine[r]||w.pane[r][b])continue;w.comp(r,b,u);vector<int> f;for(int e:u)if(!here.count(e)&&(e==w.exit_||!w.pane[r][e]))f.push_back(e);if(f.empty())continue;p=r;c=f[rng()%f.size()];mv=true;if(c==w.exit_){n++;goto out;}}if(!mv)break;}out:sum+=n;}
  o.tries=sum/T;return o;}
inline string show(const World&w,const Out&o){string s;char b[80];int last=-1;const char*way[8]={"S","SE","E","NE","N","NW","W","SW"};for(auto&q:o.way){if(q[0]!=last){auto&p=w.poses[q[0]];sprintf(b,"%s[%g,%g %s] ",last<0?"":"| ",p.X/2.0,p.Z/2.0,way[p.k]);s+=b;}sprintf(b,"%d,%d ",q[1]%N-P,q[1]/N-P);s+=b;last=q[0];}return s;}
inline Map read(int w,int h,vector<string> c,double x,double z,int k){return {w,h,c,(int)lround(2*x),(int)lround(2*z),k};}
