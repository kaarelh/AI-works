import NeuralGeneralization.AgnosticGaussianBoundedScale
import NeuralGeneralization.AgnosticAdaptiveTeacherClasses

/-! A deterministic likelihood schedule and the growing coefficient box
for shallow bounded monotone networks with finite-variance labels. -/

namespace NeuralGeneralization.Agnostic
open Filter MeasureTheory ProbabilityTheory Set BatchTwoContinuous ConcreteModel
open scoped Topology NNReal BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 5300000

theorem gaussian_bounded_fixed_log_scale (d : ℕ) {K L δ : ℝ} (hK : 0 ≤ K)
    (hδ : 0 < δ) (hδ₁ : δ ≤ 1) (hL : 6/δ ≤ L) :
    ∃ C > (0:ℝ), ∀ {n : ℕ}, 0 < n →
      gaussianMonotoneSquareScale d n K δ ≤ C*(rawSampleLog n)^4/(n:ℝ) := by
  let c := Real.exp 1*L
  have hL₁ : 1 ≤ L := (show (1:ℝ) ≤ 6 by norm_num).trans ((le_div_self (by norm_num) hδ hδ₁).trans hL)
  have hc : 1 ≤ c := one_le_mul_of_one_le_of_one_le (Real.one_le_exp zero_le_one) hL₁
  let A := 1+Real.log c
  let C := 10^16*(193*K^2+1)*((d:ℝ)+1)*A^4
  have hA : 0 < A := by unfold A; linarith only [Real.log_nonneg hc]
  refine ⟨C,by unfold C; positivity,?_⟩
  intro n hn
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hLog₀ : 0 ≤ Real.log (Real.exp 1*(n:ℝ)*L) := by
    apply Real.log_nonneg
    rw [show Real.exp 1*(n:ℝ)*L = c*(n:ℝ) by unfold c; ring]
    exact one_le_mul_of_one_le_of_one_le hc (by exact_mod_cast hn)
  have hLog : Real.log (Real.exp 1*(n:ℝ)*L) ≤ A*rawSampleLog n := by
    rw [show Real.exp 1*(n:ℝ)*L = c*(n:ℝ) by unfold c; ring,
      Real.log_mul (ne_of_gt (zero_lt_one.trans_le hc)) hnR.ne']
    have hN : Real.log (n:ℝ) ≤ rawSampleLog n := by
      have h := Real.log_le_log hnR (by linarith : (n:ℝ) ≤ (n:ℝ)+2)
      unfold rawSampleLog
      linarith only [h]
    have hC := le_mul_of_one_le_right (Real.log_nonneg hc) (raw_sample_log_ge_one n)
    unfold A
    nlinarith only [hN,hC]
  apply (gaussian_monotone_square_scale_le_log (d := d) hn hK hδ hδ₁ hL).trans
  have hP := pow_le_pow_left₀ hLog₀ hLog 4
  rw [mul_pow] at hP
  exact (div_le_div_of_nonneg_right
    (mul_le_mul_of_nonneg_left hP (by positivity : 0 ≤ 10^16*(193*K^2+1)*((d:ℝ)+1))) hnR.le).trans_eq
    (by unfold C; ring)

theorem gaussian_bounded_clone_resource_of_cap (d : ℕ) {B L : ℝ} (hB : 1 ≤ B) (hL : 1 ≤ L) :
    ∃ C > (0:ℝ), ∀ {n k : ℕ}, 0 < n → 0 < k → (k:ℝ) ≤ (n:ℝ)^(1/4:ℝ) →
      ∀ w : Weights d k 0, boundedWeights B w →
      gaussianBoundedCloneResource n w L ≤ C*rawSampleLog n*(n:ℝ)^(1/2:ℝ) := by
  let a := Real.exp 1*(B+1)*(Real.sqrt L+1)
  let C := 1+(d:ℝ)*((d:ℝ)+1)*B^2+2*B^2+((d:ℝ)+2)*(Real.log a+2)
  have ha : 1 ≤ a := one_le_mul_of_one_le_of_one_le
    (one_le_mul_of_one_le_of_one_le (Real.one_le_exp zero_le_one) (by linarith only [hB]))
    (by linarith only [Real.sqrt_nonneg L])
  have hLoga : 0 ≤ Real.log a := Real.log_nonneg ha
  refine ⟨C,by unfold C; positivity,?_⟩
  intro n k hn hk hkn w hw
  let s := rawSampleLog n
  let x := (n:ℝ)^(1/2:ℝ)
  have hnR : 1 ≤ (n:ℝ) := by exact_mod_cast hn
  have hx : 1 ≤ x := Real.one_le_rpow hnR (by norm_num)
  have hs : 1 ≤ s := raw_sample_log_ge_one n
  have hxs : 1 ≤ s*x := one_le_mul_of_one_le_of_one_le hs hx
  have hkR : 0 < (k:ℝ) := Nat.cast_pos.mpr hk
  have hsq (i : WeightIndex d k 0) : (w i)^2 ≤ B^2 := by
    rw [← sq_abs]
    exact pow_le_pow_left₀ (abs_nonneg _) (hw i) 2
  have hRows : (∑ i : Fin k,∑ j : Fin (d+1),(w (.inl (i,j)))^2) ≤ (k:ℝ)*((d:ℝ)+1)*B^2 := by
    calc
      _ ≤ ∑ _i : Fin k,∑ _j : Fin (d+1),B^2 :=
        Finset.sum_le_sum fun i _ => Finset.sum_le_sum fun j _ => hsq _
      _ = _ := by simp [nsmul_eq_mul]; ring
  have hRead : (∑ i : Fin k,(w (.inr (.inr i)))^2) ≤ (k:ℝ)*B^2 := by
    calc
      _ ≤ ∑ _i : Fin k,B^2 := Finset.sum_le_sum fun i _ => hsq _
      _ = _ := by simp [nsmul_eq_mul]
  have hEnergy : gaussianBoundedCloneEnergy w ≤ (d:ℝ)*((d:ℝ)+1)*B^2+2*B^2*x := by
    have hkSq : (k:ℝ)^2 ≤ x := by
      have h := pow_le_pow_left₀ hkR.le hkn 2
      rwa [← Real.rpow_mul_natCast (Nat.cast_nonneg n),show (1/4:ℝ)*↑(2:ℕ) = 1/2 by norm_num] at h
    unfold gaussianBoundedCloneEnergy
    calc
      _ ≤ (d:ℝ)/k*((k:ℝ)*((d:ℝ)+1)*B^2)+2*(k:ℝ)*((k:ℝ)*B^2) :=
        add_le_add (mul_le_mul_of_nonneg_left hRows (by positivity)) (mul_le_mul_of_nonneg_left hRead (by positivity))
      _ = (d:ℝ)*((d:ℝ)+1)*B^2+2*B^2*(k:ℝ)^2 := by field_simp
      _ ≤ _ := add_le_add_right (mul_le_mul_of_nonneg_left hkSq (by positivity)) _
  have hV : shallowReadoutVariation w ≤ (k:ℝ)*B := by
    unfold shallowReadoutVariation
    exact (Finset.sum_le_sum (fun i _ => hw (.inr (.inr i)))).trans_eq (by simp [nsmul_eq_mul])
  have hkN : (k:ℝ) ≤ (n:ℝ) := hkn.trans (by
    calc
      (n:ℝ)^(1/4:ℝ) ≤ (n:ℝ)^(1:ℝ) := Real.rpow_le_rpow_of_exponent_le hnR (by norm_num)
      _ = (n:ℝ) := Real.rpow_one _)
  have hU : gaussianBoundedCloneBase n w L ≤ a*((n:ℝ)+1)^2 := by
    have h : shallowReadoutVariation w+1 ≤ (B+1)*((n:ℝ)+1) := by
      have hT := mul_le_mul_of_nonneg_right hkN (zero_le_one.trans hB)
      nlinarith only [hV,hT,hB,hnR]
    unfold gaussianBoundedCloneBase
    exact (mul_le_mul_of_nonneg_right
      (mul_le_mul_of_nonneg_left h (by positivity : 0 ≤ Real.exp 1*((n:ℝ)+1)))
      (by positivity : 0 ≤ Real.sqrt L+1)).trans_eq (by unfold a; ring)
  have hLog : Real.log (gaussianBoundedCloneBase n w L) ≤ (Real.log a+2)*s := by
    have h := Real.log_le_log (by unfold gaussianBoundedCloneBase; positivity [shallow_readout_variation_nonneg w]) hU
    rw [Real.log_mul (ne_of_gt (zero_lt_one.trans_le ha)) (by positivity),Real.log_pow] at h
    have h' := Real.log_le_log (by positivity : 0 < (n:ℝ)+1)
      (show (n:ℝ)+1 ≤ (n:ℝ)+2 by linarith)
    have ht : Real.log ((n:ℝ)+1) ≤ s := by unfold s rawSampleLog; linarith only [h']
    norm_num only [Nat.cast_ofNat] at h
    nlinarith only [h,ht,le_mul_of_one_le_right hLoga hs]
  have hR := mul_le_mul_of_nonneg_left hLog (show 0 ≤ (d:ℝ)+2 by positivity)
  have hD : 0 ≤ (d:ℝ)*((d:ℝ)+1)*B^2 := by positivity
  have hTerm1 : (d:ℝ)*((d:ℝ)+1)*B^2 ≤ (d:ℝ)*((d:ℝ)+1)*B^2*(s*x) :=
    le_mul_of_one_le_right hD hxs
  have hTerm2 : 2*B^2*x ≤ 2*B^2*(s*x) :=
    (le_mul_of_one_le_left (by positivity : 0 ≤ 2*B^2*x) hs).trans_eq (by ring)
  have hTerm3 : ((d:ℝ)+2)*((Real.log a+2)*s) ≤ ((d:ℝ)+2)*(Real.log a+2)*(s*x) :=
    (le_mul_of_one_le_right (by positivity : 0 ≤ ((d:ℝ)+2)*((Real.log a+2)*s)) hx).trans_eq (by ring)
  change 1+gaussianBoundedCloneEnergy w+((d:ℝ)+2)*Real.log (gaussianBoundedCloneBase n w L) ≤ C*s*x
  unfold C
  nlinarith only [hEnergy,hR,hTerm1,hTerm2,hTerm3,hxs]

theorem shallow_bounded_finite_variance_minimizer {d k : ℕ}
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hY : Integrable (fun z => z.2^2) D) {φ : ℝ → ℝ} (hφ : Continuous φ) {K : ℝ}
    (hK : 0 ≤ K) (hBnd : ∀ s, |φ s| ≤ K) {B : ℝ} (hB : 0 ≤ B) :
    ∃ w : Weights d k 0, boundedWeights B w ∧ risk D (output φ w) =
      sInf (risk D ∘ output φ '' {v : Weights d k 0 | boundedWeights B v}) := by
  let A := {v : Weights d k 0 | boundedWeights B v}
  let R := fun v : Weights d k 0 => risk D (output φ v)
  have hC : Continuous R := by
    apply continuous_iff_continuousAt.mpr
    intro w
    let U := K*(shallowReadoutVariation w+1)
    have hTV : Continuous (shallowReadoutVariation : Weights d k 0 → ℝ) :=
      continuous_finsetSum _ fun i _ =>
        (continuous_apply (.inr (.inr i) : WeightIndex d k 0)).abs
    have hA : ∀ᶠ v in 𝓝 w, shallowReadoutVariation v < shallowReadoutVariation w+1 :=
      hTV.continuousAt.eventually (gt_mem_nhds (by linarith))
    unfold R risk ContinuousAt
    apply tendsto_integral_filter_of_dominated_convergence (bound := fun z => 2*(U^2+z.2^2))
    · exact Eventually.of_forall fun v =>
        ((((continuous_output_input hφ v).measurable.comp measurable_fst).sub measurable_snd).pow_const
          2).aestronglyMeasurable
    · filter_upwards [hA] with v hv
      exact ae_of_all _ fun z => by
        rw [Real.norm_of_nonneg (sq_nonneg _)]
        have hOut : |output φ v z.1| ≤ U := by
          rw [shallow_output_eq_ridge_sum]
          exact (bounded_ridge_sum_abs hBnd _ _ _).trans (mul_le_mul_of_nonneg_left hv.le hK)
        have hs := pow_le_pow_left₀ (abs_nonneg _) hOut 2
        rw [sq_abs] at hs
        nlinarith only [hs,sq_nonneg (output φ v z.1+z.2)]
    · exact ((integrable_const _).add hY).const_mul _
    · exact Eventually.of_forall fun z =>
        (((continuous_output_weights hφ z.1).sub continuous_const).pow 2).continuousAt
  have hZero : (0 : Weights d k 0) ∈ A := by
    intro i
    simpa only [Pi.zero_apply,abs_zero] using hB
  obtain ⟨w,hw,hm⟩ := (boundedWeights_isCompact B).exists_isMinOn ⟨0,hZero⟩ hC.continuousOn
  refine ⟨w,hw,?_⟩
  change R w = sInf (R '' A)
  exact (IsLeast.csInf_eq ⟨mem_image_of_mem _ hw,fun _ ht => by
    rcases ht with ⟨v,hv,rfl⟩
    exact hm hv⟩).symm

theorem shallow_gaussian_bounded_growing_width {d : ℕ} (hd : 0 < d)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) (hY : Integrable (fun z => z.2^2) D)
    {φ : ℝ → ℝ} (hφm : Monotone φ) {a : ℝ≥0} (hφ : LipschitzWith a φ) {K : ℝ}
    (hK : 0 < K) (hB : ∀ s, |φ s| ≤ K)
    {M δ B : ℝ} (hM : 0 ≤ M) (hMY : (∫ z,z.2^2 ∂D) ≤ M) (hδ : 0 < δ) (hδ₁ : δ < 1/2) (hCap : 1 ≤ B) :
    ∃ C > (0:ℝ), ∃ n₀ : ℕ, ∀ {n : ℕ}, n₀ ≤ n →
      let k := ⌊(n:ℝ)^(1/4:ℝ)⌋₊
      let R := sInf (risk D ∘ output φ '' {w : Weights d k 0 | boundedWeights B w})
      let l := (n:ℝ)^(-(3/4):ℝ)
      ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
        ∀ S ∉ E, ∀ {N : ℕ}, k ≤ N → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
          let f := output (N := N) (r := 0) (d := d) φ
          let π := gibbs (smallPrior d N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*l*ν/N)
          risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
            (∫ w,risk D (f w) ∂π) ≤ R+C*(rawSampleLog n)^4*(n:ℝ)^(-(1/4):ℝ) := by
  let L := 16*(M+1)/δ
  let C₀ := 2*gaussianBoundedCloneConstant a K+2
  have hδ' : δ ≤ 1 := by linarith only [hδ₁]
  have hL : 1 ≤ L := (show (1:ℝ) ≤ 16*(M+1) by linarith only [hM]).trans (le_div_self (by positivity) hδ hδ')
  have hLL : 6/δ ≤ L := div_le_div_of_nonneg_right (by linarith only [hM]) hδ.le
  obtain ⟨C,hC,hBound⟩ := gaussian_bounded_fixed_log_scale d hK.le hδ hδ' hLL
  obtain ⟨E,hE,hRsrc⟩ := gaussian_bounded_clone_resource_of_cap d hCap hL
  obtain ⟨n₀,hn₀⟩ := eventually_atTop.1
    (raw_sample_log_eventually_absorbed (768*C) (by positivity) 4 (show (0:ℝ) < 1/4 by norm_num))
  have hC₀ : 0 ≤ C₀ := by
    unfold C₀ gaussianBoundedCloneConstant
    have h := Real.log_nonneg (show 1 ≤ 2*(a:ℝ)+K+1 by linarith only [NNReal.coe_nonneg a,hK])
    linarith only [h]
  refine ⟨C₀*E+137*L*C+6,by positivity,max 1 n₀,?_⟩
  intro n hn k R l
  have hn' : 0 < n := (le_max_left _ _).trans hn
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn'
  have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn'
  let s := rawSampleLog n
  let Y := (n:ℝ)^(-(1/4):ℝ)
  let b := gaussianMonotoneSquareScale d n K δ
  have hs : 1 ≤ s := raw_sample_log_ge_one n
  have hY' : 0 < Y := by unfold Y; positivity
  have hl : 0 < l := by unfold l; positivity
  have hk : 0 < k := by
    change 1 ≤ ⌊(n:ℝ)^(1/4:ℝ)⌋₊
    exact Nat.le_floor (by simpa only [Nat.cast_one] using Real.one_le_rpow hn₁ (by norm_num : (0:ℝ) ≤ 1/4))
  have hkN : (k:ℝ) ≤ (n:ℝ)^(1/4:ℝ) := Nat.floor_le (Real.rpow_nonneg hnR.le _)
  have hAdmissible : 256*b ≤ l := by
    have hm := hn₀ n ((le_max_right _ _).trans hn)
    have h := hm.trans (raw_sample_rpow_convert hn' (by norm_num : (0:ℝ) ≤ 1/4) (by norm_num))
    have he : 256*C*s^4 ≤ (n:ℝ)^(1/4:ℝ) := by change 768*C*s^4 ≤ 3*(n:ℝ)^(1/4:ℝ) at h; linarith only [h]
    have hLambda : l = (n:ℝ)^(1/4:ℝ)/(n:ℝ) := by
      calc
        l = (n:ℝ)^((1/4:ℝ)-1) := by norm_num [l]
        _ = (n:ℝ)^(1/4:ℝ)/(n:ℝ) := by rw [Real.rpow_sub hnR,Real.rpow_one]
    exact (mul_le_mul_of_nonneg_left (hBound hn') (by norm_num : 0 ≤ (256:ℝ))).trans
      (by rw [hLambda,← mul_div_assoc,← mul_assoc]; exact div_le_div_of_nonneg_right he hnR.le)
  obtain ⟨w,hw,hRw⟩ := shallow_bounded_finite_variance_minimizer (k := k) D hY hφ.continuous hK.le hB
    (zero_le_one.trans hCap)
  obtain ⟨F,hF,hProb,hOracle⟩ := shallow_gaussian_bounded_finite_variance_oracle hd hn' hk D hD hY hφm hφ hK hB
    hM hMY hδ hδ₁ w
  have hrisk : risk D (output φ w) = R := hRw
  refine ⟨F,hF,hProb,?_⟩
  intro S hS N hN ν hν hν₁ f π
  obtain ⟨hMean,hRisk⟩ := hOracle S hS hN hν hν₁ hAdmissible
  have h₁ : C₀*l*gaussianBoundedCloneResource n w L ≤ C₀*E*s^4*Y := by
    have h := hRsrc hn' hk hkN w hw
    have he : l*(n:ℝ)^(1/2:ℝ) = Y := by unfold l Y; rw [← Real.rpow_add hnR]; norm_num
    calc
      _ ≤ (C₀*l)*(E*s*(n:ℝ)^(1/2:ℝ)) := mul_le_mul_of_nonneg_left h (mul_nonneg hC₀ hl.le)
      _ = C₀*E*s*Y := by rw [← he]; ring
      _ ≤ _ := by
        rw [mul_assoc (C₀*E),mul_assoc (C₀*E)]
        apply mul_le_mul_of_nonneg_left _ (by positivity)
        apply mul_le_mul_of_nonneg_right _ hY'.le
        simpa only [pow_one] using pow_le_pow_right₀ hs (by decide : 1 ≤ 4)
  have h₂ : 137*L*b/l ≤ 137*L*C*s^4*Y := by
    have he : ((n:ℝ)*l)⁻¹ = Y := by
      have hEq : (n:ℝ)*l = (n:ℝ)^(1/4:ℝ) := by
        calc
          _ = (n:ℝ)^(1:ℝ)*l := by rw [Real.rpow_one]
          _ = _ := by unfold l; rw [← Real.rpow_add hnR]; norm_num
      rw [hEq,← Real.rpow_neg hnR.le]
    have h := div_le_div_of_nonneg_right
      (mul_le_mul_of_nonneg_left (hBound hn') (by positivity : 0 ≤ 137*L)) hl.le
    change 137*L*b/l ≤ _ at h
    exact h.trans_eq (by rw [mul_div_assoc,div_div,div_eq_mul_inv,he]; ring)
  have h₃ : 6/((n:ℝ)+1)^30 ≤ 6*s^4*Y := by
    have hN : (n:ℝ) ≤ ((n:ℝ)+1)^30 := by
      have h₀ : 1 ≤ (n:ℝ)+1 := by linarith only [hn₁]
      exact (show (n:ℝ) ≤ (n:ℝ)+1 by linarith).trans
        (by simpa only [pow_one] using pow_le_pow_right₀ h₀ (by decide : 1 ≤ 30))
    have hY : 1/(n:ℝ) ≤ Y := by
      calc
        _ = ((n:ℝ)^(1:ℝ))⁻¹ := by rw [Real.rpow_one,one_div]
        _ = (n:ℝ)^(-1:ℝ) := (Real.rpow_neg hnR.le _).symm
        _ ≤ _ := Real.rpow_le_rpow_of_exponent_le hn₁ (by norm_num)
    have hs' : 1 ≤ s^4 := one_le_pow₀ hs
    calc
      _ ≤ 6/(n:ℝ) := div_le_div_of_nonneg_left (by norm_num) hnR hN
      _ ≤ 6*Y := by simpa only [mul_one_div] using mul_le_mul_of_nonneg_left hY (by norm_num : 0 ≤ (6:ℝ))
      _ ≤ _ := mul_le_mul_of_nonneg_right (le_mul_of_one_le_right (by norm_num) hs') hY'.le
  refine ⟨hMean,hRisk.trans ?_⟩
  change risk D (output φ w)+C₀*l*gaussianBoundedCloneResource n w L+137*L*b/l+6/((n:ℝ)+1)^30 ≤
    R+(C₀*E+137*L*C+6)*s^4*Y
  rw [hrisk]
  exact (add_le_add (add_le_add (add_le_add (le_refl R) h₁) h₂) h₃).trans_eq (by ring)

end
end NeuralGeneralization.Agnostic
