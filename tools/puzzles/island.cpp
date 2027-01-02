// Looks for stages where a few banks of land have to be every bridge, from one old stone to the next ("Every bridge,
// one island" in docs/stones.md). The mirror has half steps and turns of 45 degrees, and moves only while she stands on
// something real. Keeps a stage when there is exactly one order of stones to the way out, and both kinds of stops are needed.
//   island SEED SECONDS WIDTH HEIGHT BANKS LARGEST_BANK TREES STONES FEWEST_MOVES | sort -nr | head
// Prints: a score, moves, the most places of the mirror that do for one crossing, land, where she starts, and the way.
#include <bits/stdc++.h>
using namespace std;typedef pair<int,int> P2;
struct Pose{int X,Z,k;};const int VX[8]={0,1,1,1,0,-1,-1,-1},VZ[8]={1,1,0,-1,-1,-1,0,1};
int main(int c,char**v){int seed=atoi(v[1]);double secs=atof(v[2]);int WW=atoi(v[3]),HH=atoi(v[4]),NB=atoi(v[5]),MC=atoi(v[6]),NT=atoi(v[7]),NS=atoi(v[8]),MN=atoi(v[9]);mt19937 rng(seed);auto R=[&](int n){return int(rng()%n);};
 auto t0=chrono::steady_clock::now();set<string> seen;long made=0,good=0;const int G=26,O=8;
 while(chrono::duration<double>(chrono::steady_clock::now()-t0).count()<secs){made++;vector<string> g(HH,string(WW,'.'));bool bad=false;
  auto free=[&](int x,int z){for(int dz=-1;dz<=1;dz++)for(int dx=-1;dx<=1;dx++){if(abs(dx)+abs(dz)>1)continue;int a=x+dx,b=z+dz;if(a>=0&&b>=0&&a<WW&&b<HH&&g[b][a]!='.')return false;}return true;};
  vector<P2> land;for(int b=0;b<NB&&!bad;b++){int n=2+R(MC-1);vector<P2> q;int x=R(WW),z=R(HH);if(!free(x,z)){bad=true;break;}q.push_back({x,z});int tries=0;while((int)q.size()<n&&tries++<40){auto [a,e]=q[R(3)?q.size()-1:R(q.size())];int d=R(4);a+=(d==0)-(d==1);e+=(d==2)-(d==3);if(a<0||e<0||a>=WW||e>=HH||find(q.begin(),q.end(),P2{a,e})!=q.end()||!free(a,e))continue;q.push_back({a,e});}
    for(auto&p:q){g[p.second][p.first]='#';land.push_back(p);}}
  if(bad)continue;vector<P2> st;for(int s=0;s<=NS&&!bad;s++){int x,z,t=0;do{x=R(WW);z=R(HH);}while(!free(x,z)&&++t<30);if(t>=30)bad=true;else{g[z][x]=s?'S':'*';st.push_back({x,z});}}
  if(bad)continue;for(int t=0;t<NT;t++){auto p=land[R(land.size())];g[p.second][p.first]='T';}
  auto blankr=[&](int z){return g[z].find_first_not_of('.')==string::npos;};if(blankr(0)||blankr(HH-1))continue;{bool l=0,r=0;for(auto&s:g){l|=s[0]!='.';r|=s[WW-1]!='.';}if(!l||!r)continue;}
  string key;for(auto&s:g)key+=s+"/";if(!seen.insert(key).second)continue;
  // solid pieces
  vector<int> id(G*G,-1);auto I=[&](int x,int z){return (z+O)*G+x+O;};int n=0;vector<int> ex;vector<char> tree(G*G,0),solid(G*G,0);for(int z=0;z<HH;z++)for(int x=0;x<WW;x++)if(g[z][x]!='.'){solid[I(x,z)]=1;if(g[z][x]=='T')tree[I(x,z)]=1;}
  vector<vector<int>> cellsOf;for(int z=0;z<HH;z++)for(int x=0;x<WW;x++)if(solid[I(x,z)]&&!tree[I(x,z)]&&id[I(x,z)]<0){vector<int> q{I(x,z)};id[q[0]]=n;for(size_t i=0;i<q.size();i++)for(int d:{1,-1,G,-G}){int t=q[i]+d;if(solid[t]&&!tree[t]&&id[t]<0){id[t]=n;q.push_back(t);}}cellsOf.push_back(q);n++;}
  int goal=id[I(st[0].first,st[0].second)];if(n>14)continue;
  // links
  struct L{int a,b,p;};vector<L> links;vector<Pose> poses;
  for(int Z=-1;Z<=2*HH-1;Z++)for(int X=-1;X<=2*WW-1;X++)for(int k=0;k<8;k++){bool ox=X&1,oz=Z&1;if(k&1){if(ox!=oz)continue;}else if(k%4==0){if(!ox)continue;}else if(!oz)continue;int vx=VX[k],vz=VZ[k],wide=(k&1)?3:2;auto loc=[&](int x,int z){int ax=2*x-X,az=2*z-Z;return P2{ax*vz-az*vx,ax*vx+az*vz};};
    bool ok=true;vector<int> pane;for(int z=-1;z<=HH&&ok;z++)for(int x=-1;x<=WW;x++){auto [u,w]=loc(x,z);if(w==0&&abs(u)<wide){pane.push_back(I(x,z));if(solid[I(x,z)]&&(tree[I(x,z)]||g[z][x]=='S'||g[z][x]=='*')){ok=false;break;}}}if(!ok)continue;
    vector<int> gold;for(auto&l:land){auto [u,w]=loc(l.first,l.second);if(abs(u)>=wide||w<=0)continue;int gx=l.first-((k&1)?w*vx/2:w*vx),gz=l.second-((k&1)?w*vz/2:w*vz);if(gx<=-O||gz<=-O||gx>=G-O-1||gz>=G-O-1)continue;if(solid[I(gx,gz)]||tree[I(l.first,l.second)])continue;gold.push_back(I(gx,gz));}
    if(gold.empty())continue;int pi=poses.size();poses.push_back({X,Z,k});
    // join
    vector<int> par(n+gold.size());iota(par.begin(),par.end(),0);function<int(int)> f=[&](int a){return par[a]==a?a:par[a]=f(par[a]);};for(size_t i=0;i<gold.size();i++)for(int d:{1,-1,G,-G}){int t=gold[i]+d;if(id[t]>=0&&id[t]!=goal)par[f(n+i)]=f(id[t]);auto it=find(gold.begin(),gold.end(),t);if(it!=gold.end())par[f(n+i)]=f(n+(it-gold.begin()));}
    // the way out is an end, not a bridge
    set<int> toGoal;for(size_t i=0;i<gold.size();i++)for(int d:{1,-1,G,-G})if(id[gold[i]+d]==goal)toGoal.insert(f(n+i));
    auto stands=[&](int a){for(int q:cellsOf[a])if(find(pane.begin(),pane.end(),q)==pane.end())return true;return false;};
    for(int a=0;a<n;a++)for(int b=a+1;b<n;b++){if(!stands(a)||!stands(b))continue;if(b==goal||a==goal){int o=a==goal?b:a;if(toGoal.count(f(o)))links.push_back({o,goal,pi});}else if(f(a)==f(b))links.push_back({a,b,pi});}}
  vector<vector<vector<int>>> E(n,vector<vector<int>>(n));for(auto&l:links){E[l.a][l.b].push_back(l.p);if(l.b!=goal)E[l.b][l.a].push_back(l.p);}
  // try each piece of land as the start
  vector<int> d(n,99);vector<long> ways(n,0);d[goal]=0;ways[goal]=1;deque<int> q{goal};while(!q.empty()){int b=q.front();q.pop_front();for(int a=0;a<n;a++)if(a!=goal&&!E[a][b].empty()){if(d[a]==99){d[a]=d[b]+1;q.push_back(a);}if(d[a]==d[b]+1)ways[a]+=ways[b];}}
  auto type=[&](int p){auto&o=poses[p];bool half=!((o.X&1)&&(o.Z&1));return (o.k&1)*2+half;};
  for(int a=0;a<n;a++){int c0=cellsOf[a][0];char ch=g[c0/G-O][c0%G-O];if(ch=='S'||a==goal||d[a]<MN||d[a]==99||ways[a]!=1)continue;
    // the one way
    vector<int> path{a};while(path.back()!=goal)for(int b=0;b<n;b++)if(!E[path.back()][b].empty()&&d[b]==d[path.back()]-1){path.push_back(b);break;}
    int tight=0;bool half=false,diag=false;string s;double big=0;int pk=-1;vector<vector<int>> ps;for(size_t i=0;i+1<path.size();i++){auto&e=E[path[i]][path[i+1]];ps.push_back(e);tight=max(tight,(int)e.size());bool h=true,g_=true;for(int p:e){int t=type(p);h&=t&1;g_&=t>>1;}half|=h;diag|=g_;}
    if(!half||!diag||tight>4)continue;
    // pieces that lead nowhere, and reached pieces
    int reach=0;{vector<char> r(n,0);r[a]=1;deque<int> q{a};while(!q.empty()){int b=q.front();q.pop_front();reach++;if(b==goal)continue;for(int e=0;e<n;e++)if(!r[e]&&!E[b][e].empty()){r[e]=1;q.push_back(e);}}}
    // first thing to try: how many places of the mirror open anything at all from the start
    int opens=0,branches=0;for(int i=0;i+1<(int)path.size();i++)for(int b=0;b<n;b++)if(b!=path[i+1]&&!E[path[i]][b].empty())branches++;
    const char*way[8]={"S","SE","E","NE","N","NW","W","SW"};for(size_t i=0;i<ps.size();i++){s+=" | ";for(int p:ps[i]){char b[40];sprintf(b,"%g,%g%s ",poses[p].X/2.0,poses[p].Z/2.0,way[poses[p].k]);s+=b;}auto cc=cellsOf[path[i+1]][0];char b[40];sprintf(b,"-> %d,%d",cc%G-O,cc/G-O);s+=b;}
    set<int> turns;int change=0,dg=0,hf=0,lk=-1;for(auto&e:ps){int k=poses[e[0]].k;turns.insert(k);change+=k!=lk&&lk>=0;lk=k;bool h=true;for(int p:e)h&=type(p)&1;hf+=h;dg+=k&1;}
    double back=(c0%G+c0/G-2*O)-(st[0].first+st[0].second);good++;double score=d[a]*2+1.5*turns.size()+0.7*change+0.6*min(dg,2)+0.6*min(hf,2)-tight*0.5-0.5*land.size()-0.3*st.size()+0.25*min(back,6.0)+0.2*branches;string m;for(int z=0;z<HH;z++)m+=g[z]+"/";printf("%.1f d%d tight%d land%d start%d,%d pieces%d reach%d side%d %s%s\n",score,d[a],tight,(int)land.size(),c0%G-O,c0/G-O,n,reach,branches,m.c_str(),s.c_str());}
 }
 fprintf(stderr,"made %ld good %ld\n",made,good);}
