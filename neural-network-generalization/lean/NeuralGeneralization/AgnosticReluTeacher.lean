import NeuralGeneralization.AgnosticDeepReluEnergy
import NeuralGeneralization.BatchTwoContinuousCloning

/-! Exact energy and amplitude of the comparator in the sharp ReLU paper. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous BatchTwoActivation
open BatchTwoOnlineReluFinite (normalizedNormTrace normalizedOutput_eq_output
  normalizedLayerNorm_whiten_first normalizedLayerNorm_whiten_internal normalizedLayerNorm_whiten_last)
open BatchTwoContinuousDepthPaper (normalizedInput normalizedLayerNorm normalizedLayerNorm_nonneg
  layerNormAt_fin)
open CompressionSampling
open scoped BigOperators

noncomputable section

private theorem relu_product_trace {d m r : ℕ} (hd : 0 < d) (hm : 0 < m)
    (w : Weights d m r) (x : RealInput d) :
    |output BatchTwoActivation.relu w x| ≤ ‖normalizedInput x‖ * (Real.sqrt d*physicalProduct hm relu_zeroLipschitz w) := by
  let u := whiten w
  have ht := normalized_trace_le_product hm u x (r+2) le_rfl
  have heq : normalizedNormTrace u x (r+2) = |output BatchTwoActivation.relu w x| := by
    rw [show r+2 = (r+1)+1 by omega, normalizedNormTrace, if_neg (by omega : ¬r+1 ≤ r),
      normalizedOutput_eq_output hd hm, show unwhiten u = w from unwhiten_whiten hd hm w]
  rw [heq, ← Fin.prod_univ_eq_prod_range] at ht
  simp only [layerNormAt_fin] at ht
  have hprod : ∏ i, normalizedLayerNorm u i = Real.sqrt d*physicalProduct hm relu_zeroLipschitz w := by
    apply (sq_eq_sq₀ (Finset.prod_nonneg fun i _ => normalizedLayerNorm_nonneg u i)
      (mul_nonneg (Real.sqrt_nonneg _) (physicalProduct_nonneg _ _ _))).mp
    rw [mul_pow, Real.sq_sqrt (Nat.cast_nonneg d), ← weightedLayerEnergy_product hm relu_zeroLipschitz,
      ← Finset.prod_pow, Fin.prod_univ_succ, Fin.prod_univ_castSucc]
    simp only [u, normalizedLayerNorm_whiten_first hd hm, normalizedLayerNorm_whiten_internal hd hm,
      show (Fin.last r).succ = Fin.last (r+1) from rfl, normalizedLayerNorm_whiten_last hd hm,
      Fintype.prod_sum_type, Fintype.prod_bool]
    ring
  simpa only [hprod] using ht

private theorem relu_product_coefficient_bound {d m r : ℕ} (hm : 0 < m) {B : ℝ}
    (w : Weights d m r) (hw : boundedWeights B w) :
    (physicalProduct hm relu_zeroLipschitz w)^2 ≤
      ((d:ℝ)+1)*(m:ℝ)^(2*(r+1))*B^(2*(r+2)) := by
  have hsq (i : WeightIndex d m r) : (w i)^2 ≤ B^2 :=
    (sq_le_sq).mpr ((hw i).trans (le_abs_self _))
  have hread : (∑ j : Fin m, w (.inr (.inr j))^2) ≤ (m:ℝ)*B^2 := by
    simpa [nsmul_eq_mul] using Finset.sum_le_card_nsmul Finset.univ
      (fun j : Fin m => w (.inr (.inr j))^2) (B^2) (fun j _ => hsq _)
  have hblock {a b : ℕ} (f : Fin a → Fin b → WeightIndex d m r) :
      (∑ i, ∑ j, w (f i j)^2) ≤ (a:ℝ)*(b:ℝ)*B^2 := calc
    _ ≤ ∑ _ : Fin a, (b:ℝ)*B^2 := Finset.sum_le_sum fun i _ => by
      simpa [nsmul_eq_mul] using Finset.sum_le_card_nsmul Finset.univ
        (fun j => w (f i j)^2) (B^2) (fun j _ => hsq _)
    _ = _ := by simp [nsmul_eq_mul, mul_assoc]
  have hint : (∏ s : Fin r, ∑ i, ∑ j, w (.inr (.inl (s,i,j)))^2) ≤ ((m:ℝ)*m*B^2)^r := by
    calc
      _ ≤ ∏ _ : Fin r, (m:ℝ)*m*B^2 := Finset.prod_le_prod
        (fun _ _ => Finset.sum_nonneg fun _ _ => Finset.sum_nonneg fun _ _ => sq_nonneg _)
        (fun s _ => hblock (fun i j => .inr (.inl (s,i,j))))
      _ = _ := by simp
  have hfirst : (∑ i : Fin m, ∑ j : Fin (d+1), w (.inl (i,j))^2) ≤
      (m:ℝ)*((d:ℝ)+1)*B^2 := by
    simpa using hblock (b := d+1) (fun i j => .inl (i,j))
  have hreading := mul_le_mul hread hfirst
    (Finset.sum_nonneg fun _ _ => Finset.sum_nonneg fun _ _ => sq_nonneg _) (by positivity)
  rw [physicalProduct_sq]
  calc
    _ ≤ ((m:ℝ)*B^2)*((m:ℝ)*((d:ℝ)+1)*B^2)*((m:ℝ)*m*B^2)^r :=
      mul_le_mul hreading hint
        (Finset.prod_nonneg fun _ _ => Finset.sum_nonneg fun _ _ => Finset.sum_nonneg fun _ _ =>
          sq_nonneg _) (by positivity)
    _ = _ := by
      rw [show 2*(r+1) = 2*r+2 by omega, show 2*(r+2) = 2*r+4 by omega]
      simp only [mul_pow, ← pow_mul, pow_add, mul_comm 2 r]
      ring

private theorem relu_product_bound {d m r : ℕ} (hm : 0 < m) {B : ℝ} (hB : 0 ≤ B)
    (w : Weights d m r) (hw : boundedWeights B w) :
    physicalProduct hm relu_zeroLipschitz w ≤ Real.sqrt ((d:ℝ)+1)*(m:ℝ)^(r+1)*B^(r+2) := by
  apply (sq_le_sq₀ (physicalProduct_nonneg _ _ _) (by positivity)).mp
  rw [mul_pow, mul_pow, Real.sq_sqrt (by positivity), ← pow_mul, ← pow_mul,
    mul_comm (r+1) 2, mul_comm (r+2) 2]
  exact (relu_product_coefficient_bound hm w hw).trans_eq (by ring)

/-- The original teacher has the amplitude in Lemma `teacher` of the sharp
ReLU paper, without clipping and with the readout included in its depth. -/
theorem relu_teacher_amplitude {d m r : ℕ} (hd : 0 < d) (hm : 0 < m) {B : ℝ} (hB : 0 ≤ B)
    (w : Weights d m r) (hw : boundedWeights B w) (x : RealInput d) (hx : ∀ j, |x j| ≤ 1) :
    |output BatchTwoActivation.relu w x| ≤ ((d:ℝ)+1)*(m:ℝ)^(r+1)*B^(r+2) := by
  have hdR : 0 < (d:ℝ) := by exact_mod_cast hd
  have ha := normalized_input_cube_bound hd x hx
  have hb := relu_product_bound hm hB w hw
  apply (relu_product_trace hd hm w x).trans
  apply (mul_le_mul ha (mul_le_mul_of_nonneg_left hb (Real.sqrt_nonneg _))
    (mul_nonneg (Real.sqrt_nonneg _) (physicalProduct_nonneg _ _ _)) (Real.sqrt_nonneg _)).trans_eq
  have hs : Real.sqrt (((d:ℝ)+1)/d)*Real.sqrt (d:ℝ) = Real.sqrt ((d:ℝ)+1) := by
    rw [← Real.sqrt_mul (by positivity), div_mul_cancel₀ _ hdR.ne']
  rw [← mul_assoc, hs, ← mul_assoc, ← mul_assoc, Real.mul_self_sqrt (by positivity)]

/-- Continuous-input zero padding and balancing preserve the teacher exactly
at every larger width, with its sharp energy cap from the paper. -/
theorem relu_teacher_balanced_layers_zero_preserving {d m N r : ℕ} (hd : 0 < d) (hm : 0 < m) (hmN : m ≤ N)
    {B : ℝ} (hB : 0 ≤ B) (w : Weights d m r) (hw : boundedWeights B w) :
    ∃ v : Weights d N r, (∀ x, output BatchTwoActivation.relu v x = output BatchTwoActivation.relu w x) ∧
      weightedSquaredNorm v ≤ (r+2:ℝ)*((d:ℝ)*((d:ℝ)+1))^((r+2:ℝ)⁻¹)*
        (m:ℝ)^((2*(r+1:ℝ))/(r+2:ℝ))*B^2 ∧
      (∀ k, weightedLayerEnergy v k ≤ ((d:ℝ)*((d:ℝ)+1))^((r+2:ℝ)⁻¹)*
        (m:ℝ)^((2*(r+1:ℝ))/(r+2:ℝ))*B^2) ∧ (∀ a, widthPaddedWeights hmN w a = 0 → v a = 0) := by
  let u := widthPaddedWeights hmN w
  have hN := hm.trans_le hmN
  have hpad (x : RealInput d) : output BatchTwoActivation.relu u x = output BatchTwoActivation.relu w x :=
    output_clonedWeights (by decide : 0 < 1) BatchTwoActivation.relu _ w x
  have hprod : ∏ i, weightedLayerEnergy u i = (d:ℝ)*(physicalProduct hm relu_zeroLipschitz w)^2 := by
    rw [weightedLayerEnergy_product hN relu_zeroLipschitz, physicalProduct_widthPadded hm hmN]
  by_cases hs : ∀ i, 0 < weightedLayerEnergy u i
  · obtain ⟨v, houtput, hv, hZero⟩ := balance_relu_real_input_zero_preserving u hs
    let e := (∏ j, weightedLayerEnergy u j)^((r+2:ℝ)⁻¹)
    let C := ((d:ℝ)*((d:ℝ)+1))^((r+2:ℝ)⁻¹)*
      (m:ℝ)^((2*(r+1:ℝ))/(r+2:ℝ))*B^2
    have hE : e ≤ C := by
      unfold e C
      rw [hprod]
      have hP := mul_le_mul_of_nonneg_left (relu_product_coefficient_bound hm w hw) (Nat.cast_nonneg d)
      rw [show (d:ℝ)*(((d:ℝ)+1)*(m:ℝ)^(2*(r+1))*B^(2*(r+2))) =
        ((d:ℝ)*((d:ℝ)+1))*(m:ℝ)^(2*(r+1))*B^(2*(r+2)) by ring] at hP
      apply (Real.rpow_le_rpow (by positivity) hP (by positivity)).trans_eq
      rw [Real.mul_rpow (by positivity) (by positivity), Real.mul_rpow (by positivity) (by positivity),
        ← Real.rpow_natCast_mul (Nat.cast_nonneg m), ← Real.rpow_natCast_mul hB]
      push_cast
      rw [show 2*(r+1:ℝ)*(r+2:ℝ)⁻¹ = (2*(r+1:ℝ))/(r+2:ℝ) by rfl,
        show 2*(r+2:ℝ)*(r+2:ℝ)⁻¹ = 2 by field_simp, Real.rpow_two]
    refine ⟨v, fun x => (houtput x).trans (hpad x), ?_, (fun k => (hv k).trans_le hE),hZero⟩
    rw [← weightedLayerEnergy_sum]
    simp_rw [hv]
    simp only [Finset.sum_const, Finset.card_univ, Fintype.card_sum, Fintype.card_fin,
      Fintype.card_bool, nsmul_eq_mul, Nat.cast_add, Nat.cast_ofNat]
    exact (mul_le_mul_of_nonneg_left hE (by positivity : 0 ≤ (r+2:ℝ))).trans_eq (by unfold C; ring)
  · push Not at hs
    obtain ⟨i, hi⟩ := hs
    have he : weightedLayerEnergy u i = 0 := le_antisymm hi (weightedLayerEnergy_nonneg u i)
    have hz := Finset.prod_eq_zero (Finset.mem_univ i) he
    rw [hprod, mul_eq_zero] at hz
    have hdR : (d:ℝ) ≠ 0 := by exact_mod_cast hd.ne'
    have hp : physicalProduct hm relu_zeroLipschitz w = 0 := by
      exact (pow_eq_zero_iff (by decide : 2 ≠ 0)).mp (hz.resolve_left hdR)
    refine ⟨0, fun x => ?_, ?_,?_,fun _ _ => rfl⟩
    · have hw0 := relu_product_trace hd hm w x
      have hv0 := relu_product_trace hd hN (0 : Weights d N r) x
      have hp0 : physicalProduct hN relu_zeroLipschitz (0 : Weights d N r) = 0 := by
        apply (pow_eq_zero_iff (by decide : 2 ≠ 0)).mp
        rw [physicalProduct_sq]
        simp
      rw [hp, mul_zero, mul_zero] at hw0
      rw [hp0, mul_zero, mul_zero] at hv0
      rw [abs_eq_zero.mp (le_antisymm hw0 (abs_nonneg _)),
        abs_eq_zero.mp (le_antisymm hv0 (abs_nonneg _))]
    · simp only [weightedSquaredNorm, Pi.zero_apply, zero_pow (by decide : 2 ≠ 0),
        Finset.sum_const_zero, mul_zero, add_zero]
      positivity
    · intro k
      cases k with
      | inl i => simp [weightedLayerEnergy]; positivity
      | inr b => cases b <;> simp [weightedLayerEnergy] <;> positivity

/-- Continuous-input zero padding and balancing preserve the teacher exactly
at every larger width, with its sharp energy cap from the paper. -/
theorem relu_teacher_balanced_layers {d m N r : ℕ} (hd : 0 < d) (hm : 0 < m) (hmN : m ≤ N)
    {B : ℝ} (hB : 0 ≤ B) (w : Weights d m r) (hw : boundedWeights B w) :
    ∃ v : Weights d N r, (∀ x, output BatchTwoActivation.relu v x = output BatchTwoActivation.relu w x) ∧
      weightedSquaredNorm v ≤ (r+2:ℝ)*((d:ℝ)*((d:ℝ)+1))^((r+2:ℝ)⁻¹)*
        (m:ℝ)^((2*(r+1:ℝ))/(r+2:ℝ))*B^2 ∧
      ∀ k, weightedLayerEnergy v k ≤ ((d:ℝ)*((d:ℝ)+1))^((r+2:ℝ)⁻¹)*
        (m:ℝ)^((2*(r+1:ℝ))/(r+2:ℝ))*B^2 := by
  obtain ⟨v,hv,hE,hLayer,_⟩ := relu_teacher_balanced_layers_zero_preserving hd hm hmN hB w hw
  exact ⟨v,hv,hE,hLayer⟩

theorem relu_teacher_balanced {d m N r : ℕ} (hd : 0 < d) (hm : 0 < m) (hmN : m ≤ N)
    {B : ℝ} (hB : 0 ≤ B) (w : Weights d m r) (hw : boundedWeights B w) :
    ∃ v : Weights d N r, (∀ x, output BatchTwoActivation.relu v x = output BatchTwoActivation.relu w x) ∧
      weightedSquaredNorm v ≤ (r+2:ℝ)*((d:ℝ)*((d:ℝ)+1))^((r+2:ℝ)⁻¹)*
        (m:ℝ)^((2*(r+1:ℝ))/(r+2:ℝ))*B^2 := by
  obtain ⟨v,hv,hSum,_⟩ := relu_teacher_balanced_layers hd hm hmN hB w hw
  exact ⟨v,hv,hSum⟩

end
end NeuralGeneralization.Agnostic
