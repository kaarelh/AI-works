#include "ball.hpp"
I clip(I x,Num l,Num h){return I(max(x.l,l),min(x.h,h));}
I meet(I x,I y){return clip(x,y.l,y.h);}
I pos(I x){return clip(x,0,1e100L);}
struct Field{I e,g,rho,U,L,E,K,chi;};

I readB(std::istream& input){
    Num a,b;
    input>>a>>b;
    assert(input);
    return addrad(I(a,b),1e-17L);
}
std::vector<Node> boxes(int n,bool half=false){
    std::vector<Node> ans;
    for(int i=half?0:-6*n;i<6*n;++i){
        I m=I(2*i+1)/(2*n), a=I(i)/n,b=I(i+1)/n;
        I x(a.l,b.h);
        I w=normalizer*ex(-square(m)/2)/n;
        I r=normalizer*ex(-square(x)/2)*(1+square(x))/n/n/n/24;
        w=pos(addrad(w,r.h));
        if(half)w=w*2;
        ans.push_back({half?pos(x):x,w});
    }
    return ans;
}
I fac(I a,I b){ // [1-a^2]/[1-a^2 b^2], nonnegative
    I x=clip(square(a),0,1),y=clip(square(b),0,1);
    auto calc=[](I s,I t){return (1-s)/(1-s*t);};
    return clip(I(calc(x.h,y.l).l,calc(x.l,y.h).h),0,1);
}
I sinhb(I a){
    a=clip(a,-1,1);
    auto calc=[](I s){return 2*s/(1+square(s));};
    return clip(I(calc(a.l).l,calc(a.h).h),-1,1);
}
Num expLower(I u){ // lower bound exp(-u)
    I l=1-I(u.h)/64;
    if(l.l<=0)return 0;
    for(int i=0;i<6;++i)l=square(l);
    return l.l;
}
I quotient(I B,I A,I e2){
    auto d=[e2](I b,I a){return (b+a)/(1+e2*b*a);};
    return I(d(B.l,A.l).l,d(B.h,A.h).h);
}
Num point(Field f,I A,I H,I D,I k,I z,I u,I v,I ve,bool first,bool tail){
    auto [e,g,rho,U,L,E,K,chi]=f;
    // u=tanh(M), v=tanh(R), ve=v/e. The odd and even activations.
    I J=pos(ve*fac(u,v)),bar=u*fac(v,u);
    I B=tail?-2*u*ve/(1+square(u*v)):-sinhb(u*v)/e;
    I T=L-U;
    I X=rho*D/chi/k*z+T*square(e)*J;
    I Y=meet(U*(H-bar)+L*bar,L*H+T*(bar-H));
    I V=square(rho/k)+square(e)*E;
    I expf=square(g)*(square(X)/V+square(Y)/K)/2;
    Num ell=expLower(expf);
    if(first){
        I q=J*X/root(V+K);
        return (q*I(ell,1)).l;
    }
    I e2=square(e),a2=square(A),b2=square(B);
    // d-plus and d-minus. Bound their product and sum in two ways.
    I dp=quotient(B,A,e2), dm=quotient(B,-A,e2);
    I sp=root(K+V*square(dp)),sm=root(K+V*square(dm));
    I t=1-square(e2)*a2*b2;
    I Dp=meet(dp*dm,(b2-a2)/t);
    I Ds=meet(dp+dm,2*B*(1-e2*a2)/t);
    I factor=clip((1-e2*b2)/t,0,1);
    // Cancellation-free divided difference, with Cauchy and AM-GM bounds.
    I C=sp*sm+K-V*Dp;
    C=clip(C,max((2*K).l,(-2*V*Dp).l),(2*K+2*V*a2*square(factor)).h);
    I q=(X*C-Y*V*Ds)/(sp*sm*(sp+sm));
    return (q*factor*J*I(ell,1)).l;
}
void calc(int l,Data old,I delta,Field f,int nx,int ny,int nz,int na,int nk){
    bool first=l==2,tail=l==17;
    auto [q,t,r,b,c,m]=old;
    auto [e,g,rho,U,L,E,K,chi]=f;
    assert(e.l>=0 && e.h<=1 && g.h<.81L && g.l>=0 && chi.l>.57L);
    assert(rho.l>.55L && rho.h<1.03L && U.mag()<.91L && L.mag()<.29L);
    assert((L-U).mag()<1.2L && E.l>=0 && E.h<.71L && K.l>.13L && K.h<1.11L);
    I sd=tail?0:root(1+r-square(c)/q-delta),O=tail?0:root(t-q);
    if(first)na=1;
    I maxA=first?1:(tail?I(3)/2:inv(root(1-r+delta)));
    assert(first || (maxA*e).h<.8L);
    auto X=boxes(nx,true),Y=boxes(ny),Z=boxes(nz,true);
    std::vector<I> sums(na*nk);
    std::vector<std::pair<Field,I>> params;
    for(int i=0;i<na;++i){
        I A=pos(I(i,i+1)*maxA/na);
        for(int j=0;j<nk;++j){
            Field p=f;
            p.K=K.l+(I(K.h)-K.l)*I(j,j+1)/nk;
            params.push_back({p,A});
        }
    }
    for(auto [x,wx]:X){
        I p=pos(root(q)*x);
        I H,D;
        if(!tail){
            auto a=oldFields(p.l,O),b=oldFields(p.h,O);
            H=pos(I(a.H.l,b.H.h));
            D=clip(I(b.D.l,a.D.h),0,1);
        }else{
            H=clip(addrad(th(p),1e-6L),0,1);
            D=clip(addrad(1-square(th(p)),2e-6L),0,1);
        }
        I k=root(1+square(g*D/chi));
        std::vector<I> us;
        for(auto [y,wy]:Y){
            I M=tail?p+I(-1,1)*e*(x+std::max(-y.l,y.h))/2:c*x/root(q)+sd*y;
            us.push_back(th(M));
        }
        for(auto [z,wz]:Z){
            I R=e*k*z,v=pos(th(R));
            I ve=tail?k*z*I((1-square(R)/3).l,1):v/e;
            for(int j=0;j<(int)Y.size();++j){
                I w=wx*wz*Y[j].w;
                I u=us[j];
                for(int j=0;j<(int)params.size();++j){
                    auto [pa,A]=params[j];
                    Num y=point(pa,A,H,D,k,z,u,v,ve,first,tail);
                    sums[j]=sums[j]+w*y;
                }
            }
        }
    }
    Num low=1e10;
    cout<<"sign lower bound, layer "<<l<<(tail?"+ ":" ");
    for(auto a:sums){
        low=min(low,a.l);

    }
    cout<<std::setprecision(6)<<low<<endl;
    assert(low>.011L);
}
int main(){
  std::ifstream input("forward.txt"),states("states.txt");

  for(int l=2;l<=17;++l){
    Data s=readForward(input);
    Field f;
    I delta=0;
    if(l<17){
        delta=readB(states);
        if(l==2)delta=1;
        I e=l==2?I(1):root(delta),g=s.b/e;
        f={e,g,readB(states),readB(states),readB(states),readB(states),readB(states),s.m};
    }else{
        s.q=I(1.4636L,1.4641L);
        f={I(0,.00251L),I(0,.201L),I(.9799L,1.0201L),I(.3899L,.9001L),I(-.2801L,-.1099L),I(0,.7001L),I(.1799L,1.1001L),I(.6299L,.6341L)};
    }
    if(l==2) calc(l,s,delta,f,6,2,6,1,1);
    else if(l==3) calc(l,s,delta,f,10,4,10,8,2);
    else if(l<17) calc(l,s,delta,f,8,2,8,6,2);
    else calc(l,s,delta,f,16,1,16,12,16);
  }
}
