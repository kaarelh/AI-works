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

struct Point {I n,d,b,pi;};
array<Point,15> points;
void setup(){
    int bin[2][6]={{1,4,6,4,1},{1,5,10,10,5,1}};
    int q=0;
    for(int i=0;i<=4;i++)for(int j=0;j<=5;j++){
        int t=2*i-4,u=2*j-5,n=4*t+3*u;
        if(n>0)points[q++]={I(n),rat(-15*t+16*u,10),
                            rat(64-18*t-17*u,64),rat(bin[0][i]*bin[1][j],256)};
    }
    require(q==15,"sign pairs");
}
struct Field {F A,D,V,P;}; // a', D'/a, w'/(aw), P'/a
Field field(F p,F a,F d,F w){
    F U,V,B,M;
    array<array<F,4>,15> f;
    for(int i=0;i<15;i++){
        auto z=points[i];
        f[i]=moments((p*z.n+d*z.d*5)/109,w);
        U=U+f[i][0]*(z.n*z.pi); V=V+f[i][0]*(z.d*z.pi);
        B=B+f[i][0]*(z.b*z.pi); M=M+f[i][1]*z.pi;
    }
    F e=F(1)-M-w*M*M-(U*U+V*V*5)/109;
    F A=B-a*e, P,D, Vw=a*M*M*2;
    F H=a*(F(1)+w*M*2)/2;
    for(int i=0;i<15;i++){
        auto z=points[i];
        F t=F(z.b)+a*((U*z.n+V*z.d*5)/109);
        F s=t*f[i][1]+H*f[i][2];
        P=P+s*(z.pi*z.n); D=D+s*(z.pi*z.d);
        Vw=Vw+(t*f[i][2]+H*f[i][3])*(z.pi*2);
    }
    return {A,D,Vw,P};
}
struct Knot{int p; array<array<int,2>,3> y;};
std::vector<Knot> nodes;
void read_bounds(){
    std::ifstream in("tube.dat");
    Knot u;
    while(in>>u.p){
        require(nodes.empty()||nodes.back().p<u.p,"knots not increasing");
        for(int i=0;i<3;i++){
            auto& a=u.y[i];require(bool(in>>a[0]>>a[1]),"knot parse");
            require(a[0]>=0 && a[1]>a[0] && (i!=0||a[0]>0) &&
                    (i!=2||a[1]<=1000000000),"knot bounds");
        }
        nodes.push_back(u);
    }
    require(nodes.size()>=2&&nodes.front().p==16&&nodes.back().p==16*120,"domain");
}
struct Cell{
    array<I,3> b={I::raw(0,Q),I::raw(0,Q),I::raw(0,Q)};
    F coord(int i)const{
        I c=b[i].center();
        return F(c).var(i,absbound(b[i]-c));
    }
    Cell half(int j,int s)const{
        Cell c=*this;
        i64 mid=b[j].center().l;
        if(s)c.b[j].l=mid;else c.b[j].h=mid;
        return c;
    }
};
i64 checks=0;
constexpr int den=1000000000;
bool witness(const Knot& l,const Knot& u,const Cell& box,int i,int s,int aplus){
    checks++;
    F t=box.coord(0);
    F p=F(rat(l.p,16))+t*rat(u.p-l.p,16);
    F y[3];I slope;
    for(int j=0;j<3;j++){
        auto g=[&](int side){
            return F(rat(l.y[j][side],den))+t*rat(u.y[j][side]-l.y[j][side],den);
        };
        if(i==j){
            y[j]=g(s);
            slope=rat(16LL*(u.y[j][s]-l.y[j][s]),i64(den)*(u.p-l.p));
        }else if(j==0)y[j]=g(aplus);
        else y[j]=g(0)+(g(1)-g(0))*box.coord(j);
    }
    if(i==2&&l.y[2][s]==0&&u.y[2][s]==0)return true;
    Field g=field(p,y[0],y[1],y[2]);
    F r;
    if(i==0)r=g.A-y[0]*g.P*slope;
    if(i==1)r=g.D-g.P*slope;
    if(i==2)r=slope.mag()==0?g.V:y[2]*g.V-g.P*slope;
    if(i==3)r=g.P;
    I sign=r.rng();
    return s?sign.h<0:sign.l>0;
}
int max_depth=0;
void check(int k, Cell box,int i,int s,int aplus,int dep){
    max_depth=max(dep,max_depth);
    const Knot& l=nodes[k]; const Knot& u=nodes[k+1];
    if(witness(l,u,box,i,s,aplus))return;
    if(dep>=36){
        cerr<<"failed cell p="<<l.p/16.0<<" i="<<i<<" s="<<s<<" endpoint="<<aplus<<"\n";
        for(I a:box.b)cerr<<a.l/double(Q)<<","<<a.h/double(Q)<<" ";
        cerr<<"\n";std::exit(1);
    }
    int idx=0;
    i128 max_weight=0;
    for(int j:{0,1,2}){
        if(j!=0&&i==j)continue;
        i64 w=j==0 ? (u.p-l.p)*5000000LL:
                max(l.y[j][1]-l.y[j][0],u.y[j][1]-u.y[j][0])*(j==1?1LL:6LL);
        i128 weight=i128(w)*(box.b[j].h-box.b[j].l);
        if(weight>max_weight)max_weight=weight,idx=j;
    }
    for(int side:{0,1})check(k,box.half(idx,side),i,s,aplus,dep+1);
}
int main(int argc,char** argv){
    require(argc>=2,"usage checker TABLE");
    read_table(argv[1]);setup();read_bounds();
    for(int k=0;k+1<int(nodes.size());k++){
        for(int i=0;i<=3;i++)for(int s=0;s<(i==3?1:2);s++)
            for(int a=0;a<(i==0?1:2);a++)check(k,Cell{},i,s,a,0);
    }
    cout<<"Finite passage verified in "<<checks<<" cell tests, depth "<<max_depth<<".\n";
}
