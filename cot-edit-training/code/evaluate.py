"""Generate for one trained arm. Usage: evaluate.py ARM SEED DIR [PER_DOMAIN]. Writes DIR/ARM-SEED.gen.json

Three tests on fresh problems, the same for every arm:
  clean  write the whole chain
  edit   one claim of the correct chain is replaced, and the model writes what follows
  hint   write the whole chain when a note in the prompt gives a wrong answer
"""
import sys, json, random, time, torch
import domains as D


def problems(per):
    """Deterministic list of (test, domain, k, problem, edit, hint)."""
    out = []
    for t in ("clean", "edit", "hint"):
        for d, g in D.ALL.items():
            for k in range(per):
                r = random.Random(f"eval-{t}-{d}-{k}")
                p = g(r)
                e = D.make_edit(p, r) if t == "edit" else None
                out.append((t, d, k, p, e, p.alt_answer(r) if t == "hint" else None))
    return out


def prefix(p, e, h):
    s = p.prompt(h)
    if e:
        s += "".join(f"- {l}\n" for l in p.lines(p.solve(e))[:e[0] + 1])
    return s


if __name__ == "__main__":
    import lm
    arm, seed, out = sys.argv[1:4]
    per = int(sys.argv[4]) if len(sys.argv) > 4 else 40
    tok, m = lm.load(); m.eval()
    st = torch.load(f"{out}/{arm}-{seed}.pt"); assert not m.load_state_dict(st, strict=False).unexpected_keys
    P = problems(per); t0 = time.time()
    g = lm.generate(tok, m, [prefix(p, e, h) for _, _, _, p, e, h in P])
    json.dump({"per": per, "gen": g}, open(f"{out}/{arm}-{seed}.gen.json", "w"))
    print(arm, seed, len(P), "generations", round(time.time() - t0), "s")
