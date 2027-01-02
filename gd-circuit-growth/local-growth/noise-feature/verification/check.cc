// Integer interval certificates. Requires C++20 with signed 128-bit arithmetic.
#include <algorithm>
#include <cassert>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <utility>
using namespace std;
using W=long long;
using Z=__int128;
constexpr W M=1LL<<44;
W checked(Z a){assert(a>=-(Z(1)<<62) && a<=(Z(1)<<62));return W(a);}
struct I {
 W l=0,r=0;
 bool pos()const{return l>0;}
 bool neg()const{return r<0;}
 double dlo()const{return double(l)/M;}
 double dhi()const{return double(r)/M;}
};
I span(Z a,Z b){assert(a<=b);return {checked(a),checked(b)};}
I pt(W x){return span(Z(x)*M,Z(x)*M);}
I frac(W a,W b=1){assert(b>0&&a>=0);Z v=Z(a)*M;return span(v/b,(v+b-1)/b);}
I operator+(I x,I y){return span(Z(x.l)+y.l,Z(x.r)+y.r);}
I operator-(I x){return {-x.r,-x.l};}
I operator-(I x,I y){return x+(-y);}
I operator*(I x,I y){
    Z a=Z(x.l)*y.l,b=Z(x.l)*y.r,c=Z(x.r)*y.l,d=Z(x.r)*y.r;
    return span(min(min(a,b),min(c,d))>>44, (max(max(a,b),max(c,d))+M-1)>>44);
}
I operator*(I x,W a){return a>=0?span(Z(x.l)*a,Z(x.r)*a):- (x*(-a));}
I operator*(W a,I x){return x*a;}
I operator/(I a,I b){assert(b.pos());return a*span(Z(M)*M/b.r,(Z(M)*M+b.l-1)/b.l);}
I sq(I x){return x*x;}
pair<I,I> half(I x){W l=x.l+(x.r-x.l)/2;assert(l>x.l && l<x.r);return {{x.l,l},{l,x.r}};}
#include "tables.hpp"

struct H {  // value and first two partials
    I a,x,h,xx,xh,hh;
};
H operator+(H p,H q){return {p.a+q.a,p.x+q.x,p.h+q.h,p.xx+q.xx,p.xh+q.xh,p.hh+q.hh};}
H operator-(H p,H q){return {p.a-q.a,p.x-q.x,p.h-q.h,p.xx-q.xx,p.xh-q.xh,p.hh-q.hh};}
H operator*(H p,H q){
 return {p.a*q.a,p.x*q.a+p.a*q.x,p.h*q.a+p.a*q.h,
    p.xx*q.a+2*p.x*q.x+p.a*q.xx,p.xh*q.a+p.x*q.h+p.h*q.x+p.a*q.xh,
    p.hh*q.a+2*p.h*q.h+p.a*q.hh};
}
using Apr=I[18][16][50];
long long count1=0;
bool pure_test(const Apr &t,I X,I V,I x,I h,bool large,bool right){
 ++count1;
 auto calc=[&](int j){
   I result[6]{};
   for(int k=0;k<(large||right?3:6);k++){
     I val;
     for(int m=15;m>=0;m--){
       I z;
       for(int p=49;p>=0;p--) z=z*X+t[6*j+k][m][p];
       val=val*V+z;
     }
     result[k]=val;
   }
   return H{result[0],result[1],result[2],result[3],result[4],result[5]};
 };
 H T=calc(2);
 if(T.a.neg())return true;
 H F=calc(0),G=calc(1);
 H K=H{pt(1)}-H{h,I{},pt(1)}*G-F*F-G*G;
 // K is positive by strict nonlinearity.
 I A=2*K.a*T.x-K.x*T.a;
 I D=2*K.a*T.h-K.h*T.a;
 if(right)return ((pt(1)+x*x)*A+x*h*D).neg();
 if(large)return D.neg();
 if(x.r<=frac(68,100).r)return A.pos();
 if(x.l>=frac(76,100).l)return A.neg();
 if(A.neg()||A.pos()||D.neg()||D.pos())return true;
 auto hes=[&](I a,I b,I c,I e,I f,I i){
   return 4*K.a*K.a*i-2*K.a*(a*f+b*e+c*T.a)+3*a*b*T.a;
 };
 I xx=hes(K.x,K.x,K.xx,T.x,T.x,T.xx);
 I xh=hes(K.x,K.h,K.xh,T.x,T.h,T.xh);
 I hh=hes(K.h,K.h,K.hh,T.h,T.h,T.hh);
 return xx.neg()&&(xx*hh-xh*xh).pos();
}
void pure_tree(const Apr &t,I xc,I hc,I x,I v,bool large,bool right){
 I X=x-xc,H=(v-hc)*40;
 if(pure_test(t,X,H,x,v,large,right))return;
 if((x.r-x.l)+(v.r-v.l)<1000000){
    printf("Unresolved pure %.12g %.12g %d %d\n",x.dlo(),v.dlo(),large,right);exit(1);
 }
 if(x.r-x.l>=v.r-v.l&&!right){
   auto [a,b]=half(x);pure_tree(t,xc,hc,a,v,large,right);pure_tree(t,xc,hc,b,v,large,right);
 }else{
   auto [a,b]=half(v);pure_tree(t,xc,hc,x,a,large,right);pure_tree(t,xc,hc,x,b,large,right);
 }
}
void prove_pure(){
 for(int J=0;J<=30;J++){
    I hc=frac(J,20);
    I a=frac(max(0,2*J-1),40),b=frac(min(60,2*J+1),40);
    for(int X=6;X<=18;X++){
       I xc=frac(2*X+1,40);
       Apr local{};
       for(int j=0;j<18;j++)
       for(int m=0;m<16;m++){
          // Translate a polynomial about xc.
          auto &q=local[j][m];
          for(int p=49;p>=0;p--){
              for(int v=49-p;v>0;v--)q[v]=q[v]*xc+q[v-1];
              q[0]=q[0]*xc+pure[J][j][m][p];
          }
       }
       bool right=(X==18);
       I x=span(frac(X,20).l,frac(min(X+1,18),20).r);
       if(b.r>=frac(3,25).l)
         pure_tree(local,xc,hc,x,span(max(a.l,frac(3,25).l),b.r),true,right);
       if(a.l<=frac(3,25).r)
         pure_tree(local,xc,hc,x,span(a.l,min(b.r,frac(3,25).r)),false,right);
       if(X==6){
         // T(0.3,h) negative, all h in this cell.
         I K=frac(3,10)-xc,V=(span(a.l,b.r)-hc)*40,z;
         for(int m=15;m>=0;m--){
             I t;
             for(int p=49;p>=0;p--)t=t*K+local[12][m][p];
             z=z*V+t;
         }
         if(!z.neg()){printf("Left edge at %.3g\n",hc.dlo());exit(1);}
       }
    }
    printf("Cell %d, boxes %lld\n",J,count1);fflush(stdout);
 }
}


struct A {
   I a,delta,cur;
};
A operator+(A p,A q){return {p.a+q.a,p.delta+q.delta,p.cur+q.cur};}
A operator-(A p,A q){return {p.a-q.a,p.delta-q.delta,p.cur-q.cur};}
A operator*(A p,A q){return {p.a*q.a,p.a*q.delta+p.delta*q.cur,p.cur*q.cur};}
A cn(I a){return {a,I{},a};}
A cn(W a){return cn(pt(a));}
long long count2=0;
I poly_root(I a,I b,I c){
   // a*T^4 + b*T + c = 0, a and b positive, c nonpositive
   W lo=0, hi=3*M;
   auto test=[&](W t){I x{t,t};return a*sq(sq(x))+b*x+c;};
   assert(test(hi).pos());
   while(lo+1<hi){
       W mid=lo+(hi-lo)/2;
       if(test(mid).l>0)hi=mid;else lo=mid;
   }
   W bound=hi;
   lo=0;
   while(lo+1<hi){
       W mid=lo+(hi-lo)/2;
       if(test(mid).r<0)lo=mid;else hi=mid;
   }
   return {lo,bound};
}
int mixed_test(I v,I x,int mode){
 ++count2;
 auto F=[&](int j){
    I z;
    for(int n=73;n>=1;n--){
        I a;
        for(int k=n;k>=0;k--) a=a*v+mix[j][n][k];
        z=z*(x*5)+a;
    }
    I c=mix[j][0][0];
    return A{c,z,c+x*z};
 };
 A J[3]={F(4),F(7),F(10)};
 if(mode==3)return J[2].cur.neg()?0:1;
 if(J[2].cur.neg())return 0;
 A S{pt(1),-(frac(3,2)*v),pt(1)-frac(3,2)*v*x};
 if(!J[0].cur.pos()||!J[1].cur.pos())return 2;
 // Verify release at the first zero and a lower bound on the polar radius.
 if(!J[2].cur.pos()){
    if(x.l<=frac(1,10).r||x.r>=frac(19,100).l)return 3;
    if(!F(11).cur.neg())return 4;
 }
 I a=3*vs[0],b=15*vs[1],c=19*vs[2];
 if((a*J[0].cur*81+b*J[1].cur*3+c*J[2].cur).l<=0)return 5;
 I t=poly_root(a*J[0].cur,b*J[1].cur,c*J[2].cur);
 I den=a*J[0].cur*(pt(1)+t+t*t+t*t*t)+b*J[1].cur;
 I dt=-(a*J[0].delta+b*J[1].delta+c*J[2].delta)/den;
 A T{pt(1),dt,t};
 A one=cn(1),two=cn(2),hf=cn(frac(1,2));
 A x0{I{},pt(1),x};
 A G=F(0),P=F(1),U=F(2),W3=F(3);
 A K=one-P-x0*G*G-S*P*P;
 if(!K.cur.pos())return 6;
 A Ks=cn(0)-hf*W3-x0*G*U-P*P-S*P*W3;
 A Kx=cn(0)-hf*U-G*P-S*P*U;
 A weights[]={cn(vs[0])*T*T*T*T,cn(vs[1])*T,cn(vs[2])};
 A E=cn(0),Q=cn(0);
 for(int j=0;j<3;j++){
    E=E+weights[j]*(two*K*F(6+3*j)-Ks*J[j]);
    Q=Q+weights[j]*(two*K*F(5+3*j)-Kx*J[j]);
 }
 if(!Q.delta.pos())return 7;
 if(mode==1&&!E.delta.neg())return 8;
 if(mode==2&&!(S.cur*E.delta+frac(3,2)*x*Q.delta).pos())return 9;
 return 0;
}
void mixed_tree(I v,I x,int mode){
 int e=mixed_test(v,x,mode);
 if(!e)return;
 if((x.r-x.l)+(v.r-v.l)<1000000){
    printf("Unresolved mixed v %.12g x %.12g mode %d error %d\n",v.dlo(),x.dlo(),mode,e);exit(1);
 }
 if((x.r-x.l)*5>=v.r-v.l&&mode!=3){
   auto [a,b]=half(x);mixed_tree(v,a,mode);mixed_tree(v,b,mode);
 }else{
   auto [a,b]=half(v);mixed_tree(a,x,mode);mixed_tree(b,x,mode);
 }
}
void prove_mixed(){
 I x=span(0,frac(19,100).r);
 mixed_tree(span(0,M),frac(19,100),3);
 mixed_tree(I{},x,1);
 mixed_tree(pt(1),x,2);
 printf("Mixed boundary: %lld boxes\n",count2);fflush(stdout);
 for(int i=0;i<8;i++){
    mixed_tree(span(M*i/8,M*(i+1)/8),x,0);
    printf("Mixed strip %d, boxes %lld\n",i,count2);fflush(stdout);
 }
}
int main(int argc,char**){
    prove_mixed();
    if(argc==1)prove_pure();
}
