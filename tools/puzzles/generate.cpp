#include "rule.h"
// generate SEED SECONDS W H BANKS MAXBANK TREES STONES RAFTS BUTTONS MINBEST KIND
// KIND f: needs the turned arrow. b: the raft is sent twice or more. r: by the real arrow and by the turned one. k: needs an arrow kept by the mirror and a turned one. a: no raft; a stone misleads (were it land, the stage would need fewer moves)
int main(int c,char**v){mt19937 rng(atoi(v[1]));double secs=atof(v[2]);int WW=atoi(v[3]),HH=atoi(v[4]),nb=atoi(v[5]),mb=atoi(v[6]),nt=atoi(v[7]),ns=atoi(v[8]),nraft=atoi(v[9]),nbt=atoi(v[10]),mn=atoi(v[11]);char kd=v[12][0];
  auto t0=chrono::steady_clock::now();long made=0,good=0,cheat=0;set<string> seen;
  while(chrono::duration<double>(chrono::steady_clock::now()-t0).count()<secs){made++;int w=max(4,WW-int(rng()%3)),h=max(3,HH-int(rng()%3));vector<string> m(h,string(w,'.'));
    vector<Raft> rs;set<pair<int,int>> tr;bool bad=false;
    for(int i=0;i<nraft;i++){int d=rng()%2,n=2+rng()%3;if(d?h<n:w<n){bad=true;break;}int x=rng()%(w-(d?0:n-1)),z=rng()%(h-(d?n-1:0));for(int k=0;k<n;k++)if(!tr.insert({x+(d?0:k),z+(d?k:0)}).second)bad=true;rs.push_back({x,z,d,n,int(rng()%2)?n-1:0});}if(bad)continue;
    vector<array<int,2>> all;vector<vector<int>> own(h,vector<int>(w,-1));for(auto&q:tr)own[q.second][q.first]=99;int B=0;
    for(int b=0;b<nb;b++){int n=1+rng()%mb;vector<array<int,2>> cs;auto fits=[&](int x,int z){if(x<0||z<0||x>=w||z>=h||own[z][x]>=0)return false;for(int e=0;e<4;e++){int X=x+OX[e],Z=z+OZ[e];if(X>=0&&Z>=0&&X<w&&Z<h&&own[Z][X]>=0&&own[Z][X]!=b&&own[Z][X]!=99)return false;}return true;};
      int x=rng()%w,z=rng()%h,t=0;while(!fits(x,z)&&t++<30){x=rng()%w;z=rng()%h;}if(t>=30)continue;own[z][x]=b;cs.push_back({x,z});for(int k=0;k<40&&(int)cs.size()<n;k++){auto [a,d]=cs[rng()%cs.size()];int e=rng()%4;if(fits(a+OX[e],d+OZ[e])){own[d+OZ[e]][a+OX[e]]=b;cs.push_back({a+OX[e],d+OZ[e]});}}
      B++;for(auto&q:cs){m[q[1]][q[0]]='#';all.push_back(q);}}
    // the exit is stone and stands by itself or at a bank; so do other stones
    auto stone=[&](char ch){for(int t=0;t<40;t++){int x=rng()%w,z=rng()%h;if(own[z][x]<0){own[z][x]=98;m[z][x]=ch;return true;}}return false;};if(!stone('*'))continue;for(int i=0;i<ns;i++)stone('S');
    if((int)all.size()<nt+nbt+1)continue;shuffle(all.begin(),all.end(),rng);int a=0;auto put=[&](char ch){m[all[a][1]][all[a][0]]=ch;a++;};put('@');for(int i=0;i<nbt;i++){int d=rs[rng()%rs.size()].d;put(d?(rng()%2?'^':'v'):(rng()%2?'<':'>'));}for(int k=0;k<nt;k++)put('T');
    // no raft may run through the door
    string key;for(auto&s:m)key+=s+"/";for(auto&r:rs)key+=to_string(r.x)+","+to_string(r.z)+","+to_string(r.d)+","+to_string(r.n)+","+to_string(r.pos)+" ";if(!seen.insert(key).second)continue;
    Map M{w,h,m,int(rng()%(w+1)),int(rng()%(h+1)),int(rng()%4),rs};auto best=[&](How q){return solve(World(M,q),false).best;};if(kd=='a'){ // a stone that misleads
      How q;int b0=best(q);if(b0<mn)continue;auto with=[&](char from,char to){Map t=M;for(auto&r:t.c)for(auto&e:r)if(e==from)e=to;return solve(World(t,How()),false).best;};
      int asland=with('S','#'),none=with('S','.');if(asland<0||asland>=b0||none==b0)continue;q.stand='C';if(best(q)!=b0)continue;World W(M,How());Out A=solve(W,true);good++;
      printf("%d %d %d %d %d best%d land%d none%d dead%d try%.1f n%d %s ;; %s\n",w,h,M.mx,M.mz,M.md,b0,asland,none,A.states?100*A.dead/A.states:0,A.tries,(int)all.size(),key.c_str(),show(W,A).c_str());fflush(stdout);continue;}
    How q;q.moves=false;if(best(q)>=0)continue;
    q=How();Out o=solve(World(M,q),false);if(o.best<mn)continue;
    q=How();q.flip=false;int nf=best(q);if(nf>=0)continue;
    if(kd=='b'&&o.presses+o.gold+o.kept<2)continue;if(kd=='r'&&(!o.presses||!o.gold))continue;
    if(kd=='k'){q=How();q.always=true;if(best(q)>=0)continue;}
    How qc;qc.stand='C';int C_=solve(World(M,qc),false).best;if(C_!=o.best){cheat++;continue;}
    World W(M,How());Out A=solve(W,true);if(A.odd)continue;good++;
    printf("%d %d %d %d %d best%d st%d dead%d try%.1f stuck%.2f n%d real%d gold%d kept%d %s ;; %s\n",w,h,M.mx,M.mz,M.md,o.best,A.states,100*A.dead/A.states,A.tries,A.stuck,(int)all.size(),A.presses,A.gold,A.kept,key.c_str(),show(W,A).c_str());fflush(stdout);}
  fprintf(stderr,"%s made %ld good %ld, shorter when gold slides %ld\n",v[12],made,good,cheat);}
