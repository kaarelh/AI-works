import NeuralGeneralization.AgnosticEntropy
import NeuralGeneralization.GaussianConeRadial
import Mathlib.Analysis.Calculus.ParametricIntegral

/-! A change of variables and differentiation of the Gaussian evidence give
the posterior radial energy identity for homogeneous observables. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set Filter
open GaussianConeRadial GaussianProductDensity
open scoped BigOperators Topology NNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 8000000

variable {I : Type*} [Fintype I] {n : ℕ}

private def radialLoss (u : (I → ℝ) → Fin n → ℝ) (y : Fin n → ℝ)
    (r : ℝ) (x : I → ℝ) : ℝ :=
  (∑ i,(r^2*u x i-y i)^2)/(n:ℝ)

private def radialCorrelation (u : (I → ℝ) → Fin n → ℝ) (y : Fin n → ℝ)
    (r : ℝ) (x : I → ℝ) : ℝ :=
  (∑ i,u x i*(r^2*u x i-y i))/(n:ℝ)

omit [Fintype I] in
private theorem radial_loss_nonneg (u : (I → ℝ) → Fin n → ℝ) (y : Fin n → ℝ)
    (r : ℝ) (x : I → ℝ) : 0 ≤ radialLoss u y r x :=
  div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) (Nat.cast_nonneg _)

omit [Fintype I] in
private theorem radial_loss_derivative (u : (I → ℝ) → Fin n → ℝ) (y : Fin n → ℝ)
    (r : ℝ) (x : I → ℝ) :
    HasDerivAt (fun s => radialLoss u y s x) (4*r*radialCorrelation u y r x) r := by
  unfold radialLoss radialCorrelation
  have hi (i : Fin n) : HasDerivAt (fun s : ℝ => (s^2*u x i-y i)^2)
      (4*r*(u x i*(r^2*u x i-y i))) r := by
    have h := ((((hasDerivAt_id r).pow 2).mul_const (u x i)).sub_const (y i)).pow 2
    convert! h using 1
    norm_num [id]
    ring
  have h := (HasDerivAt.fun_sum (u := Finset.univ) (fun i _ => hi i)).div_const (n:ℝ)
  simpa only [← Finset.mul_sum,mul_div_assoc] using h

private def radialEvidenceIntegrand (u : (I → ℝ) → Fin n → ℝ) (y : Fin n → ℝ)
    (t r : ℝ) (x : I → ℝ) : ℝ :=
  r^(Fintype.card I) * Real.exp (-(r^2-1)*squaredRadius x/2) *
    Real.exp (-radialLoss u y r x/t)

private theorem radial_evidence_invariant (u : (I → ℝ) → Fin n → ℝ) (y : Fin n → ℝ)
    (hu : ∀ (r : ℝ), 0 < r → ∀ x i, u (r • x) i = r^2*u x i)
    (t : ℝ) {r : ℝ} (hr : 0 < r) :
    let γ := Measure.pi (fun _ : I => gaussianReal 0 1)
    (∫ x,radialEvidenceIntegrand u y t r x ∂γ) =
      ∫ x,Real.exp (-radialLoss u y 1 x/t) ∂γ := by
  intro γ
  let g (x : I → ℝ) := Real.exp (-squaredRadius x/2)*Real.exp (-radialLoss u y 1 x/t)
  let C := (Real.sqrt (2 * Real.pi))⁻¹ ^ Fintype.card I
  have hLoss (x : I → ℝ) : radialLoss u y 1 (r • x) = radialLoss u y r x := by
    simp [radialLoss,hu r hr]
  have hD (x : I → ℝ) : density 1 x = C*Real.exp (-squaredRadius x/2) := standard_density_eq x
  have hI (x : I → ℝ) : density 1 x * radialEvidenceIntegrand u y t r x =
      (C*r^(Fintype.card I))*g (r • x) := by
    rw [hD]
    unfold radialEvidenceIntegrand g
    rw [squaredRadius_smul,hLoss]
    calc
      _ = (C*r^Fintype.card I)*(Real.exp (-squaredRadius x/2)*Real.exp (-(r^2-1)*squaredRadius x/2))*
        Real.exp (-radialLoss u y r x/t) := by ring
      _ = _ := by
        rw [← Real.exp_add,show -squaredRadius x/2+-(r^2-1)*squaredRadius x/2 = -(r^2*squaredRadius x)/2 by ring]
        ring
  have hI' (x : I → ℝ) : density 1 x*Real.exp (-radialLoss u y 1 x/t) = C*g x := by
    rw [hD]
    unfold g
    ring
  change (∫ x,radialEvidenceIntegrand u y t r x ∂Measure.pi (fun _ : I => gaussianReal 0 1)) = _
  rw [integral_gaussianPi 1 (by norm_num),show γ = Measure.pi (fun _ : I => gaussianReal 0 1) from rfl,
    integral_gaussianPi 1 (by norm_num)]
  simp_rw [hI,hI',integral_const_mul]
  have h := Measure.integral_comp_smul (volume : Measure (I → ℝ)) g r
  simp only [Module.finrank_pi,abs_of_nonneg (inv_nonneg.mpr (pow_nonneg hr.le _)),
    smul_eq_mul] at h
  rw [h]
  field_simp

private def radialEvidenceDerivative (u : (I → ℝ) → Fin n → ℝ) (y : Fin n → ℝ)
    (t r : ℝ) (x : I → ℝ) : ℝ :=
  let p := Fintype.card I
  let q := squaredRadius x
  let v := radialCorrelation u y r x
  ((p:ℝ)*r^(p-1)-r^(p+1)*q-r^p*(4*r*v/t))*
    Real.exp (-(r^2-1)*q/2)*Real.exp (-radialLoss u y r x/t)

private theorem radial_evidence_derivative (u : (I → ℝ) → Fin n → ℝ) (y : Fin n → ℝ)
    (t r : ℝ) (x : I → ℝ) :
    HasDerivAt (fun s => radialEvidenceIntegrand u y t s x) (radialEvidenceDerivative u y t r x) r := by
  have hE : HasDerivAt (fun s : ℝ => Real.exp (-(s^2-1)*squaredRadius x/2))
      (-r*squaredRadius x*Real.exp (-(r^2-1)*squaredRadius x/2)) r := by
    have h := (((((hasDerivAt_id r).pow 2).sub_const 1).neg.mul_const (squaredRadius x)).div_const 2).exp
    convert! h using 1
    simp [id]
    ring
  have hF : HasDerivAt (fun s => Real.exp (-radialLoss u y s x/t))
      (-(4*r*radialCorrelation u y r x/t)*Real.exp (-radialLoss u y r x/t)) r := by
    have h := ((radial_loss_derivative u y r x).neg.div_const t).exp
    convert! h using 1
    simp only [Pi.neg_apply]
    ring
  have h := (((hasDerivAt_id r).pow (Fintype.card I)).mul hE).mul hF
  convert! h using 1
  unfold radialEvidenceDerivative
  simp only [id_eq,Pi.pow_apply,Pi.mul_apply,mul_one,pow_succ]
  ring

private def radialLabelSquare (y : Fin n → ℝ) : ℝ :=
  (∑ i,(y i)^2)/(n:ℝ)

omit [Fintype I] in
private theorem radial_weighted_correlation_le (u : (I → ℝ) → Fin n → ℝ) (y : Fin n → ℝ)
    {t r : ℝ} (ht : 0 < t) (hr : 1/2 ≤ r) (x : I → ℝ) :
    |4*r*radialCorrelation u y r x/t| * Real.exp (-radialLoss u y r x/t) ≤
      8*(2+radialLabelSquare y/t) := by
  let L := radialLoss u y r x
  let C := radialLabelSquare y
  let h (i : Fin n) := r^2*u x i-y i
  let v := radialCorrelation u y r x
  have hr₀ : 0 < r := by linarith only [hr]
  have hL : 0 ≤ L := radial_loss_nonneg u y r x
  have hC : 0 ≤ C := by unfold C radialLabelSquare; positivity
  have hsum : r^2*|v| ≤ 2*L+C := by
    unfold v radialCorrelation L radialLoss C radialLabelSquare
    rw [abs_div,abs_of_nonneg (Nat.cast_nonneg (α := ℝ) n),← mul_div_assoc]
    have hTri := mul_le_mul_of_nonneg_left
      (Finset.abs_sum_le_sum_abs (fun i : Fin n => u x i*h i) Finset.univ) (sq_nonneg r)
    apply (div_le_div_of_nonneg_right hTri (Nat.cast_nonneg n)).trans
    simp only [Finset.mul_sum]
    have hi (i : Fin n) : r^2 * |u x i*h i| ≤ 2*(h i)^2+(y i)^2 := by
      rw [← abs_of_nonneg (sq_nonneg r),← abs_mul,← mul_assoc]
      have he : r^2*u x i = h i+y i := by unfold h; ring
      rw [he]
      exact abs_le.mpr ⟨by nlinarith only [sq_nonneg (h i+y i),sq_nonneg (h i)],
        by nlinarith only [sq_nonneg (h i-y i),sq_nonneg (h i)]⟩
    have h₁ := div_le_div_of_nonneg_right (Finset.sum_le_sum (s := (Finset.univ : Finset (Fin n)))
      (fun i _ => hi i)) (Nat.cast_nonneg (α := ℝ) n)
    apply h₁.trans_eq
    simp only [Finset.sum_add_distrib,← Finset.mul_sum]
    ring
  let q := L/t
  have hq : 0 ≤ q := div_nonneg hL ht.le
  have hExp : Real.exp (-q) ≤ 1 := Real.exp_le_one_iff.mpr (neg_nonpos.mpr hq)
  have hQE : q*Real.exp (-q) ≤ 1 := by
    have h := mul_le_mul_of_nonneg_right
      ((le_add_of_nonneg_right zero_le_one).trans (Real.add_one_le_exp q) : q ≤ Real.exp q)
      (Real.exp_nonneg (-q))
    rwa [← Real.exp_add,add_neg_cancel,Real.exp_zero] at h
  have h1 : (2*L+C)/t*Real.exp (-q) ≤ 2+C/t := by
    have h₂ := mul_le_mul_of_nonneg_left hExp (div_nonneg hC ht.le)
    change (2*L+C)/t*Real.exp (-q) ≤ _
    rw [show (2*L+C)/t*Real.exp (-q) = 2*(q*Real.exp (-q))+(C/t)*Real.exp (-q) by unfold q; ring]
    linarith only [hQE,h₂]
  have h4r : 4/r ≤ 8 := (div_le_iff₀ hr₀).2 (by linarith only [hr])
  change |4*r*v/t| * Real.exp (-L/t) ≤ 8*(2+C/t)
  rw [abs_div,abs_of_pos ht,abs_mul,abs_of_pos (show 0 < 4*r by positivity)]
  have he : 4*r*|v|/t*Real.exp (-L/t) = (4/r)*(r^2*|v|/t*Real.exp (-q)) := by
    unfold q
    field_simp
  rw [he]
  have h2 := mul_le_mul_of_nonneg_right (div_le_div_of_nonneg_right hsum ht.le) (Real.exp_nonneg (-q))
  exact mul_le_mul h4r (h2.trans h1) (by positivity) (by norm_num)

private theorem radial_derivative_dominated (u : (I → ℝ) → Fin n → ℝ) (y : Fin n → ℝ)
    {t : ℝ} (ht : 0 < t) (r : ℝ) (hr : r ∈ Ioo (7/8:ℝ) 2) (x : I → ℝ) :
    let p := Fintype.card I
    let q := squaredRadius x
    let B := (p:ℝ)*2^p+2^(p+1)+2^p*(8*(2+radialLabelSquare y/t))
    ‖radialEvidenceDerivative u y t r x‖ ≤ B*((1+q)*Real.exp (q/8)) := by
  intro p q B
  let v := radialCorrelation u y r x
  let L := radialLoss u y r x
  let W := Real.exp (-L/t)
  let G := Real.exp (-(r^2-1)*q/2)
  have hr₀ : 0 ≤ r := by have := hr.1; linarith
  have hr₁ : r ≤ 2 := hr.2.le
  have hq : 0 ≤ q := Finset.sum_nonneg (fun _ _ => sq_nonneg _)
  have hC : 0 ≤ radialLabelSquare y := by unfold radialLabelSquare; positivity
  have hW : 0 ≤ W := Real.exp_nonneg _
  have hW₁ : W ≤ 1 := Real.exp_le_one_iff.mpr (div_nonpos_of_nonpos_of_nonneg
    (neg_nonpos.mpr (radial_loss_nonneg u y r x)) ht.le)
  have hG : 0 ≤ G := Real.exp_nonneg _
  have hG₁ : G ≤ Real.exp (q/8) := by
    apply Real.exp_le_exp.mpr
    have hr₂ := pow_le_pow_left₀ (by norm_num : 0 ≤ (7/8:ℝ)) hr.1.le 2
    change -(r^2-1)*q/2 ≤ q/8
    have := mul_le_mul_of_nonneg_right hr₂ hq
    nlinarith only [this,hq]
  have hV := radial_weighted_correlation_le u y ht (show 1/2 ≤ r by have := hr.1; linarith) x
  change |4*r*v/t| * W ≤ 8*(2+radialLabelSquare y/t) at hV
  have hPow (k : ℕ) : r^k ≤ (2:ℝ)^k := pow_le_pow_left₀ hr₀ hr₁ k
  have hP : (2:ℝ)^(p-1) ≤ 2^p := pow_le_pow_right₀ (by norm_num) (Nat.sub_le ..)
  have hU₁ : (p:ℝ)*r^(p-1) ≤ (p:ℝ)*2^p :=
    mul_le_mul_of_nonneg_left ((hPow _).trans hP) (Nat.cast_nonneg _)
  have hU₂ : r^(p+1)*q ≤ 2^(p+1)*q := mul_le_mul_of_nonneg_right (hPow _) hq
  have hU₃ : r^p*(|4*r*v/t| * W) ≤ 2^p*(8*(2+radialLabelSquare y/t)) :=
    mul_le_mul (hPow p) hV (mul_nonneg (abs_nonneg _) hW) (by positivity)
  have hA : 0 ≤ (p:ℝ)*r^(p-1)+r^(p+1)*q := by positivity
  have hW' := mul_le_of_le_one_right hA hW₁
  have hTriangle : |(p:ℝ)*r^(p-1)-r^(p+1)*q-r^p*(4*r*v/t)| ≤
      (p:ℝ)*r^(p-1)+r^(p+1)*q+r^p*|4*r*v/t| := by
    refine (abs_sub _ _).trans ?_
    rw [abs_mul,abs_of_nonneg (pow_nonneg hr₀ p)]
    exact add_le_add_left ((abs_sub _ _).trans_eq (by
      rw [abs_of_nonneg (by positivity : 0 ≤ (p:ℝ)*r^(p-1)),abs_of_nonneg (by positivity : 0 ≤ r^(p+1)*q)])) _
  have hLocal : |(p:ℝ)*r^(p-1)-r^(p+1)*q-r^p*(4*r*v/t)| * W ≤ B*(1+q) := by
    apply (mul_le_mul_of_nonneg_right hTriangle hW).trans
    unfold B
    have h₁ : 0 ≤ ((p:ℝ)*2^p+2^p*(8*(2+radialLabelSquare y/t)))*q := by positivity
    have h₂ : 0 ≤ (2:ℝ)^(p+1) := by positivity
    linarith only [hU₁,hU₂,hU₃,hW',h₁,h₂]
  rw [Real.norm_eq_abs]
  change |((p:ℝ)*r^(p-1)-r^(p+1)*q-r^p*(4*r*v/t))*G*W| ≤ _
  rw [abs_mul,abs_mul,abs_of_nonneg hG,abs_of_nonneg hW,mul_right_comm]
  exact (mul_le_mul hLocal hG₁ hG (by unfold B; positivity)).trans_eq (mul_assoc _ _ _)

/-- The exact posterior energy identity for a degree-two homogeneous
sample observable under the standard independent Gaussian prior. -/
theorem gaussian_radial_posterior_energy (u : (I → ℝ) → Fin n → ℝ) (y : Fin n → ℝ)
    (hu : Measurable u)
    (hHom : ∀ (r : ℝ), 0 < r → ∀ x i, u (r • x) i = r^2*u x i)
    {t : ℝ} (ht : 0 < t) :
    let γ := Measure.pi (fun _ : I => gaussianReal 0 1)
    let L (x : I → ℝ) := (∑ i,(u x i-y i)^2)/(n:ℝ)
    let v (x : I → ℝ) := (∑ i,u x i*(u x i-y i))/(n:ℝ)
    let π := gibbs γ L t
    Integrable squaredRadius π ∧ Integrable v π ∧
      (∫ x,squaredRadius x ∂π)+(4/t)*(∫ x,v x ∂π) = Fintype.card I := by
  intro γ L v π
  let p := Fintype.card I
  let q := squaredRadius (I := I)
  let F := radialEvidenceIntegrand u y t
  let G := radialEvidenceDerivative u y t
  let B : ℝ := (p:ℝ)*2^p+2^(p+1)+2^p*(8*(2+radialLabelSquare y/t))
  let W := lossWeight L t
  let Z := partition γ L t
  have hQ (x : I → ℝ) : 0 ≤ q x := Finset.sum_nonneg (fun _ _ => sq_nonneg _)
  have hQm : Measurable q := by unfold q squaredRadius; fun_prop
  have hLmeas (r : ℝ) : Measurable (radialLoss u y r) :=
    (Finset.measurable_sum _ fun i _ => ((((measurable_pi_apply i).comp hu).const_mul _).sub_const _).pow_const 2).div_const _
  have hvmeas (r : ℝ) : Measurable (radialCorrelation u y r) :=
    (Finset.measurable_sum _ fun i _ => ((measurable_pi_apply i).comp hu).mul
      ((((measurable_pi_apply i).comp hu).const_mul _).sub_const _)).div_const _
  have hLm : Measurable L := by
    have he : radialLoss u y 1 = L := by funext x; simp [radialLoss,L]
    exact he ▸ hLmeas 1
  have hvm : Measurable v := by
    have he : radialCorrelation u y 1 = v := by funext x; simp [radialCorrelation,v]
    exact he ▸ hvmeas 1
  have hL₀ (x : I → ℝ) : 0 ≤ L x :=
    div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (Nat.cast_nonneg _)
  have hZ : 0 < Z := partition_pos γ hLm hL₀ ht
  have hW : Integrable W γ := lossWeight_integrable γ hLm hL₀ ht
  have hW₀ (x : I → ℝ) : 0 ≤ W x := Real.exp_nonneg _
  have hW₁ (x : I → ℝ) : W x ≤ 1 := Real.exp_le_one_iff.mpr
    (div_nonpos_of_nonpos_of_nonneg (neg_nonpos.mpr (hL₀ x)) ht.le)
  have hWm : Measurable W := Real.measurable_exp.comp (hLm.neg.div_const _)
  have hC : 0 ≤ radialLabelSquare y := by unfold radialLabelSquare; positivity
  have hBound : Integrable (fun x : I → ℝ => B*((1+q x)*Real.exp (q x/8))) γ := by
    have hB : 0 ≤ B := by unfold B; positivity
    have hMajor : Integrable (fun x : I → ℝ => (8*B)*Real.exp (q x/4)) γ := by
      have he (x : I → ℝ) : q x/4 = (1/4:ℝ)*squaredRadius x := by unfold q; ring
      simp_rw [he]
      exact (integrable_exp_squaredRadius (I := I) (by norm_num : (1/4:ℝ) < 1/2)).const_mul (8*B)
    have hF : Measurable (fun x : I → ℝ => B*((1+q x)*Real.exp (q x/8))) :=
      (((hQm.const_add 1).mul (Real.measurable_exp.comp (hQm.div_const 8)))).const_mul _
    apply hMajor.mono' hF.aestronglyMeasurable
    exact ae_of_all _ fun x => by
      have hQ₀ := hQ x
      rw [Real.norm_of_nonneg (by positivity)]
      have hSc : 1+q x ≤ 8*Real.exp (q x/8) := by linarith only [Real.add_one_le_exp (q x/8)]
      refine (mul_le_mul_of_nonneg_left (mul_le_mul_of_nonneg_right hSc (Real.exp_nonneg _)) hB).trans_eq ?_
      calc
        _ = (8*B)*(Real.exp (q x/8)*Real.exp (q x/8)) := by ring
        _ = _ := by rw [← Real.exp_add,show q x/8+q x/8 = q x/4 by ring]
  have hF₁ : F 1 = W := by
    funext x
    simp [F,W,radialEvidenceIntegrand,radialLoss,L,lossWeight]
  have hFmeas (r : ℝ) : Measurable (F r) := by
    unfold F radialEvidenceIntegrand
    exact ((Real.measurable_exp.comp ((hQm.const_mul _).div_const 2)).const_mul _).mul
      (Real.measurable_exp.comp ((hLmeas r).neg.div_const _))
  have hGmeas : Measurable (G 1) := by
    unfold G radialEvidenceDerivative
    exact (((measurable_const.sub (hQm.const_mul _)).sub
      (((hvmeas 1).const_mul _).div_const _ |>.const_mul _)).mul
      (Real.measurable_exp.comp ((hQm.const_mul _).div_const 2))).mul
      (Real.measurable_exp.comp ((hLmeas 1).neg.div_const _))
  have hN : Ioo (7/8:ℝ) 2 ∈ 𝓝 (1:ℝ) := Ioo_mem_nhds (by norm_num) (by norm_num)
  obtain ⟨_,hD⟩ := hasDerivAt_integral_of_dominated_loc_of_deriv_le (F := F) (F' := G)
    (μ := γ) hN (Eventually.of_forall fun r => (hFmeas r).aestronglyMeasurable)
    (hF₁ ▸ hW) hGmeas.aestronglyMeasurable
    (ae_of_all _ fun x r hr => radial_derivative_dominated u y ht r hr x) hBound
    (ae_of_all _ fun x r _ => radial_evidence_derivative u y t r x)
  have hConst : HasDerivAt (fun r => ∫ x,F r x ∂γ) 0 1 := by
    apply (hasDerivAt_const (x := (1:ℝ)) (c := Z)).congr_of_eventuallyEq
    filter_upwards [Ioi_mem_nhds (show (0:ℝ) < 1 by norm_num)] with r hr
    have he := radial_evidence_invariant u y hHom t hr
    change (∫ x,F r x ∂γ) = _
    simpa only [Z,partition,W,lossWeight,L,radialLoss,one_pow,one_mul] using he
  have hZero : (∫ x,G 1 x ∂γ) = 0 := hD.unique hConst
  have hQc : Integrable q γ := integrable_finsetSum _ (fun i _ => integrable_eval_sq i)
  have hQW : Integrable (fun x => W x*q x) γ := hQc.mono' (hWm.mul hQm).aestronglyMeasurable
    (ae_of_all _ fun x => by
      rw [Real.norm_of_nonneg (mul_nonneg (hW₀ x) (hQ x))]
      exact mul_le_of_le_one_left (hQ x) (hW₁ x))
  have hVW : Integrable (fun x => W x*v x) γ := by
    apply (integrable_const ((t/4)*(8*(2+radialLabelSquare y/t)))).mono'
      (hWm.mul hvm).aestronglyMeasurable
    exact ae_of_all _ fun x => by
      have h := radial_weighted_correlation_le u y ht (show (1:ℝ)/2 ≤ 1 by norm_num) x
      simp only [radialCorrelation,radialLoss,one_pow,one_mul,mul_one] at h
      change |4*v x/t| * W x ≤ _ at h
      change ‖W x*v x‖ ≤ _
      rw [Real.norm_eq_abs,abs_mul,abs_of_nonneg (hW₀ x)]
      have ht' := mul_le_mul_of_nonneg_left h (show 0 ≤ t/4 by positivity)
      rw [abs_div,abs_of_pos ht,abs_mul,abs_of_pos (by norm_num : (0:ℝ) < 4)] at ht'
      refine ht'.trans_eq' ?_
      field_simp
  have he (x : I → ℝ) : G 1 x = ((p:ℝ)*W x-W x*q x)-(4/t)*(W x*v x) := by
    unfold G radialEvidenceDerivative W lossWeight v L radialCorrelation radialLoss q p
    simp only [one_pow,mul_one,one_mul,sub_self,neg_zero,zero_mul,zero_div,Real.exp_zero]
    ring
  simp_rw [he] at hZero
  let T₁ (x : I → ℝ) := (p:ℝ)*W x
  let T₂ (x : I → ℝ) := W x*q x
  let T₃ (x : I → ℝ) := (4/t)*(W x*v x)
  have h₁ := integral_sub ((hW.const_mul (p:ℝ)).sub hQW) (hVW.const_mul (4/t))
  change (∫ x,(T₁ x-T₂ x)-T₃ x ∂γ) = (∫ x,T₁ x-T₂ x ∂γ)-(∫ x,T₃ x ∂γ) at h₁
  change (∫ x,(T₁ x-T₂ x)-T₃ x ∂γ) = 0 at hZero
  have h₂ := integral_sub (hW.const_mul (p:ℝ)) hQW
  change (∫ x,T₁ x-T₂ x ∂γ) = (∫ x,T₁ x ∂γ)-(∫ x,T₂ x ∂γ) at h₂
  rw [h₁,h₂] at hZero
  unfold T₁ T₂ T₃ at hZero
  rw [integral_const_mul,integral_const_mul] at hZero
  have hQπ : Integrable q π := integrable_gibbs γ hLm hL₀ ht hQc
  have hVπ : Integrable v π := by
    unfold π gibbs
    apply (integrable_withDensity_iff_integrable_smul' (f := fun x => ENNReal.ofReal (W x/Z))
      ((hWm.div_const _).ennreal_ofReal) (ae_of_all _ fun _ => ENNReal.ofReal_lt_top)).2
    have h := hVW.div_const Z
    refine h.congr (ae_of_all _ fun x => ?_)
    change W x*v x/Z = (ENNReal.ofReal (W x/Z)).toReal • v x
    rw [ENNReal.toReal_ofReal (div_nonneg (hW₀ x) hZ.le),smul_eq_mul]
    ring
  refine ⟨hQπ,hVπ,?_⟩
  change (∫ x,q x ∂π)+(4/t)*(∫ x,v x ∂π) = (p:ℝ)
  rw [integral_gibbs γ hLm hL₀ ht,integral_gibbs γ hLm hL₀ ht]
  change (∫ x,W x*q x ∂γ)/Z+(4/t)*((∫ x,W x*v x ∂γ)/Z) = _
  have hEQ : (∫ x,W x ∂γ) = Z := rfl
  rw [hEQ] at hZero
  rw [← mul_div_assoc,← add_div]
  apply (div_eq_iff hZ.ne').2
  linarith only [hZero]

end
end NeuralGeneralization.Agnostic
