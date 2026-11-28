import NeuralGeneralization.AgnosticReluPriorMoments
import NeuralGeneralization.AgnosticSupportedComparison

/-! The finite ReLU objective tail under the physical posterior. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open ConcreteModel BatchTwoContinuous
open scoped NNReal

noncomputable section
set_option maxHeartbeats 2200000

theorem isotropic_quarter_weighted_power {I : Type*} [Fintype I] (v : ℝ≥0) (hv : 0 < (v:ℝ))
    {k : ℕ} (hk : 0 < k) :
    let F := fun w : I → ℝ => Real.exp (squareEnergy w/(4*v))*(1+(squareEnergy w)^k)
    Integrable F (isotropic v) ∧
      (∫ w, F w ∂isotropic v) ≤
        Real.exp ((Fintype.card I:ℝ)*Real.log 2/2)*(1+(2*(v:ℝ)*(Fintype.card I+2*k))^k) := by
  intro F
  let Z := ∫ w : I → ℝ, Real.exp (squareEnergy w/(4*v)) ∂isotropic v
  let Q := fun w : I → ℝ => 1+(squareEnergy w)^k
  let f := fun w : I → ℝ => squareEnergy w/(4*v)
  let u : ℝ≥0 := 2*v
  have hu : 0 < (u:ℝ) := by change 0 < 2*(v:ℝ); positivity
  have hTilt : (isotropic v).tilted f = isotropic u := by
    rw [← isotropic_change_variance v u hv hu]
    congr 1
    funext w
    change squareEnergy w/(4*v) = (1/(2*(v:ℝ))-1/(2*(u:ℝ)))*squareEnergy w
    simp only [u,NNReal.coe_mul,NNReal.coe_ofNat]
    field_simp
    ring
  obtain ⟨hExp,hLog⟩ := isotropic_quarter_log_mgf (I := I) v hv
  have hZpos : 0 < Z := integral_exp_pos hExp
  have hZ : Z = Real.exp ((Fintype.card I:ℝ)*Real.log 2/2) := by
    rw [← hLog,Real.exp_log hZpos]
  obtain ⟨hI,hPow⟩ := isotropic_power_bound (I := I) u k hk
  have hQI : Integrable Q (isotropic u) := (integrable_const (1:ℝ)).add hI
  have hFI : Integrable F (isotropic v) := by
    change Integrable (fun w => Real.exp (f w) • Q w) (isotropic v)
    apply (integrable_tilted_iff hExp _).mp
    rwa [hTilt]
  refine ⟨hFI,?_⟩
  have h := integral_tilted (μ := isotropic v) f Q
  change (∫ w, Q w ∂(isotropic v).tilted f) = ∫ w, (Real.exp (f w)/Z) • Q w ∂isotropic v at h
  have hRe (w : I → ℝ) : (Real.exp (f w)/Z) • Q w = F w/Z := by
    change Real.exp (f w)/Z*Q w = Real.exp (f w)*Q w/Z
    ring
  simp only [hRe,integral_div,hTilt] at h
  have h1 : (∫ w, F w ∂isotropic v) = (∫ w, Q w ∂isotropic u)*Z := by
    exact ((eq_div_iff hZpos.ne').mp h).symm
  have h2 : (∫ w, Q w ∂isotropic u) ≤ 1+(2*(v:ℝ)*((Fintype.card I:ℝ)+2*(k:ℝ)))^k := by
    change (∫ w, (1:ℝ)+(squareEnergy w)^k ∂isotropic u) ≤ _
    have hAdd : (∫ w, (1:ℝ)+(squareEnergy w)^k ∂isotropic u) =
        (∫ _w, (1:ℝ) ∂isotropic u)+(∫ w, (squareEnergy w)^k ∂isotropic u) :=
      integral_add (integrable_const _) hI
    rw [hAdd,integral_const,probReal_univ,one_smul]
    exact add_le_add (le_refl _) hPow
  rw [h1,hZ,mul_comm (Real.exp _)]
  exact mul_le_mul_of_nonneg_right h2 (Real.exp_nonneg _)

theorem smallPrior_quarter_weighted_power {d N r : ℕ} (hd : 0 < d) (hN : 0 < N)
    {σ : ℝ} (hσ : 0 < σ) {k : ℕ} (hk : 0 < k) :
    let Q := weightedSquaredNorm (d := d) (N := N) (r := r)
    let μ := smallPrior d N r σ
    let z := Fintype.card (WeightIndex d N r)
    let F := fun w => Real.exp (Q w/(4*σ^2))*(1+(Q w)^k)
    Integrable F μ ∧ (∫ w, F w ∂μ) ≤
      Real.exp ((z:ℝ)*Real.log 2/2)*(1+(2*σ^2*(z+2*k))^k) := by
  intro Q μ z F
  let v := (σ^2).toNNReal
  let ρ := isotropic (I := WeightIndex d N r) v
  have hv : (v:ℝ) = σ^2 := Real.coe_toNNReal _ (sq_nonneg σ)
  have hMap : ρ.map unwhiten = μ := map_isotropic_eq_smallPrior hd hN hσ
  have hM := (continuous_unwhiten d N r).measurable
  have hQM : Measurable Q := continuous_weightedEnergy.measurable
  have hF : Measurable F := (Real.measurable_exp.comp (hQM.div_const _)).mul
    (measurable_const.add (hQM.pow_const _))
  have hEq (g : Weights d N r) : F (unwhiten g) =
      Real.exp (squareEnergy g/(4*v))*(1+(squareEnergy g)^k) := by
    change Real.exp (weightedSquaredNorm (unwhiten g)/(4*σ^2)) *
      (1+weightedSquaredNorm (unwhiten g)^k) = _
    rw [weightedSquaredNorm_unwhiten hd hN,hv]
    rfl
  obtain ⟨hI,hB⟩ := isotropic_quarter_weighted_power (I := WeightIndex d N r) v (by rw [hv]; positivity) hk
  rw [← hMap]
  refine ⟨(integrable_map_measure hF.aestronglyMeasurable hM.aemeasurable).2
    ((integrable_congr (ae_of_all _ hEq)).2 hI),?_⟩
  rw [integral_map hM.aemeasurable hF.aestronglyMeasurable]
  simp only [hEq]
  simpa only [hv] using hB

/-- A nonnegative likelihood and a quadratic exponential moment yield
the exact truncation bound used for the finite ReLU oracle. -/
theorem gibbs_objective_weighted_tail {W : Type*} [MeasurableSpace W]
    (μ : Measure W) [IsProbabilityMeasure μ] {L Q : W → ℝ}
    (hL : Measurable L) (h0 : ∀ w, 0 ≤ L w) (hLI : Integrable L μ)
    (hQ : Measurable Q) (hQ0 : ∀ w, 0 ≤ Q w) {σ l D₀ P M : ℝ}
    (hσ : 0 < σ) (hσ1 : σ^2 ≤ 1) (hl : 0 < l) (hl1 : l ≤ 1)
    (hD : P*σ^2 ≤ D₀) (hP : 0 ≤ P)
    (hMean : (∫ w, L w ∂μ) ≤ 1+σ^2) {k : ℕ}
    (hI : Integrable (fun w => Real.exp (Q w/(4*σ^2))*(1+(Q w)^k)) μ)
    (hM : (∫ w, Real.exp (Q w/(4*σ^2))*(1+(Q w)^k) ∂μ) ≤
      Real.exp (P*Real.log 2/2)*M) :
    let T := 8+2*D₀*Real.log 2
    let t := 2*l*σ^2
    (∫ w in {w | T < L w+l*Q w}, (1+(Q w)^k) ∂gibbs μ L t) ≤ M*Real.exp (-1/l) := by
  intro T t
  let A := {w | T < L w+l*Q w}
  let J := fun w => 1+(Q w)^k
  let Z := partition μ L t
  let c := Real.exp (-T/(2*t))
  have ht : 0 < t := by unfold t; positivity
  have hZ : 0 < Z := partition_pos μ hL h0 ht
  have hac : MeasurableSet A := measurableSet_lt measurable_const (hL.add (hQ.const_mul l))
  have hJ : Measurable J := measurable_const.add (hQ.pow_const _)
  have hJ0 (w) : 0 ≤ J w := by unfold J; positivity [hQ0 w]
  have hC : 0 ≤ c := Real.exp_nonneg _
  have hLt (w) : lossWeight L t w*A.indicator J w ≤ c*(Real.exp (Q w/(4*σ^2))*J w) := by
    by_cases hw : w ∈ A
    · rw [Set.indicator_of_mem hw]
      change T < L w+l*Q w at hw
      have hq : l/(2*t) = 1/(4*σ^2) := by unfold t; field_simp; norm_num
      have he : -L w/t ≤ -T/(2*t)+Q w/(4*σ^2) := by
        have hEq : Q w/(4*σ^2) = l/(2*t)*Q w := by rw [hq]; ring
        rw [hEq,div_le_iff₀ ht]
        have hRight : (-T/(2*t)+l/(2*t)*Q w)*t = (-T+l*Q w)/2 := by field_simp
        rw [hRight]
        linarith only [hw,h0 w]
      unfold lossWeight c
      rw [← mul_assoc, ← Real.exp_add]
      exact mul_le_mul_of_nonneg_right (Real.exp_le_exp.mpr he) (hJ0 w)
    · rw [Set.indicator_of_notMem hw,mul_zero]
      exact mul_nonneg hC (mul_nonneg (Real.exp_nonneg _) (hJ0 w))
  have hUpper : Integrable (fun w => c*(Real.exp (Q w/(4*σ^2))*J w)) μ := hI.const_mul c
  have hNumI : Integrable (fun w => lossWeight L t w*A.indicator J w) μ := by
    apply hUpper.mono' (((lossWeight_integrable μ hL h0 ht).aestronglyMeasurable).mul
      ((hJ.indicator hac).aestronglyMeasurable))
    refine ae_of_all _ (fun w => ?_)
    change ‖lossWeight L t w*A.indicator J w‖ ≤ _
    have h := mul_nonneg (show 0 ≤ lossWeight L t w from Real.exp_nonneg _)
      (show 0 ≤ A.indicator J w from Set.indicator_nonneg (fun _ _ => hJ0 _) _)
    rw [Real.norm_eq_abs,abs_of_nonneg h]
    exact hLt w
  have hNum := integral_mono hNumI hUpper hLt
  rw [integral_const_mul] at hNum
  have hDenom : Real.exp (-(1+σ^2)/t) ≤ Z := by
    exact (Real.exp_le_exp.mpr (div_le_div_of_nonneg_right (neg_le_neg hMean) ht.le)).trans
      (partition_ge_exp_neg_expectation μ hL h0 hLI ht)
  have hNonneg : 0 ≤ M := by
    have hh : 0 ≤ ∫ w, Real.exp (Q w/(4*σ^2))*J w ∂μ :=
      integral_nonneg (fun w => mul_nonneg (Real.exp_nonneg _) (hJ0 w))
    exact nonneg_of_mul_nonneg_right (hh.trans hM) (Real.exp_pos _)
  have hZexp : -T/(2*t)+(P*Real.log 2/2)- (-(1+σ^2)/t) ≤ -1/l := by
    have hLog : 0 ≤ Real.log 2 := Real.log_nonneg (by norm_num)
    have hD' : (l*P)*σ^2 ≤ D₀ := by
      have hh := mul_le_mul_of_nonneg_right hl1 (mul_nonneg hP (sq_nonneg σ))
      nlinarith only [hh,hD]
    have h := mul_le_mul_of_nonneg_right hD' hLog
    apply (le_of_mul_le_mul_right (a := t) ?_ ht)
    change (-T/(2*t)+(P*Real.log 2/2)- (-(1+σ^2)/t))*t ≤ (-1/l)*t
    have hEq : (-T/(2*t)+(P*Real.log 2/2)- (-(1+σ^2)/t))*t =
        -T/2+(P*Real.log 2/2)*t+(1+σ^2) := by field_simp; ring
    rw [hEq,show (-1/l)*t = -2*σ^2 by unfold t; field_simp]
    unfold T t
    nlinarith only [h,hσ1]
  change (∫ w in A, J w ∂gibbs μ L t) ≤ _
  rw [← integral_indicator hac,integral_gibbs μ hL h0 ht]
  change (∫ w, lossWeight L t w*A.indicator J w ∂μ)/Z ≤ _
  calc
    _ ≤ (c*(Real.exp (P*Real.log 2/2)*M))/Z := by
      apply div_le_div_of_nonneg_right (hNum.trans (mul_le_mul_of_nonneg_left hM hC)) hZ.le
    _ ≤ (c*(Real.exp (P*Real.log 2/2)*M))/Real.exp (-(1+σ^2)/t) :=
      div_le_div_of_nonneg_left (by positivity) (Real.exp_pos _) hDenom
    _ = M*Real.exp (-T/(2*t)+P*Real.log 2/2- (-(1+σ^2)/t)) := by
      unfold c
      rw [Real.exp_sub,Real.exp_add]
      ring
    _ ≤ _ := mul_le_mul_of_nonneg_left (Real.exp_le_exp.mpr hZexp) hNonneg


/-- The weighted objective tail of the actual finite Gaussian ReLU
posterior, with the paper's explicit constants. -/
theorem relu_finite_objective_tail {d N r n : ℕ} (hd : 0 < d) (hN : 0 < N)
    {σ l : ℝ} (hσ : 0 < σ) (hscale : (N:ℝ)*σ^2 ≤ 1) (hl : 0 < l) (hl1 : l ≤ 1)
    {D₀ : ℝ} (hD₀ : (Fintype.card (WeightIndex d N r):ℝ)*σ^2 ≤ D₀)
    (S : Fin n → RealInput d × ℝ) (hx : ∀ i j, |(S i).1 j| ≤ 1) (hy : ∀ i, |(S i).2| ≤ 1) :
    let L := fun v => empiricalRisk S (output BatchTwoActivation.relu v)
    let π := gibbs (smallPrior d N r σ) L (2*l*σ^2)
    let T := 8+2*D₀*Real.log 2
    let Q := weightedSquaredNorm (d := d) (N := N) (r := r)
    let M := 1+(2*D₀+4*(r+2:ℝ))^(r+2)
    (∫ v in {v | T < L v+l*Q v}, (1+(Q v)^(r+2)) ∂π) ≤ M*Real.exp (-1/l) := by
  intro L π T Q M
  let P : ℝ := Fintype.card (WeightIndex d N r)
  have hP : 0 ≤ P := Nat.cast_nonneg _
  have hD : 0 ≤ D₀ := (mul_nonneg hP (sq_nonneg σ)).trans hD₀
  have hCont : Continuous BatchTwoActivation.relu := continuous_const.max continuous_id
  have hL : Measurable L := (Finset.measurable_sum _ (fun i _ =>
    (((continuous_output_weights hCont (S i).1).measurable.sub_const (S i).2).pow_const 2))).div_const _
  have hL0 (w) : 0 ≤ L w := div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) (Nat.cast_nonneg n)
  have hN1 : 1 ≤ (N:ℝ) := by exact_mod_cast hN
  have hσ1 : σ^2 ≤ 1 := by
    have h := mul_le_mul_of_nonneg_right hN1 (sq_nonneg σ)
    linarith only [h,hscale]
  obtain ⟨hI,hBound⟩ := smallPrior_quarter_weighted_power (r := r) hd hN hσ (k := r+2) (by omega)
  have hPow : 1+(2*σ^2*(P+2*(r+2:ℝ)))^(r+2) ≤ M := by
    unfold M
    apply add_le_add (le_refl (1:ℝ))
    apply pow_le_pow_left₀ (by positivity)
    have h := mul_le_mul_of_nonneg_right hσ1 (show 0 ≤ (r+2:ℝ) by positivity)
    change P*σ^2 ≤ D₀ at hD₀
    nlinarith only [hD₀,h]
  have hMom : (∫ w, Real.exp (Q w/(4*σ^2))*(1+(Q w)^(r+2)) ∂smallPrior d N r σ) ≤
      Real.exp (P*Real.log 2/2)*M :=
    hBound.trans (by
      rw [Nat.cast_add,Nat.cast_ofNat]
      exact mul_le_mul_of_nonneg_left hPow (Real.exp_nonneg _))
  exact gibbs_objective_weighted_tail (smallPrior d N r σ) hL hL0
    (prior_relu_empirical_integrable hd hN hσ hscale S hx) continuous_weightedEnergy.measurable
    weightedSquaredNorm_nonneg hσ hσ1 hl hl1 hD₀ hP
    (relu_prior_empirical_loss_le_one_add_variance hd hN hσ hscale S hx hy) hI hMom

end
end NeuralGeneralization.Agnostic
