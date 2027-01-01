#define LIB
#include "solve.cpp"
// generate SEED SECONDS W H FRESH TREES BANKS MAXBANK MINBEST KIND : stages with fresh snow.
// KIND r: its image is needed, and she never has to tread on it. t: she has to do both, in the right order.
int bestOf(const Map&M,char from,char to,char st='A'){Map m=M;for(auto&s:m.c)for(auto&c:s)if(c==from)c=to;return solve(World(m,{false,st}),false).best;}
int main(int c,char**v){mt19937 rng(atoi(v[1]));double secs=atof(v[2]);int WW=atoi(v[3]),HH=atoi(v[4]),nf=atoi(v[5]),trees=atoi(v[6]),nb=atoi(v[7]),mb=atoi(v[8]),mn=atoi(v[9]);char kd=v[10][0];
  auto t0=chrono::steady_clock::now();long made=0,good=0,cheat=0;set<string> seen;
  while(chrono::duration<double>(chrono::steady_clock::now()-t0).count()<secs){made++;
    int w=max(3,WW-int(rng()%3)),h=max(2,HH-int(rng()%3));vector<string> m(h,string(w,'.'));vector<array<int,2>> all;vector<vector<int>> own(h,vector<int>(w,-1));int B=0;
    for(int b=0;b<nb;b++){int n=1+rng()%mb;vector<array<int,2>> cs;auto fits=[&](int x,int z){if(x<0||z<0||x>=w||z>=h||own[z][x]>=0)return false;for(int e=0;e<4;e++){int X=x+OX[e],Z=z+OZ[e];if(X>=0&&Z>=0&&X<w&&Z<h&&own[Z][X]>=0&&own[Z][X]!=b)return false;}return true;};
      int x=rng()%w,z=rng()%h,t=0;while(!fits(x,z)&&t++<30){x=rng()%w;z=rng()%h;}if(t>=30)continue;own[z][x]=b;cs.push_back({x,z});
      for(int k=0;k<40&&(int)cs.size()<n;k++){auto [a,d]=cs[rng()%cs.size()];int e=rng()%4;int X=a+OX[e],Z=d+OZ[e];if(fits(X,Z)){own[Z][X]=b;cs.push_back({X,Z});}}
      B++;for(auto&q:cs){m[q[1]][q[0]]='#';all.push_back(q);}}
    if(B<2||(int)all.size()<nf+trees+2)continue;shuffle(all.begin(),all.end(),rng);int a=0;auto put=[&](char ch){m[all[a][1]][all[a][0]]=ch;a++;};put('@');put('*');for(int k=0;k<nf;k++)put('f');for(int k=0;k<trees;k++)put('T');
    string key;for(auto&s:m)key+=s+"/";if(!seen.insert(key).second)continue;
    Map M{w,h,m,int(rng()%(w+1)),int(rng()%(h+1)),int(rng()%4)};
    int o=solve(World(M,{false,'A'}),false).best;if(o<mn)continue;
    int naive=bestOf(M,'f','#');if(naive>=o)continue;                       // as firm land it seems shorter
    Map N=M;                                                                 // without any image of it: must fail
    int round_=bestOf(M,'f','u');bool tread=round_<0;if(tread!=(kd=='t'))continue; // 'u': image, but no standing
    if(bestOf(M,'f','n')>=0)continue;                                        // 'n': standing, but no image
    int C_=solve(World(M,{false,'C'}),false).best;if(C_!=o){cheat++;continue;}
    Out A=solve(World(M,{false,'A'})),S=solve(World(M,{false,'C'}));if(A.stuck<0.5)continue;good++;
    printf("%d %d %d %d %d best%d plain%d dead%d/%d stuck%.2f/%.2f try%.1f n%d ",w,h,M.mx,M.mz,M.md,o,naive,100*A.dead/A.states,100*S.dead/S.states,A.stuck,S.stuck,A.tries,(int)all.size());printf("%s ",key.c_str());for(auto&s:A.way)printf("%s",s.c_str());puts("");fflush(stdout);}
  fprintf(stderr,"%d x %d fresh %d trees %d %c: made %ld, good %ld, shorter when it slides under her %ld\n",WW,HH,nf,trees,kd,made,good,cheat);}
