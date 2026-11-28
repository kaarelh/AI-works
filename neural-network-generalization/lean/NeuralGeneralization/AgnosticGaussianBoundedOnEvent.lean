import NeuralGeneralization.AgnosticGaussianBoundedComparison
import NeuralGeneralization.AgnosticGaussianBoundedTransfer

/-! Integrate the relative oracle against the unrestricted Gaussian
posterior. The relative norm event is global, so all weights are included. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set BatchTwoContinuous ConcreteModel
open scoped BigOperators NNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 5700000

theorem gaussian_bounded_population_integrable {d N : ℕ}
    {φ : ℝ → ℝ} (hφ : Continuous φ) {K : ℝ} (hK : 0 ≤ K) (hB : ∀ s, |φ s| ≤ K)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hY : Integrable (fun z => z.2^2) D)
    (π : Measure (Weights d N 0)) [IsProbabilityMeasure π] (hQ : Integrable weightedSquaredNorm π) :
    let f := output (d := d) (N := N) (r := 0) φ
    Integrable (fun w => risk D (f w)) π ∧ risk D (rawMean π f) ≤ ∫ w,risk D (f w) ∂π := by
  intro f
  have hf : Measurable (fun p : Weights d N 0 × RealInput d => f p.1 p.2) :=
    (continuous_output_joint hφ).measurable
  let G (p : Weights d N 0 × (RealInput d × ℝ)) := (f p.1 p.2.1-p.2.2)^2
  have hG : Measurable G := ((hf.comp (measurable_fst.prodMk (measurable_fst.comp measurable_snd))).sub
    (measurable_snd.comp measurable_snd)).pow_const _
  have hBound : Integrable (fun p : Weights d N 0 × (RealInput d × ℝ) =>
      2*K^2*weightedSquaredNorm p.1+2*p.2.2^2) (π.prod D) :=
    ((hQ.const_mul (2*K^2)).comp_fst D).add ((hY.const_mul 2).comp_snd π)
  have hi : Integrable G (π.prod D) := by
    apply hBound.mono' hG.aestronglyMeasurable
    exact ae_of_all _ fun p => by
      unfold G
      rw [Real.norm_of_nonneg (sq_nonneg _)]
      have ht := shallow_bounded_output_sq_le_energy hK hB p.1 p.2.1
      nlinarith only [ht,sq_nonneg (f p.1 p.2.1+p.2.2)]
  exact ⟨hi.integral_prod_left,(rawMean_le_expected_risk_joint π D f hf hi).2⟩

theorem gaussian_bounded_transfer_empirical_comparison {d n N k : ℕ}
    (hd : 0 < d) (hN : 0 < N)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hY : Integrable (fun z => z.2^2) D)
    {φ : ℝ → ℝ} {a : ℝ≥0} (hφ : LipschitzWith a φ) {K : ℝ} (hK : 0 ≤ K) (hB : ∀ s, |φ s| ≤ K)
    (w₀ : Weights d k 0) {σ l L Z A b C : ℝ} (hσ : 0 < σ) (hC : 0 ≤ C)
    (hZ : 0 ≤ Z) (hZb : Z^2 ≤ L*b) (hb : 0 < b) (hA : A^2 ≤ b) (hl : 256*b ≤ l)
    (S : Fin n → RealInput d × ℝ)
    (hfit : empiricalRisk S (output φ w₀) ≤ L) :
    let g := output φ w₀
    let m (z : RealInput d × ℝ) := z.2-g z.1
    let f := output (d := d) (N := N) (r := 0) φ
    let F (w : Weights d N 0) := empiricalRisk S (f w)
    let π := gibbs (smallPrior d N 0 σ) F (2*l*σ^2)
    (∫ w,F w ∂π)-empiricalRisk S g+(l/2)*(∫ w,weightedSquaredNorm w ∂π) ≤
      l*C+3/((n:ℝ)+1)^30 →
    Integrable (fun z => (m z)^2) D →
    (∀ {p : ℕ} (rows : Fin p → Fin (d+1) → ℝ) (c : Fin p → ℝ),
      let u := boundedRidgeSum φ rows c
      let P := ∑ j,|c j|
      gaussianPopulationSquare D u ≤ gaussianEmpiricalSquare S u+
        Real.sqrt (gaussianEmpiricalSquare S u)*P*A+(P*A)^2) →
    (∀ {p : ℕ} (rows : Fin p → Fin (d+1) → ℝ) (c : Fin p → ℝ),
      let u := boundedRidgeSum φ rows c
      |(∑ i,m (S i)*u (S i).1)/(n:ℝ)-(∫ z,m z*u z.1 ∂D)| ≤ (∑ j,|c j|)*Z) →
    risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
      (∫ w,risk D (f w) ∂π) ≤ risk D g+
        2*l*C+2*l*(shallowReadoutVariation w₀)^2+
        137*L*b/l+6/((n:ℝ)+1)^30 := by
  intro g m f F π hClone hI hSq hMult
  let V := shallowReadoutVariation w₀
  let η := 32*b/l
  let Q := weightedSquaredNorm (d := d) (N := N) (r := 0)
  let R (w : Weights d N 0) := risk D (f w)
  let μ := smallPrior d N 0 σ
  let t := 2*l*σ^2
  have hl₀ : 0 < l := (by positivity : 0 < 256*b).trans_le hl
  have ht : 0 < t := by unfold t; positivity
  have hF : Measurable F := (Finset.measurable_sum _ (fun i _ =>
    (((continuous_output_weights hφ.continuous (S i).1).measurable.sub_const (S i).2).pow_const 2))).div_const _
  have hF₀ (w : Weights d N 0) : 0 ≤ F w :=
    div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) (Nat.cast_nonneg _)
  letI : IsProbabilityMeasure π := gibbs_probability μ hF hF₀ ht
  have hQπ : Integrable Q π :=
    integrable_gibbs μ hF hF₀ ht (gaussian_bounded_prior_energy_integrable hd hN hσ)
  have hFπ := gaussian_bounded_empirical_integrable hφ.continuous hK hB S π hQπ
  obtain ⟨hR,hMean⟩ := gaussian_bounded_population_integrable hφ.continuous hK hB D hY π hQπ
  refine ⟨hMean,?_⟩
  have hLocal (w : Weights d N 0) : R w-risk D g ≤
      (1+2*η)*(F w-empiricalRisk S g)+(l/4)*Q w+
      (4*η*empiricalRisk S g+2*l*V^2+9*Z^2/l) := by
    have h := gaussian_bounded_relative_risk_on_event D S hφ.continuous hB w₀ w hZ hb hA hl hI hSq hMult
    change R w-risk D g ≤ _ at h
    exact h.trans_eq (by ring)
  let G₁ (w : Weights d N 0) := (1+2*η)*(F w-empiricalRisk S g)
  let G₂ (w : Weights d N 0) := (l/4)*Q w
  let G₃ : ℝ := 4*η*empiricalRisk S g+2*l*V^2+9*Z^2/l
  have hG₁ : Integrable G₁ π := (hFπ.sub (integrable_const _)).const_mul _
  have hG₂ : Integrable G₂ π := hQπ.const_mul _
  have hGap := integral_mono (hR.sub (integrable_const (risk D g))) ((hG₁.add hG₂).add (integrable_const G₃)) hLocal
  change (∫ w,R w-risk D g ∂π) ≤ ∫ w,(G₁ w+G₂ w)+G₃ ∂π at hGap
  have hSum₁ := integral_add (hG₁.add hG₂) (integrable_const (μ := π) G₃)
  change (∫ w,(G₁ w+G₂ w)+G₃ ∂π) = (∫ w,G₁ w+G₂ w ∂π)+(∫ _w,G₃ ∂π) at hSum₁
  have hSum₂ := integral_add hG₁ hG₂
  rw [integral_sub hR (integrable_const _),hSum₁,hSum₂] at hGap
  unfold G₁ G₂ at hGap
  rw [integral_const_mul,integral_const_mul,integral_sub hFπ (integrable_const _)] at hGap
  simp only [integral_const,probReal_univ,one_smul] at hGap
  have hη : 0 ≤ η := by unfold η; positivity
  have hη₁ : η ≤ 1/8 := by
    unfold η
    exact (div_le_iff₀ hl₀).2 (by linarith only [hl])
  have hQ₀ : 0 ≤ ∫ w,Q w ∂π := integral_nonneg fun w => weightedSquaredNorm_nonneg w
  have hScaled := mul_le_mul_of_nonneg_left hClone (show 0 ≤ 1+2*η by positivity)
  have hC' : (1+2*η)*(l*C+3/((n:ℝ)+1)^30) ≤ 2*(l*C+3/((n:ℝ)+1)^30) :=
    mul_le_mul_of_nonneg_right (by linarith only [hη₁])
      (by positivity)
  have hZ' := div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_left hZb (by norm_num : 0 ≤ (9:ℝ))) hl₀.le
  have hL' := mul_le_mul_of_nonneg_left hfit (show 0 ≤ 4*η by positivity)
  have hLt : 4*η*L = 128*L*b/l := by unfold η; ring
  change 4*η*empiricalRisk S g ≤ 4*η*L at hL'
  rw [hLt] at hL'
  let e := (∫ w,F w ∂π)-empiricalRisk S g
  let q := ∫ w,Q w ∂π
  have hAbsorb : (1+2*η)*e+(l/4)*q ≤ (1+2*η)*(e+(l/2)*q) := by
    have he : (1+2*η)*(e+(l/2)*q)-((1+2*η)*e+(l/4)*q) = l*q/4+l*η*q := by ring
    have h₀ : 0 ≤ l*q/4+l*η*q :=
      add_nonneg (div_nonneg (mul_nonneg hl₀.le hQ₀) (by norm_num))
        (mul_nonneg (mul_nonneg hl₀.le hη) hQ₀)
    linarith only [he,h₀]
  change (∫ w,R w ∂π)-risk D g ≤ (1+2*η)*e+(l/4)*q+G₃ at hGap
  have hG : G₃ ≤ 128*L*b/l+2*l*V^2+9*(L*b)/l :=
    add_le_add (add_le_add hL' le_rfl) hZ'
  calc
    _ ≤ risk D g+((1+2*η)*e+(l/4)*q)+G₃ := by linarith only [hGap]
    _ ≤ risk D g+(1+2*η)*(e+(l/2)*q)+G₃ :=
      add_le_add_left (add_le_add_right hAbsorb _) _
    _ ≤ risk D g+2*(l*C+3/((n:ℝ)+1)^30)+G₃ :=
      add_le_add_left (add_le_add_right (hScaled.trans hC') _) _
    _ ≤ risk D g+2*(l*C+3/((n:ℝ)+1)^30)+(128*L*b/l+2*l*V^2+9*(L*b)/l) :=
      add_le_add_right hG _
    _ = _ := by change _ = risk D g+2*l*C+2*l*V^2+137*L*b/l+6/((n:ℝ)+1)^30; ring

theorem gaussian_bounded_oracle_on_event {d n N k : ℕ}
    (hd : 0 < d) (hn : 0 < n) (hk : 0 < k) (hkN : k ≤ N)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hY : Integrable (fun z => z.2^2) D)
    {φ : ℝ → ℝ} {a : ℝ≥0} (hφ : LipschitzWith a φ) {K : ℝ} (hK : 0 ≤ K) (hB : ∀ s, |φ s| ≤ K)
    (w₀ : Weights d k 0) {σ l L Z A b : ℝ} (hσ : 0 < σ) (hScale : (N:ℝ)*σ^2 ≤ 1)
    (hL : 1 ≤ L) (hZ : 0 ≤ Z) (hZb : Z^2 ≤ L*b) (hb : 0 < b) (hA : A^2 ≤ b) (hl : 256*b ≤ l)
    (S : Fin n → RealInput d × ℝ) (hx : ∀ i j, |(S i).1 j| ≤ 1)
    (hfit : empiricalRisk S (output φ w₀) ≤ L) :
    let g := output φ w₀
    let m (z : RealInput d × ℝ) := z.2-g z.1
    let f := output (d := d) (N := N) (r := 0) φ
    let F (w : Weights d N 0) := empiricalRisk S (f w)
    let π := gibbs (smallPrior d N 0 σ) F (2*l*σ^2)
    Integrable (fun z => (m z)^2) D →
    (∀ {p : ℕ} (rows : Fin p → Fin (d+1) → ℝ) (c : Fin p → ℝ),
      let u := boundedRidgeSum φ rows c
      let P := ∑ j,|c j|
      gaussianPopulationSquare D u ≤ gaussianEmpiricalSquare S u+
        Real.sqrt (gaussianEmpiricalSquare S u)*P*A+(P*A)^2) →
    (∀ {p : ℕ} (rows : Fin p → Fin (d+1) → ℝ) (c : Fin p → ℝ),
      let u := boundedRidgeSum φ rows c
      |(∑ i,m (S i)*u (S i).1)/(n:ℝ)-(∫ z,m z*u z.1 ∂D)| ≤ (∑ j,|c j|)*Z) →
    risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
      (∫ w,risk D (f w) ∂π) ≤ risk D g+
        (2*gaussianBoundedCloneConstant a K+2)*l*gaussianBoundedCloneResource n w₀ L+
        137*L*b/l+6/((n:ℝ)+1)^30 := by
  intro g m f F π hI hSq hMult
  let T := gaussianBoundedCloneResource n w₀ L
  let C := gaussianBoundedCloneConstant a K
  let V := shallowReadoutVariation w₀
  have hV : V^2 ≤ T := by
    apply (gaussian_bounded_clone_energy_ge_variation w₀).trans
    unfold T gaussianBoundedCloneResource
    have hU : 1 ≤ gaussianBoundedCloneBase n w₀ L := by
      unfold gaussianBoundedCloneBase
      apply one_le_mul_of_one_le_of_one_le
      · apply one_le_mul_of_one_le_of_one_le
        · exact one_le_mul_of_one_le_of_one_le (Real.one_le_exp zero_le_one)
            (by linarith only [Nat.cast_nonneg (α := ℝ) n])
        · linarith only [shallow_readout_variation_nonneg w₀]
      · linarith only [Real.sqrt_nonneg L]
    have h := mul_nonneg (show 0 ≤ (d:ℝ)+2 by positivity) (Real.log_nonneg hU)
    linarith only [h]
  have hC : 0 ≤ C := by
    unfold C gaussianBoundedCloneConstant
    have h := Real.log_nonneg (show 1 ≤ 2*(a:ℝ)+K+1 by linarith only [NNReal.coe_nonneg a,hK])
    linarith only [h]
  have hl₀ : 0 < l := (by positivity : 0 < 256*b).trans_le hl
  have hClone := gaussian_bounded_cloned_comparison hd hn hk hkN hφ hK hB w₀ hσ hScale hl₀ hL S hx hfit
  have hClone' : (∫ w,F w ∂π)-empiricalRisk S g+(l/2)*(∫ w,weightedSquaredNorm w ∂π) ≤
      l*(C*T)+3/((n:ℝ)+1)^30 := hClone.trans_eq (by ring)
  obtain ⟨hMean,hRisk⟩ := gaussian_bounded_transfer_empirical_comparison hd (hk.trans_le hkN) D hY hφ hK hB
    w₀ hσ (mul_nonneg hC ((sq_nonneg V).trans hV)) hZ hZb hb hA hl S hfit hClone' hI hSq hMult
  refine ⟨hMean,hRisk.trans ?_⟩
  have h := mul_le_mul_of_nonneg_left hV (show 0 ≤ 2*l by positivity)
  change risk D g+2*l*(C*T)+2*l*V^2+137*L*b/l+6/((n:ℝ)+1)^30 ≤
    risk D g+(2*C+2)*l*T+137*L*b/l+6/((n:ℝ)+1)^30
  nlinarith only [h]

end
end NeuralGeneralization.Agnostic
