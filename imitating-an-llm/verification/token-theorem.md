# Plain token strings: a full-rank list leaves finitely many candidates

Goes with Theorem 5 of `../note.md` when T takes ordinary strings only. Two reviewing sessions proved it separately; this is my write-up, rechecked step by step. Finite precision is not covered.

**Setting.** S is the finite set of allowed strings. W is R^R or an open box in it, and holds *all* constants, token embeddings included. For each s, F(s; w) is a vector of numbers, real-analytic in w and built from +, ×, ÷, exp, erf and square roots of positive quantities. (Softmax attention, GELU, SiLU, LayerNorm are of this kind. Such functions are definable in an o-minimal structure [known: Wilkie 1999 on Pfaffian functions; van den Dries], so the sets below have dimensions that behave like those of finite unions of manifolds.) For a list A of strings write Φ_A(w) for all answers on A, ρ(A) for the largest rank of its derivative, and ρ = ρ(S).

**Theorem.** There is a null set of weights such that for every w* outside it and every list A, also one chosen step by step from the answers:
1. If ρ(A) = ρ, the weights that reproduce T's answers on A give only finitely many different functions on S.
2. A list with ρ(A) = ρ and at most ρ strings exists, and can be found without asking T.
3. From such a list, with exact answers and ε = 0, step 5 of the protocol (ask where two survivors disagree) ends after finitely many questions, with a copy that equals T on all of S.
4. If ρ(A) < ρ, there are weights as near to w* as one likes that give the same answers on A and another function on S. So no method can do with less.

**Proof.** 
*1.* Let B be the set of w at which Φ_A has rank below ρ. Cut B into finitely many smooth cells. On each, Φ_A has rank below ρ, so Φ_A(B) has dimension at most ρ − 1. Off B, Φ_A has constant rank ρ, so its fibres have dimension R − ρ. Hence the points off B that Φ_A maps into Φ_A(B) form a set of dimension at most (ρ − 1) + (R − ρ) = R − 1, which is null. B itself is the zero set of analytic functions that don't all vanish, so it is null too.
So for almost every w*, the set Z of weights that reproduce the answers on A lies entirely off B. There Z is a manifold whose tangent space is the kernel of DΦ_A. That kernel contains the kernel of DΦ_S. Both have dimension R − ρ, because the rank of DΦ_S is at least ρ there and never more. So they are equal, all answers on S have zero derivative along Z, and the function on S is constant on each connected piece of Z. A definable set has finitely many connected pieces.
There are finitely many lists A, so one null set serves them all, and the choice of A may depend on answers.
*2.* Pick w at random. With probability 1 every Φ_A has its largest rank there. Add strings one at a time as long as the rank grows. Each addition raises it by at least 1.
*3.* T is never removed, and each challenge removes at least one of the finitely many other functions.
*4.* Near almost every w* both ranks are constant. The fibre of Φ_A through w* has dimension R − ρ(A), and along it Φ_S has rank ρ − ρ(A) > 0. ∎

**What it doesn't give.** How many candidates are left (no useful bound), or anything at a fixed number of digits. "Almost every w*" need not cover trained weights, and it says nothing about a finite grid of settings, which has measure zero. Random strings can't replace the designed list and the challenges in general. Example: one weight w, answer w² on every string but one, and w on that one. Then −w fits everywhere else.
