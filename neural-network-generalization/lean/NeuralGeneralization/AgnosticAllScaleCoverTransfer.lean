import NeuralGeneralization.AgnosticCompilerRisk
import NeuralGeneralization.AgnosticRelativeConcentration
import NeuralGeneralization.BatchTwoOnlineIIDMeasure

/-! Transferring a finite-cover Bernstein estimate to the local
operator-norm certificate on the joint empirical sublevel. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 3100000

theorem sqrt_integral_square_close_le {Ω : Type*} [MeasurableSpace Ω] (D : Measure Ω)
    [IsProbabilityMeasure D] (f g y : Ω → ℝ) (hf : Measurable f) (hg : Measurable g)
    (hy : Measurable y) (hG : Integrable (fun z => (g z-y z)^2) D)
    {e : ℝ} (he : 0 ≤ e) (hDist : ∀ᵐ z ∂D, |f z-g z| ≤ e) :
    Real.sqrt (∫ z, (f z-y z)^2 ∂D) ≤ Real.sqrt (∫ z, (g z-y z)^2 ∂D)+e := by
  let a (z : Ω) := g z-y z
  let b (z : Ω) := f z-g z
  have hA : MemLp a 2 D := (memLp_two_iff_integrable_sq (hg.sub hy).aestronglyMeasurable).mpr hG
  have hB2 : Integrable (fun z => (b z)^2) D := by
    apply (integrable_const (e^2)).mono' ((hf.sub hg).pow_const 2).aestronglyMeasurable
    filter_upwards [hDist] with z hz
    change ‖(b z)^2‖ ≤ e^2
    rw [Real.norm_of_nonneg (sq_nonneg (b z))]
    simpa only [sq_abs] using pow_le_pow_left₀ (abs_nonneg _) hz 2
  have hB : MemLp b 2 D := (memLp_two_iff_integrable_sq (hf.sub hg).aestronglyMeasurable).mpr hB2
  have hBbound : (∫ z, (b z)^2 ∂D) ≤ e^2 := by
    have h := integral_mono_ae hB2 (integrable_const (e^2)) (by
      filter_upwards [hDist] with z hz
      simpa only [sq_abs] using pow_le_pow_left₀ (abs_nonneg _) hz 2)
    simpa only [integral_const,probReal_univ,one_smul] using h
  have h := integral_sq_add_le D a b hA hB
  have hEq (z : Ω) : a z+b z = f z-y z := by unfold a b; ring
  simp only [hEq] at h
  apply (Real.sqrt_le_sqrt h).trans
  rw [Real.sqrt_sq (by positivity)]
  have hE := Real.sqrt_le_sqrt hBbound
  rw [Real.sqrt_sq he] at hE
  exact add_le_add (le_refl _) hE

theorem sqrt_population_risk_close_le {X : Type*} [MeasurableSpace X]
    (D : Measure (X × ℝ)) [IsProbabilityMeasure D] (f g : X → ℝ)
    (hf : Measurable f) (hg : Measurable g)
    (hG : Integrable (fun z : X × ℝ => (g z.1-z.2)^2) D)
    {e : ℝ} (he : 0 ≤ e) (hDist : ∀ᵐ z ∂D, |f z.1-g z.1| ≤ e) :
    Real.sqrt (risk D f) ≤ Real.sqrt (risk D g)+e :=
  sqrt_integral_square_close_le D (fun z => f z.1) (fun z => g z.1) Prod.snd
    (hf.comp measurable_fst) (hg.comp measurable_fst) measurable_snd hG he hDist

theorem sqrt_empirical_risk_close_le {X : Type*} {n : ℕ} (hn : 0 < n)
    (S : Fin n → X × ℝ) (f g : X → ℝ) {e : ℝ}
    (he : 0 ≤ e) (hDist : ∀ i, |f (S i).1-g (S i).1| ≤ e) :
    Real.sqrt (empiricalRisk S f) ≤ Real.sqrt (empiricalRisk S g)+e := by
  letI : Nonempty (Fin n) := ⟨⟨0,hn⟩⟩
  let D := BatchTwoOnline.uniformLaw (Fin n)
  have h := sqrt_integral_square_close_le D (fun i => f (S i).1) (fun i => g (S i).1)
    (fun i => (S i).2) (Measurable.of_discrete) (Measurable.of_discrete) (Measurable.of_discrete)
    Integrable.of_finite he (ae_of_all _ hDist)
  unfold D at h
  simpa only [BatchTwoOnline.uniformLaw_integral,SquaredSampling.finiteMean,Fintype.card_fin,empiricalRisk] using h

/-- A single grid cell transfers the bounded-loss Bernstein estimate to
the desired norm budget on the actual function. Here p is λ k. -/
theorem all_scale_cover_transfer {Rf Rh Lf Lh u e v p : ℝ}
    (hRf : 0 ≤ Rf) (hRh : 0 ≤ Rh) (hLf : 0 ≤ Lf) (hLh : 0 ≤ Lh)
    (hu : 0 ≤ u) (he : 0 ≤ e) (hv : 0 ≤ v) (hp : 0 ≤ p) (hpU : p ≤ 32*u)
    (hEmp : Lf ≤ u) (heU : e ≤ Real.sqrt u) (heSmall : e*Real.sqrt u ≤ p/1024)
    (hVar : Real.sqrt (v*u) ≤ p/1024) (hvSmall : v ≤ p/1024)
    (hCloseEmp : Real.sqrt Lh ≤ Real.sqrt Lf+e)
    (hClosePop : Real.sqrt Rf ≤ Real.sqrt Rh+e)
    (hBern : Rh ≤ Lh+3*Real.sqrt (v*Lh)+4*v) :
    Rf ≤ Lf+p/32 := by
  let z := Real.sqrt u
  have hz : 0 ≤ z := Real.sqrt_nonneg _
  have hz2 : z^2 = u := Real.sq_sqrt hu
  have hRootLf : Real.sqrt Lf ≤ z := Real.sqrt_le_sqrt hEmp
  have hRootLh : Real.sqrt Lh ≤ 2*z := by linarith only [hCloseEmp,hRootLf,heU]
  have hEmpEq := (sq_le_sq₀ (Real.sqrt_nonneg _) (by positivity)).mpr hCloseEmp
  rw [Real.sq_sqrt hLh] at hEmpEq
  have hEmpAdd : Lh ≤ Lf+3*e*z := by
    have h := mul_le_mul_of_nonneg_left hRootLf he
    have h' := mul_le_mul_of_nonneg_left heU he
    nlinarith only [hEmpEq,h,h',Real.sq_sqrt hLf]
  have hS : Real.sqrt (v*Lh) ≤ 2*Real.sqrt (v*u) := by
    rw [Real.sqrt_mul hv,Real.sqrt_mul hv]
    have h := mul_le_mul_of_nonneg_left hRootLh (Real.sqrt_nonneg v)
    nlinarith only [h]
  have hRadd : Rh ≤ Lf+13*(p/1024) := by
    linarith only [hBern,hS,hEmpAdd,heSmall,hVar,hvSmall]
  have hR4 : Rh ≤ 4*u := by linarith only [hRadd,hEmp,hpU,hu]
  have hRootRh := Real.sqrt_le_sqrt hR4
  rw [Real.sqrt_mul (by norm_num : (0:ℝ) ≤ 4),show Real.sqrt 4 = 2 by norm_num] at hRootRh
  have hPopEq := (sq_le_sq₀ (Real.sqrt_nonneg _) (by positivity)).mpr hClosePop
  rw [Real.sq_sqrt hRf] at hPopEq
  have hPopAdd : Rf ≤ Rh+5*e*z := by
    have h := mul_le_mul_of_nonneg_left hRootRh he
    have h' := mul_le_mul_of_nonneg_left heU he
    nlinarith only [hPopEq,h,h',Real.sq_sqrt hRh]
  linarith only [hPopAdd,hRadd,heSmall,hp]

end
end NeuralGeneralization.Agnostic
