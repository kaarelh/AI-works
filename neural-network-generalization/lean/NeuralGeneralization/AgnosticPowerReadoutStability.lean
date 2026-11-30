import NeuralGeneralization.AgnosticPowerReadoutComparison

/-! Deterministic comparison on the normalized power-readout windows. -/

namespace NeuralGeneralization.Agnostic
open Function Set

noncomputable section
set_option maxHeartbeats 4500000
set_option backward.isDefEq.respectTransparency false

private theorem readout_gate_short_window_geometry {N m : ℕ} (hm : 0 < m) (e : Fin m ↪ Fin N)
    (v : Fin m → ℝ) (s : Fin N → ℝ) {ε : ℝ}
    (hεm : ε ≤ 1/(4*(m:ℝ))) (hPos : ∀ i, 0 ≤ s i)
    (hG : ∀ j, |s (e j)-variationGateCenter v j| ≤ ε)
    (hInactive : (∑ i : {i : Fin N // i ∉ range e},s i.val) ≤ ε) :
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
    have he : (∑ j, s (e j))+(∑ i : I, s i.val)-1 =
        ((∑ j, s (e j))-1)+(∑ i : I, s i.val) := by ring
    rw [he]
    apply (abs_add_le _ _).trans
    rw [abs_of_nonneg hIn₀]
    linarith only [hZsel,hInactive]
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

def normalizedPowerReadout {N : ℕ} (p : ℝ) (w : (Fin N → ℝ) × (Fin (N+1) → ℝ)) (x : Fin N → ℝ) : ℝ :=
  w.2 0+∑ i, ((normalizedGamma w.1 i)^(powerReadoutExponent p)*w.2 i.succ)*x i

theorem biased_variation_power_stability {N m : ℕ} {p : ℝ} (hp : 1 < p) (hm : 0 < m) (e : Fin m ↪ Fin N)
    (v : Fin m → ℝ) (b K ε : ℝ) (hε : 0 < ε) (hεm : ε ≤ 1/(4*(m:ℝ)))
    {w : (Fin N → ℝ) × (Fin (N+1) → ℝ)}
    (hW : w ∈ biasedVariationPowerWindow e p v b K ε)
    (x : Fin N → ℝ) (hx : ∀ i, |x i| ≤ 1) :
    |normalizedPowerReadout p w x-(b+∑ j, v j*x (e j))| ≤
      variationReadoutErrorCap m (readoutVariation v) K*ε := by
  classical
  have hmN : m ≤ N := by simpa only [Fintype.card_fin] using Fintype.card_le_of_injective e e.injective
  have hN : 0 < N := hm.trans_le hmN
  let α := powerReadoutExponent p
  have hα : 0 < α := (powerReadoutExponent_pos hp).1
  have hα₁ : α < 1 := (powerReadoutExponent_pos hp).2
  let a := variationGateCenter v
  let Z := ∑ i, w.1 i
  let I := {i : Fin N // i ∉ range e}
  have hPos (i : Fin N) : 0 ≤ w.1 i := hW.2.2 i
  have hBias : |w.2 0-b| ≤ ε := by
    have h := hW.2.1
    exact abs_le.mpr ⟨by linarith only [h.1],by linarith only [h.2]⟩
  have hG (j : Fin m) : |w.1 (e j)-a j| ≤ ε := by
    have h := hW.1.2.1 j
    exact abs_le.mpr ⟨by dsimp [a]; linarith only [h.1],by dsimp [a]; linarith only [h.2]⟩
  have hNormal (j : Fin m) : |w.2 (e j).succ-v j/(a j)^α| ≤ ε := by
    have h := hW.1.2.2 j
    change |w.2 (e j).succ-variationPowerCenter p v j| ≤ ε
    exact abs_le.mpr ⟨by linarith only [h.1],by linarith only [h.2]⟩
  have hε₁ : ε ≤ 1 := hεm.trans (by
    apply (div_le_one (show 0 < 4*(m:ℝ) by positivity)).2
    have h : (1:ℝ) ≤ m := by exact_mod_cast hm
    linarith only [h])
  have hαInv : 1 ≤ α⁻¹ := by simpa only [one_div] using (one_le_div₀ hα).2 hα₁.le
  have hInactive : (∑ i : I,w.1 i.val) ≤ ε := (show _ ≤ ε^α⁻¹ from hW.1.1.1).trans
    (by simpa only [Real.rpow_one] using Real.rpow_le_rpow_of_exponent_ge hε hε₁ hαInv)
  obtain ⟨hZ₁,hZNear,hNormalize⟩ := readout_gate_short_window_geometry hm e v w.1 hεm hPos hG hInactive
  change ∀ i, normalizedGamma w.1 i = w.1 i/Z at hNormalize
  have hZ₀ : 0 < Z := lt_of_lt_of_le (by norm_num) hZ₁
  have hNorm₁ (i : Fin N) : normalizedGamma w.1 i ≤ 1 :=
    (Finset.single_le_sum (fun j _ => normalizedGamma_nonneg w.1 j) (Finset.mem_univ i)).trans_eq
      (normalizedGamma_sum hN w.1)
  have hSelection (j : Fin m) :
      |(normalizedGamma w.1 (e j))^α*w.2 (e j).succ-v j| ≤
        ε+|v j| *((6*(m:ℝ)+2)*ε) := by
    have haj : 0 < a j := variationGateCenter_pos hm v j
    apply (power_readout_factor_perturbation hα hα₁.le (normalizedGamma_nonneg _ _) (hNorm₁ _) haj (hNormal j)).trans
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
  have hInactiveWeight : (∑ i : I, (normalizedGamma w.1 i.val)^α*|w.2 i.val.succ|) ≤ 2*K*ε := by
    have hS : (1/2:ℝ) ≤ Z^α := by
      apply (Real.rpow_le_rpow (by norm_num) hZ₁ hα.le).trans'
      simpa only [Real.rpow_one] using Real.rpow_le_rpow_of_exponent_ge
        (by norm_num : (0:ℝ) < 1/2) (by norm_num) hα₁.le
    have hInv : (Z^α)⁻¹ ≤ 2 := by
      rw [inv_eq_one_div,div_le_iff₀ (Real.rpow_pos_of_pos hZ₀ _)]
      linarith only [hS]
    simp_rw [hNormalize,Real.div_rpow (hPos _) hZ₀.le,div_eq_mul_inv]
    have he (i : I) :
        (w.1 i.val)^α*(Z^α)⁻¹*|w.2 i.val.succ| =
          (Z^α)⁻¹*((w.1 i.val)^α*|w.2 i.val.succ|) := by ring
    simp_rw [he]
    rw [← Finset.mul_sum]
    have hBg : (∑ i : I, positivePartPower α (w.1 i.val)*|w.2 i.val.succ|) < K*ε := hW.1.1.2
    have hBG : (∑ i : I, (w.1 i.val)^α*|w.2 i.val.succ|) < K*ε := by
      simpa only [positivePartPower,max_eq_right (hPos _)] using hBg
    exact ((mul_le_mul_of_nonneg_right hInv (Finset.sum_nonneg fun i _ => mul_nonneg (Real.rpow_nonneg (hPos i.val) _) (abs_nonneg _))).trans
      (mul_le_mul_of_nonneg_left hBG.le (by norm_num : (0:ℝ) ≤ 2))).trans_eq (by ring)
  let f (i : Fin N) := (normalizedGamma w.1 i)^α*w.2 i.succ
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
    rw [abs_mul,show |f i.val| = (normalizedGamma w.1 i.val)^α*|w.2 i.val.succ| by
      unfold f; rw [abs_mul,abs_of_nonneg (Real.rpow_nonneg (normalizedGamma_nonneg _ _) _)]]
    exact mul_le_of_le_one_right (by positivity [normalizedGamma_nonneg w.1 i.val]) (hx i.val)
  unfold normalizedPowerReadout
  change |w.2 0+(∑ i, f i*x i)-(b+∑ j, v j*x (e j))| ≤ _
  rw [sum_split_embedding e]
  have he : w.2 0+((∑ j, f (e j)*x (e j))+(∑ i : I, f i.val*x i.val))-(b+∑ j, v j*x (e j)) =
      (w.2 0-b)+(∑ j, (f (e j)-v j)*x (e j))+(∑ i : I, f i.val*x i.val) := by
    simp_rw [sub_mul,Finset.sum_sub_distrib]
    ring
  rw [he]
  apply (abs_add_le _ _).trans
  apply (add_le_add (abs_add_le _ _) le_rfl).trans
  exact (add_le_add (add_le_add hBias hSelectedSum) hInactiveSum).trans_eq (by
    unfold variationReadoutErrorCap
    ring)


end
end NeuralGeneralization.Agnostic
