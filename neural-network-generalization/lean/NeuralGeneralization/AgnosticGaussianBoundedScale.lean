import NeuralGeneralization.AgnosticGaussianBoundedOracle
import NeuralGeneralization.AgnosticGaussianUniversalSchedule

/-! The explicit statistical scale has the fourth logarithmic power
and linear input-dimension dependence of (AW1). -/

namespace NeuralGeneralization.Agnostic
open Filter MeasureTheory ProbabilityTheory Set BatchTwoContinuous ConcreteModel
open scoped NNReal BigOperators
open scoped Topology

noncomputable section
set_option maxHeartbeats 4100000
set_option backward.isDefEq.respectTransparency false

theorem gaussian_monotone_square_scale_le_log {d n : ℕ} (hn : 0 < n)
    {K δ L : ℝ} (hK : 0 ≤ K) (hδ : 0 < δ) (hδ₁ : δ ≤ 1) (hL : 6/δ ≤ L) :
    gaussianMonotoneSquareScale d n K δ ≤
      10^16*(193*K^2+1)*((d:ℝ)+1)*(Real.log (Real.exp 1*(n:ℝ)*L))^4/(n:ℝ) := by
  let v := gaussianWidthLog 1 n 1 δ
  let b := gaussianWidthSquareScale 1 n 1 δ
  let κ := K*Real.sqrt ((d:ℝ)+1)
  let u := squareLossShellConfidence n 0 δ
  let u' := squareLossShellConfidence n 0 (δ/2)
  let a := reluShellDeviation 1 0 n 0 (δ/2)
  let A := gaussianMonotoneSquareDeviation d n K δ
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn
  have hE : 1 ≤ Real.exp 1 := Real.one_le_exp zero_le_one
  have hv : 1 ≤ v := by
    have hBase : Real.exp 1 ≤ gaussianWidthBase 1 n 1/δ := by
      unfold gaussianWidthBase
      apply le_trans _ (le_div_self (by positivity) hδ hδ₁)
      exact (le_mul_of_one_le_right (Real.exp_pos _).le (by linarith only [hn₁])).trans
        (le_mul_of_one_le_right (by positivity) (by norm_num))
    simpa only [v,gaussianWidthLog,Real.log_exp] using Real.log_le_log (Real.exp_pos _) hBase
  have hv₀ : 0 ≤ v := zero_le_one.trans hv
  have hLogN : Real.log ((n:ℝ)+2) ≤ v := by
    unfold v gaussianWidthLog gaussianWidthBase
    apply Real.log_le_log (by positivity)
    apply le_trans _ (le_div_self (by positivity) hδ hδ₁)
    have h := le_mul_of_one_le_left (show 0 ≤ ((n:ℝ)+1)*((1:ℝ)+1+1) by positivity) hE
    nlinarith only [h,hn₁]
  have hLog : v ≤ Real.log (Real.exp 1*(n:ℝ)*L) := by
    unfold v gaussianWidthLog gaussianWidthBase
    apply Real.log_le_log (by positivity)
    have hN : ((n:ℝ)+1)*((1:ℝ)+1+1) ≤ (n:ℝ)*6 := by linarith only [hn₁]
    have he : Real.exp 1*((n:ℝ)+1)*((1:ℝ)+1+1)/δ =
        Real.exp 1*(((n:ℝ)+1)*((1:ℝ)+1+1)/δ) := by ring
    rw [show ((1:ℕ):ℝ) = 1 by norm_num,he,show Real.exp 1*(n:ℝ)*L = Real.exp 1*((n:ℝ)*L) by ring]
    apply mul_le_mul_of_nonneg_left _ (Real.exp_nonneg _)
    exact ((div_le_div_of_nonneg_right hN hδ.le).trans_eq (by ring : _ = (n:ℝ)*(6/δ))).trans
      (mul_le_mul_of_nonneg_left hL hnR.le)
  have hu : u ≤ u' := by
    unfold u u' squareLossShellConfidence
    apply add_le_add_right
    apply Real.log_le_log (by positivity)
    exact div_le_div_of_nonneg_left (by positivity) (by positivity) (by linarith only [hδ])
  have hU : 1 ≤ u := (square_loss_shell_confidence_tail (n := n) (J := 0) hδ hδ₁).1
  have hκ : 0 ≤ κ := by unfold κ; positivity
  have hκ₀ : 1 ≤ reluUnitCapacity 1 0 := by
    unfold reluUnitCapacity reluUnitAmplitude
    norm_num [reluDepthPower,Real.rpow_one]
    have h := Real.sqrt_le_sqrt (by norm_num : (1:ℝ) ≤ 2)
    nlinarith only [h,show Real.sqrt 1 = 1 by simp]
  have hV₀ : 0 ≤ reluUnitAmplitude 1 0 := by unfold reluUnitAmplitude; positivity
  have hV : 1 ≤ 1+reluUnitAmplitude 1 0 := by linarith only [hV₀]
  have hB : K^2 ≤ (κ*(1+reluUnitAmplitude 1 0))^2 := by
    apply pow_le_pow_left₀ hK _ 2
    have hD : 1 ≤ Real.sqrt ((d:ℝ)+1) := by
      have := Real.sqrt_le_sqrt (by linarith only [Nat.cast_nonneg (α := ℝ) d] : (1:ℝ) ≤ (d:ℝ)+1)
      rwa [Real.sqrt_one] at this
    exact (le_mul_of_one_le_right hK hD).trans (le_mul_of_one_le_right hκ hV)
  have hMono : A ≤ κ*a := by
    unfold A a gaussianMonotoneSquareDeviation reluShellDeviation
    rw [show κ*(2*squareLossDeviation n (reluUnitCapacity 1 0) ((1+reluUnitAmplitude 1 0)^2) u') =
        2*(κ*squareLossDeviation n (reluUnitCapacity 1 0) ((1+reluUnitAmplitude 1 0)^2) u') by ring,
      ← square_loss_deviation_scale hκ]
    apply mul_le_mul_of_nonneg_left _ (by norm_num)
    unfold squareLossDeviation squareLossComplexityRadius
    rw [show ((1+reluUnitAmplitude 1 0)*κ)^2 = (κ*(1+reluUnitAmplitude 1 0))^2 by ring]
    have hκ' : κ ≤ reluUnitCapacity 1 0*κ := le_mul_of_one_le_left hκ hκ₀
    have hSq := Real.sqrt_le_sqrt hB
    have hUs := Real.sqrt_le_sqrt hu
    have hC : 0 ≤ Real.log 2 := Real.log_nonneg (by norm_num)
    have hU₀ : 0 ≤ Real.sqrt u := Real.sqrt_nonneg _
    gcongr
  have hA : 0 ≤ A := by unfold A gaussianMonotoneSquareDeviation squareLossDeviation squareLossComplexityRadius; positivity
  have hBig := (gaussian_width_scales (d := 1) (n := n) (by decide) hn
    (show (1:ℝ) ≤ 1 from le_rfl) hδ hδ₁)
  obtain ⟨_,hB₁,hB₂,_,_,_,_,_,_,_⟩ := hBig
  have ha : a^2 ≤ b := by
    have h := reluShellDeviation_nonneg (d := 1) (r := 0) (n := n) (J := 0) (by decide) (δ := δ/2)
    exact (pow_le_pow_left₀ h (by linarith only [h] : a ≤ 2*a) 2).trans hB₁
  have hAB : A^2 ≤ K^2*((d:ℝ)+1)*b := by
    apply (pow_le_pow_left₀ hA hMono 2).trans
    rw [mul_pow,show κ^2 = K^2*((d:ℝ)+1) by unfold κ; rw [mul_pow,Real.sq_sqrt (by positivity)]]
    exact mul_le_mul_of_nonneg_left ha (by positivity)
  have hV4 : Real.log ((n:ℝ)+2) ≤ v^4 := hLogN.trans
    (by simpa only [pow_one] using pow_le_pow_right₀ hv (by decide : 1 ≤ 4))
  have hNv : Real.log ((n:ℝ)+2)/(n:ℝ) ≤ b := by
    have h := div_le_div_of_nonneg_right hV4 hnR.le
    exact h.trans (div_le_div_of_nonneg_right
      (le_mul_of_one_le_left (pow_nonneg hv₀ _) (by norm_num : (1:ℝ) ≤ 10^16)) hnR.le)
  have hB' : gaussianMonotoneSquareScale d n K δ ≤ (193*K^2+1)*((d:ℝ)+1)*b := by
    have hN := mul_le_mul_of_nonneg_left hNv (show 0 ≤ 192*K^2*((d:ℝ)+1) by positivity)
    have hd₀ : 1 ≤ (d:ℝ)+1 := by linarith only [Nat.cast_nonneg (α := ℝ) d]
    have hb : 0 ≤ b := (one_div_nonneg.mpr hnR.le).trans hB₂
    change A^2+192*K^2*((d:ℝ)+1)*Real.log ((n:ℝ)+2)/(n:ℝ)+1/(n:ℝ) ≤ _
    calc
      _ ≤ (K^2*((d:ℝ)+1)*b+192*K^2*((d:ℝ)+1)*b)+((d:ℝ)+1)*b :=
        add_le_add (add_le_add hAB (hN.trans_eq' (by ring)))
          (hB₂.trans (le_mul_of_one_le_left hb hd₀))
      _ = _ := by ring
  apply hB'.trans
  have h := div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_left (pow_le_pow_left₀ hv₀ hLog 4)
    (by norm_num : 0 ≤ (10:ℝ)^16)) hnR.le
  have h₁ := mul_le_mul_of_nonneg_left h (show 0 ≤ (193*K^2+1)*((d:ℝ)+1) by positivity)
  exact h₁.trans_eq (by ring)

theorem gaussian_bounded_clone_resource_ge_one {d k n : ℕ} (w : Weights d k 0) (L : ℝ) :
    1 ≤ gaussianBoundedCloneResource n w L := by
  have hU : 1 ≤ gaussianBoundedCloneBase n w L := by
    unfold gaussianBoundedCloneBase
    apply one_le_mul_of_one_le_of_one_le
    · apply one_le_mul_of_one_le_of_one_le
      · exact one_le_mul_of_one_le_of_one_le (Real.one_le_exp zero_le_one)
          (by linarith only [Nat.cast_nonneg (α := ℝ) n])
      · linarith only [shallow_readout_variation_nonneg w]
    · linarith only [Real.sqrt_nonneg L]
  have hG := (sq_nonneg _).trans (gaussian_bounded_clone_energy_ge_variation w)
  have hL := mul_nonneg (show 0 ≤ (d:ℝ)+2 by positivity) (Real.log_nonneg hU)
  unfold gaussianBoundedCloneResource
  linarith only [hG,hL]

theorem gaussian_monotone_square_scale_pos {d n : ℕ} (hn : 0 < n) (K δ : ℝ) :
    0 < gaussianMonotoneSquareScale d n K δ := by
  have hLog : 0 ≤ Real.log ((n:ℝ)+2) := Real.log_nonneg
    (by linarith only [Nat.cast_nonneg (α := ℝ) n])
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  unfold gaussianMonotoneSquareScale
  positivity

theorem shallow_gaussian_bounded_balanced_scale {d n k : ℕ}
    (hd : 0 < d) (hn : 0 < n) (hk : 0 < k)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) (hY : Integrable (fun z => z.2^2) D)
    {φ : ℝ → ℝ} (hφm : Monotone φ) {a : ℝ≥0} (hφ : LipschitzWith a φ) {K : ℝ}
    (hK : 0 < K) (hB : ∀ s, |φ s| ≤ K)
    {M δ : ℝ} (hM : 0 ≤ M) (hMY : (∫ z,z.2^2 ∂D) ≤ M) (hδ : 0 < δ) (hδ₁ : δ < 1/2)
    (w₀ : Weights d k 0) :
    let L := 16*(M+1)/δ
    let b := gaussianMonotoneSquareScale d n K δ
    let T := gaussianBoundedCloneResource n w₀ L
    let l := 256*Real.sqrt (L*b/T)
    T*L*b ≤ 1/(256:ℝ)^2 →
    0 < l ∧ l ≤ 1 ∧
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, ∀ {N : ℕ}, k ≤ N → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
        let f := output (N := N) (r := 0) (d := d) φ
        let π := gibbs (smallPrior d N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*l*ν/N)
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ risk D (output φ w₀)+
            (256*(2*gaussianBoundedCloneConstant a K+2)+137/256)*Real.sqrt (L*b*T)+
            6/((n:ℝ)+1)^30 := by
  intro L b T l hSmall
  have hL : 1 ≤ L := (show (1:ℝ) ≤ 16*(M+1) by linarith only [hM]).trans
    (le_div_self (by positivity) hδ (by linarith only [hδ₁]))
  have hL₀ : 0 < L := zero_lt_one.trans_le hL
  have hT : 1 ≤ T := gaussian_bounded_clone_resource_ge_one w₀ L
  have hT₀ : 0 < T := zero_lt_one.trans_le hT
  have hb : 0 < b := gaussian_monotone_square_scale_pos (d := d) hn K δ
  let q := Real.sqrt (L*b/T)
  have hq : 0 < q := by unfold q; positivity
  have hl : 0 < l := by change 0 < 256*q; positivity
  have hq₂ : q^2 = L*b/T := Real.sq_sqrt (by positivity)
  have hLT : b*T ≤ L := by
    calc
      _ ≤ (b*T)*L := le_mul_of_one_le_right (by positivity) hL
      _ = T*L*b := by ring
      _ ≤ 1/(256:ℝ)^2 := hSmall
      _ ≤ 1 := by norm_num
      _ ≤ L := hL
  have hScale : 256*b ≤ l := by
    apply mul_le_mul_of_nonneg_left _ (by norm_num)
    change b ≤ q
    apply (sq_le_sq₀ hb.le hq.le).1
    rw [hq₂]
    apply (le_div_iff₀ hT₀).2
    calc
      b^2*T = b*(b*T) := by ring
      _ ≤ b*L := mul_le_mul_of_nonneg_left hLT hb.le
      _ = L*b := mul_comm _ _
  have hl₁ : l ≤ 1 := by
    change 256*q ≤ 1
    have hSq : q^2 ≤ (1/256:ℝ)^2 := by
      rw [hq₂]
      have h := div_le_self (show 0 ≤ L*b by positivity) hT
      have hC := le_mul_of_one_le_left (show 0 ≤ L*b by positivity) hT
      calc
        _ ≤ L*b := h
        _ ≤ T*(L*b) := hC
        _ = T*L*b := by ring
        _ ≤ 1/(256:ℝ)^2 := hSmall
        _ = _ := by norm_num
    have h := (sq_le_sq₀ hq.le (by norm_num : 0 ≤ (1/256:ℝ))).1 hSq
    linarith only [h]
  have hS : q*T = Real.sqrt (L*b*T) := by
    apply (sq_eq_sq₀ (by positivity) (Real.sqrt_nonneg _)).1
    rw [mul_pow,hq₂,Real.sq_sqrt (by positivity)]
    field_simp
  have hFirst : l*T = 256*Real.sqrt (L*b*T) := by
    change 256*q*T = _
    rw [mul_assoc,hS]
  have hSecond : L*b/l = Real.sqrt (L*b*T)/256 := by
    have he : L*b = q^2*T := ((eq_div_iff hT₀.ne').1 hq₂).symm
    change L*b/(256*q) = _
    rw [← hS,he]
    field_simp
  obtain ⟨E,hE,hPr,hComp⟩ := shallow_gaussian_bounded_finite_variance_oracle hd hn hk D hD hY hφm hφ hK hB
    hM hMY hδ hδ₁ w₀
  refine ⟨hl,hl₁,E,hE,hPr,?_⟩
  intro S hS N hN ν hν hν₁ f π
  obtain ⟨hMean,hRisk⟩ := hComp S hS hN hν hν₁ hScale
  refine ⟨hMean,hRisk.trans_eq ?_⟩
  change risk D (output φ w₀)+(2*gaussianBoundedCloneConstant a K+2)*l*T+137*L*b/l+
      6/((n:ℝ)+1)^30 = _
  rw [mul_assoc,hFirst,show 137*L*b/l = 137*(L*b/l) by ring,hSecond]
  ring

end
end NeuralGeneralization.Agnostic
