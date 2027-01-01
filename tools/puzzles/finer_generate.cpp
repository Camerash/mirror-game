#include "finer_rule.h"
// gen SEED SECONDS W H BANKS MAXBANK TREES STONES MINBEST HALF DIAG : stages that need the finer stops, and are not solvable without each of them
int main(int c,char**v){mt19937 rng(atoi(v[1]));double secs=atof(v[2]);int WW=atoi(v[3]),HH=atoi(v[4]),nb=atoi(v[5]),mb=atoi(v[6]),nt=atoi(v[7]),ns=atoi(v[8]),mn=atoi(v[9]);Mode M{atoi(v[10])>0,atoi(v[11])>0};auto t0=chrono::steady_clock::now();set<string> seen;long made=0;
  while(chrono::duration<double>(chrono::steady_clock::now()-t0).count()<secs){vector<string> g(HH,string(WW,'.'));vector<pair<int,int>> cells;for(int b=0;b<nb;b++){int x=rng()%WW,z=rng()%HH,l=1+rng()%mb,d=rng()%2;for(int i=0;i<l;i++){int a=x+(d?0:i),e=z+(d?i:0);if(a<WW&&e<HH&&g[e][a]=='.'){g[e][a]='#';cells.push_back({a,e});}}}
    if((int)cells.size()<3+nt+ns)continue;shuffle(cells.begin(),cells.end(),rng);int i=0;auto put=[&](char k){g[cells[i].second][cells[i].first]=k;i++;};put('@');put('*');for(int j=0;j<nt;j++)put('T');for(int j=0;j<ns;j++)put('S');
    auto blank=[&](string r){return r.find_first_not_of('.')==string::npos;};if(blank(g[0])||blank(g[HH-1]))continue;bool l=false,r=false;for(auto&s:g){l|=s[0]!='.';r|=s[WW-1]!='.';}if(!l||!r)continue;
    string key;for(auto&s:g)key+=s+"/";if(!seen.insert(key).second)continue;made++;
    Map m=read(WW,HH,g,-0.5,-0.5,0);
    if(solve(World(m,{0,0}),false).best>=0)continue;if(M.half&&M.diag&&(solve(World(m,{1,0}),false).best>=0||solve(World(m,{0,1}),false).best>=0))continue;
    World w(m,M);Out o=solve(w,false);if(o.best<mn)continue;o=solve(w,true);printf("best%d try%.0f dead%d %s ;; %s\n",o.best,o.tries,o.dead,key.c_str(),show(w,o).c_str());fflush(stdout);}
  fprintf(stderr,"made %ld\n",made);}
