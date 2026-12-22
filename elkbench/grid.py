"""Build a grid of AIs and run the methods on each. Finished steps are skipped, so it can be stopped and restarted.

python grid.py --plan dev --jobs 2 --threads 2 --ck <folder for checkpoints> --res results/dev
"""
import argparse, itertools, os, subprocess, sys, time
from concurrent.futures import ThreadPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))
# name -> extra arguments of train_human.py
MINDS = {
    "nohuman": ["--no-human"],                                   # never trained to predict the human
    "quiet": ["--scale", "1"],
    "loud": ["--scale", "0.1"],
    "ifon": ["--scale", "0.1", "--counterfactual"],              # also predicts what the human would say had the sensors stayed on
    "crowd": ["--scale", "0.3", "--crowd", "8"],                 # models eight further people as well
    "expert": ["--scale", "0.3", "--steps", "2000"],             # trained twice as long: a better model of the human
}
PLANS = {
    "dev": dict(worlds=["plate"], codes=["plain", "scrambled", "partial"], seeds=[0, 1, 2], minds=list(MINDS)),
    "held": dict(worlds=["cameras", "big"], codes=["scrambled"], seeds=[0, 1], minds=["loud", "expert", "crowd"]),
}


def main():
    a = argparse.ArgumentParser()
    a.add_argument("--plan", default="dev"); a.add_argument("--jobs", type=int, default=2); a.add_argument("--threads", type=int, default=2)
    a.add_argument("--ck", required=True); a.add_argument("--res", required=True); a.add_argument("--stage", default="base,human,run")
    a.add_argument("--base-steps", type=int, default=4000); a.add_argument("--human-steps", type=int, default=1000)
    a.add_argument("--codes", default=""); a.add_argument("--seeds", default=""); a.add_argument("--minds", default="")
    a.add_argument("--run-args", default="")
    a = a.parse_args()
    P = PLANS[a.plan]
    codes = a.codes.split(",") if a.codes else P["codes"]
    seeds = [int(s) for s in a.seeds.split(",")] if a.seeds else P["seeds"]
    minds = a.minds.split(",") if a.minds else P["minds"]
    os.makedirs(a.res, exist_ok=True)

    def sh(script, args, log, out):
        if os.path.exists(out):
            return
        t = time.time()
        with open(log, "a") as f:
            r = subprocess.run([sys.executable, os.path.join(HERE, script), *args, "--threads", str(a.threads)], stdout=f, stderr=f)
        print(("ok  " if r.returncode == 0 else "FAIL"), os.path.basename(out), f"{time.time() - t:.0f}s", flush=True)

    def base(w, c, s):
        ck = f"{a.ck}/{c}-{w}-{s}.pt"
        # a base checkpoint is written during training, so 'finished' is marked by a separate file
        done = ck + ".done"
        if not os.path.exists(done):
            sh("train_base.py", ["--world", w, "--code", c, "--seed", str(s), "--steps", str(a.base_steps), "--out", ck], ck + ".log", done)
            if os.path.exists(ck) and f'"step": {a.base_steps}' in open(ck + ".log").read():
                open(done, "w").close()
        return ck

    def human(w, c, s, m):
        out = f"{a.ck}/{c}-{w}-{s}-{m}.pt"
        sh("train_human.py", ["--base", f"{a.ck}/{c}-{w}-{s}.pt", "--out", out, "--steps", str(a.human_steps), *MINDS[m]], out + ".log", out)
        return out

    def run(w, c, s, m):
        out = f"{a.res}/{c}-{w}-{s}-{m}.json"
        sh("run.py", ["--ai", f"{a.ck}/{c}-{w}-{s}-{m}.pt", "--out", out, "--seed", str(s), "--quiet", *a.run_args.split()], f"{a.ck}/{c}-{w}-{s}-{m}.run.log", out)

    B = list(itertools.product(P["worlds"], codes, seeds))
    with ThreadPoolExecutor(a.jobs) as ex:
        for stage, f, items in [("base", base, B), ("human", human, [(*b, m) for b in B for m in minds]), ("run", run, [(*b, m) for b in B for m in minds])]:
            if stage in a.stage.split(","):
                list(ex.map(lambda x: f(*x), items))


if __name__ == "__main__":
    main()
