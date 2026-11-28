import NeuralGeneralization.AgnosticBiasedReadoutWindows

/-! Stability of the actual normalized readout on its balanced windows.
The bound is independent of the learner width. -/

namespace NeuralGeneralization.Agnostic
open Function Set
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 4100000
set_option backward.isDefEq.respectTransparency false

theorem sum_split_embedding {I J M : Type*} [Fintype I] [Fintype J] [AddCommMonoid M]
    (e : J ↪ I) [DecidablePred (fun i => i ∈ range e)] (f : I → M) :
    ∑ i, f i = (∑ j, f (e j)) + ∑ i : {i // i ∉ range e}, f i.val := by
  classical
  let S := Finset.univ.map e
  have hs : ∀ i, i ∈ Sᶜ ↔ i ∉ range e := by intro i; simp [S,Finset.mem_map,mem_range]
  have h := Finset.sum_add_sum_compl S f
  rw [Finset.sum_subtype _ hs,Finset.sum_map] at h
  exact h.symm

theorem readout_ratio_normalization_error {a s Z : ℝ} (ha : 0 < a) (hZ : (1/2:ℝ) ≤ Z) :
    |s/Z-a| /a ≤ 2*(|s-a| /a+|Z-1|) := by
  have hZ' : 0 < Z := lt_of_lt_of_le (by norm_num) hZ
  have he : s/Z-a = ((s-a)+a*(1-Z))/Z := by field_simp; ring
  rw [he,abs_div,abs_of_pos hZ']
  have h := div_le_div_of_nonneg_right (div_le_div_of_nonneg_right (abs_add_le (s-a) (a*(1-Z))) hZ'.le) ha.le
  apply h.trans
  rw [abs_mul,abs_of_pos ha,abs_sub_comm (1:ℝ) Z]
  have hEq : (|s-a|+a*|Z-1|)/Z/a = (|s-a| /a+|Z-1|)/Z := by field_simp
  rw [hEq,div_eq_mul_inv]
  have hInv : Z⁻¹ ≤ 2 := by
    rw [inv_eq_one_div,div_le_iff₀ hZ']
    linarith only [hZ]
  exact (mul_le_mul_of_nonneg_left hInv (by positivity)).trans_eq (mul_comm _ _)

theorem readout_gate_window_geometry {N m : ℕ} (hm : 0 < m) (e : Fin m ↪ Fin N)
    (v : Fin m → ℝ) (s : Fin N → ℝ) {ε : ℝ} (hε : 0 < ε)
    (hεm : ε ≤ 1/(4*(m:ℝ))) (hPos : ∀ i, 0 ≤ s i)
    (hG : ∀ j, |s (e j)-variationGateCenter v j| ≤ ε)
    (hInactive : (∑ i : {i : Fin N // i ∉ range e},s i.val) ≤ ε^2) :
    let Z := ∑ i,s i
    (1/2:ℝ) ≤ Z ∧ |Z-1| ≤ ((m:ℝ)+1)*ε ∧
      (∀ i, normalizedGamma s i = s i/Z) := by
  classical
  intro Z
  let I := {i : Fin N // i ∉ range e}
  have hε₄ : ε ≤ 1/4 := by
    have h : (1:ℝ) ≤ m := by exact_mod_cast hm
    exact hεm.trans (div_le_div_of_nonneg_left zero_le_one (by norm_num) (by linarith only [h]))
  have hZsel : |(∑ j, s (e j))-1| ≤ (m:ℝ)*ε := by
    rw [← variationGateCenter_sum hm v,← Finset.sum_sub_distrib]
    apply (Finset.abs_sum_le_sum_abs _ _).trans
    calc
      _ ≤ ∑ _j : Fin m, ε := Finset.sum_le_sum fun j _ => hG j
      _ = _ := by simp [nsmul_eq_mul]
  have hIn₀ : 0 ≤ ∑ i : I, s i.val := Finset.sum_nonneg fun i _ => hPos i.val
  have hZNear : |Z-1| ≤ ((m:ℝ)+1)*ε := by
    unfold Z
    rw [sum_split_embedding e]
    have hE : ε^2 ≤ ε := by nlinarith only [mul_nonneg hε.le (show 0 ≤ 1-ε by linarith only [hε₄])]
    have he : (∑ j, s (e j))+(∑ i : I, s i.val)-1 =
        ((∑ j, s (e j))-1)+(∑ i : I, s i.val) := by ring
    rw [he]
    apply (abs_add_le _ _).trans
    rw [abs_of_nonneg hIn₀]
    linarith only [hZsel,hInactive,hE]
  have hZ₁ : (1/2:ℝ) ≤ Z := by
    have hProd : (m:ℝ)*ε ≤ 1/4 := by
      have h := (le_div_iff₀ (show 0 < 4*(m:ℝ) by positivity)).mp hεm
      nlinarith only [h]
    have h := (abs_le.mp hZNear).1
    linarith only [h,hProd,hε₄]
  have hZ₀ : 0 < Z := lt_of_lt_of_le (by norm_num) hZ₁
  have hNormalize (i : Fin N) : normalizedGamma s i = s i/Z := by
    unfold normalizedGamma
    simp only [max_eq_right (hPos _)]
    rw [if_neg hZ₀.ne']
  exact ⟨hZ₁,hZNear,hNormalize⟩

def normalizedReadout {N : ℕ} (p : (Fin N → ℝ) × (Fin (N+1) → ℝ)) (x : Fin N → ℝ) : ℝ :=
  p.2 0+∑ i, (Real.sqrt (normalizedGamma p.1 i)*p.2 i.succ)*x i

def variationReadoutErrorCap (m : ℕ) (L K : ℝ) : ℝ := (m:ℝ)+1+(6*(m:ℝ)+2)*L+2*K

theorem biased_variation_readout_stability {N m : ℕ} (hm : 0 < m) (e : Fin m ↪ Fin N)
    (v : Fin m → ℝ) (b K ε : ℝ) (hε : 0 < ε) (hεm : ε ≤ 1/(4*(m:ℝ)))
    {p : (Fin N → ℝ) × (Fin (N+1) → ℝ)}
    (hp : p ∈ biasedVariationReadoutEvent e v b K ε)
    (x : Fin N → ℝ) (hx : ∀ i, |x i| ≤ 1) :
    |normalizedReadout p x-(b+∑ j, v j*x (e j))| ≤
      variationReadoutErrorCap m (readoutVariation v) K*ε := by
  classical
  have hmN : m ≤ N := by simpa only [Fintype.card_fin] using Fintype.card_le_of_injective e e.injective
  have hN : 0 < N := hm.trans_le hmN
  let a := variationGateCenter v
  let Z := ∑ i, p.1 i
  let I := {i : Fin N // i ∉ range e}
  have hPos (i : Fin N) : 0 ≤ p.1 i := hp.2.2 i
  have hBias : |p.2 0-b| ≤ ε := by
    have h := hp.2.1
    exact abs_le.mpr ⟨by linarith only [h.1],by linarith only [h.2]⟩
  have hG (j : Fin m) : |p.1 (e j)-a j| ≤ ε := by
    have h := hp.1.2.1 j
    exact abs_le.mpr ⟨by dsimp [a]; linarith only [h.1],by dsimp [a]; linarith only [h.2]⟩
  have hNormal (j : Fin m) : |p.2 (e j).succ-v j/Real.sqrt (a j)| ≤ ε := by
    have h := hp.1.2.2 j
    change |p.2 (e j).succ-variationGaussianCenter v j| ≤ ε
    exact abs_le.mpr ⟨by linarith only [h.1],by linarith only [h.2]⟩
  have hInactive : (∑ i : I,p.1 i.val) ≤ ε^2 := hp.1.1.1
  obtain ⟨hZ₁,hZNear,hNormalize⟩ := readout_gate_window_geometry hm e v p.1 hε hεm hPos hG hInactive
  change ∀ i, normalizedGamma p.1 i = p.1 i/Z at hNormalize
  have hZ₀ : 0 < Z := lt_of_lt_of_le (by norm_num) hZ₁
  have hNorm₁ (i : Fin N) : normalizedGamma p.1 i ≤ 1 :=
    (Finset.single_le_sum (fun j _ => normalizedGamma_nonneg p.1 j) (Finset.mem_univ i)).trans_eq
      (normalizedGamma_sum hN p.1)
  have hSelection (j : Fin m) :
      |Real.sqrt (normalizedGamma p.1 (e j))*p.2 (e j).succ-v j| ≤
        ε+|v j| *((6*(m:ℝ)+2)*ε) := by
    have haj : 0 < a j := variationGateCenter_pos hm v j
    apply (sqrt_readout_factor_perturbation (normalizedGamma_nonneg _ _) (hNorm₁ _) haj (hNormal j)).trans
    rw [mul_div_assoc]
    apply add_le_add le_rfl
    apply mul_le_mul_of_nonneg_left _ (abs_nonneg _)
    rw [hNormalize]
    apply (readout_ratio_normalization_error haj hZ₁).trans
    have hScale : ε/a j ≤ 2*(m:ℝ)*ε := by
      have h := mul_le_mul_of_nonneg_right (variationGateCenter_lower hm v j) (show 0 ≤ 2*(m:ℝ)*ε by positivity)
      have he : (1/(2*(m:ℝ)))*(2*(m:ℝ)*ε) = ε := by field_simp
      rw [he] at h
      exact (div_le_iff₀ haj).mpr (h.trans_eq (mul_comm _ _))
    have hD := div_le_div_of_nonneg_right (hG j) haj.le
    linarith only [hD,hScale,hZNear]
  have hInactiveWeight : (∑ i : I, Real.sqrt (normalizedGamma p.1 i.val)*|p.2 i.val.succ|) ≤ 2*K*ε := by
    have hS : (1/2:ℝ) ≤ Real.sqrt Z := (Real.le_sqrt (by norm_num) hZ₀.le).mpr (by linarith only [hZ₁])
    have hInv : (Real.sqrt Z)⁻¹ ≤ 2 := by
      rw [inv_eq_one_div,div_le_iff₀ (Real.sqrt_pos.mpr hZ₀)]
      linarith only [hS]
    simp_rw [hNormalize,Real.sqrt_div (hPos _),div_eq_mul_inv]
    have he (i : I) :
        Real.sqrt (p.1 i.val)*(Real.sqrt Z)⁻¹*|p.2 i.val.succ| =
          (Real.sqrt Z)⁻¹*(Real.sqrt (p.1 i.val)*|p.2 i.val.succ|) := by ring
    simp_rw [he,← Finset.mul_sum]
    have hBG : (∑ i : I, Real.sqrt (p.1 i.val)*|p.2 i.val.succ|) < K*ε := hp.1.1.2
    exact ((mul_le_mul_of_nonneg_right hInv (Finset.sum_nonneg fun i _ => by positivity)).trans
      (mul_le_mul_of_nonneg_left hBG.le (by norm_num : (0:ℝ) ≤ 2))).trans_eq (by ring)
  let f (i : Fin N) := Real.sqrt (normalizedGamma p.1 i)*p.2 i.succ
  have hSelectedSum : |∑ j, (f (e j)-v j)*x (e j)| ≤
      (m:ℝ)*ε+readoutVariation v*((6*(m:ℝ)+2)*ε) := by
    apply (Finset.abs_sum_le_sum_abs _ _).trans
    calc
      _ ≤ ∑ j, (ε+|v j| *((6*(m:ℝ)+2)*ε)) := Finset.sum_le_sum fun j _ => by
        rw [abs_mul]
        exact (mul_le_of_le_one_right (abs_nonneg _) (hx (e j))).trans (hSelection j)
      _ = _ := by simp only [readoutVariation,Finset.sum_add_distrib,Finset.sum_mul,Finset.sum_const,
        Finset.card_univ,Fintype.card_fin,nsmul_eq_mul]
  have hInactiveSum : |∑ i : I, f i.val*x i.val| ≤ 2*K*ε := by
    apply (Finset.abs_sum_le_sum_abs _ _).trans
    refine (Finset.sum_le_sum fun i _ => ?_).trans hInactiveWeight
    rw [abs_mul,show |f i.val| = Real.sqrt (normalizedGamma p.1 i.val)*|p.2 i.val.succ| by
      unfold f; rw [abs_mul,abs_of_nonneg (Real.sqrt_nonneg _)]]
    exact mul_le_of_le_one_right (by positivity) (hx i.val)
  unfold normalizedReadout
  change |p.2 0+(∑ i, f i*x i)-(b+∑ j, v j*x (e j))| ≤ _
  rw [sum_split_embedding e]
  have he : p.2 0+((∑ j, f (e j)*x (e j))+(∑ i : I, f i.val*x i.val))-(b+∑ j, v j*x (e j)) =
      (p.2 0-b)+(∑ j, (f (e j)-v j)*x (e j))+(∑ i : I, f i.val*x i.val) := by
    simp_rw [sub_mul,Finset.sum_sub_distrib]
    ring
  rw [he]
  apply (abs_add_le _ _).trans
  apply (add_le_add (abs_add_le _ _) le_rfl).trans
  exact (add_le_add (add_le_add hBias hSelectedSum) hInactiveSum).trans_eq (by
    unfold variationReadoutErrorCap
    ring)

theorem sharedRawOutput_eq_normalizedReadout {d N r : ℕ} (w : SharedRawLatents d N r)
    (x : BatchTwoContinuous.RealInput d) :
    sharedRawOutput w x = normalizedReadout (w.1.2,w.2) (sharedRawHiddenOutput w.1.1 x) :=
  sharedRawOutput_sum w x

theorem sharedRawOutput_readout_stability {d N r m : ℕ} (hm : 0 < m) (e : Fin m ↪ Fin N)
    (v : Fin m → ℝ) (b K ε : ℝ) (hε : 0 < ε) (hεm : ε ≤ 1/(4*(m:ℝ)))
    (w : SharedRawLatents d N r) (hw : (w.1.2,w.2) ∈ biasedVariationReadoutEvent e v b K ε)
    (x : BatchTwoContinuous.RealInput d) :
    |sharedRawOutput w x-(b+∑ j, v j*sharedRawHiddenOutput w.1.1 x (e j))| ≤
      variationReadoutErrorCap m (readoutVariation v) K*ε := by
  rw [sharedRawOutput_eq_normalizedReadout]
  exact biased_variation_readout_stability hm e v b K ε hε hεm hw _ (sharedRawHiddenOutput_bounded _ _)

end
end NeuralGeneralization.Agnostic
