import NeuralGeneralization.AgnosticGaussianBoundedOnEvent

/-! The finite-variance oracle for shallow bounded monotone activations,
at every width that can hold the teacher. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set BatchTwoContinuous ConcreteModel
open scoped BigOperators NNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 5700000

def gaussianMonotoneSquareScale (d n : ℕ) (K δ : ℝ) : ℝ :=
  (gaussianMonotoneSquareDeviation d n K δ)^2+
    192*K^2*((d:ℝ)+1)*Real.log ((n:ℝ)+2)/(n:ℝ)+1/(n:ℝ)

private theorem iid_bounded_teacher_empirical_moment {X : Type*} [MeasurableSpace X]
    {n : ℕ} (hn : 0 < n) (D : Measure (X × ℝ)) [IsProbabilityMeasure D]
    (g : X → ℝ) (hg : Measurable g) (hI : Integrable (fun z => (z.2-g z.1)^2) D) :
    Integrable (fun S : Fin n → X × ℝ => empiricalRisk S g) (iid D n) ∧
      (∫ S, empiricalRisk S g ∂iid D n) = risk D g := by
  let a : X × ℝ → ℝ := fun z => z.2-g z.1
  let F := rawRelabel a
  let Q := D.map F
  have hF : Measurable F := raw_relabel_measurable (measurable_snd.sub (hg.comp measurable_fst))
  letI : IsProbabilityMeasure Q := Measure.isProbabilityMeasure_map hF.aemeasurable
  have hQ : Integrable (fun z => z.2^2) Q :=
    (integrable_map_measure (measurable_snd.pow_const 2).aestronglyMeasurable hF.aemeasurable).mpr hI
  obtain ⟨hZ,hR⟩ := iid_empirical_label_second_moment (n := n) hn Q hQ
  let G (S : Fin n → X × ℝ) := fun i => F (S i)
  have hG : MeasurePreserving G (iid D n) (iid Q n) :=
    measurePreserving_pi (fun _ : Fin n => D) (fun _ => Q) (fun _ => ⟨hF,rfl⟩)
  have he (S : Fin n → X × ℝ) : empiricalRisk S g = empiricalRisk (G S) (fun _ => 0) := by
    exact (empirical_risk_residual_relabel S g g).2.symm
  simp_rw [he]
  refine ⟨hG.integrable_comp_of_integrable hZ,?_⟩
  have hMP : AEStronglyMeasurable (fun S : Fin n → X × ℝ => empiricalRisk S (fun _ => 0)) ((iid D n).map G) := by
    rw [hG.map_eq]
    exact hZ.aestronglyMeasurable
  have hi := integral_map hG.aemeasurable hMP
  rw [hG.map_eq,hR] at hi
  rw [← hi]
  have ht := integral_map (μ := D) hF.aemeasurable (measurable_snd.pow_const 2).aestronglyMeasurable
  change (∫ z : X × ℝ,z.2^2 ∂Q) = ∫ z,(z.2-g z.1)^2 ∂D at ht
  unfold risk
  have he' (z : X × ℝ) : (z.2-g z.1)^2 = (g z.1-z.2)^2 := by ring
  simpa only [he'] using ht

private theorem gaussian_bounded_residual_integrable {d k : ℕ}
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hY : Integrable (fun z => z.2^2) D)
    {φ : ℝ → ℝ} (hφ : Continuous φ) {K : ℝ} (hB : ∀ s, |φ s| ≤ K) (w : Weights d k 0) :
    Integrable (fun z => (z.2-output φ w z.1)^2) D := by
  let g := output φ w
  let V := shallowReadoutVariation w
  have hg : Measurable g := (continuous_output_input hφ w).measurable
  have hD := (hY.const_mul 2).add (integrable_const (2*(K*V)^2))
  apply hD.mono' ((measurable_snd.sub (hg.comp measurable_fst)).pow_const 2).aestronglyMeasurable
  exact ae_of_all _ fun z => by
    rw [Real.norm_of_nonneg (sq_nonneg _)]
    change (z.2-g z.1)^2 ≤ 2*z.2^2+2*(K*V)^2
    have h : |g z.1| ≤ K*V := by
      unfold g
      rw [shallow_output_eq_ridge_sum]
      exact bounded_ridge_sum_abs hB _ _ _
    have hs := pow_le_pow_left₀ (abs_nonneg _) h 2
    rw [sq_abs] at hs
    nlinarith only [hs,sq_nonneg (z.2+g z.1)]

theorem gaussian_bounded_finite_variance_sample_event {d n k : ℕ}
    (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) (hY : Integrable (fun z => z.2^2) D)
    {φ : ℝ → ℝ} (hφm : Monotone φ) {a : ℝ≥0} (hφ : LipschitzWith a φ) {K : ℝ}
    (hK : 0 < K) (hB : ∀ s, |φ s| ≤ K)
    {M δ : ℝ} (hM : 0 ≤ M) (hδ : 0 < δ) (hδ₁ : δ < 1/2) (w₀ : Weights d k 0)
    (hR : risk D (output φ w₀) ≤ M+1) :
    let L := 16*(M+1)/δ
    let b := gaussianMonotoneSquareScale d n K δ
    let g := output φ w₀
    let m (z : RealInput d × ℝ) := z.2-g z.1
    let A := gaussianMonotoneSquareDeviation d n K δ
    let Z := gaussianMonotoneMultiplierRadius d n K (M+1) (δ/4)
    1 ≤ L ∧ 0 < b ∧ A^2 ≤ b ∧ Z^2 ≤ L*b ∧ Integrable (fun z => (m z)^2) D ∧
      ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
        ∀ S ∉ E, (∀ i j, |(S i).1 j| ≤ 1) ∧ empiricalRisk S g ≤ L ∧
          (∀ {p : ℕ} (rows : Fin p → Fin (d+1) → ℝ) (c : Fin p → ℝ),
            let u := boundedRidgeSum φ rows c
            let P := ∑ j,|c j|
            gaussianPopulationSquare D u ≤ gaussianEmpiricalSquare S u+
              Real.sqrt (gaussianEmpiricalSquare S u)*P*A+(P*A)^2) ∧
          (∀ {p : ℕ} (rows : Fin p → Fin (d+1) → ℝ) (c : Fin p → ℝ),
            let u := boundedRidgeSum φ rows c
            |(∑ i,m (S i)*u (S i).1)/(n:ℝ)-(∫ z,m z*u z.1 ∂D)| ≤ (∑ j,|c j|)*Z) := by
  intro L b g m A Z
  let U := iid D n
  have hg : Measurable g := (continuous_output_input hφ.continuous w₀).measurable
  have hm : Measurable m := measurable_snd.sub (hg.comp measurable_fst)
  have hI := gaussian_bounded_residual_integrable D hY hφ.continuous hB w₀
  have hM' : 0 ≤ M+1 := by linarith only [hM]
  have hMom : (∫ z,(m z)^2 ∂D) ≤ M+1 := by
    have hEq (z : RealInput d × ℝ) : (m z)^2 = (g z.1-z.2)^2 := by unfold m; ring
    simpa only [hEq,risk] using hR
  have hδ' : δ ≤ 1 := by linarith only [hδ₁]
  have hL : 1 ≤ L := (show (1:ℝ) ≤ 16*(M+1) by linarith only [hM]).trans
    (le_div_self (by positivity) hδ hδ')
  have hLp : 0 < L := zero_lt_one.trans_le hL
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hLog : 0 ≤ Real.log ((n:ℝ)+2) := Real.log_nonneg (by linarith only [hnR])
  have hb : 0 < b := by unfold b gaussianMonotoneSquareScale; positivity
  have hAb : A^2 ≤ b := by
    unfold b gaussianMonotoneSquareScale
    have hC : 0 ≤ 192*K^2*((d:ℝ)+1)*Real.log ((n:ℝ)+2)/(n:ℝ) := by positivity
    linarith only [hC,one_div_nonneg.mpr hnR.le]
  have hZb : Z^2 ≤ L*b := by
    unfold Z gaussianMonotoneMultiplierRadius
    rw [Real.sq_sqrt (by positivity)]
    let c := 192*K^2*((d:ℝ)+1)*Real.log ((n:ℝ)+2)/(n:ℝ)
    have hC : 0 ≤ c := by unfold c; positivity
    have hCb : c ≤ b := by
      unfold b gaussianMonotoneSquareScale c
      linarith only [sq_nonneg A,one_div_nonneg.mpr hnR.le]
    have he : 192*K^2*((d:ℝ)+1)*Real.log ((n:ℝ)+2)*(M+1+1)/((n:ℝ)*(δ/4)) =
        (4*(M+2)/δ)*c := by unfold c; ring
    rw [he]
    have hT : 4*(M+2)/δ ≤ L := div_le_div_of_nonneg_right (by linarith only [hM]) hδ.le
    exact mul_le_mul hT hCb hC hLp.le
  obtain ⟨E₁,hE₁,hP₁,hSq⟩ := gaussian_monotone_relative_square_event hn D hφm hφ.continuous hK hB hδ hδ'
  obtain ⟨E₂,hE₂,hP₂,hMult⟩ := gaussian_monotone_multiplier_event hn D hm hI hφm hφ.continuous
    hK hB hM' hMom (show 0 < δ/4 by positivity)
  let E₃ : Set (Fin n → RealInput d × ℝ) := {S | L < empiricalRisk S g}
  have hE₃ : MeasurableSet E₃ := measurableSet_lt measurable_const
    ((Finset.measurable_sum _ (fun i _ =>
      ((((hg.comp measurable_fst).sub measurable_snd).pow_const 2).comp (measurable_pi_apply i)))).div_const _)
  obtain ⟨hI₃,hAvg⟩ := iid_bounded_teacher_empirical_moment hn D g hg hI
  have hP₃ : U.real E₃ ≤ δ/4 := by
    have h := markov_real_event U hI₃ (ae_of_all _ (fun _ =>
      div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) (Nat.cast_nonneg _))) hE₃ hLp
      (fun S hS => le_of_lt (show L < empiricalRisk S g from hS))
    rw [hAvg] at h
    apply h.trans
    apply (div_le_iff₀ hLp).2
    have he : δ/4*L = 4*(M+1) := by unfold L; field_simp; norm_num
    rw [he]
    linarith only [hR,hM]
  let E₀ : Set (Fin n → RealInput d × ℝ) := {S | ¬∀ i j, |(S i).1 j| ≤ 1}
  have hE₀ : MeasurableSet E₀ := by
    have he : E₀ = (⋂ i : Fin n, ⋂ j : Fin d, {S | |(S i).1 j| ≤ 1})ᶜ := by ext S; simp [E₀]
    rw [he]
    exact (MeasurableSet.iInter fun i => MeasurableSet.iInter fun j =>
      measurableSet_le ((((measurable_pi_apply j).comp measurable_fst).comp
        (measurable_pi_apply i)).abs) measurable_const).compl
  have hP₀ : U.real E₀ = 0 := by
    have hGood : ∀ᵐ S ∂U, ∀ i j, |(S i).1 j| ≤ 1 := by
      rw [ae_all_iff]
      intro i
      exact (measurePreserving_eval (fun _ : Fin n => D) i).quasiMeasurePreserving.ae hD
    have hZ : U E₀ = 0 := ae_iff.mp hGood
    rw [measureReal_def,hZ,ENNReal.toReal_zero]
  refine ⟨hL,hb,hAb,hZb,hI,E₀ ∪ E₁ ∪ E₂ ∪ E₃,((hE₀.union hE₁).union hE₂).union hE₃,?_,?_⟩
  · have h := ((measureReal_union_le (μ := U) _ E₃).trans (add_le_add_left
      ((measureReal_union_le (μ := U) _ E₂).trans (add_le_add_left (measureReal_union_le (μ := U) E₀ E₁) _)) _))
    rw [hP₀] at h
    linarith only [h,hP₁,hP₂,hP₃]
  intro S hS
  have hS₀ : S ∉ E₀ := fun h => hS (Or.inl (Or.inl (Or.inl h)))
  have hS₁ : S ∉ E₁ := fun h => hS (Or.inl (Or.inl (Or.inr h)))
  have hS₂ : S ∉ E₂ := fun h => hS (Or.inl (Or.inr h))
  have hS₃ : S ∉ E₃ := fun h => hS (Or.inr h)
  have hx : ∀ i j, |(S i).1 j| ≤ 1 := not_not.mp hS₀
  have hfit : empiricalRisk S g ≤ L := le_of_not_gt hS₃
  exact ⟨hx,hfit,hSq S hS₁,hMult S hS₂⟩

private theorem shallow_gaussian_bounded_finite_variance_near {d n k : ℕ}
    (hd : 0 < d) (hn : 0 < n) (hk : 0 < k)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) (hY : Integrable (fun z => z.2^2) D)
    {φ : ℝ → ℝ} (hφm : Monotone φ) {a : ℝ≥0} (hφ : LipschitzWith a φ) {K : ℝ}
    (hK : 0 < K) (hB : ∀ s, |φ s| ≤ K)
    {M δ : ℝ} (hM : 0 ≤ M) (hδ : 0 < δ) (hδ₁ : δ < 1/2) (w₀ : Weights d k 0)
    (hR : risk D (output φ w₀) ≤ M+1) :
    let L := 16*(M+1)/δ
    let b := gaussianMonotoneSquareScale d n K δ
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, ∀ {N : ℕ}, k ≤ N → ∀ {ν l : ℝ}, 0 < ν → ν ≤ 1 → 256*b ≤ l →
        let f := output (N := N) (r := 0) (d := d) φ
        let F (w : Weights d N 0) := empiricalRisk S (f w)
        let π := gibbs (smallPrior d N 0 (Real.sqrt (ν/N))) F (2*l*ν/N)
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ risk D (output φ w₀)+
            (2*gaussianBoundedCloneConstant a K+2)*l*gaussianBoundedCloneResource n w₀ L+
            137*L*b/l+6/((n:ℝ)+1)^30 := by
  intro L b
  obtain ⟨hL,hb,hAb,hZb,hI,E,hE,hProb,hGood⟩ :=
    gaussian_bounded_finite_variance_sample_event hn D hD hY hφm hφ hK hB hM hδ hδ₁ w₀ hR
  refine ⟨E,hE,hProb,?_⟩
  intro S hS N hN ν l hν hν₁ hl f F π
  obtain ⟨hx,hfit,hSq,hMult⟩ := hGood S hS
  have hNR : 0 < (N:ℝ) := Nat.cast_pos.mpr (hk.trans_le hN)
  have hσ : 0 < Real.sqrt (ν/N) := by positivity
  have hσ₂ : (Real.sqrt (ν/N))^2 = ν/N := Real.sq_sqrt (by positivity)
  have hScale : (N:ℝ)*(Real.sqrt (ν/N))^2 ≤ 1 := by
    rw [hσ₂,mul_div_cancel₀ _ hNR.ne']
    exact hν₁
  have h := gaussian_bounded_oracle_on_event hd hn hk hN D hY hφ hK.le hB w₀
    hσ hScale hL (Real.sqrt_nonneg _) hZb hb hAb hl S hx hfit hI hSq hMult
  have he : 2*l*(Real.sqrt (ν/N))^2 = 2*l*ν/N := by rw [hσ₂]; ring
  simpa only [he] using h

theorem shallow_gaussian_bounded_finite_variance_oracle {d n k : ℕ}
    (hd : 0 < d) (hn : 0 < n) (hk : 0 < k)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) (hY : Integrable (fun z => z.2^2) D)
    {φ : ℝ → ℝ} (hφm : Monotone φ) {a : ℝ≥0} (hφ : LipschitzWith a φ) {K : ℝ}
    (hK : 0 < K) (hB : ∀ s, |φ s| ≤ K)
    {M δ : ℝ} (hM : 0 ≤ M) (hMY : (∫ z,z.2^2 ∂D) ≤ M) (hδ : 0 < δ) (hδ₁ : δ < 1/2)
    (w₀ : Weights d k 0) :
    let L := 16*(M+1)/δ
    let b := gaussianMonotoneSquareScale d n K δ
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, ∀ {N : ℕ}, k ≤ N → ∀ {ν l : ℝ}, 0 < ν → ν ≤ 1 → 256*b ≤ l →
        let f := output (N := N) (r := 0) (d := d) φ
        let F (w : Weights d N 0) := empiricalRisk S (f w)
        let π := gibbs (smallPrior d N 0 (Real.sqrt (ν/N))) F (2*l*ν/N)
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ risk D (output φ w₀)+
            (2*gaussianBoundedCloneConstant a K+2)*l*gaussianBoundedCloneResource n w₀ L+
            137*L*b/l+6/((n:ℝ)+1)^30 := by
  intro L b
  by_cases hNear : risk D (output φ w₀) ≤ M+1
  · exact shallow_gaussian_bounded_finite_variance_near hd hn hk D hD hY hφm hφ hK hB hM hδ hδ₁ w₀ hNear
  let z : Weights d k 0 := 0
  have hz : risk D (output φ z) ≤ M := by
    have h (x : RealInput d) : output φ z x = 0 := by simp [output,z]
    simpa only [risk,h,zero_sub,neg_sq] using hMY
  obtain ⟨E,hE,hProb,hRoute⟩ := shallow_gaussian_bounded_finite_variance_near hd hn hk D hD hY hφm hφ hK hB
    hM hδ hδ₁ z (hz.trans (by linarith : M ≤ M+1))
  refine ⟨E,hE,hProb,?_⟩
  intro S hS N hN ν l hν hν₁ hl f F π
  obtain ⟨hMean,hRisk⟩ := hRoute S hS hN hν hν₁ hl
  refine ⟨hMean,hRisk.trans ?_⟩
  have hg : risk D (output φ z) ≤ risk D (output φ w₀) := hz.trans (by linarith only [lt_of_not_ge hNear])
  have hV : 0 ≤ shallowReadoutVariation w₀ := shallow_readout_variation_nonneg _
  have hC : 0 ≤ gaussianBoundedCloneEnergy w₀ :=
    (sq_nonneg _).trans (gaussian_bounded_clone_energy_ge_variation w₀)
  have hResource : gaussianBoundedCloneResource n z L ≤ gaussianBoundedCloneResource n w₀ L := by
    unfold gaussianBoundedCloneResource gaussianBoundedCloneBase
    have hZ : shallowReadoutVariation z = 0 := by simp [z,shallowReadoutVariation]
    have hE : gaussianBoundedCloneEnergy z = 0 := by simp [z,gaussianBoundedCloneEnergy]
    rw [hZ,hE,zero_add,mul_one]
    have hFin : Real.exp 1*((n:ℝ)+1)*(Real.sqrt L+1) ≤
        Real.exp 1*((n:ℝ)+1)*(shallowReadoutVariation w₀+1)*(Real.sqrt L+1) :=
      mul_le_mul_of_nonneg_right
        (le_mul_of_one_le_right (by positivity) (by linarith only [hV])) (by positivity)
    have hLog := Real.log_le_log (by positivity) hFin
    have h := mul_le_mul_of_nonneg_left hLog (show 0 ≤ (d:ℝ)+2 by positivity)
    linarith only [h,hC]
  have hNC : 0 ≤ gaussianBoundedCloneConstant a K := by
    unfold gaussianBoundedCloneConstant
    have h := Real.log_nonneg (show 1 ≤ 2*(a:ℝ)+K+1 by linarith only [NNReal.coe_nonneg a,hK])
    linarith only [h]
  have hb : 0 ≤ b := by
    have hlog : 0 ≤ Real.log ((n:ℝ)+2) := Real.log_nonneg (by linarith only [Nat.cast_nonneg (α := ℝ) n])
    unfold b gaussianMonotoneSquareScale
    positivity
  have hl₀ : 0 ≤ l := (mul_nonneg (by norm_num) hb).trans hl
  have hQ := mul_le_mul_of_nonneg_left hResource (show 0 ≤ (2*gaussianBoundedCloneConstant a K+2)*l by positivity)
  linarith only [hg,hQ]

end
end NeuralGeneralization.Agnostic
