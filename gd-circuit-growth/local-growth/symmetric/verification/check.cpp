// Certified calculation on the finite part of the trajectory.
// Integer intervals use endpoints in units of 2^-40.
#include <algorithm>
#include <array>
#include <cstdint>
#include <cstdlib>
#include <fstream>
#include <iostream>
#include <limits>
#include <vector>
using std::array;
using std::cerr;
using std::cout;
using std::min;
using std::max;
using i64 = std::int64_t;
using i128 = __int128_t;
constexpr i64 Q = i64(1)<<40;
void require(bool ok,const char* reason){
    if(!ok){cerr<<"Error "<<reason<<"\n";std::exit(1);}
}
i64 narrow(i128 x){
    require(x>=-i128(std::numeric_limits<i64>::max())
            && x<=i128(std::numeric_limits<i64>::max()),"integer overflow");
    return i64(x);
}
i64 down(i128 x,i64 n){
    require(n>0,"invalid denominator");
    return narrow(x>=0 ? x/n : -((-x+n-1)/n));
}
struct I {
    i64 l=0,h=0;
    I()=default;
    I(int a):l(narrow(i128(a)*Q)),h(l){}
    static I raw(i64 a,i64 b){
        require(a<=b && a!=std::numeric_limits<i64>::min(),"invalid interval");
        I v; v.l=a; v.h=b; return v;
    }
    i64 mag()const{return max(h,-l);}
    I center()const{i64 m=narrow((i128(l)+h)/2);return raw(m,m);}
};
I rat(i64 a,i64 b=1){return I::raw(down(i128(a)*Q,b),-down(-i128(a)*Q,b));}
I operator-(I a){return I::raw(-a.h,-a.l);}
I operator+(I a,I b){return I::raw(narrow(i128(a.l)+b.l),narrow(i128(a.h)+b.h));}
I operator-(I a,I b){return a+(-b);}
I operator*(I a,I b){
    i128 x=i128(a.l)*b.l,y=i128(a.l)*b.h,z=i128(a.h)*b.l,t=i128(a.h)*b.h;
    return I::raw(down(min(min(x,y),min(z,t)),Q),-down(-max(max(x,y),max(z,t)),Q));
}
I operator/(I a,int n){return I::raw(down(a.l,n),-down(-i128(a.h),n));}
I times(I a,int n){return I::raw(narrow(i128(a.l)*n),narrow(i128(a.h)*n));}
I operator*(I a,int n){return a*I(n);}
I sym(I a){return I::raw(-a.mag(),a.mag());}
I absbound(I a){return I::raw(a.mag(),a.mag());}
I clip(I a,I b){return I::raw(max(a.l,b.l),min(a.h,b.h));}

// Affine forms c+sum_i b_i t_i with common |t_i|<=1 and interval coefficients.
struct F {
    I c;
    array<I,3>b{};
    F()=default;
    F(int x):c(x){}
    F(I x):c(x){}
    I dev()const{
        i64 m=narrow(i128(b[0].mag())+b[1].mag()+b[2].mag());
        return I::raw(-m,m);
    }
    I rng()const{return c+dev();}
    F var(int i,I radius)const{F v=*this;v.b[i]=radius;return v;}
};
F operator+(F a,F b){F s(a.c+b.c);for(int j=0;j<3;j++)s.b[j]=a.b[j]+b.b[j];return s;}
F operator-(F a){F s(-a.c);for(int j=0;j<3;j++)s.b[j]=-a.b[j];return s;}
F operator-(F a,F b){return a+(-b);}
F operator*(F a,F b){
    F s(a.c*b.c+a.dev()*b.dev());
    for(int j=0;j<3;j++)s.b[j]=a.c*b.b[j]+b.c*a.b[j];
    return s;
}
F operator*(F a,I b){F s(a.c*b);for(int j=0;j<3;j++)s.b[j]=a.b[j]*b;return s;}
F operator*(F a,int b){return a*I(b);}
F operator/(F a,int b){F s(a.c/b);for(int j=0;j<3;j++)s.b[j]=a.b[j]/b;return s;}

using Moment=array<I,12>;
std::vector<Moment> table[129];
constexpr int C[]={3,2,3,5,13,43,169,787,4196,25172,167811,1230611,9844884,85322325};
void read_table(const char* path){
    std::ifstream in(path);
    for(int j=0;j<=128;j++){
        table[j].resize(32*(j==0 ? 40:10)+1);
        for(int l=0;l<12;l++)for(auto& term:table[j]){
            i64 m=0;
            require(bool(in>>m),"heat table read");
            term[l]=I::raw(narrow(i128(m)-2),narrow(i128(m)+2));
        }
    }
    i64 unused;require(!(in>>unused),"heat table too long");
}
// M_l(z,w)=E[tanh^(l)(z+sqrt(w)G)]. Taylor shift in w then z.
Moment at(I z,I w){
    bool flip=z.l<0;
    if(flip) z=-z;
    int iw=int((w.l+Q/256)/(Q/128));
    int iz=int((z.l+Q/64)/(Q/32));
    require(w.h==w.l && z.l==z.h && iw>=0 && iw<=128
          && iz>=0 && iz<int(table[iw].size()),"heat table index");
    const auto& H=table[iw][iz];
    I u=(w-rat(iw,128))/2,t=z-rat(iz,32);
    Moment B{},A{};
    for(int i=0;i<12;i++){
        int j=i+2*((11-i)/2);
        I a=H[j]+sym(times(u,C[j+2]))/((j-i)/2+1);
        for(j-=2;j>=i;j-=2)a=H[j]+(u*a)/((j-i)/2+1);
        B[i]=clip(a,sym(I(C[i])));
    }
    for(int i=0;i<=7;i++){
        I a=B[11]+sym(times(t,C[12]))/(12-i);
        for(int j=10;j>=i;j--)a=B[j]+(t*a)/(j-i+1);
        A[i]=flip && i%2==0 ? -a:a;
    }
    return A;
}
// Expand once at the midpoint, keeping all first-order dependencies.
array<F,4> moments(F z,F w){
    I z0=z.c.center(),w0=w.c.center();
    require(w0.l>=0 && w0.h<=Q,"variance midpoint");
    Moment A=at(z0,w0);
    F dz=z-F(z0),dw=(w-F(w0))/2;
    I u=absbound(dz.rng()),v=absbound(dw.rng());
    array<I,8> H{};
    for(int j=2;j<=7;j++)
        H[j]=clip(A[j]+sym(u*C[j+1]+v*C[j+2]),sym(I(C[j])));
    array<F,4> M{};
    for(int j=0;j<4;j++){
        I err=(u*u*absbound(H[j+2])+u*v*absbound(H[j+3])*2+v*v*absbound(H[j+4]))/2;
        M[j]=F(A[j]+sym(err))+dz*A[j+1]+dw*A[j+2];
    }
    return M;
}

struct Terms {F T,Ts,Tw,Q,Qs,Qw;};
Terms field(F s,F w){
    const int B[3]={3,1,-9};
    const int W[3]={10,5,1};
    F T,Ts,Tw,b,bs,bw,M,Ms,Mw;
    for(int i=0;i<3;i++){
        int n=i*2+1;
        I p=rat(W[i],16), y=rat(B[i],4);
        auto h=moments(s*n,w);
        T=T+h[0]*(p*y); Ts=Ts+h[1]*(p*y*n); Tw=Tw+h[2]*(p*y)/2;
        b=b+h[0]*(p*n); bs=bs+h[1]*(p*n*n); bw=bw+h[2]*(p*n)/2;
        M=M+h[1]*p; Ms=Ms+h[2]*(p*n); Mw=Mw+h[3]*p/2;
    }
    F K=F(1)+w*M*2;
    return {T,Ts,Tw,F(1)-M-w*M*M-b*b/5,
            -K*Ms-b*bs*2/5,-K*Mw-M*M-b*bw*2/5};
}

int tests=0,depth=0;
F interval(I bounds,int i){
    I c=bounds.center();
    return F(c).var(i,absbound(bounds-c));
}
I range(I a,I b){return I::raw(a.l,b.h);}
enum Phase {start,top,bottom,entry,main_region,main_top,left,right};
struct Part{
    int s0,s1,v0,v1;
    Phase phase;
    int w0=0,w1=0;
};
int witness(Part t,F x,F y){
    F s=F(rat(t.s0,1000))+x*rat(t.s1-t.s0,1000);
    F v=F(rat(t.v0,1000))+y*rat(t.v1-t.v0,1000);
    F w; F slope;
    bool initial=t.phase<=entry;
    if(initial)w=F(1)-v*s*s;
    else if(t.s1<=500){
        w=v*(F(1)-s*s*2); slope=-s*4;
    }else{
        w=v*(F(rat(t.w0,1000))+x*rat(t.w1-t.w0,1000));
        if(t.s1>t.s0)slope=rat(t.w1-t.w0,t.s1-t.s0);
    }
    auto [T,Ts,Tw,q,qs,qw]=field(s,w);
    if(T.rng().l<=0||q.rng().l<=0)return 1;
    if(initial){
        for(I e:{rat(0),rat(101,100)}){
            F U=q*Ts*2-T*qs*e, V=q*Tw*2-T*qw*e;
            if(t.phase==start){
                if(U.rng().l<=0)return 2;
                if(e.l>0){
                    F J=(q*Ts-T*qs)*U+w*(q*Tw-T*qw)*V*20;
                    if(J.rng().l<=0)return 3;
                }
            }
            if(t.phase==bottom&&(w*V*10+s*U*v).rng().l<=0)return 4;
            if(t.phase==top&&(w*V*10+s*U*v).rng().h>=0)return 5;
        }
    }
    if(t.phase==start&&t.s1<=350)return 0;
    if(t.phase==top||t.phase==bottom)return 0;
    // Piecewise linear lower wall on the readout.
    F dL=t.s1<=650 ? F(rat(18,10)) : F(t.s1<=1050 ? rat(32,10) : rat(0));
    F L=t.s1<=650 ? (s-F(rat(350,1000)))*dL : (t.s1<=1050 ?
                  F(rat(54,100))+(s-F(rat(65,100)))*dL : F(rat(182,100)));
    // Piecewise upper wall in s.
    F dC=t.s1<=450 || t.s0>=1000 ? F(0) : F(rat(-754,100));
    F cap=t.s0>=1000 ? F(rat(225,100))
                    : F(rat(6397,1000))+(s-F(rat(45,100)))*dC;
    auto S=[&](F a){return Ts*2-a*qs;};
    auto V=[&](F a){return Tw*2-a*qw;};
    auto face=[&](F a,F u,F v,bool high){
        F D=T-a*q;
        F Y=D-(u*S(a)/10+w*v*V(a)*2)*a;
        return high ? D.rng().h<0 && Y.rng().h<0
                    : D.rng().l>0 && Y.rng().l>0;
    };
    if(t.phase==main_region||t.phase==start){
        if(!face(L,dL,0,false))return 6;
        if(t.phase==start)return 0;
        if(!face(cap,dC,0,true))return 7;
        if((q*Tw*2-T*qw).rng().h>=0)return 8;
    }
    if(t.phase==main_top){
        for(F A:{L,cap})if((w*V(A)*20-slope*S(A)).rng().h>=0)return 9;
        return 0;
    }
    if(t.phase==right){
        for(F A:{L,cap})if(S(A).rng().h>=0)return 10;
        return 0;
    }
    // Upper wall in w.
    int cuts[]={0,5194,10000};
    for(int j=0;j<2;j++){
        if(w.rng().h<rat(cuts[j],10000).l||w.rng().l>rat(cuts[j+1],10000).h)continue;
        F A=j==1?F(rat(38,10)):F(rat(6397,1000))-w*5;
        if(t.phase==entry){
            if((A*q-T*rat(101,100)).rng().l<=0)return 11;
        }
        if(t.phase==left && (S(A).rng().l<=0||S(0).rng().l<=0))return 12;
        if(t.phase==main_region && A.rng().l<=cap.rng().h &&
                !face(A,0,j==0?F(-5):F(0),true))return 13;
    }
    return 0;
}
void verify(Part t,I a=I::raw(0,Q),I b=I::raw(0,Q),int dep=0){
    tests++;depth=max(depth,dep);
    F x=interval(a,0),y=interval(b,1);
    int error=witness(t,x,y);
    if(!error)return;
    if(dep>=38){
        cerr<<"Failure "<<int(t.phase)<<" condition "<<error
            <<" at s0="<<t.s0<<" s1="<<t.s1
            <<" x="<<x.c.l/double(Q)<<" y="<<y.c.l/double(Q)<<"\n";
        std::exit(1);
    }
    if((a.h-a.l)*4*(t.s1-t.s0)>((t.phase<=entry)?(b.h-b.l)*(t.v1-t.v0)/25:
                                                       (b.h-b.l)*(t.v1-t.v0))){
        i64 mid=a.center().l;
        verify(t,I::raw(a.l,mid),b,dep+1);
        verify(t,I::raw(mid,a.h),b,dep+1);
    }else{
        i64 mid=b.center().l;
        verify(t,a,I::raw(b.l,mid),dep+1);
        verify(t,a,I::raw(mid,b.h),dep+1);
    }
}
int main(int argc,char** argv){
    require(argc==2,"usage checker TABLE");
    read_table(argv[1]);
    verify({25,350,2000,5700,start});
    verify({350,400,2000,5700,start});
    verify({25,400,2000,2000,top});
    verify({25,400,5700,5700,bottom});
    verify({400,400,2000,5700,entry});
    verify({400,400,0,1000,left});
    verify({1100,1100,0,1000,right,20,20});
    const int S[]={400,450,500,550,600,650,700,750,800,850,900,1000,1050,1100};
    const int W[]={680,595,500,430,350,270,200,140,100,70,50,30,25,20};
    for(int j=0;j<13;j++){
        verify({S[j],S[j+1],0,1000,main_region,W[j],W[j+1]});
        verify({S[j],S[j+1],1000,1000,main_top,W[j],W[j+1]});
    }
    cout<<"Verified all inequalities for 1/40 <= s <= 11/10 in "<<tests
        <<" cell tests, depth "<<depth<<".\n";
}
