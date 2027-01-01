#include "rule.h"
// check FILE: the fewest moves of each stage, and what they would be without one thing (see README.md)
int main(int c,char**v){ifstream f(v[1]);int w,h,x,z,d,n;while(f>>w>>h>>x>>z>>d>>n){Map m{w,h,{},x,z,d,{}};for(int i=0;i<n;i++){Raft r;f>>r.x>>r.z>>r.d>>r.n>>r.pos;m.r.push_back(r);}m.c.resize(h);for(auto&r:m.c)f>>r;
  auto b=[&](How q){return solve(World(m,q),false).best;};How q;World W(m,q);Out A=solve(W,true);printf("%d ",A.best);q.stand='C';printf("C%d ",b(q));q=How();q.realpress=false;printf("noreal%d ",b(q));q=How();q.always=true;printf("always%d ",b(q));q=How();q.flip=false;printf("noflip%d ",b(q));q=How();q.moves=false;printf("still%d ",b(q));
  Map t=m;for(auto&r:t.c)for(auto&e:r)if(e=='T')e='#';printf("notree%d ",solve(World(t,How()),false).best);
  // land that can go away without a change
  string idle;for(int Z=0;Z<h;Z++)for(int X=0;X<w;X++){char k=m.c[Z][X];if(k!='#'&&k!='S'&&k!='T')continue;t=m;t.c[Z][X]='.';if(solve(World(t,How()),false).best==A.best)idle+=to_string(X)+","+to_string(Z)+" ";}
  printf("try%.0f dead%d odd%d idle %s;; %s\n",A.tries,A.states?100*A.dead/A.states:0,A.odd,idle.c_str(),show(W,A).c_str());}}
