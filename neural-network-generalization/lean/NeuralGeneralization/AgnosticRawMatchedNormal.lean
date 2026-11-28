import NeuralGeneralization.AgnosticRawFixedTemperatureSample
import NeuralGeneralization.AgnosticRawFixedTemperatureComparison
import NeuralGeneralization.AgnosticRawFixedTemperatureData

/-! Exact Gaussian likelihood ratios and the one-observation bounds
for the tests used with a finite prior dictionary. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set Filter
open scoped BigOperators NNReal ProbabilityTheory

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 4100000

variable {X : Type*} [MeasurableSpace X]

def rawGaussianNoise (X : Type*) [MeasurableSpace X] (σ₂ : ℝ≥0) : Kernel X ℝ :=
  Kernel.const X (gaussianReal 0 σ₂)

instance rawGaussianNoise_markov (X : Type*) [MeasurableSpace X] (σ₂ : ℝ≥0) :
    IsMarkovKernel (rawGaussianNoise X σ₂) := by unfold rawGaussianNoise; infer_instance

theorem raw_gaussian_noise_centered (σ₂ : ℝ≥0) (x : X) :
    (∫ y,y ∂rawGaussianNoise X σ₂ x) = 0 := by
  unfold rawGaussianNoise
  rw [Kernel.const_apply,integral_id_gaussianReal]

theorem raw_gaussian_noise_subGaussian (P : Measure X) (σ₂ : ℝ≥0) :
    RawConditionalSubGaussian P (rawGaussianNoise X σ₂) σ₂ := by
  apply ae_of_all
  intro x t
  unfold rawGaussianNoise
  rw [Kernel.const_apply]
  refine ⟨integrable_exp_mul_gaussianReal _,le_of_eq ?_⟩
  have he := congrFun (mgf_id_gaussianReal (μ := 0) (v := σ₂)) t
  simpa only [mgf,id_eq,zero_mul,zero_add] using he

theorem raw_gaussian_conditional_exp (P : Measure X) [IsProbabilityMeasure P] (σ₂ : ℝ≥0)
    {u t : X → ℝ} (hu : Measurable u) (ht : Measurable t)
    (hA : Integrable (fun x => Real.exp (u x+(σ₂:ℝ)*(t x)^2/2)) P) :
    let D := P ⊗ₘ rawGaussianNoise X σ₂
    let F (z : X × ℝ) := Real.exp (u z.1+t z.1*z.2)
    Integrable F D ∧
      (∫ z,F z ∂D) = ∫ x,Real.exp (u x+(σ₂:ℝ)*(t x)^2/2) ∂P := by
  intro D F
  have hI := (raw_conditional_exp_bound P (rawGaussianNoise X σ₂) (raw_gaussian_noise_subGaussian P σ₂)
    hu ht hA (ae_of_all _ fun _ => le_rfl)).1
  refine ⟨hI,?_⟩
  rw [show D = P ⊗ₘ rawGaussianNoise X σ₂ from rfl,Measure.integral_compProd hI]
  apply integral_congr_ae
  apply ae_of_all
  intro x
  have he := congrFun (mgf_id_gaussianReal (μ := 0) (v := σ₂)) (t x)
  simp only [mgf,id_eq,zero_mul,zero_add] at he
  change (∫ y,Real.exp (u x+t x*y) ∂rawGaussianNoise X σ₂ x) = _
  unfold rawGaussianNoise
  rw [Kernel.const_apply]
  simp_rw [Real.exp_add]
  rw [integral_const_mul,he]

def rawMatchedRatio {n : ℕ} (σ₂ : ℝ≥0) (e : X → ℝ) (S : Fin n → X × ℝ) : ℝ :=
  Real.exp (∑ i,-rawCenteredLoss e (S i)/(2*(σ₂:ℝ)))

theorem raw_matched_ratio_expectation (P : Measure X) [IsProbabilityMeasure P] {σ₂ : ℝ≥0}
    (hσ : 0 < (σ₂:ℝ)) {e : X → ℝ} (he : Measurable e) (n : ℕ) :
    let D := P ⊗ₘ rawGaussianNoise X σ₂
    Integrable (rawMatchedRatio σ₂ e (n := n)) (iid D n) ∧
      (∫ S,rawMatchedRatio σ₂ e S ∂iid D n) = 1 := by
  intro D
  let v := (σ₂:ℝ)
  let V (z : X × ℝ) := -rawCenteredLoss e z/(2*v)
  let u x := -(e x)^2/(2*v)
  let t x := e x/v
  have hE (x : X) : u x+v*(t x)^2/2 = 0 := by unfold u t v; field_simp; ring
  have hI : Integrable (fun x => Real.exp (u x+v*(t x)^2/2)) P := by simp_rw [hE,Real.exp_zero]; exact integrable_const 1
  obtain ⟨hFI,hF⟩ := raw_gaussian_conditional_exp P σ₂
    ((he.pow_const 2).neg.div_const _) (he.div_const _) hI
  have heq (z : X × ℝ) : u z.1+t z.1*z.2 = V z := by unfold u t V rawCenteredLoss; field_simp; ring
  change Integrable (fun z : X × ℝ => Real.exp (u z.1+t z.1*z.2)) D at hFI
  change (∫ z : X × ℝ,Real.exp (u z.1+t z.1*z.2) ∂D) =
    ∫ x,Real.exp (u x+v*(t x)^2/2) ∂P at hF
  simp_rw [heq] at hFI hF
  rw [show (fun x => Real.exp (u x+v*(t x)^2/2)) = fun _ => 1 from funext (fun x => by rw [hE,Real.exp_zero]),
    integral_const,probReal_univ,one_smul] at hF
  have hS := (raw_iid_exp_sum_bound D n hFI hF.le).1
  refine ⟨hS,?_⟩
  unfold rawMatchedRatio
  change (∫ S : Fin n → X × ℝ,Real.exp (∑ i,V (S i)) ∂iid D n) = _
  simp_rw [Real.exp_sum]
  rw [show iid D n = Measure.pi (fun _ : Fin n => D) from rfl,
    integral_fintype_prod_eq_prod (μ := fun _ : Fin n => D) (f := fun _ z => Real.exp (V z)),hF]
  simp

theorem raw_matched_finite_test_moment {e g : ℝ} {σ₂ ε : ℝ}
    (hσ : 0 < σ₂) (_hε : 0 ≤ ε) (hNear : |e-g| ≤ ε) :
    let T := 2*σ₂
    let u := -e^2/T+g^2/(2*T)
    let t := (2*e-g)/T
    u+σ₂*t^2/2 ≤ -g^2/(8*T)+2*ε^2/T := by
  intro T u t
  have hT : 0 < T := by unfold T; positivity
  have hE : (u+σ₂*t^2/2)*T = -g^2/4+(g-e)*g := by
    unfold u t
    field_simp
    unfold T
    ring
  have hP : (g-e)*g ≤ ε*|g| := by
    rw [← abs_sub_comm] at hNear
    exact (le_abs_self _).trans (by rw [abs_mul]; exact mul_le_mul_of_nonneg_right hNear (abs_nonneg _))
  apply le_of_mul_le_mul_right _ hT
  rw [hE,show (-g^2/(8*T)+2*ε^2/T)*T = -g^2/8+2*ε^2 by field_simp]
  nlinarith only [hP,sq_nonneg (|g|-4*ε),sq_abs g]

theorem raw_matched_bounded_test_decay (P : Measure X) [IsProbabilityMeasure P]
    {g : X → ℝ} (hg : Measurable g) {B V : ℝ} (hV : 0 < V) (hB : ∀ x, |g x| ≤ B) :
    let A := ∫ x,(g x)^2 ∂P
    Integrable (fun x => Real.exp (-(g x)^2/V)) P ∧
      (∫ x,Real.exp (-(g x)^2/V) ∂P) ≤ Real.exp (-A/(V+B^2)) := by
  intro A
  have hG (x : X) : (g x)^2 ≤ B^2 := by simpa only [sq_abs] using pow_le_pow_left₀ (abs_nonneg _) (hB x) 2
  have hI : Integrable (fun x => (g x)^2) P := (integrable_const (B^2)).mono'
    (hg.pow_const 2).aestronglyMeasurable (ae_of_all _ (fun x => by rw [Real.norm_of_nonneg (sq_nonneg _)]; exact hG x))
  have hExp : Integrable (fun x => Real.exp (-(g x)^2/V)) P := (integrable_const (1:ℝ)).mono'
    (Real.measurable_exp.comp ((hg.pow_const 2).neg.div_const _)).aestronglyMeasurable
    (ae_of_all _ fun x => by rw [Real.norm_of_nonneg (Real.exp_nonneg _)]; exact Real.exp_le_one_iff.mpr (div_nonpos_of_nonpos_of_nonneg (neg_nonpos.mpr (sq_nonneg _)) hV.le))
  refine ⟨hExp,?_⟩
  have hPt (x : X) : Real.exp (-(g x)^2/V) ≤ 1-(g x)^2/(V+B^2) := by
    let y := (g x)^2
    have hy : 0 ≤ y := sq_nonneg _
    have hE : Real.exp (-y/V) ≤ (1+y/V)⁻¹ := by
      rw [neg_div,Real.exp_neg]
      exact inv_anti₀ (by positivity) (Real.add_one_le_exp _ |>.trans_eq' (add_comm _ _))
    apply hE.trans
    calc
      _ = 1-y/(V+y) := by field_simp; ring
      _ ≤ _ := sub_le_sub_left (div_le_div_of_nonneg_left hy (by positivity) (add_le_add le_rfl (hG x))) _
  have hI' : Integrable (fun x => 1-(g x)^2/(V+B^2)) P := (integrable_const _).sub (hI.div_const _)
  have h := integral_mono hExp hI' hPt
  rw [integral_sub (integrable_const _) (hI.div_const _),integral_const,probReal_univ,one_smul,integral_div] at h
  exact h.trans ((Real.add_one_le_exp (-A/(V+B^2))).trans_eq' (by ring))

end
end NeuralGeneralization.Agnostic
