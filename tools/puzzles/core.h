// The stones' rule for a search. Cells are in a padded box so that gold can stand outside the stage.
#pragma once
#include <bits/stdc++.h>
using namespace std;
const int P=7,N=22;                       // padding and box side
inline int C(int x,int z){return (z+P)*N+(x+P);}
const int OX[4]={0,1,0,-1},OZ[4]={1,0,-1,0},AX[4]={1,0,-1,0},AZ[4]={0,-1,0,1};
const int ST[4]={1,-1,N,-N};
typedef bitset<N*N> Set;
struct Rule{bool floats=false; char stand='C';};   // floats: real land stops the ice. stand: A waits, B carries, C slides under her
struct Map{int w,h;vector<string> c;int mx,mz,md;};   // mirror: corner index 0..w, 0..h, side 0..3
struct Pose{int x,z,d;};
struct World{
  Map m;Rule r;vector<array<int,2>> land;vector<char> kind;vector<int> thin;int her=-1,ring=-1;int np;
  int id(int x,int z,int d)const{return (z*(m.w+1)+x)*4+d;}
  Pose pose(int k)const{return {k/4%(m.w+1),k/4/(m.w+1),k%4};}
  World(const Map&m_,Rule r_):m(m_),r(r_){np=(m.w+1)*(m.h+1)*4;
    for(int z=0;z<m.h;z++)for(int x=0;x<m.w;x++){char c=m.c[z][x];if(c=='.')continue;land.push_back({x,z});kind.push_back(c);if(c=='@')her=C(x,z);if(c=='*')ring=C(x,z);if(c=='o'||c=='f')thin.push_back(land.size()-1);}}
  bool gone(int i,int mask)const{if(kind[i]!='o')return false;for(size_t k=0;k<thin.size();k++)if(thin[k]==i)return mask>>k&1;return false;}
  bool spent(int i,int mask)const{if(kind[i]!='f')return gone(i,mask);for(size_t k=0;k<thin.size();k++)if(thin[k]==i)return mask>>k&1;return false;}
  int kindAt(int cell)const{for(size_t i=0;i<land.size();i++)if(C(land[i][0],land[i][1])==cell)return kind[i];return 0;}
  int bit(int cell)const{for(size_t k=0;k<thin.size();k++)if(C(land[thin[k]][0],land[thin[k]][1])==cell)return 1<<k;return 0;}
  // real land (any), free real land
  void real(int mask,Set&any,Set&fre)const{any.reset();fre.reset();for(size_t i=0;i<land.size();i++)if(!gone(i,mask)){int c=C(land[i][0],land[i][1]);any[c]=1;if(kind[i]!='T'&&kind[i]!='u')fre[c]=1;}}
  // gold cells that carry her, and where each comes from
  void gold(int k,int mask,const Set&any,Set&g,vector<short>*from=nullptr)const{g.reset();Pose p=pose(k);
    for(size_t i=0;i<land.size();i++){if(spent(i,mask))continue;int ax=2*land[i][0]-(2*p.x-1),az=2*land[i][1]-(2*p.z-1);int a=ax*AX[p.d]+az*AZ[p.d],f=ax*OX[p.d]+az*OZ[p.d];
      if(abs(a)<2&&f>0){int gx=land[i][0]-f*OX[p.d],gz=land[i][1]-f*OZ[p.d];if(gx<=-P||gz<=-P||gx>=N-P-1||gz>=N-P-1)continue;int c=C(gx,gz);if(!any[c]&&kind[i]!='T'&&kind[i]!='n'){g[c]=1;if(from)(*from)[c]=C(land[i][0],land[i][1]);}}}}
  // whether the floating ice can stand there, and go from one place to the next
  bool L(const Set&any,int x,int z)const{return any[C(x,z)];}
  bool edge(const Set&any,int cx,int cz,int d)const{ // free of land on both sides at once
    if(d%2==0)return !(L(any,cx-1,cz-1)&&L(any,cx-1,cz))&&!(L(any,cx,cz-1)&&L(any,cx,cz));
    return !(L(any,cx-1,cz-1)&&L(any,cx,cz-1))&&!(L(any,cx-1,cz)&&L(any,cx,cz));}
  void next(const Set&any,int k,vector<int>&out)const{Pose p=pose(k);out.clear();
    for(int s=0;s<4;s++){int nx=p.x+(s==0)-(s==1),nz=p.z+(s==2)-(s==3);if(nx<0||nz<0||nx>m.w||nz>m.h)continue;
      if(r.floats){if(!edge(any,nx,nz,p.d))continue;
        bool across=(p.d%2==0)==(s>=2);
        if(across){int x0=min(p.x,nx),z0=min(p.z,nz); // the two places that it goes over
          if(p.d%2==0){if(L(any,p.x-1,z0)||L(any,p.x,z0))continue;}else{if(L(any,x0,p.z-1)||L(any,x0,p.z))continue;}}}
      out.push_back(id(nx,nz,p.d));}
    for(int t:{1,3}){int nd=(p.d+t)%4;
      if(r.floats){bool diag=(t==1)==(p.d%2==0); // which two quarters it sweeps
        if(diag?(L(any,p.x,p.z-1)||L(any,p.x-1,p.z)):(L(any,p.x,p.z)||L(any,p.x-1,p.z-1)))continue;}
      out.push_back(id(p.x,p.z,nd));}}
  void flood(const Set&any,int k,vector<char>&seen)const{seen.assign(np,0);if(!r.floats){fill(seen.begin(),seen.end(),1);return;}
    vector<int> q{k},o;seen[k]=1;for(size_t a=0;a<q.size();a++){next(any,q[a],o);for(int n:o)if(!seen[n]){seen[n]=1;q.push_back(n);}}}
};
