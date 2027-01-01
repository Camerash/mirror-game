#include "finer_rule.h"
// How many random stages can be solved, and in how many moves, with each set of stops. The same stages for all four.
int main(int c,char**v){int seed=atoi(v[1]),T=atoi(v[2]),WW=atoi(v[3]),HH=atoi(v[4]),nb=atoi(v[5]),mb=atoi(v[6]),ns=c>7?atoi(v[7]):0;mt19937 rng(seed);Mode M[4]={{0,0},{1,0},{0,1},{1,1}};long ok[4]={},mv[4]={},hist[4][9]={},only[4]={};int n=0;
  while(n<T){vector<string> g(HH,string(WW,'.'));vector<pair<int,int>> cells;for(int b=0;b<nb;b++){int x=rng()%WW,z=rng()%HH,l=1+rng()%mb,d=rng()%2;for(int i=0;i<l;i++){int a=x+(d?0:i),e=z+(d?i:0);if(a<WW&&e<HH&&g[e][a]=='.'){g[e][a]='#';cells.push_back({a,e});}}}
    if(cells.size()<3)continue;shuffle(cells.begin(),cells.end(),rng);g[cells[0].second][cells[0].first]='@';g[cells[1].second][cells[1].first]=ns?'*':'O';for(int i=2;i<ns+2&&i+1<(int)cells.size();i++)g[cells[i].second][cells[i].first]='S';Map m=read(WW,HH,g,-0.5,-0.5,0);
    {World w(m,{0,0});vector<int> q;w.comp(0,w.her,q);if(find(q.begin(),q.end(),w.exit_)!=q.end())continue;}
    n++;int b[4];for(int i=0;i<4;i++){World w(m,M[i]);b[i]=solve(w,false).best;if(b[i]>=0){ok[i]++;mv[i]+=b[i];hist[i][min(b[i],8)]++;}}
    for(int i=1;i<4;i++)only[i]+=b[0]<0&&b[i]>=0;}
  const char*na[4]={"whole steps, 90","half steps, 90","whole steps, 45","half steps, 45"};for(int i=0;i<4;i++){printf("%-16s solvable %5.1f%%  mean moves %.2f  new %5.1f%%  by moves",na[i],100.0*ok[i]/n,ok[i]?double(mv[i])/ok[i]:0,100.0*only[i]/n);for(int k=1;k<9;k++)printf(" %ld",hist[i][k]);puts("");}}
