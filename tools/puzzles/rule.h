// The stones' rule with absolutes: fixed stone, and a stone raft on a line that buttons send along their arrow.
#pragma once
#include <bits/stdc++.h>
using namespace std;
const int P=8,N=24,CC=N*N;
inline int C(int x,int z){return (z+P)*N+(x+P);}
const int OX[4]={0,1,0,-1},OZ[4]={1,0,-1,0},AX[4]={1,0,-1,0},AZ[4]={0,-1,0,1};
const int ST[4]={1,-1,N,-N};
typedef bitset<CC> Set;
struct Raft{int x,z,d,n,pos;};           // a line of n places from (x,z) in x (d=0) or z (d=1); pos 0 or n-1
struct Map{int w,h;vector<string> c;int mx,mz,md;vector<Raft> r;};
struct How{bool flip=true,goldpress=true,realpress=true,moves=true,always=false,goldfirst=false;char stand='A';};
struct Step{int pose,cell,raft;};
struct Out{int best=-1,states=0,dead=0,presses=0,gold=0,kept=0;double tries=0,stuck=0;bool odd=false;vector<Step> way;};
struct World{
  Map m;How o;int np,nr;vector<int> land,kind;int her=0,exit_=-1;Set stone,blue,freeb;vector<char> at;
  World(const Map&m_,How o_):m(m_),o(o_),at(CC,0){np=(m.w+1)*(m.h+1)*4;nr=1<<m.r.size();
    for(int z=0;z<m.h;z++)for(int x=0;x<m.w;x++){char c=m.c[z][x];if(c=='.')continue;int q=C(x,z);at[q]=c;if(c=='S'||c=='*'){stone[q]=1;if(c=='*')exit_=q;continue;}if(c=='O')exit_=q;land.push_back(q);kind.push_back(c);blue[q]=1;if(c!='T')freeb[q]=1;if(c=='@')her=q;}}
  int id(int x,int z,int d)const{return (z*(m.w+1)+x)*4+d;}
  Set rafts(int R)const{Set s;for(size_t i=0;i<m.r.size();i++){auto&r=m.r[i];int k=(R>>i&1)?r.n-1:0;s[C(r.x+(r.d?0:k),r.z+(r.d?k:0))]=1;}return s;}
  int start()const{int R=0;for(size_t i=0;i<m.r.size();i++)if(m.r[i].pos)R|=1<<i;return R;}
  static bool isB(char c){return c=='<'||c=='>'||c=='^'||c=='v';}
  // what the mirror shows: free gold, and the kind of each
  void gold(int k,const Set&real,Set&g,vector<char>&what,vector<short>*from=nullptr)const{g.reset();int px=k/4%(m.w+1),pz=k/4/(m.w+1),d=k%4;
    for(size_t i=0;i<land.size();i++){int x=land[i]%N-P,z=land[i]/N-P;int ax=2*x-(2*px-1),az=2*z-(2*pz-1);int a=ax*AX[d]+az*AZ[d],f=ax*OX[d]+az*OZ[d];if(abs(a)>=2||f<=0)continue;
      int gx=x-f*OX[d],gz=z-f*OZ[d];if(gx<=-P||gz<=-P||gx>=N-P-1||gz>=N-P-1)continue;int c=C(gx,gz);if(real[c])continue;what[c]=kind[i];if(from)(*from)[c]=land[i];if(kind[i]!='T')g[c]=1;}}
  // the rafts after a press, or -1 when one would run over her
  int press(int R,char b,bool gold_,int d,int cell)const{if(!o.moves||(gold_?!o.goldpress:!o.realpress))return R;int ax=(b=='<'||b=='>')?0:1,s=(b=='>'||b=='v')?1:0;
    if(gold_&&(o.always||(o.flip&&(d%2==1)==(ax==0))))s^=1;int Q=R;for(size_t i=0;i<m.r.size();i++)if(m.r[i].d==ax){Q=s?Q|(1<<i):Q&~(1<<i);if(Q!=R&&(Q^R)>>i&1)for(int k=0;k<m.r[i].n;k++)if(C(m.r[i].x+(ax?0:k),m.r[i].z+(ax?k:0))==cell)return -1;}return Q;}
};
inline Out solve(const World&w,bool play){
  Out o;int S=w.nr*w.np;vector<Set> real(w.nr),walk(w.nr);for(int R=0;R<w.nr;R++){Set r=w.rafts(R)|w.stone;real[R]=r|w.blue;walk[R]=r|w.freeb;}
  vector<Set> G(S);vector<char> have(S,0);vector<vector<char>> W(S);vector<vector<short>> F(S);
  auto need=[&](int R,int k){int s=R*w.np+k;if(!have[s]){have[s]=1;W[s].assign(CC,0);if(w.o.stand=='C')F[s].assign(CC,0);w.gold(k,real[R],G[s],W[s],w.o.stand=='C'?&F[s]:nullptr);}return s;};
  unordered_map<int,int> idx;vector<int> ks,dist,par;vector<array<int,4>> nb;auto get=[&](int s,int c){int key=s*CC+c;auto it=idx.find(key);if(it!=idx.end())return it->second;int i=ks.size();idx[key]=i;ks.push_back(key);dist.push_back(INT_MAX);par.push_back(-1);nb.push_back({-1,-1,-1,-1});return i;};
  vector<char> hub(w.nr*CC,0);vector<vector<pair<int,int>>> slide;
  int s0=need(w.start(),w.id(w.m.mx,w.m.mz,w.m.md));int a0=get(s0,w.her);dist[a0]=0;vector<int> lev{a0},nx;int goal=-1,D=0;
  vector<char> done;
  while(!lev.empty()){nx.clear();vector<pair<int,int>> hubs;
    for(size_t i=0;i<lev.size();i++){int a=lev[i];if((int)done.size()<(int)ks.size())done.resize(ks.size()*2+100,0);if(done[a])continue;done[a]=1;int s=ks[a]/CC,c=ks[a]%CC,R=s/w.np,k=s%w.np;
      if(c==w.exit_){if(goal<0)goal=a;if(!play)break;continue;}
      bool on=!walk[R][c];
      for(int e=0;e<4;e++){int t=c+ST[e];bool rl=walk[R][t];if(!rl&&!G[s][t])continue;char b=rl?(w.blue[t]?w.at[t]:0):W[s][t];int Q=R;if(World::isB(b)){Q=w.press(R,b,!rl,k%4,t);if(Q<0){o.odd=true;continue;}}
        int q=Q==R?s:need(Q,k);if(Q!=R&&!walk[Q][t]&&!G[q][t])continue;int n=get(q,t);nb[a][e]=n;if(dist[n]>D){dist[n]=D;par[n]=a;lev.push_back(n);}}
      if(!on&&!hub[R*CC+c]){hub[R*CC+c]=1;hubs.push_back({a,R*CC+c});}
      if(on&&w.o.stand=='C'){ // gold slides along under her, within one drag
        int d=k%4;set<int> se{k};vector<int> qq{k};while(!qq.empty()){int p=qq.back();qq.pop_back();int px=p/4%(w.m.w+1),pz=p/4/(w.m.w+1);int sp=need(R,p);for(int t=0;t<4;t++){int x=px+(t==0)-(t==1),z=pz+(t==2)-(t==3);if(x<0||z<0||x>w.m.w||z>w.m.h)continue;int n=w.id(x,z,d);if(se.count(n))continue;int sn=need(R,n);if(!G[sn][c])continue;int f1=F[sp][c],f2=F[sn][c],mid=(f1+f2)/2;if(!w.freeb[mid])continue;se.insert(n);qq.push_back(n);}}
        if(a>=(int)slide.size())slide.resize(a+1);for(int p:se)if(p!=k){int n=get(need(R,p),c);slide[a].push_back({n,1});if(dist[n]>D+1){dist[n]=D+1;par[n]=a;nx.push_back(n);}}}}
    if(goal>=0&&!play)break;
    for(auto&h:hubs){int R=h.second/CC,c=h.second%CC;for(int k=0;k<w.np;k++){int n=get(need(R,k),c);if(dist[n]>D+1){dist[n]=D+1;par[n]=h.first;nx.push_back(n);}}}
    lev=nx;D++;if(ks.size()>400000)break;}
  o.states=ks.size();if(goal<0)return o;o.best=dist[goal];vector<int> pt;for(int a=goal;a>=0;a=par[a])pt.push_back(a);reverse(pt.begin(),pt.end());
  for(size_t i=0;i<pt.size();i++){int s=ks[pt[i]]/CC;o.way.push_back({s%w.np,ks[pt[i]]%CC,s/w.np});if(i&&s/w.np!=ks[pt[i-1]]/CC/w.np){int c=ks[pt[i]]%CC;if(w.blue[c])o.presses++;else{char b=W[s][c];bool ax0=b=='<'||b=='>';if(((s%w.np)%4%2==1)==ax0)o.gold++;else o.kept++;}}}
  if(!play)return o;
  int n=ks.size();vector<vector<int>> rev(n);vector<vector<int>> hubIn(w.nr*CC),hubOut(w.nr*CC);
  for(int a=0;a<n;a++){int s=ks[a]/CC,c=ks[a]%CC,R=s/w.np;for(int e:nb[a])if(e>=0)rev[e].push_back(a);if(a<(int)slide.size())for(auto&q:slide[a])rev[q.first].push_back(a);if(walk[R][c]&&c!=w.exit_)hubIn[R*CC+c].push_back(a);}
  vector<char> ok(n,0),hk(w.nr*CC,0);vector<int> st;for(int a=0;a<n;a++)if(ks[a]%CC==w.exit_){ok[a]=1;st.push_back(a);}
  while(!st.empty()){int a=st.back();st.pop_back();for(int b:rev[a])if(!ok[b]){ok[b]=1;st.push_back(b);}int s=ks[a]/CC,c=ks[a]%CC,h=s/w.np*CC+c;if(walk[s/w.np][c]&&!hk[h]){hk[h]=1;for(int b:hubIn[h])if(!ok[b]){ok[b]=1;st.push_back(b);}}}
  for(int a=0;a<n;a++)o.dead+=!ok[a];
  // someone who only tries: a mirror place at random that opens something, then a walk to somewhere at random
  mt19937 rng(5);double sum=0;int stuck=0;const int T=120;vector<int> mark(n,0);int tick=0;auto comp=[&](int a,vector<int>&v){tick++;v={a};mark[a]=tick;for(size_t i=0;i<v.size();i++)for(int b:nb[v[i]])if(b>=0&&mark[b]!=tick){mark[b]=tick;v.push_back(b);}};
  for(int t=0;t<T;t++){int a=a0,c=0;vector<int> v,u;for(;c<300;c++){comp(a,v);bool won=false;set<int> cells;for(int b:v){won|=ks[b]%CC==w.exit_;cells.insert(ks[b]%CC+ks[b]/CC/w.np*CC);}if(won)break;if(!ok[a]){stuck++;break;}bool mv=false;for(int q=0;q<200&&!mv;q++){int b=v[rng()%v.size()],s=ks[b]/CC,ce=ks[b]%CC;if(!walk[s/w.np][ce])continue;auto it=idx.find((s/w.np*w.np+rng()%w.np)*CC+ce);if(it==idx.end())continue;comp(it->second,u);vector<int> f;for(int e:u)if(!cells.count(ks[e]%CC+ks[e]/CC/w.np*CC))f.push_back(e);if(f.empty())continue;a=f[rng()%f.size()];mv=true;}if(!mv)break;}sum+=c;}
  o.tries=sum/T;o.stuck=double(stuck)/T;return o;}
inline string show(const World&w,const Out&o){string s;char b[90];int last=-1,lr=-1;for(size_t i=0;i<o.way.size();i++){auto&q=o.way[i];bool turn=q.pose!=last;if(turn){sprintf(b,"%s[%d,%d%c] ",i?"| ":"",q.pose/4%(w.m.w+1),q.pose/4/(w.m.w+1),"SENW"[q.pose%4]);s+=b;}sprintf(b,"%d,%d%s ",q.cell%N-P,q.cell/N-P,lr>=0&&lr!=q.raft?"!":"");s+=b;last=q.pose;lr=q.raft;}return s;}
