import NeuralGeneralization.AgnosticPowerReadoutWindows
import NeuralGeneralization.AgnosticReadoutStability

/-! Width-independent comparison windows and stability for the
normalized power readout. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Function Set
open scoped ENNReal

noncomputable section
set_option maxHeartbeats 5200000
set_option backward.isDefEq.respectTransparency false

theorem powerReadoutExponent_pos {p : ℝ} (hp : 1 < p) :
    0 < powerReadoutExponent p ∧ powerReadoutExponent p < 1 := by
  unfold powerReadoutExponent
  exact ⟨sub_pos.mpr ((div_lt_one (zero_lt_one.trans hp)).2 hp),
    sub_lt_self _ (one_div_pos.mpr (zero_lt_one.trans hp))⟩

theorem power_readout_factor_perturbation {α P a v z ε : ℝ}
    (hα : 0 < α) (hα₁ : α ≤ 1) (hp : 0 ≤ P) (hp₁ : P ≤ 1) (ha : 0 < a)
    (hz : |z-v/a^α| ≤ ε) :
    |P^α*z-v| ≤ ε+|v| *|P-a|/a := by
  let t := P/a
  have ht : 0 ≤ t := div_nonneg hp ha.le
  have hPow : |t^α-1| ≤ |t-1| := by
    rcases le_total t 1 with h | h
    · have h₁ := Real.rpow_le_one ht h hα.le
      have h₂ : t ≤ t^α := by
        simpa only [Real.rpow_one] using Real.rpow_le_rpow_of_exponent_ge' ht h hα.le hα₁
      rw [abs_of_nonpos (sub_nonpos.mpr h₁),abs_of_nonpos (sub_nonpos.mpr h)]
      linarith only [h₂]
    · have h₁ := Real.one_le_rpow h hα.le
      have h₂ : t^α ≤ t := by
        simpa only [Real.rpow_one] using Real.rpow_le_rpow_of_exponent_le h hα₁
      rw [abs_of_nonneg (sub_nonneg.mpr h₁),abs_of_nonneg (sub_nonneg.mpr h)]
      linarith only [h₂]
  have hRatio : |t-1| = |P-a|/a := by
    unfold t
    rw [show P/a-1 = (P-a)/a by field_simp,abs_div,abs_of_pos ha]
  have he : P^α*z-v = P^α*(z-v/a^α)+v*(t^α-1) := by
    unfold t
    rw [Real.div_rpow hp ha.le]
    field_simp
    ring
  rw [he]
  apply (abs_add_le _ _).trans
  rw [abs_mul,abs_mul,abs_of_nonneg (Real.rpow_nonneg hp _),mul_div_assoc]
  exact add_le_add ((mul_le_of_le_one_left (abs_nonneg _) (Real.rpow_le_one hp hp₁ hα.le)).trans hz)
    (mul_le_mul_of_nonneg_left (hPow.trans_eq hRatio) (abs_nonneg _))

def biasedVariationPowerWindow {N m : ℕ} (e : Fin m ↪ Fin N) (p : ℝ)
    (v : Fin m → ℝ) (b K ε : ℝ) : Set ((Fin N → ℝ) × (Fin (N+1) → ℝ)) :=
  biasedPowerReadoutWindow e v (variationPowerCenter p v) b (powerReadoutExponent p) K ε

theorem biased_variation_power_window_mass {θ p : ℝ} (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hp : 1 < p) :
    ∃ K c k q : ℝ, 0 < K ∧ 0 < c ∧ 0 < k ∧ 0 < q ∧ ∀ {N m : ℕ}, 0 < m →
      ∀ (e : Fin m ↪ Fin N) (v : Fin m → ℝ) (b ε : ℝ), 0 < ε → ε ≤ 1/(4*(m:ℝ)) →
        (k*ε/(N:ℝ))^m * ((3/4:ℝ)*(c/(m+1:ℝ)*(ε^((powerReadoutExponent p)⁻¹)/2)^θ)*
          (q*ε)^(m+1)*Real.exp (-(2:ℝ)^p*((2:ℝ)^(p-1)*(readoutVariation v)^p+|b|^p))) ≤
          (powerReadoutPrior N θ p).real (biasedVariationPowerWindow e p v b K ε) := by
  obtain ⟨K,c,k,q,hK,hc,hk,hq,hMass⟩ := biased_power_readout_window_mass hθ hθ₁ hp.le (powerReadoutExponent_pos hp).1
  refine ⟨K,c,k,q,hK,hc,hk,hq,?_⟩
  intro N m hm e v b ε hε hεm
  apply le_trans _ (hMass hm e v (variationPowerCenter p v) b ε hε hεm)
  simp only [← mul_assoc]
  apply mul_le_mul_of_nonneg_left _ (by positivity [sq_nonneg b])
  apply Real.exp_le_exp.mpr
  rw [← Finset.mul_sum]
  have h := mul_le_mul_of_nonneg_left (variationPowerCenter_energy hm hp v) (show 0 ≤ (2:ℝ)^p by positivity)
  linarith only [h]

theorem biased_variation_power_window_disjoint {N m : ℕ} (hm : 0 < m) {p : ℝ} (hp : 1 < p)
    (v : Fin m → ℝ) (b K ε : ℝ) (hε : 0 < ε) (hεm : ε ≤ 1/(4*(m:ℝ))) :
    Pairwise (Disjoint on (fun z : GammaPlacementChoices m N =>
      biasedVariationPowerWindow (gammaPlacementEmbedding hm z) p v b K ε)) := by
  intro s t hst
  classical
  have hne : gammaPlacementSlots hm s ≠ gammaPlacementSlots hm t :=
    fun h => hst (gammaPlacementSlots_injective hm h)
  have hSub : ¬ gammaPlacementSlots hm s ⊆ gammaPlacementSlots hm t := by
    intro h
    exact hne (Finset.eq_of_subset_of_card_le h (by simp only [gammaPlacementSlots_card,le_refl]))
  obtain ⟨i,hi,hj⟩ := Finset.not_subset.mp hSub
  obtain ⟨j,hj'⟩ := mem_range.mp ((gammaPlacementEmbedding_range hm s i).mpr hi)
  have hj₀ : i ∉ range (gammaPlacementEmbedding hm t) := fun h => hj ((gammaPlacementEmbedding_range hm t i).mp h)
  apply Set.disjoint_left.mpr
  intro w hw hz
  change w ∈ biasedVariationPowerWindow (gammaPlacementEmbedding hm s) p v b K ε at hw
  change w ∈ biasedVariationPowerWindow (gammaPlacementEmbedding hm t) p v b K ε at hz
  have hLo := (hw.1.2.1 j).1
  rw [hj'] at hLo
  have hMin := variationGateCenter_lower hm v j
  have h₁ : 1/(4*(m:ℝ)) ≤ w.1 i := by
    have he : 1/(2*(m:ℝ)) = 2*(1/(4*(m:ℝ))) := by ring
    rw [he] at hMin
    linarith only [hLo,hMin,hεm]
  let i' : {i' : Fin N // i' ∉ range (gammaPlacementEmbedding hm t)} := ⟨i,hj₀⟩
  have hMax := (Finset.single_le_sum (fun j _ => hz.2.2 j.val) (Finset.mem_univ i')).trans hz.1.1.1
  have hSmall : ε < 1 := hεm.trans_lt ((div_lt_one (by positivity : 0 < 4*(m:ℝ))).mpr (by
    have h : (1:ℝ) ≤ m := by exact_mod_cast hm
    linarith only [h]))
  have hExp := powerReadoutExponent_pos hp
  have hInv : 1 < (powerReadoutExponent p)⁻¹ := by
    rw [← one_div,lt_div_iff₀ hExp.1,one_mul]
    exact hExp.2
  have hLT : ε^((powerReadoutExponent p)⁻¹) < ε := by
    simpa only [Real.rpow_one] using Real.rpow_lt_rpow_of_exponent_gt hε hSmall hInv
  exact (h₁.trans_lt ((hMax.trans_lt hLT).trans_le hεm)).false

def balancedVariationPowerWindow {N m : ℕ} (hm : 0 < m) (p : ℝ)
    (v : Fin m → ℝ) (b K ε : ℝ) : Set ((Fin N → ℝ) × (Fin (N+1) → ℝ)) :=
  ⋃ z : GammaPlacementChoices m N, biasedVariationPowerWindow (gammaPlacementEmbedding hm z) p v b K ε

theorem balanced_variation_power_window_mass {θ p : ℝ} (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hp : 1 < p) :
    ∃ K c k q : ℝ, 0 < K ∧ 0 < c ∧ 0 < k ∧ 0 < q ∧ ∀ {N m : ℕ} (hm : 0 < m), m ≤ N →
      ∀ (v : Fin m → ℝ) (b ε : ℝ), 0 < ε → ε ≤ 1/(4*(m:ℝ)) →
        (k*ε/(2*(m:ℝ)))^m * ((3/4:ℝ)*(c/(m+1:ℝ)*(ε^((powerReadoutExponent p)⁻¹)/2)^θ)*
          (q*ε)^(m+1)*Real.exp (-(2:ℝ)^p*((2:ℝ)^(p-1)*(readoutVariation v)^p+|b|^p))) ≤
          (powerReadoutPrior N θ p).real (balancedVariationPowerWindow hm p v b K ε) := by
  obtain ⟨K,c,k,q,hK,hc,hk,hq,hMass⟩ := biased_variation_power_window_mass hθ hθ₁ hp
  refine ⟨K,c,k,q,hK,hc,hk,hq,?_⟩
  intro N m hm hmN v b ε hε hεm
  letI : IsProbabilityMeasure (powerReadoutPrior N θ p) := powerReadoutPrior_probability (hm.trans_le hmN) hθ hp.le
  apply balanced_placement_union_mass (powerReadoutPrior N θ p) hm hmN
    (fun z => biasedVariationPowerWindow (gammaPlacementEmbedding hm z) p v b K ε)
    (fun _ => biasedPowerReadoutWindow_measurable (powerReadoutExponent_pos hp).1.le _ _ _ _ _ _)
    (biased_variation_power_window_disjoint hm hp v b K ε hε hεm) (by positivity) (by positivity)
  exact fun z => hMass hm (gammaPlacementEmbedding hm z) v b ε hε hεm

end
end NeuralGeneralization.Agnostic
