import NeuralGeneralization.FiniteChaining

/-! A tail bound for truncated finite Rademacher chains. -/

namespace NeuralGeneralization.Agnostic
open SquaredSampling
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 1700000

/-- Probability under the literal uniform law on a finite type. -/
def finiteProbability {Ω : Type*} [Fintype Ω] (E : Ω → Prop) : ℝ := by
  classical
  exact finiteMean fun w => if E w then 1 else 0

theorem finiteProbability_mono {Ω : Type*} [Fintype Ω] {E F : Ω → Prop}
    (h : ∀ w, E w → F w) : finiteProbability E ≤ finiteProbability F := by
  classical
  unfold finiteProbability
  apply finiteMean_mono
  intro w
  by_cases hw : E w
  · simp [hw,h w hw]
  · by_cases hF : F w <;> simp [hw,hF]

theorem finiteProbability_finset_union {Ω I : Type*} [Fintype Ω]
    (s : Finset I) (E : I → Ω → Prop) :
    finiteProbability (fun w => ∃ i ∈ s, E i w) ≤ ∑ i ∈ s, finiteProbability (E i) := by
  classical
  unfold finiteProbability
  rw [← finiteMean_finsetSum]
  apply finiteMean_mono
  intro w
  by_cases hw : ∃ i ∈ s, E i w
  · obtain ⟨i,hi,he⟩ := hw
    rw [if_pos ⟨i,hi,he⟩]
    exact (show (if E i w then (1:ℝ) else 0) = 1 from if_pos he).symm.le.trans
      (Finset.single_le_sum (f := fun j => if E j w then (1:ℝ) else 0)
        (fun j _ => by split_ifs <;> norm_num) hi)
  · rw [if_neg hw]
    exact Finset.sum_nonneg (fun _ _ => by split_ifs <;> norm_num)

/-- Exponential tail for a finite family of literal Rademacher
linear forms, including the finite sign-union cost. -/
theorem finite_rademacher_max_tail {ι : Type*} [Fintype ι] [Nonempty ι]
    (n : ℕ) (a : ι → Fin n → ℝ) (V t u : ℝ) (ht : 0 < t)
    (hV : ∀ j, (∑ i, (a j i)^2) ≤ V) :
    finiteProbability (fun ε : Fin n → Bool =>
      u < envelope (fun j => ∑ i, cubeCoordinateSign (ε i)*a j i)) ≤
      Real.exp (Real.log (2*Fintype.card ι)+t^2*V/2-t*u) := by
  classical
  let X (ε : Fin n → Bool) (j : ι) := ∑ i, cubeCoordinateSign (ε i)*a j i
  let E (ε : Fin n → Bool) : Prop := u < envelope (X ε)
  have hP (ε : Fin n → Bool) :
      (if E ε then (1:ℝ) else 0) ≤ Real.exp (-t*u)*Real.exp (t*envelope (X ε)) := by
    rw [← Real.exp_add]
    by_cases he : E ε
    · rw [if_pos he]
      have hh := mul_le_mul_of_nonneg_left (show u ≤ envelope (X ε) from le_of_lt he) ht.le
      exact Real.one_le_exp (by linarith only [hh])
    · rw [if_neg he]
      exact Real.exp_nonneg _
  have hMax := finiteMean_mono (fun ε : Fin n → Bool => exp_envelope_le_sum (X ε) t)
  rw [finiteMean_sum] at hMax
  have hTerm (j : ι) :
      finiteMean (fun ε : Fin n → Bool => Real.exp (t*X ε j)+Real.exp (-t*X ε j)) ≤
      2*Real.exp (t^2*V/2) := by
    rw [finiteMean_add]
    have hP := finite_rademacher_mgf_le n (a j) t
    have hN := finite_rademacher_mgf_le n (a j) (-t)
    have hm := mul_le_mul_of_nonneg_left (hV j) (sq_nonneg t)
    have he : Real.exp (t^2*(∑ i, (a j i)^2)/2) ≤ Real.exp (t^2*V/2) :=
      Real.exp_le_exp.mpr (by linarith only [hm])
    simp only [neg_sq] at hN
    exact (add_le_add (hP.trans he) (hN.trans he)).trans_eq (by ring)
  have hSum := hMax.trans (Finset.sum_le_sum (fun j _ => hTerm j))
  have hExp := finiteMean_mono hP
  rw [finiteMean_mul] at hExp
  apply hExp.trans
  apply (mul_le_mul_of_nonneg_left hSum (Real.exp_nonneg _)).trans_eq
  have hc : 0 < (2:ℝ)*Fintype.card ι := mul_pos (by norm_num) (Nat.cast_pos.mpr Fintype.card_pos)
  rw [Finset.sum_const,Finset.card_univ,nsmul_eq_mul,sub_eq_add_neg,Real.exp_add,Real.exp_add,Real.exp_log hc]
  ring

/-- The preceding exponential estimate at its optimized threshold. -/
theorem finite_rademacher_max_tail_sqrt {ι : Type*} [Fintype ι] [Nonempty ι]
    (n : ℕ) (a : ι → Fin n → ℝ) {V : ℝ} (hV0 : 0 < V)
    (hV : ∀ j, (∑ i, (a j i)^2) ≤ V) {u : ℝ} (hu : 0 < u) :
    finiteProbability (fun ε : Fin n → Bool =>
      Real.sqrt (2*V*(Real.log (2*Fintype.card ι)+u)) <
      envelope (fun j => ∑ i, cubeCoordinateSign (ε i)*a j i)) ≤ Real.exp (-u) := by
  let b := Real.log (2*Fintype.card ι)+u
  have hC : 1 ≤ (2:ℝ)*Fintype.card ι := by
    have h1 : 1 ≤ (Fintype.card ι:ℝ) := by exact_mod_cast Fintype.card_pos (α := ι)
    linarith only [h1]
  have hb : 0 < b := add_pos_of_nonneg_of_pos (Real.log_nonneg hC) hu
  let t := Real.sqrt (2*b/V)
  have ht : 0 < t := Real.sqrt_pos.2 (by positivity)
  have hT : t^2 = 2*b/V := Real.sq_sqrt (by positivity)
  have hProd : Real.sqrt (2*V*b) = V*t := by
    apply (sq_eq_sq₀ (Real.sqrt_nonneg _) (by positivity)).mp
    rw [Real.sq_sqrt (by positivity),mul_pow,hT]
    field_simp
  change finiteProbability (fun ε : Fin n → Bool => Real.sqrt (2*V*b) <
    envelope (fun j => ∑ i, cubeCoordinateSign (ε i)*a j i)) ≤ _
  rw [hProd]
  apply (finite_rademacher_max_tail n a V t _ ht hV).trans_eq
  congr 1
  have h : t^2*V = 2*b := by rw [hT]; field_simp
  have h' : t*(V*t) = t^2*V := by ring
  rw [h',h]
  unfold b
  ring

/-- Truncated Rademacher chaining with a tail event for every level
and a deterministic approximation error at the final level. -/
theorem finite_rademacher_truncated_chain_tail {U : Type*} [Fintype U] [Nonempty U]
    (n L : ℕ) (a : U → Fin n → ℝ) (π : ℕ → U → U) (V u : ℕ → ℝ)
    (hRoot : ∀ x i, a (π 0 x) i = 0) (B : ℝ)
    (hLast : ∀ ε : Fin n → Bool, ∀ x,
      |∑ i, cubeCoordinateSign (ε i)*(a x i-a (π L x) i)| ≤ B)
    (hV : ∀ k < L, 0 < V k) (hu : ∀ k < L, 0 < u k)
    (hInc : ∀ k < L, ∀ x, (∑ i, (a (π (k+1) x) i-a (π k x) i)^2) ≤ V k) :
    finiteProbability (fun ε : Fin n → Bool =>
      B+(∑ k ∈ Finset.range L, Real.sqrt (2*V k*(Real.log (2*(chainEdges π k).card)+u k))) <
        envelope (fun x => ∑ i, cubeCoordinateSign (ε i)*a x i)) ≤
      ∑ k ∈ Finset.range L, Real.exp (-u k) := by
  classical
  let X (ε : Fin n → Bool) (x : U) := ∑ i, cubeCoordinateSign (ε i)*a x i
  let I (k : ℕ) (e : ChainEdge π k) (i : Fin n) := a e.val.1 i-a e.val.2 i
  let Y (k : ℕ) (ε : Fin n → Bool) := envelope (fun e : ChainEdge π k =>
    ∑ i, cubeCoordinateSign (ε i)*I k e i)
  let C (k : ℕ) := Real.sqrt (2*V k*(Real.log (2*(chainEdges π k).card)+u k))
  have hE (k : ℕ) (hk : k < L) (e : ChainEdge π k) : (∑ i, (I k e i)^2) ≤ V k := by
    obtain ⟨x,_,hx⟩ := Finset.mem_image.mp e.property
    change (π (k+1) x,π k x) = e.val at hx
    simpa only [I,← hx] using hInc k hk x
  have hMax (k : ℕ) (hk : k ∈ Finset.range L) : finiteProbability (fun ε => C k < Y k ε) ≤ Real.exp (-u k) := by
    have hh := Finset.mem_range.mp hk
    simpa only [C,Y,Fintype.card_coe] using finite_rademacher_max_tail_sqrt n (I k)
      (hV k hh) (hE k hh) (hu k hh)
  have hTel (ε : Fin n → Bool) (x : U) :
      X ε x = (X ε x-X ε (π L x))+(∑ k ∈ Finset.range L, (X ε (π (k+1) x)-X ε (π k x))) := by
    rw [Finset.sum_range_sub (fun k => X ε (π k x))]
    have h0 : X ε (π 0 x) = 0 := by simp [X,hRoot]
    rw [h0]
    ring
  have hEvent (ε : Fin n → Bool) (h : B+(∑ k ∈ Finset.range L, C k) < envelope (X ε)) :
      ∃ k ∈ Finset.range L, C k < Y k ε := by
    by_contra! hn
    have hB (x : U) : |X ε x-X ε (π L x)| ≤ B := by
      simpa only [X,mul_sub,Finset.sum_sub_distrib] using hLast ε x
    have hC (k : ℕ) (hk : k ∈ Finset.range L) (x : U) :
        |X ε (π (k+1) x)-X ε (π k x)| ≤ C k := by
      let e : ChainEdge π k := ⟨(π (k+1) x,π k x),Finset.mem_image.mpr ⟨x,Finset.mem_univ _,rfl⟩⟩
      have he := le_envelope_finite (fun e : ChainEdge π k => ∑ i, cubeCoordinateSign (ε i)*I k e i) e
      change _ ≤ Y k ε at he
      exact (by simpa only [X,I,e,mul_sub,Finset.sum_sub_distrib] using he : _ ≤ Y k ε).trans (hn k hk)
    apply (not_le_of_gt h)
    apply envelope_le
    intro x
    rw [hTel]
    exact (abs_add_le _ _).trans (add_le_add (hB x)
      ((Finset.abs_sum_le_sum_abs _ _).trans (Finset.sum_le_sum (fun k hk => hC k hk x))))
  exact (finiteProbability_mono hEvent).trans ((finiteProbability_finset_union _ _).trans
    (Finset.sum_le_sum hMax))


/-- A possibly infinite family can be chained through finite nets.
A finite witness set suffices because each Boolean sign vector
needs at most one witness to the tail event. -/
theorem finite_center_rademacher_chain_tail {U : Type*} [Nonempty U]
    (n L : ℕ) (a : U → Fin n → ℝ) (π : ℕ → U → U) (N : ℕ → Finset U) (V u : ℕ → ℝ)
    (hCenters : ∀ k ≤ L, ∀ x, π k x ∈ N k)
    (hRoot : ∀ x i, a (π 0 x) i = 0) (B : ℝ)
    (hLast : ∀ ε : Fin n → Bool, ∀ x,
      |∑ i, cubeCoordinateSign (ε i)*(a x i-a (π L x) i)| ≤ B)
    (hV : ∀ k < L, 0 < V k) (hu : ∀ k < L, 0 < u k)
    (hInc : ∀ k < L, ∀ x, (∑ i, (a (π (k+1) x) i-a (π k x) i)^2) ≤ V k) :
    finiteProbability (fun ε : Fin n → Bool => ∃ x,
      B+(∑ k ∈ Finset.range L, Real.sqrt (2*V k*(Real.log (2*((N (k+1)).card:ℝ)*(N k).card)+u k))) <
        |∑ i, cubeCoordinateSign (ε i)*a x i|) ≤
      ∑ k ∈ Finset.range L, Real.exp (-u k) := by
  classical
  let C (k : ℕ) := Real.sqrt (2*V k*(Real.log (2*((N (k+1)).card:ℝ)*(N k).card)+u k))
  let X (ε : Fin n → Bool) (x : U) := ∑ i, cubeCoordinateSign (ε i)*a x i
  let E (ε : Fin n → Bool) := ∃ x, B+(∑ k ∈ Finset.range L, C k) < |X ε x|
  let pick (ε : Fin n → Bool) : U :=
    if he : E ε then Classical.choose he else Classical.choice ‹Nonempty U›
  let S : Finset U := (Finset.univ.image pick) ∪ (Finset.range (L+1)).biUnion N
  have hpick (ε : Fin n → Bool) : pick ε ∈ S := Finset.mem_union_left _ (Finset.mem_image.mpr
    ⟨ε,Finset.mem_univ _,rfl⟩)
  letI : Nonempty S := ⟨⟨_,hpick (fun _ => true)⟩⟩
  let p (k : ℕ) (x : S) : S :=
    if hk : k ≤ L then
      ⟨π k x.1,Finset.mem_union_right _ (Finset.mem_biUnion.mpr ⟨k,Finset.mem_range.mpr (by omega),hCenters k hk x.1⟩)⟩
    else x
  have hVal (k : ℕ) (hk : k ≤ L) (x : S) : (p k x).val = π k x.val := by simp [p,hk]
  have hCount (k : ℕ) (hk : k < L) :
      (chainEdges p k).card ≤ (N (k+1)).card*(N k).card := by
    rw [← Finset.card_product]
    refine Finset.card_le_card_of_injOn (fun q : S × S => (q.1.val,q.2.val)) ?_ ?_
    · intro q hq
      change q ∈ chainEdges p k at hq
      simp only [chainEdges,Finset.mem_image,Finset.mem_univ,true_and] at hq
      obtain ⟨x,rfl⟩ := hq
      apply Finset.mem_product.mpr
      change (p (k+1) x).val ∈ N (k+1) ∧ (p k x).val ∈ N k
      rw [hVal (k+1) (by omega),hVal k hk.le]
      exact ⟨hCenters (k+1) (by omega) x.val,hCenters k hk.le x.val⟩
    · intro q r _ _ he
      exact Prod.ext (Subtype.ext (congrArg Prod.fst he)) (Subtype.ext (congrArg Prod.snd he))
  have hC (k : ℕ) (hk : k < L) :
      Real.sqrt (2*V k*(Real.log (2*(chainEdges p k).card)+u k)) ≤ C k := by
    apply Real.sqrt_le_sqrt
    apply mul_le_mul_of_nonneg_left _ (by positivity [hV k hk])
    apply add_le_add _ le_rfl
    apply Real.log_le_log
    · have hn : 0 < (chainEdges p k).card := by
        simpa only [Fintype.card_coe] using (Fintype.card_pos (α := ChainEdge p k))
      positivity
    · rw [mul_assoc, ← Nat.cast_mul]
      exact mul_le_mul_of_nonneg_left (Nat.cast_le.mpr (hCount k hk)) (by norm_num)
  have hTail := finite_rademacher_truncated_chain_tail n L (fun x : S => a x.val) p V u
    (fun x i => by rw [hVal 0 (Nat.zero_le _)]; exact hRoot x.val i) B
    (fun ε x => by rw [hVal L le_rfl]; exact hLast ε x.val) hV hu
    (fun k hk x => by rw [hVal (k+1) (by omega),hVal k hk.le]; exact hInc k hk x.val)
  apply (finiteProbability_mono ?_).trans hTail
  intro ε h
  let x : S := ⟨pick ε,hpick ε⟩
  have hX : B+(∑ k ∈ Finset.range L, C k) < |X ε x.val| := by
    change E ε at h
    change _ < |X ε (pick ε)|
    simp only [pick,dif_pos h]
    exact Classical.choose_spec h
  have hSum := Finset.sum_le_sum (fun k hk => hC k (Finset.mem_range.mp hk))
  exact ((add_le_add (le_refl B) hSum).trans_lt hX).trans_le
    (le_envelope_finite (fun x : S => X ε x.val) x)

end
end NeuralGeneralization.Agnostic
