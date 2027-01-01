#include "finer_rule.h"
// ask FILE: "W H x z k" and H rows for each stage: best moves with each set of stops, and the way
int main(int c,char**v){ifstream f(v[1]);int w,h,k;double x,z;Mode M[4]={{0,0},{1,0},{0,1},{1,1}};const char*na[4]={"whole90","half90","whole45","half45"};int n=0;
  while(f>>w>>h>>x>>z>>k){vector<string> g(h);for(auto&s:g)f>>s;printf("stage %d\n",++n);for(auto&s:g)printf("   %s\n",s.c_str());for(int i=0;i<4;i++){World W(read(w,h,g,x,z,k),M[i]);Out o=solve(W,true);printf("  %-8s best %d try %.0f dead %d stops %d  %s\n",na[i],o.best,o.tries,o.dead,o.poses,show(W,o).c_str());}}}
