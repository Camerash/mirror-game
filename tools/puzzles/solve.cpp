#include "core.h"
// Fewest moves of the mirror, how many states, how many are dead, and how a player fares who only tries.
struct Out{int best=-1,states=0,dead=0;double tries=0,stuck=0;vector<string> way;int ways=0;};
struct Key{int cell,pose,mask;bool operator<(const Key&o)const{return tie(cell,pose,mask)<tie(o.cell,o.pose,o.mask);}};
Out solve(const World&w,bool play=true){
  Out o;map<Key,int> idx;vector<Key> ks;vector<int> dist,par;vector<vector<int>> walk,mir;
  auto get=[&](Key k){auto it=idx.find(k);if(it!=idx.end())return it->second;int i=ks.size();idx[k]=i;ks.push_back(k);dist.push_back(INT_MAX);par.push_back(-1);walk.push_back({});mir.push_back({});return i;};
  Set any,fre,g;vector<short> from(N*N);map<int,pair<Set,Set>> R;
  int s=get({w.her,w.id(w.m.mx,w.m.mz,w.m.md),0});dist[s]=0;deque<int> q{s};vector<char> done;vector<int> nx;int goal=-1;
  while(!q.empty()){int a=q.front();q.pop_front();if((int)done.size()<(int)ks.size())done.resize(ks.size()+1000);if(done[a])continue;done[a]=1;Key k=ks[a];
    if(k.cell==w.ring){if(goal<0)goal=a;if(!play)break;continue;}
    w.real(k.mask,any,fre);w.gold(k.pose,k.mask,any,g);bool on=!fre[k.cell];
    auto add=[&](Key n,int c,bool mv){int b=get(n);(mv?mir:walk)[a].push_back(b);if(dist[a]+c<dist[b]){dist[b]=dist[a]+c;par[b]=a;if(c)q.push_back(b);else q.push_front(b);}};
    for(int e:ST){int c=k.cell+e;if(!fre[c]&&!g[c])continue;int mask=k.mask|(on||w.kindAt(k.cell)=='f'?0:w.bit(k.cell))|(fre[c]&&w.kindAt(c)=='f'?w.bit(c):0);
      if(mask!=k.mask){Set an2,fr2,g2;w.real(mask,an2,fr2);w.gold(k.pose,mask,an2,g2);if(!fr2[c]&&!g2[c])continue;}
      add({c,k.pose,mask},0,false);}
    if(!on){static vector<char> seen;w.flood(any,k.pose,seen);for(int p=0;p<w.np;p++)if(seen[p]&&p!=k.pose)add({k.cell,p,k.mask},1,true);}
    else if(w.r.stand!='A'){ // in one drag, as long as gold is under her (C), or with her on it (B)
      set<pair<int,int>> se{{k.pose,k.cell}};vector<pair<int,int>> qq{{k.pose,k.cell}};
      for(size_t i=0;i<qq.size();i++){auto [p,c]=qq[i];w.next(any,p,nx);Pose pp=w.pose(p);for(int n:nx){Pose pn=w.pose(n);
          if(pn.d!=pp.d)continue;int dx=pn.x-pp.x,dz=pn.z-pp.z;int f=dx*OX[pp.d]+dz*OZ[pp.d];Set gn;int c2=c;
          if(w.r.stand=='B')c2=c+2*f*(OX[pp.d]+N*OZ[pp.d]);
          else if(f){ // half way the image is one place off: both the land between and the next must be there
            Set half;half.reset();(void)half;
            // image under her comes from source moving 2f: cells src, src+1, src+2 must all be land
            // (src of c for pose p)
            int cx=c%N-P,cz=c/N-P;auto src=[&](double mx2,double mz2){double ax=2*cx-mx2,az=2*cz-mz2;double ff=ax*OX[pp.d]+az*OZ[pp.d];return C(lround(cx-ff*OX[pp.d]),lround(cz-ff*OZ[pp.d]));};
            int a0=src(2*pp.x-1,2*pp.z-1),a1=src(2*pn.x-1,2*pn.z-1),mid=(a0+a1)/2;if(mid<0||mid>=N*N||!fre[mid]||(w.kindAt(mid)=='f'&&(w.bit(mid)&k.mask)))continue;}
          if(c2<0||c2>=N*N)continue;if(w.r.stand=='B'&&any[c2])continue;
          w.gold(n,k.mask,any,gn);if(!gn[c2])continue;
          if(w.r.stand=='B'&&f){int cm=(c+c2)/2;if(any[cm])continue;}
          if(se.insert({n,c2}).second)qq.push_back({n,c2});}}
      for(auto [p,c]:se)if(p!=k.pose)add({c,p,k.mask},1,true);}
  }
  o.states=ks.size();if(goal>=0){o.best=dist[goal];for(int a=goal;a>=0;a=par[a]){Key k=ks[a];Pose p=w.pose(k.pose);if(par[a]<0||ks[par[a]].pose!=k.pose||a==goal){char b[80];sprintf(b,"[%d,%d %c%d at %d,%d]",p.x,p.z,"SENW"[p.d],p.d,k.cell%N-P,k.cell/N-P);o.way.push_back(b);}}reverse(o.way.begin(),o.way.end());}
  if(!play||goal<0)return o;
  // dead states: from which the ring cannot be reached any more
  int n=ks.size();vector<vector<int>> rev(n);for(int a=0;a<n;a++){for(int b:walk[a])rev[b].push_back(a);for(int b:mir[a])rev[b].push_back(a);}
  vector<char> ok(n);vector<int> st;for(int a=0;a<n;a++)if(ks[a].cell==w.ring){ok[a]=1;st.push_back(a);}while(!st.empty()){int a=st.back();st.pop_back();for(int b:rev[a])if(!ok[b]){ok[b]=1;st.push_back(b);}}
  for(int a=0;a<n;a++)if(!ok[a])o.dead++;
  // the player who tries: moves the mirror to a random place where a way to somewhere new opens, and walks there
  mt19937 rng(5);double sum=0;int stuck=0;const int T=300;
  // parts that she can walk in without the mirror
  auto comp=[&](int a,vector<int>&out){static vector<int> mark;static int tick=0;if((int)mark.size()<n)mark.assign(n,0);tick++;out.clear();out.push_back(a);mark[a]=tick;for(size_t i=0;i<out.size();i++)for(int b:walk[out[i]])if(mark[b]!=tick){mark[b]=tick;out.push_back(b);}};
  for(int t=0;t<T;t++){int a=s,c=0;vector<int> part,p2;comp(a,part);
    for(;c<400;c++){bool won=false;for(int b:part)if(ks[b].cell==w.ring)won=true;if(won)break;if(!ok[a]){stuck++;break;}
      set<int> cells;for(int b:part)cells.insert(ks[b].cell);
      bool moved=false;for(int tr=0;tr<400&&!moved;tr++){int b=part[rng()%part.size()];if(mir[b].empty())continue;int d=mir[b][rng()%mir[b].size()];comp(d,p2);vector<int> fresh;for(int e:p2)if(!cells.count(ks[e].cell))fresh.push_back(e);if(fresh.empty())continue;
          a=fresh[rng()%fresh.size()];moved=true;}
      if(!moved){stuck++;break;}comp(a,part);}
    sum+=c;}
  o.tries=sum/T;o.stuck=double(stuck)/T;return o;}
#ifndef LIB
int main(int c,char**v){ifstream f(v[1]);bool way=c>2;int w,h,x,z,d,no=0;while(f>>w>>h>>x>>z>>d){Map m{w,h,{},x,z,d};m.c.resize(h);for(auto&r:m.c)f>>r;no++;printf("%2d ",no);
  for(bool fl:{false,true})for(char s:{'A','B','C'}){World W(m,{fl,s});Out o=solve(W);printf("| %s%c %2d st%5d dead%3d%% try%5.1f ",fl?"land stops ":"",s,o.best,o.states,o.states?100*o.dead/o.states:0,o.best<0?0:o.tries);if(way&&o.best>0){for(auto&q:o.way)printf("%s",q.c_str());printf("\n   ");}}puts("");}}
#endif
