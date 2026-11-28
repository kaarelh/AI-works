import NeuralGeneralization.AgnosticGatedParity
import NeuralGeneralization.AgnosticDeepReluEnergy

/-! Exact sparse width enlargement and two-coordinate propagation for the
ReLU memorizer used in the mixture lower bound. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous
open BatchTwoActivation (weightedLayerEnergy weightedLayerEnergy_nonneg
  rescaleReluLayers rescaleReluLayers_energy exists_balancing_factors)
open scoped BigOperators

noncomputable section

set_option maxHeartbeats 1000000

private def rail {N : ℕ} (e : Fin N ≃ Bool ⊕ Fin (N-2)) (i : Fin N) : ℝ :=
  Sum.elim (fun b => if b then 1 else -1) (fun _ => 0) (e i)

private theorem rail_energy {N : ℕ} (e : Fin N ≃ Bool ⊕ Fin (N-2)) :
    (∑ i, rail e i ^ 2) = 2 := by
  unfold rail
  rw [e.sum_comp (fun a => (Sum.elim (fun b => if b then 1 else -1) (fun _ => 0) a : ℝ)^2)]
  simp only [Fintype.sum_sum_type, Sum.elim_inl, Sum.elim_inr, Fintype.sum_bool]
  norm_num

private theorem rail_recovers {N : ℕ} (e : Fin N ≃ Bool ⊕ Fin (N-2)) (t : ℝ) :
    (∑ i, rail e i * relu (rail e i*t)) = t := by
  unfold rail
  rw [e.sum_comp (fun a =>
    (Sum.elim (fun b => if b then 1 else -1) (fun _ => 0) a : ℝ) *
      relu (Sum.elim (fun b => if b then 1 else -1) (fun _ => 0) a*t))]
  simp [Fintype.sum_sum_type, neg_mul]
  unfold relu
  rcases le_total 0 t with h | h
  · rw [max_eq_right h, max_eq_left (by linarith)]
    ring
  · rw [max_eq_left h, max_eq_right (by linarith)]
    ring

private def affineHinges {d N : ℕ} (a : Fin N → Fin (d+1) → ℝ)
    (x : RealInput d) (i : Fin N) : ℝ :=
  relu (∑ j, a i j * augmentedInput x j)

private def hingeOutput {d N : ℕ} (a : Fin N → Fin (d+1) → ℝ) (c : Fin N → ℝ)
    (x : RealInput d) : ℝ := ∑ i, c i * affineHinges a x i

private def signedWeights {d N r : ℕ} (a : Fin N → Fin (d+1) → ℝ) (c : Fin N → ℝ)
    (e : Fin N ≃ Bool ⊕ Fin (N-2)) (s : ℝ) : Weights d N (r+1)
  | .inl (i,j) => a i j
  | .inr (.inl (k,i,j)) => if k = 0 then s*rail e i*c j else rail e i*rail e j
  | .inr (.inr i) => rail e i/s

private theorem signed_weights_first_step {d N r : ℕ} (a : Fin N → Fin (d+1) → ℝ)
    (c : Fin N → ℝ) (e : Fin N ≃ Bool ⊕ Fin (N-2)) {s : ℝ} (hs : 0 < s)
    (x : RealInput d) :
    hiddenStep relu (signedWeights (r := r) a c e s) (affineHinges a x) 0 =
      fun i => s*relu (rail e i*hingeOutput a c x) := by
  funext i
  change relu (∑ j, (s*rail e i*c j)*affineHinges a x j) = s*relu (rail e i*hingeOutput a c x)
  rw [← relu_mul_of_nonneg hs.le]
  apply congrArg relu
  simp only [hingeOutput, Finset.mul_sum]
  exact Finset.sum_congr rfl (fun j _ => by ring)

private theorem signed_weights_later_step {d N r : ℕ} (a : Fin N → Fin (d+1) → ℝ)
    (c : Fin N → ℝ) (e : Fin N ≃ Bool ⊕ Fin (N-2)) {s : ℝ} (hs : 0 < s)
    (t : ℝ) (k : Fin (r+1)) (hk : k ≠ 0) :
    hiddenStep relu (signedWeights a c e s) (fun i => s*relu (rail e i*t)) k =
      fun i => s*relu (rail e i*t) := by
  funext i
  simp only [hiddenStep, signedWeights, if_neg hk]
  have h : (∑ j, rail e i*rail e j*(s*relu (rail e j*t))) =
      s*(rail e i*(∑ j, rail e j*relu (rail e j*t))) := by
    simp only [Finset.mul_sum]
    exact Finset.sum_congr rfl (fun j _ => by ring)
  rw [h, rail_recovers, relu_mul_of_nonneg hs.le]

private theorem signed_weights_output {d N r : ℕ} (a : Fin N → Fin (d+1) → ℝ)
    (c : Fin N → ℝ) (e : Fin N ≃ Bool ⊕ Fin (N-2)) {s : ℝ} (hs : 0 < s) (x : RealInput d) :
    output relu (signedWeights (r := r) a c e s) x = hingeOutput a c x := by
  let t := hingeOutput a c x
  let h := fun i => s*relu (rail e i*t)
  let w := signedWeights (r := r) a c e s
  have hFold (ks : List (Fin (r+1))) (hk : ∀ k ∈ ks, k ≠ 0) :
      ks.foldl (hiddenStep relu w) h = h := by
    induction ks with
    | nil => rfl
    | cons k ks ih =>
      rw [List.foldl_cons, signed_weights_later_step a c e hs t k (hk k (by simp))]
      exact ih (fun j hj => hk j (by simp [hj]))
  have hLast : BatchTwoContinuous.finalHidden relu w x = h := by
    unfold BatchTwoContinuous.finalHidden
    have hFirst : BatchTwoContinuous.firstHidden relu w x = affineHinges a x := rfl
    rw [hFirst, List.finRange_succ, List.foldl_cons, signed_weights_first_step a c e hs x]
    exact hFold _ (by
      intro k hk
      obtain ⟨j,_,rfl⟩ := List.mem_map.mp hk
      exact Fin.succ_ne_zero j)
  unfold output
  rw [hLast]
  change (∑ i, rail e i/s*(s*relu (rail e i*t))) = t
  calc
    _ = ∑ i, rail e i*relu (rail e i*t) := by
      apply Finset.sum_congr rfl
      intro i _
      rw [← mul_assoc, div_mul_cancel₀ _ hs.ne']
    _ = t := rail_recovers e t

private theorem signed_weights_energy {d N r : ℕ} (hN : 0 < N)
    (a : Fin N → Fin (d+1) → ℝ) (c : Fin N → ℝ)
    (e : Fin N ≃ Bool ⊕ Fin (N-2)) :
    let s := Real.sqrt ((N:ℝ)/2)
    let w := signedWeights (r := r) a c e s
    weightedLayerEnergy w (.inr true) = (d:ℝ)/N*(∑ i,∑ j, (a i j)^2) ∧
    weightedLayerEnergy w (.inl 0) = (N:ℝ)*(∑ j, (c j)^2) ∧
    (∀ k : Fin (r+1), k ≠ 0 → weightedLayerEnergy w (.inl k) = 4) ∧
    weightedLayerEnergy w (.inr false) = 4 := by
  intro s w
  have hN' : 0 < (N:ℝ) := by exact_mod_cast hN
  have hs : 0 < s := Real.sqrt_pos.2 (by positivity)
  have hs2 : s^2 = (N:ℝ)/2 := Real.sq_sqrt (by positivity)
  refine ⟨rfl, ?_, ?_, ?_⟩
  · change (∑ i, ∑ j, (s*rail e i*c j)^2) = _
    simp only [mul_pow, ← Finset.mul_sum, ← Finset.sum_mul]
    rw [rail_energy, hs2]
    ring
  · intro k hk
    change (∑ i, ∑ j, (if k = 0 then s*rail e i*c j else rail e i*rail e j)^2) = 4
    simp only [if_neg hk, mul_pow, ← Finset.mul_sum]
    rw [rail_energy, ← Finset.sum_mul, rail_energy]
    norm_num
  · change (N:ℝ)*(∑ i, (rail e i/s)^2) = _
    rw [show (∑ i, (rail e i/s)^2) = (∑ i, rail e i^2)/s^2 by simp [div_pow, Finset.sum_div],
      rail_energy, hs2]
    field_simp
    ring

section Embedding

variable {I P : Type*} [Fintype I] [Fintype P] {N d : ℕ}

private def leftSlots (e : Fin N ≃ I ⊕ P) : Finset (Fin N) :=
  Finset.univ.image (fun i : I => e.symm (.inl i))

omit [Fintype P] in
private theorem leftSlots_card (e : Fin N ≃ I ⊕ P) :
    (leftSlots e).card = Fintype.card I := by
  rw [leftSlots, Finset.card_image_of_injective, Finset.card_univ]
  exact e.symm.injective.comp Sum.inl_injective

omit [Fintype P] in
private theorem outside_leftSlots (e : Fin N ≃ I ⊕ P) {i : Fin N}
    (h : i ∉ leftSlots e) : ∃ j : P, e i = .inr j := by
  cases hi : e i with
  | inl j =>
    exfalso
    exact h (Finset.mem_image.mpr ⟨j, Finset.mem_univ j, by rw [← hi, e.symm_apply_apply]⟩)
  | inr j => exact ⟨j, rfl⟩

private def embedRows (e : Fin N ≃ I ⊕ P) (s : ℝ) (a : I → Fin (d+1) → ℝ)
    (i : Fin N) (j : Fin (d+1)) : ℝ :=
  Sum.elim (fun u => s*a u j) (fun _ => 0) (e i)

private def embedReadout (e : Fin N ≃ I ⊕ P) (s : ℝ) (c : I → ℝ) (i : Fin N) : ℝ :=
  Sum.elim (fun u => c u/s) (fun _ => 0) (e i)

private theorem embed_hinges_output (e : Fin N ≃ I ⊕ P) {s : ℝ} (hs : 0 < s)
    (a : I → Fin (d+1) → ℝ) (c : I → ℝ) (x : RealInput d) :
    hingeOutput (embedRows e s a) (embedReadout e s c) x =
      ∑ i, c i*relu (∑ j, a i j*augmentedInput x j) := by
  unfold hingeOutput affineHinges embedRows embedReadout
  rw [e.sum_comp (fun k => Sum.elim (fun u => c u/s) (fun _ => 0) k *
    relu (∑ j, Sum.elim (fun u => s*a u j) (fun _ => 0) k*augmentedInput x j))]
  simp only [Fintype.sum_sum_type, Sum.elim_inl, Sum.elim_inr, zero_mul, Finset.sum_const_zero, add_zero]
  apply Finset.sum_congr rfl
  intro i _
  simp only [mul_assoc, ← Finset.mul_sum, relu_mul_of_nonneg hs.le]
  rw [← mul_assoc, div_mul_cancel₀ _ hs.ne']

private theorem embed_rows_energy (e : Fin N ≃ I ⊕ P) (s : ℝ)
    (a : I → Fin (d+1) → ℝ) :
    (∑ i, ∑ j, (embedRows e s a i j)^2) = s^2*∑ i, ∑ j, (a i j)^2 := by
  unfold embedRows
  rw [e.sum_comp (fun k => ∑ j, (Sum.elim (fun u => s*a u j) (fun _ => 0) k)^2)]
  simp [Fintype.sum_sum_type, mul_pow, Finset.mul_sum]

private theorem embed_readout_energy (e : Fin N ≃ I ⊕ P) (s : ℝ) (c : I → ℝ) :
    (∑ i, (embedReadout e s c i)^2) = (∑ i, (c i)^2)/s^2 := by
  unfold embedReadout
  rw [e.sum_comp (fun k => (Sum.elim (fun u => c u/s) (fun _ => 0) k)^2)]
  simp [Fintype.sum_sum_type, div_pow, Finset.sum_div]

end Embedding

/-- The noisy component has Boolean coordinates, zero signal coordinate,
and gate coordinate one. -/
def reluNoisyAtom {D : ℕ} (z : Cube D) : RealInput (D+2) :=
  Fin.cases 0 (Fin.cases 1 (fun i => labelReal (z i)))

/-- Signal atoms have zero nuisance coordinates and gate coordinate minus one. -/
def reluSignalAtom {D : ℕ} (t : ℝ) : RealInput (D+2) :=
  Fin.cases t (Fin.cases (-1) (fun _ => 0))

private def gateRow {D : ℕ} (b : ℝ) (a : Fin D → ℝ) : Fin (D+2+1) → ℝ :=
  Fin.cases (b-2*((D:ℝ)+1)) (Fin.cases 0 (Fin.cases (2*((D:ℝ)+1)) a))

private theorem gate_row_noise {D : ℕ} (b : ℝ) (a : Fin D → ℝ) (z : Cube D) :
    (∑ j, gateRow b a j*augmentedInput (reluNoisyAtom z) j) =
      b+∑ j, a j*labelReal (z j) := by
  simp [gateRow, augmentedInput, reluNoisyAtom, Fin.sum_univ_succ]
  ring

private theorem gate_row_signal {D : ℕ} (b : ℝ) (a : Fin D → ℝ) (t : ℝ) :
    (∑ j, gateRow b a j*augmentedInput (reluSignalAtom t) j) =
      b-4*((D:ℝ)+1) := by
  simp [gateRow, augmentedInput, reluSignalAtom, Fin.sum_univ_succ]
  ring

private theorem gate_row_energy {D : ℕ} (b : ℝ) (a : Fin D → ℝ) :
    (∑ j, (gateRow b a j)^2) =
      (b-2*((D:ℝ)+1))^2+(2*((D:ℝ)+1))^2+∑ j, (a j)^2 := by
  simp [gateRow, Fin.sum_univ_succ]
  ring

/-- Number of first hidden coordinates used by the gated Fourier expansion. -/
def gatedMemorizerWidth (D : ℕ) : ℕ := (D+1)*2^D

private theorem gatedMemorizerWidth_card (D : ℕ) :
    Fintype.card (GatedParityIndex D) = gatedMemorizerWidth D := by
  simp [gatedMemorizerWidth, Fintype.card_finset, mul_comm]

private theorem gated_hinges_at_width {D N : ℕ} (hN : gatedMemorizerWidth D ≤ N)
    (r : Cube D → ℝ) {n : ℝ} (hr : (∑ z, (r z)^2) ≤ n) :
    ∃ (A : Fin N → Fin (D+2+1) → ℝ) (c : Fin N → ℝ) (U : Finset (Fin N)),
      U.card = gatedMemorizerWidth D ∧
      (∀ i ∉ U, (∀ j, A i j = 0) ∧ c i = 0) ∧
      (∀ z, hingeOutput A c (reluNoisyAtom z) = r z) ∧
      (∀ t, hingeOutput A c (reluSignalAtom t) = 0) ∧
      ((D+2:ℝ)/N*(∑ i, ∑ j, (A i j)^2) ≤ 16*(D+2)*((D:ℝ)+1)^2) ∧
      ((N:ℝ)*(∑ i, (c i)^2) ≤ 20*((D:ℝ)+1)^2*n) := by
  obtain ⟨b,c,a,hout,_,hsignal,hA,hc⟩ := gated_relu_fourier_features r
  let M := gatedMemorizerWidth D
  let s := Real.sqrt ((N:ℝ)/M)
  let B := fun u : GatedParityIndex D => gateRow (b u) (a u)
  have hMpos : 0 < M := by dsimp [M, gatedMemorizerWidth]; positivity
  have hNpos : 0 < N := hMpos.trans_le hN
  have hM' : 0 < (M:ℝ) := by exact_mod_cast hMpos
  have hN' : 0 < (N:ℝ) := by exact_mod_cast hNpos
  have hs : 0 < s := Real.sqrt_pos.2 (by positivity)
  have hs2 : s^2 = (N:ℝ)/M := Real.sq_sqrt (by positivity)
  let e : Fin N ≃ GatedParityIndex D ⊕ Fin (N-M) := Fintype.equivOfCardEq (by
    simp only [Fintype.card_fin, Fintype.card_sum, gatedMemorizerWidth_card]
    change N = M+(N-M)
    omega)
  refine ⟨embedRows e s B, embedReadout e s c, leftSlots e,
    (leftSlots_card e).trans (gatedMemorizerWidth_card D), ?_, ?_, ?_, ?_, ?_⟩
  · intro i hi
    obtain ⟨j,hj⟩ := outside_leftSlots e hi
    simp [embedRows, embedReadout, hj]
  · intro z
    rw [embed_hinges_output e hs]
    simp_rw [show ∀ u, (∑ j, B u j*augmentedInput (reluNoisyAtom z) j) =
      b u+∑ j, a u j*labelReal (z j) from fun u => gate_row_noise (b u) (a u) z]
    exact hout z
  · intro t
    rw [embed_hinges_output e hs]
    simp_rw [show ∀ u, (∑ j, B u j*augmentedInput (reluSignalAtom t) j) =
      b u-4*((D:ℝ)+1) from fun u => gate_row_signal (b u) (a u) t]
    exact Finset.sum_eq_zero (fun u _ => by
      rw [relu, max_eq_left ((hsignal u).trans (by norm_num)), mul_zero])
  · rw [embed_rows_energy, hs2]
    have hscale : ((D+2:ℝ)/N)*((N:ℝ)/M) = (D+2:ℝ)/M := by field_simp
    rw [← mul_assoc, hscale]
    calc
      _ ≤ ((D+2:ℝ)/M)*(∑ _u : GatedParityIndex D, 16*((D:ℝ)+1)^2) := by
        apply mul_le_mul_of_nonneg_left _ (by positivity)
        exact Finset.sum_le_sum (fun u _ => (gate_row_energy (b u) (a u)).trans_le (hA u))
      _ = _ := by
        simp only [Finset.sum_const, Finset.card_univ, gatedMemorizerWidth_card, nsmul_eq_mul]
        change (D+2:ℝ)/M*((M:ℝ)*(16*((D:ℝ)+1)^2)) = _
        field_simp
  · rw [embed_readout_energy, hs2]
    have hscale (x : ℝ) : (N:ℝ)*(x/((N:ℝ)/M)) = (M:ℝ)*x := by field_simp
    rw [hscale]
    calc
      _ ≤ (M:ℝ)*(20*((D:ℝ)+1)*(∑ z, (r z)^2)/(2:ℝ)^D) :=
        mul_le_mul_of_nonneg_left hc hM'.le
      _ ≤ (M:ℝ)*(20*((D:ℝ)+1)*n/(2:ℝ)^D) := by
        gcongr
      _ = _ := by
        have hM : (M:ℝ) = ((D:ℝ)+1)*(2:ℝ)^D := by
          simp only [M, gatedMemorizerWidth, Nat.cast_mul, Nat.cast_add, Nat.cast_one,
            Nat.cast_pow, Nat.cast_ofNat]
        rw [hM]
        field_simp

/-- All nonzero means use the declared active coordinates on both sides
of each internal weight matrix. -/
def sparseMeanSupport {d N r : ℕ} (P : Fin (r+1) → Finset (Fin N))
    (w : Weights d N r) : Prop :=
  (∀ i ∉ P 0, ∀ j, w (.inl (i,j)) = 0) ∧
  (∀ (k : Fin r) i j, i ∉ P k.succ ∨ j ∉ P k.castSucc → w (.inr (.inl (k,i,j))) = 0) ∧
  (∀ i ∉ P (Fin.last r), w (.inr (.inr i)) = 0)

private theorem sparseMeanSupport_rescale {d N r : ℕ} {P : Fin (r+1) → Finset (Fin N)}
    {w : Weights d N r} (h : sparseMeanSupport P w) (a : Fin r ⊕ Bool → ℝ) :
    sparseMeanSupport P (rescaleReluLayers a w) := by
  refine ⟨?_, ?_, ?_⟩
  · intro i hi j
    rw [rescaleReluLayers, h.1 i hi j, mul_zero]
  · intro k i j hij
    rw [rescaleReluLayers, h.2.1 k i j hij, mul_zero]
  · intro i hi
    rw [rescaleReluLayers, h.2.2 i hi, mul_zero]

private def memorizerCaps (r : ℕ) (Q₁ Q₂ : ℝ) : Fin r ⊕ Bool → ℝ
  | .inl k => if k.val = 0 then Q₂ else 6
  | .inr true => Q₁
  | .inr false => if r = 0 then Q₂ else 6

private theorem memorizerCaps_pos (r : ℕ) {Q₁ Q₂ : ℝ} (h₁ : 0 < Q₁) (h₂ : 0 < Q₂)
    (i : Fin r ⊕ Bool) : 0 < memorizerCaps r Q₁ Q₂ i := by
  cases i with
  | inl k => by_cases h : k.val = 0 <;> simp [memorizerCaps, h, h₂]
  | inr b =>
    cases b
    · by_cases h : r = 0 <;> simp [memorizerCaps, h, h₂]
    · exact h₁

private theorem memorizerCaps_prod (r : ℕ) (Q₁ Q₂ : ℝ) :
    (∏ i, memorizerCaps r Q₁ Q₂ i) = Q₁*Q₂*6^r := by
  cases r with
  | zero => simp [Fintype.prod_sum_type, memorizerCaps]
  | succ r =>
    rw [Fintype.prod_sum_type, Fintype.prod_bool, Fin.prod_univ_succ]
    simp [memorizerCaps, pow_succ]
    ring

private def shallowHinges {d N : ℕ} (A : Fin N → Fin (d+1) → ℝ) (c : Fin N → ℝ) :
    Weights d N 0
  | .inl (i,j) => A i j
  | .inr (.inl (k,_,_)) => Fin.elim0 k
  | .inr (.inr i) => c i

private theorem gated_memorizer_before_balancing {D N depth : ℕ} (hD : 0 < D)
    (hN : gatedMemorizerWidth D ≤ N) (r : Cube D → ℝ) {n : ℝ} (hn : 0 < n)
    (hr : (∑ z, (r z)^2) ≤ n) :
    ∃ (w : Weights (D+2) N depth) (P : Fin (depth+1) → Finset (Fin N)),
      sparseMeanSupport P w ∧
      (P 0).card ≤ gatedMemorizerWidth D ∧ (∀ k : Fin depth, (P k.succ).card ≤ 2) ∧
      (∀ z, output relu w (reluNoisyAtom z) = r z) ∧
      (∀ t, output relu w (reluSignalAtom t) = 0) ∧
      ∀ i, weightedLayerEnergy w i ≤
        memorizerCaps depth (16*(D+2)*((D:ℝ)+1)^2) (40*((D:ℝ)+1)^2*n) i := by
  classical
  obtain ⟨A,c,U,hU,hZero,hNoisy,hSignal,hFirst,hSecond⟩ := gated_hinges_at_width hN r hr
  have hSecond' : (N:ℝ)*(∑ i, (c i)^2) ≤ 40*((D:ℝ)+1)^2*n :=
    hSecond.trans (by nlinarith only [mul_nonneg (sq_nonneg ((D:ℝ)+1)) hn.le])
  cases depth with
  | zero =>
    let w := shallowHinges A c
    have hOut (x : RealInput (D+2)) : output relu w x = hingeOutput A c x := rfl
    refine ⟨w, fun _ => U, ⟨fun i hi j => (hZero i hi).1 j, ?_, fun i hi => (hZero i hi).2⟩,
      hU.le, Fin.elim0, fun z => (hOut _).trans (hNoisy z), fun t => (hOut _).trans (hSignal t), ?_⟩
    · intro k
      exact k.elim0
    · intro i
      rcases i with k | b
      · exact k.elim0
      · cases b
        · simpa [w, shallowHinges, weightedLayerEnergy, memorizerCaps] using hSecond'
        · simpa [w, shallowHinges, weightedLayerEnergy, memorizerCaps, Nat.cast_add] using hFirst
  | succ depth =>
    have hM : 2 ≤ gatedMemorizerWidth D := by
      have hP : 1 ≤ (2:ℕ)^D := Nat.one_le_pow _ _ (by norm_num)
      unfold gatedMemorizerWidth
      nlinarith
    have hTwo := hM.trans hN
    have hpos : 0 < N := by omega
    have hN' : 0 < (N:ℝ) := by exact_mod_cast hpos
    let e : Fin N ≃ Bool ⊕ Fin (N-2) := Fintype.equivOfCardEq (by
      simp only [Fintype.card_fin, Fintype.card_sum, Fintype.card_bool]
      omega)
    let s := Real.sqrt ((N:ℝ)/2)
    let w := signedWeights (r := depth) A c e s
    let P : Fin (depth+2) → Finset (Fin N) := Fin.cases U (fun _ => leftSlots e)
    have hs : 0 < s := Real.sqrt_pos.2 (by positivity)
    have hOut := signed_weights_output (r := depth) A c e hs
    obtain ⟨ha,hb,hc,hd⟩ := signed_weights_energy (r := depth) hpos A c e
    have hRail (i : Fin N) (hi : i ∉ leftSlots e) : rail e i = 0 := by
      obtain ⟨j,hj⟩ := outside_leftSlots e hi
      simp [rail, hj]
    refine ⟨w, P, ⟨fun i hi j => (hZero i hi).1 j, ?_, ?_⟩, hU.le, ?_,
      fun z => (hOut _).trans (hNoisy z), fun t => (hOut _).trans (hSignal t), ?_⟩
    · intro k i j hij
      have hc : P k.succ = leftSlots e := rfl
      have hp : P k.castSucc = if k = 0 then U else leftSlots e := by
        refine Fin.cases ?_ (fun j => ?_) k
        · rfl
        · simp [P, Fin.succ_ne_zero]
      rw [hc,hp] at hij
      change (if k = 0 then s*rail e i*c j else rail e i*rail e j) = 0
      by_cases hk : k = 0
      · simp only [if_pos hk] at hij ⊢
        rcases hij with hi | hj
        · rw [hRail i hi, mul_zero, zero_mul]
        · rw [(hZero j hj).2, mul_zero]
      · simp only [if_neg hk] at hij ⊢
        rcases hij with hi | hj
        · rw [hRail i hi, zero_mul]
        · rw [hRail j hj, mul_zero]
    · intro i hi
      have hi' : i ∉ leftSlots e := by simpa [P, ← Fin.succ_last] using hi
      change rail e i/s = 0
      rw [hRail i hi', zero_div]
    · intro k
      change (leftSlots e).card ≤ 2
      rw [leftSlots_card, Fintype.card_bool]
    · intro i
      rcases i with k | b
      · by_cases hk : k = 0
        · subst k
          rw [hb]
          simpa [memorizerCaps] using hSecond'
        · have hk' : k.val ≠ 0 := fun h => hk (Fin.ext h)
          rw [hc k hk, memorizerCaps, if_neg hk']
          norm_num
      · cases b
        · rw [hd]
          norm_num [memorizerCaps]
        · rw [ha]
          simpa [memorizerCaps, Nat.cast_add] using hFirst

/-- With one active hinge per Fourier slot and at most two active neurons in
each subsequent hidden layer, the exact gated memorizer realizes the
manuscript's energy budget at every allowed width. -/
theorem relu_gated_memorizer {D N depth : ℕ} (hD : 0 < D)
    (hN : gatedMemorizerWidth D ≤ N) (r : Cube D → ℝ) {n : ℝ} (hn : 0 < n)
    (hr : (∑ z, (r z)^2) ≤ n) :
    ∃ (w : Weights (D+2) N depth) (P : Fin (depth+1) → Finset (Fin N)),
      sparseMeanSupport P w ∧
      (P 0).card ≤ gatedMemorizerWidth D ∧ (∀ k : Fin depth, (P k.succ).card ≤ 2) ∧
      (∀ z, output relu w (reluNoisyAtom z) = r z) ∧
      (∀ t, output relu w (reluSignalAtom t) = 0) ∧
      ∀ i, weightedLayerEnergy w i ≤
        ((16*(D+2)*((D:ℝ)+1)^2)*(40*((D:ℝ)+1)^2*n)*6^depth)^((depth+2:ℝ)⁻¹) := by
  obtain ⟨w,P,hP,hC,hTail,hNoise,hSignal,hEnergy⟩ :=
    gated_memorizer_before_balancing (depth := depth) hD hN r hn hr
  let Q₁ := 16*(D+2)*((D:ℝ)+1)^2
  let Q₂ := 40*((D:ℝ)+1)^2*n
  let E := memorizerCaps depth Q₁ Q₂
  have hE (i) : 0 < E i := memorizerCaps_pos depth (by dsimp [Q₁]; positivity)
    (by dsimp [Q₂]; positivity) i
  obtain ⟨a,ha,hprod,hbalance⟩ := exists_balancing_factors E hE
  have hOut (x : RealInput (D+2)) : output relu (rescaleReluLayers a w) x = output relu w x := by
    have h := rescale_relu_real_input a (fun i => (ha i).le) w x
    rw [hprod, one_mul] at h
    exact h
  refine ⟨rescaleReluLayers a w, P, sparseMeanSupport_rescale hP a, hC,hTail,
    fun z => (hOut _).trans (hNoise z), fun t => (hOut _).trans (hSignal t), ?_⟩
  intro i
  rw [rescaleReluLayers_energy]
  apply (mul_le_mul_of_nonneg_left (hEnergy i) (sq_nonneg (a i))).trans_eq
  change (a i)^2*E i = _
  rw [hbalance i]
  change ((∏ j, memorizerCaps depth Q₁ Q₂ j)^((Fintype.card (Fin depth ⊕ Bool):ℝ)⁻¹)) = _
  simp only [memorizerCaps_prod, Fintype.card_sum, Fintype.card_fin, Fintype.card_bool,
    Nat.cast_add, Nat.cast_ofNat]
  rfl

end
end NeuralGeneralization.Agnostic
