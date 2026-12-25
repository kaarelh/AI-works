"""Fixed-seed, full-batch runs for the first-phase paper. Reuses one training set."""
import os
os.environ['OPENBLAS_NUM_THREADS'] = '1'
os.environ['OMP_NUM_THREADS'] = '1'
import csv
from math import log, sqrt, comb, sinh, ceil
from pathlib import Path
from concurrent.futures import ProcessPoolExecutor
import numpy as np

here = Path(__file__).resolve().parent


def run(case):
    task, d, seed = case
    D = d+1
    rng = np.random.default_rng(seed)
    eta, m, n, test = 0.25, 192, 32*D, 8192
    def sample(size):
        X = rng.integers(0, 2, (size, D), dtype=np.int8).astype(np.float32) * 2 - 1
        X[:, -1] = 1
        if task == 'Majority':
            z = X[:, :-1].sum(axis=1)
            y = np.sign(z)
            z /= np.float32(sqrt(d))
            c = sqrt(d)*comb(d-1, (d-1)//2)/2**(d-1)
        elif task == 'Parity':
            y = np.prod(X[:, :-1],axis=1)
            z = X[:, 0].copy()
            c = 0.
        else:
            z = X[:, 0].copy()
            a = X[:, 1:D//2].prod(axis=1)
            b = X[:, D//2:-1].prod(axis=1)
            y = z * (1-2*((a < 0) & (b < 0)).astype(np.float32))
            c = 0.5
        X /= np.float32(sqrt(D))
        return X, y, z, c
    X, y, _, c = sample(n)
    Xtest, ytest, z, _ = sample(test)
    a = rng.standard_normal(m).astype(np.float32)
    w = rng.standard_normal((D, m)).astype(np.float32)
    nodes, weights = np.polynomial.hermite.hermgauss(100)
    mu = np.dot(weights,1-np.tanh(nodes*np.sqrt(2))**2)/np.sqrt(np.pi)
    T = ceil(2*sqrt(D)*log(D)/eta)
    records = []
    S = 0.
    for t in range(T+1):
        p = mu*sinh(2*S)/sqrt(D)
        if t % max(1, T//55)==0 or t == T:
            pred = np.tanh(Xtest @ w) @ a / m
            mse = float(np.mean((pred-ytest)**2))
            rmse = float(np.sqrt(np.mean((pred-p*z)**2)))
            measured = float(np.mean(z*pred))
            acc = float(np.mean(ytest*pred>0))
            records.append([task, d, m, n, test, seed, t, eta, p, measured, 1-c*c+(c-p)**2, mse, rmse, acc])
        if t==T:
            break
        S += eta*mu/sqrt(D)*(c-p)
        H = np.tanh(X @ w)
        residual = y-H@a/m
        da = H.T@residual*(eta/n)
        # The readout in this line is the old readout. Update both layers together.
        w += (X.T @ ((1-H*H)*residual[:, None]))*(a*(eta/n))[None, :]
        a += da
    print(task, d, 'steps', T, 'last prediction, measurement', records[-1][10:12], flush=True)
    return records


if __name__=='__main__':
    cases=[('Majority',511,103), ('Majority',127,102), ('Majority',31,101),
           ('Mixed',127,104), ('Parity',127,105)]
    with ProcessPoolExecutor(max_workers=3) as pool:
        rows = list(pool.map(run,cases))
    with (here/'runs.csv').open('w') as out:
        w = csv.writer(out, lineterminator='\n')
        w.writerow('rule d width n ntest seed step eta p observed_linear predicted_mse observed_mse rms_to_curve sign_accuracy'.split())
        for series in rows:
            w.writerows(series)
