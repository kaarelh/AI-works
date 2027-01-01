#include "ball.hpp"
using Row=std::array<I,3>;
using Result=std::array<I,24>;
void update(Result& f,I weight,I E1,I E2,I w,I w2,I v,I H,I D,I hp){
    // E1=e^(2M); E2=e^(2R). Compute tanh(M+R), tanh(M-R).
    I x=E1*E2;
    I A=(x-1)/(x+1);
    I B=(E1-E2)/(E1+E2);
    I F=1-square(A),G=1-square(B),J=-2*A*F;
    I Fe=(F+G)/2,Fo=(F-G)/2;
    I Ha=(A+B)/2,Da=(A-B)/2;
    f[0]=f[0]+weight*square(Da);
    Row j{w2,w*H,w*A},k{w,H,A};
    for (int i=0;i<3;++i){
        f[1+i]=f[1+i]+weight*D*F*j[i];
        f[4+i]=f[4+i]+weight*(hp*(J*j[i]+(i==2?w*square(F):0))+(i==1?D*F:0));
        f[7+i]=f[7+i]+weight*(J*k[i]+(i==2?square(F):0));
    }
    Row e{Fe*w,Fo*H,Fe*Da+Fo*Ha};
    Row o{Fo*w,Fe*H,Fo*Da+Fe*Ha};
    int b=10;
    for(int i=0;i<3;++i)for(int j=i;j<3;++j){
        f[b]=f[b]+weight*(e[i]*e[j]+(b==10?v*square(Fe):0));
        f[6+b]=f[6+b]+weight*(o[i]*o[j]+(b==10?v*square(Fo):0));
        b++;
    }
    f[22]=f[22]+weight*square(Fe);
    f[23]=f[23]+weight*square(Fo);
}
Result compute(Data l,I delta,int i){
  auto [q,t,r,b,c,m]=l;
  assert(q.l>1 && q.h<1.5L && c.h>0 && (c/root(q)).h<1.3L);
  assert(t.l>q.h && t.h<2 && b.l>0 && delta.l>0 && (b/root(delta)).h<.81L && m.l>.57L && b.h<.8L);
  Num rad=up((delta-I(delta.mid())).mag());
  I d=delta.mid(),sd=root(1+r-square(c)/q-d),O=root(t-q);
  assert(sd.h<1 && O.h<1);
  auto X=mesh(40,true),Y=mesh(resolution(sd));
  Result total{};
  long long count=0;
  for(auto [x,wx]:X){
    auto [H,D,P]=oldFields(root(q)*x,O);
    I h=D*b/m,hp=P*b/m,s=root(d+square(h)),a=h/s,v=d/square(s);
    assert(s.h<2 && a.mag()<1 && v.h<1.01L && hp.mag()<2);
    auto Z=mesh(resolution(s));
    std::vector<std::array<I,4>> zs;
    for(auto [z,wz]:Z){
        I w=a*z;
        zs.push_back({w,square(w)+v,ex(2*s*z),wz});
    }
    Result xt{};
    for(auto [y,wy]:Y){
        I Bm=c*x/root(q)+sd*y,E1=ex(2*Bm);
        Result yt{};
        for(auto [w,w2,E2,wz]:zs){
            update(yt,wz,E1,E2,w,w2,v,H,D,hp);
        }
        count+=zs.size();
        for(int k=0;k<24;++k)xt[k]=xt[k]+wy*yt[k];
    }
    for(int k=0;k<24;++k)total[k]=total[k]+wx*xt[k];
  }
  for(int j=0;j<24;++j){
    I z=addrad(total[j],1e-14L);
    // Price derivative in delta. Gram entries use f+ times f-
    if(j==0)z=addrad(z,rad);
    if(j>=10)z=addrad(z,4*rad);
    if(j>=1)z=z/(j>=4 && j<10?m:square(m));
    total[j]=z;
  }
  cout<<"moment grid "<<i<<' '<<count<<" nodes, next delta "<<std::setprecision(12)<<total[0]<<" width "<<total[0].h-total[0].l<<endl;
  return total;
}
int main(){
  std::ifstream input("forward.txt");
  std::ofstream output("moments.txt");
  output<<std::setprecision(25);
  I delta=1;
  for(int l=2;l<=17;++l){
    Data a=readForward(input);
    auto u=compute(a,delta,l);
    output<<delta<<' ';
    for(auto z:u)output<<z<<' ';
    output<<endl;
    delta=u[0];
  }
}
