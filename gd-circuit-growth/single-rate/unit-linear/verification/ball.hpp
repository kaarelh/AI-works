#pragma once
#include <cassert>
#include <algorithm>
#include <array>
#include <cmath>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <vector>
#include <limits>

using std::abs;
using std::max;
using std::min;
using std::cout;
using std::cerr;
using std::endl;

using Num=long double;
static_assert(std::numeric_limits<Num>::digits>=64);
inline Num up(Num x){return x+(abs(x)*1e-18L+1e-200L);}
inline Num down(Num x){return x-(abs(x)*1e-18L+1e-200L);}

struct I{
    Num l,h;
    I()=default;
    I(Num x):l(x),h(x){}
    I(Num a,Num b):l(a),h(b){assert(a<=b);}
    I operator-()const{return I(-h,-l);}
    Num mid()const{return (l+h)/2;}
    Num mag()const{return max(abs(l),abs(h));}
};
inline I praw(Num a,Num b){return I(down(a),up(b));}
inline I dec(Num x){return praw(x,x);}
inline I addrad(I a,Num e){return praw(a.l-e,a.h+e);}
inline I operator+(I x,I y){return praw(x.l+y.l,x.h+y.h);}
inline I operator-(I x,I y){return praw(x.l-y.h,x.h-y.l);}
inline I operator*(I x,I y){
    Num a=x.l*y.l,b=x.l*y.h,c=x.h*y.l,d=x.h*y.h;
    return praw(min(min(a,b),min(c,d)),max(max(a,b),max(c,d)));
}
inline I square(I x){return I(x.l<=0 && x.h>=0?0:down(min(x.l*x.l,x.h*x.h)),
        up(max(x.l*x.l,x.h*x.h)));}
inline I inv(I x){assert(x.l>0);return praw(1/x.h,1/x.l);}
inline I operator/(I x,I y){return x*inv(y);}
inline I root(I x){
    assert(x.l>=0);
    Num l=x.l==0?0:down(std::sqrt(x.l));
    Num h=up(std::sqrt(x.h));
    assert((l==0 || up(l*l)<=x.l) && down(h*h)>=x.h);
    return I(l,h);
}
std::ostream& operator<<(std::ostream &f,I x){return f<<x.l<<' '<<x.h;}

// exp(x), |x|<=128, real monotone argument.
I ptExp(Num x){
    assert(abs(x)<=128);
    I y=I(x)/128;
    I a=1;
    for(int k=28;k>=1;--k) a=1+y*a/k;
    a=addrad(a,1e-29L);
    for(int k=0;k<7;++k) a=square(a);
    return a;
}
I ex(I x){return I(ptExp(x.l).l,ptExp(x.h).h);}
I th(I x){return 1-2/(1+ex(2*x));}
const I normalizer=addrad(I(0.398942280401432677939946059934L),1e-20L);
struct Node{I x,w;};
std::vector<Node> mesh(int n,bool half=false){
  std::vector<Node> out;
  for(int i=half?0:-11*n;i<=11*n;++i){
    I x=I(i)/n;
    I w=normalizer*ex(-square(x)/2)/n;
    if(half && i>0) w=w*2;
    out.push_back({x,w});
  }
  return out;
}
int resolution(I sigma){int n=max(3,(int)std::ceil(sigma.h*12));assert((sigma*12).h<=n); return n;}
struct Smooth{I H,D,P;};
Smooth oldFields(I p,I sd){
  I a=0,b=0,c=0;
  for(auto [x,w]:mesh(resolution(sd))){
    I h=th(p+sd*x),d=1-square(h);
    a=a+w*h;b=b+w*d;c=c-w*2*h*d;
  }
  return {addrad(a,1e-16L),addrad(b,1e-16L),addrad(c,1e-16L)};
}
struct Data{I q,t,r,b,c,m;};
Data readForward(std::istream& input){
    Data d;
    for(I* p:{&d.q,&d.t,&d.r,&d.b,&d.c,&d.m}){
        Num x;
        input>>x;
        assert(input);
        *p=addrad(I(x),1e-18L);
    }
    return d;
}
