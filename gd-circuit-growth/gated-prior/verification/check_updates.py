"""Small deterministic regression for tanh gates and the explicit Walsh kernel.
Requires Python 3.10+ and numpy. Tests algebra, not initialization probabilities.
The tested initial pairs are selected by seed search for the requested gates.
For large R represent R replicas exactly by storing sqrt(R) a and sqrt(R) b,
and one shared value for their identical hidden parameter trajectories.
Thus R>1 runs test the deterministic result, not the iid-pairs claim.
"""
import itertools as it
import json
from math import ceil, log, exp, sqrt
import numpy as np

def find_case(d, support, m, seed=None):
    k = len(support)
    inputs = np.array(list(it.product((-1.,1.),repeat=d)))
    y = inputs[:,support].prod(1)
    x = np.c_[inputs,np.ones(len(y))]
    g2 = d+1
    num = k + int(k % 2 == 0)
    gamma = .5/num
    eta = gamma/8
    pmin = 1/(64*(d+2)*(2*d)**k)
    D = log(4/pmin)
    B = 4/gamma*(D+log(16/gamma))
    U = B+1
    H = (2+2*U)*exp(eta*U)
    m_req = max(16/pmin*log(num/.05),16*g2*U*H/(gamma*pmin))
    desired = np.zeros(d)
    desired[list(support)] = 2
    for seed0 in (range(500000) if seed is None else [seed]):
        rng = np.random.default_rng(seed0)
        raw = rng.choice([0.,2.,-2.],(m//2,d),p=(1-1/d,.5/d,.5/d))
        bias = rng.uniform(-2*(d+2),2*(d+2),m//2)
        same = np.all(raw==desired,axis=1)
        if same.sum()<k: continue
        groups = [2*np.flatnonzero(same & (abs(bias+2*(k-2*i+1))<=.125))+(i%2==0) for i in range(1,k+1)]
        if k%2==0:
            groups += [2*np.flatnonzero(np.all(raw==0,axis=1)&(abs(bias-2)<=.125))]
        if min(len(t) for t in groups)>=m*pmin/4: break
    else: raise RuntimeError('No seed')
    noise = rng.uniform(-1/(8*d),1/(8*d),raw.shape)
    theta0 = np.c_[raw+noise,bias].repeat(2,axis=0)
    signs = np.tile([1.,-1.],m//2)
    h0 = np.tanh(theta0 @ x.T)
    q = np.zeros(m)
    for t in groups: q[t]=1/(len(t)*num)
    Dq = q[q>0]@np.log(q[q>0]*m)
    assert abs(q.sum()-1)<1.e-10 and Dq<=D
    minMargin = np.mean([(signs[t,None]*h0[t]*y).min(0) for t in groups],0).min()
    assert minMargin>=gamma
    log_ordered = sum(log(len(t)/m) for t in groups)
    assert log_ordered>=num*log(pmin/4)
    # Projection sanity check for one sample, with repetitions.
    ker = 2*(h0.T@h0)/m + (x@x.T)*((1-h0**2).T@(1-h0**2))/m**2
    train = [1,1,4]
    u,s,_ = np.linalg.svd(ker[:,train],full_matrices=False)
    basis = u[:,s>1.e-10]
    modes = np.stack([inputs[:,t].prod(1) for t in it.combinations(range(d),k)],axis=0)
    score = ((modes@basis)**2).sum()/len(y)
    assert score<=basis.shape[1]+1.e-10
    # Check analytic gradient of the full-batch loss in one direction.
    # The initial scores vanish, so no hinge is at its kink.
    a0 = np.ones(m)/sqrt(m)
    b0 = signs*a0
    da,db,dt = rng.normal(size=m),rng.normal(size=m),rng.normal(size=theta0.shape)
    def loss(t):
        score = ((a0+t*da)*(b0+t*db)) @ np.tanh((theta0+t*dt)@x.T)
        return np.maximum(1-y*score,0).mean()
    df = (a0*db+b0*da)@h0 + (a0*b0)@((1-h0*h0)*(dt@x.T))
    finite_difference_error = abs((loss(1.e-6)-loss(-1.e-6))/2.e-6+np.mean(y*df))
    assert finite_difference_error<1.e-7
    def run(R,cyclic):
        assert R==1 or (m*R>=m_req and g2*q.max()*U*H/R<=gamma/4)
        # Use a separate accumulator so that motions near float64 precision survive.
        delta = np.zeros_like(theta0)
        a = np.full(m,1/sqrt(m))
        b = signs*a
        A=V=0.
        E=1.
        updates=mistakes=violations=passes=0
        min_qmargin=1.
        while True:
            passes+=1
            last_count=updates
            for i in (range(len(y)) if cyclic else [None]):
                sl=slice(None) if i is None else slice(i,i+1)
                xb,yb=x[sl],y[sl]
                h = np.tanh((theta0+delta)@xb.T)
                margin = yb*((a*b)@h)
                if updates==0: margin[:] = 0. # pair cancellation is exact before any updates
                using = margin<1
                if not using.any(): continue
                frac=using.mean()
                dy = yb*using/len(yb)
                u = h@dy
                delta += (eta/R)*(a*b)[:,None]*(((1-h*h)*dy)@xb)
                # Simultaneous updates of both scalars, evaluated at old state.
                m_next = ((a+signs*b)*(1+eta*signs*u))**2/4
                a,b = a+eta*b*u,b+eta*a*u
                assert np.max(abs((a+signs*b)**2/4-m_next))<1.e-12
                En = .5*(a@a+b@b)
                assert En<=(1+eta**2*frac)*E+2*eta*frac+1.e-11
                E=En
                A+=eta*frac
                V+=eta**2*frac
                violations+=int(using.sum())
                mistakes+=int((margin<=0).sum())
                updates+=1
                assert A<=B and E<=H and E<=(1+2*A)*exp(V)+1.e-10
                assert log(E)>=1.5*gamma*A-2*V-Dq-1.e-10
                if updates%8==1:
                    ht=np.tanh((theta0+delta)@x.T)
                    drift=max(q@abs(ht-h0))
                    assert drift<=g2*q.max()*A*H/R+1.e-11
                    min_qmargin=min(min_qmargin,(y*((q*signs)@ht)).min())
                    assert min_qmargin>=.75*gamma
            if last_count==updates: break
        ht=np.tanh((theta0+delta)@x.T)
        margins=y*((a*b)@ht)
        assert margins.min()>=1.-1.e-10 and np.isclose(violations*(eta if cyclic else eta/len(y)),A)
        return dict(training='cyclic' if cyclic else 'full batch',R=R,updates=updates,
            mistakes=mistakes,violations=violations,passes=passes,energy=E,
            max_hidden_motion=np.linalg.norm(delta,axis=1).max(),
            final_margin=margins.min(),min_checked_Q_margin=min_qmargin)
    return dict(d=d,k=k,support=support,m_base=m,seed=seed0,group_counts=[len(t) for t in groups],
      margin=minMargin,gamma=gamma,derivative_error=finite_difference_error,D_Q=Dq,D=D,log_ordered_mass=log_ordered,log_r_floor=num*log(pmin/4),
      width_sufficient=m_req,online_upper=B/eta,projection_sum=score,projection_rank=basis.shape[1],
      tests=[run(R,cyclic) for cyclic in (True,False) for R in (1,ceil(m_req/m))])

def walsh(d=4):
    bits = np.array(list(it.product((0.,1.),repeat=d)))
    x = bits/sqrt(d)
    theta=(np.pi*sqrt(d)*bits).repeat(2,axis=0)
    m=len(theta)
    a=np.ones(m)/sqrt(m)
    b=a*np.tile([1.,-1.],m//2)
    t=x@theta.T
    h=(np.cos(t)+np.sin(t))/sqrt(2)
    dh=(np.cos(t)-np.sin(t))/sqrt(2)
    grad=np.c_[h*b,h*a,((dh*(a*b))[:,:,None]*x[:,None,:]).reshape(len(x),-1)]
    ker=grad@grad.T
    err=np.abs(ker-np.eye(len(x))*(1+(x@x.T)/(2*m))).max()
    assert err<1.e-11
    return err

if __name__=='__main__':
    print(json.dumps(dict(walsh_error=walsh(),cases=[
        find_case(3,(0,2),512,476),find_case(3,(0,1,2),1024,103846)
    ]),indent=2))
