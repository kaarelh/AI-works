import NeuralGeneralization.AgnosticGaussianSignedExponential
import NeuralGeneralization.AgnosticExponentialSymmetrization

/-! A variance-sensitive multiplier bound for bounded residuals.
Symmetrization and weighted sign concentration avoid a dimension
factor in the variance term. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set SquaredSampling BatchTwoOnline
open BatchTwoContinuous ConcreteModel
open scoped BigOperators RealInnerProductSpace

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 4800000

theorem exp_le_one_add_twice {x : ℝ} (hx : 0 ≤ x) (hx₁ : x ≤ 1/2) :
    Real.exp x ≤ 1+2*x := by
  apply (Real.exp_bound_div_one_sub_of_interval hx (by linarith only [hx₁])).trans
  apply (div_le_iff₀ (by linarith only [hx₁])).mpr
  have h := mul_nonneg hx (show 0 ≤ 1-2*x by linarith only [hx₁])
  nlinarith only [h]

theorem gaussianMultiplier_exponential_deviation {d n : ℕ} (hd : 0 < d)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (h₂ : Integrable (fun z => z.2^2) D) {U M t : ℝ} (hU : 0 ≤ U)
    (hBound : ∀ᵐ z ∂D, |z.2| ≤ U) (hM : (∫ z,z.2^2 ∂D) ≤ M)
    (ht : 0 ≤ t) (htU : 8*t^2*U^2 ≤ 1/2) :
    let F := gaussianMultiplierFeature (d := d)
    let m := (n:ℝ) • ∫ z,F z ∂D
    let W := fun S : Fin n → RealInput d × ℝ => Real.exp (t*‖sampleSum F S-m‖)
    Integrable W (iid D n) ∧
      (∫ S,W S ∂iid D n) ≤ Real.exp (1+16*t^2*(n:ℝ)*M) := by
  intro F m W
  let μ := iid D n
  let a (z : RealInput d × ℝ) := Real.exp (8*t^2*z.2^2)
  let A (S : Fin n → RealInput d × ℝ) := ∑ i,(S i).2^2
  let Fsum (S : Fin n → RealInput d × ℝ) := Real.exp (1+8*t^2*A S)
  have hF := (gaussianMultiplierFeature_memLp hd D h₂).integrable (by norm_num)
  have hFB : ∀ᵐ z ∂D, ‖F z‖ ≤ 2*U := by
    filter_upwards [hBound] with z hz
    apply (sq_le_sq₀ (norm_nonneg _) (by positivity)).mp
    have he := pow_le_pow_left₀ (abs_nonneg _) hz 2
    rw [sq_abs] at he
    nlinarith only [gaussianMultiplierFeature_norm_sq_le hd z,he,sq_nonneg U]
  obtain ⟨hI,hSym⟩ := exponential_rademacher_symmetrization D hF hFB ht n
  refine ⟨hI,hSym.trans ?_⟩
  let K (ε : Fin n → Bool) (S : Fin n → RealInput d × ℝ) := Real.exp (2*t*‖signedSum F ε S‖)
  have hAE : ∀ᵐ S ∂μ, ∀ i, |(S i).2| ≤ U := ae_all_iff.mpr fun i =>
    (measurePreserving_eval (fun _ : Fin n => D) i).quasiMeasurePreserving.ae hBound
  have hAA : ∀ᵐ S ∂μ, A S ≤ (n:ℝ)*U^2 := hAE.mono fun S hS => by
    unfold A
    calc
      _ ≤ ∑ _ : Fin n,U^2 := Finset.sum_le_sum fun i _ => by
        simpa only [sq_abs] using pow_le_pow_left₀ (abs_nonneg _) (hS i) 2
      _ = _ := by simp [nsmul_eq_mul]
  have hFS : Measurable Fsum := by
    apply Real.measurable_exp.comp
    exact measurable_const.add ((Finset.measurable_sum _ (fun i _ =>
      (measurable_snd.comp (measurable_pi_apply i)).pow_const 2)).const_mul _)
  have hFSI : Integrable Fsum μ := by
    apply (integrable_const (Real.exp (1+8*t^2*((n:ℝ)*U^2)))).mono' hFS.aestronglyMeasurable
    filter_upwards [hAA] with S hS
    rw [Real.norm_of_nonneg (Real.exp_nonneg _)]
    apply Real.exp_le_exp.mpr
    exact add_le_add le_rfl (mul_le_mul_of_nonneg_left hS (by positivity))
  have hK₀ (S : Fin n → RealInput d × ℝ) : 0 ≤ finiteMean (fun ε => K ε S) := by
    unfold finiteMean
    positivity
  have hK (S : Fin n → RealInput d × ℝ) : finiteMean (fun ε => K ε S) ≤ Fsum S := by
    rw [← uniformLaw_integral]
    have h := gaussian_multiplier_signed_exponential hd S (t := 2*t) (by positivity)
    exact h.trans_eq (by unfold Fsum A; congr 1; ring)
  have hKM : Measurable (fun S => finiteMean (fun ε => K ε S)) := by
    unfold finiteMean
    apply Measurable.div_const
    apply Finset.measurable_sum
    intro ε _
    have hSum : Continuous (signedSum F ε) := by
      unfold signedSum
      exact continuous_finsetSum _ (fun i _ =>
        (show Continuous (fun S : Fin n → RealInput d × ℝ => cubeCoordinateSign (ε i) • F (S i)) from
          (gaussianMultiplierFeature_continuous.comp (continuous_apply i)).const_smul (cubeCoordinateSign (ε i))))
    exact Real.measurable_exp.comp (hSum.norm.measurable.const_mul _)
  have hKI : Integrable (fun S => finiteMean (fun ε => K ε S)) μ :=
    hFSI.mono' hKM.aestronglyMeasurable (ae_of_all _ fun S => by rw [Real.norm_of_nonneg (hK₀ S)]; exact hK S)
  change (∫ S,finiteMean (fun ε => K ε S) ∂μ) ≤ _
  apply (integral_mono hKI hFSI hK).trans
  have hStep : (∫ z,a z ∂D) ≤ Real.exp (16*t^2*M) := by
    have hI : Integrable (fun z : RealInput d × ℝ => 1+16*t^2*z.2^2) D := (integrable_const _).add (h₂.const_mul _)
    have hPt : ∀ᵐ z ∂D, a z ≤ 1+16*t^2*z.2^2 := hBound.mono fun z hz => by
      have he := pow_le_pow_left₀ (abs_nonneg _) hz 2
      rw [sq_abs] at he
      unfold a
      refine (exp_le_one_add_twice (by positivity) ((mul_le_mul_of_nonneg_left he (by positivity)).trans htU)).trans_eq ?_
      ring
    have ha : Measurable a := Real.measurable_exp.comp ((measurable_snd.pow_const 2).const_mul _)
    have haI : Integrable a D := hI.mono' ha.aestronglyMeasurable
      (hPt.mono fun z hz => by rw [Real.norm_of_nonneg (Real.exp_nonneg _)]; exact hz)
    have h := integral_mono_ae haI hI hPt
    rw [integral_add (integrable_const _) (h₂.const_mul _),integral_const,probReal_univ,one_smul,integral_const_mul] at h
    exact h.trans ((add_le_add le_rfl (mul_le_mul_of_nonneg_left hM (by positivity))).trans
      (by linarith only [Real.add_one_le_exp (16*t^2*M)]))
  have he (S : Fin n → RealInput d × ℝ) : Fsum S = Real.exp 1*(∏ i,a (S i)) := by
    unfold Fsum A a
    rw [Real.exp_add,Finset.mul_sum,Real.exp_sum]
  simp_rw [he]
  rw [integral_const_mul,show μ = Measure.pi (fun _ : Fin n => D) from rfl,integral_fintype_prod_eq_pow]
  rw [Fintype.card_fin]
  have h (z : RealInput d × ℝ) : 0 ≤ a z := Real.exp_nonneg _
  have hN := pow_le_pow_left₀ (integral_nonneg h) hStep n
  refine (mul_le_mul_of_nonneg_left hN (Real.exp_nonneg 1)).trans_eq ?_
  rw [← Real.exp_nat_mul,← Real.exp_add]
  congr 1
  ring

theorem shallow_relu_bounded_multiplier {d n : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) (h₂ : Integrable (fun z => z.2^2) D)
    {U M δ : ℝ} (hU : 0 < U) (hM : 0 ≤ M) (hMom : (∫ z,z.2^2 ∂D) ≤ M)
    (hδ : 0 < δ) (hδ₁ : δ ≤ 1) (hB : ∀ᵐ z ∂D, |z.2| ≤ U) :
    let u := 1+Real.log (1/δ)
    let B := 8*(Real.sqrt (M*u/n)+U*u/n)
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, (∀ i j, |(S i).1 j| ≤ 1) →
        ∀ {k : ℕ} (θ : Fin k → Fin (d+1) → ℝ) (_ : ∀ i, (∑ j,(θ i j)^2) = 1) (c : Fin k → ℝ),
          let f := fun x => ∑ i,c i*shallowReluRidge (θ i) x
          |gaussianEmpiricalMultiplier S f-gaussianPopulationMultiplier D f| ≤ (∑ i,|c i|)*B := by
  intro u B
  let q := Real.sqrt (16*(n:ℝ)*M/u)
  let r := q+4*U
  let s := r⁻¹
  let F := gaussianMultiplierFeature (d := d)
  let m := (n:ℝ) • ∫ z,F z ∂D
  let μ := iid D n
  let dev := empiricalDeviation D n F
  let E := {S | B < dev S}
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hu : 0 < u := by
    unfold u
    have h := Real.log_nonneg ((one_le_div₀ hδ).mpr hδ₁)
    linarith only [h]
  have hq : 0 ≤ q := Real.sqrt_nonneg _
  have hr : 0 < r := by unfold r; positivity
  have hs : 0 < s := inv_pos.mpr hr
  have hq₂ : q^2 = 16*(n:ℝ)*M/u := Real.sq_sqrt (by positivity)
  have hsr : s*r = 1 := inv_mul_cancel₀ hr.ne'
  have hL : s*(4*U) ≤ 1 := by
    rw [← hsr]
    exact mul_le_mul_of_nonneg_left (le_add_of_nonneg_left hq) hs.le
  have hT : s*q ≤ 1 := by
    rw [← hsr]
    exact mul_le_mul_of_nonneg_left (le_add_of_nonneg_right (by positivity)) hs.le
  have hL₂ := pow_le_pow_left₀ (by positivity : 0 ≤ s*(4*U)) hL 2
  have hT₂ := pow_le_pow_left₀ (by positivity : 0 ≤ s*q) hT 2
  rw [mul_pow,hq₂] at hT₂
  have hT₁ : 16*s^2*(n:ℝ)*M ≤ u := by
    apply (div_le_one₀ hu).mp
    convert hT₂ using 1
    · ring
    · norm_num
  have hL₁ : 8*s^2*U^2 ≤ 1/2 := by nlinarith only [hL₂]
  obtain ⟨hI,hInt⟩ := gaussianMultiplier_exponential_deviation (n := n) hd D h₂ hU.le hB hMom hs.le hL₁
  have hI' : Integrable (fun S => Real.exp (s*‖sampleSum F S-m‖)) μ := hI
  have hSum : Continuous (sampleSum F (n := n)) := by
    unfold sampleSum
    exact continuous_finsetSum _ (fun i _ => gaussianMultiplierFeature_continuous.comp (continuous_apply i))
  have hDev : Continuous dev := ((hSum.const_smul ((n:ℝ)⁻¹)).sub continuous_const).norm
  have hE : MeasurableSet E := measurableSet_lt measurable_const hDev.measurable
  have hqEq : u*q/(n:ℝ) = 4*Real.sqrt (M*u/n) := by
    apply (sq_eq_sq₀ (by positivity) (by positivity)).mp
    rw [div_pow,mul_pow,hq₂,mul_pow,Real.sq_sqrt (by positivity)]
    field_simp
    ring
  have hB' : B = (2*u*r)/(n:ℝ) := by
    unfold B r
    rw [show 2*u*(q+4*U)/(n:ℝ) = 2*(u*q/n)+8*(U*u/n) by ring,hqEq]
    ring
  refine ⟨E,hE,?_,?_⟩
  · have hPt (S : Fin n → RealInput d × ℝ) (hS : S ∈ E) :
        Real.exp (2*u) ≤ Real.exp (s*‖sampleSum F S-m‖) := by
      have h : B < ‖sampleSum F S-m‖/(n:ℝ) := by
        change B < dev S at hS
        rwa [show dev S = empiricalDeviation D n F S from rfl,empiricalDeviation_eq_div D hn] at hS
      have h' := mul_le_mul_of_nonneg_left ((lt_div_iff₀ hnR).mp h).le hs.le
      rw [hB',div_mul_cancel₀ _ hnR.ne',show s*(2*u*r) = 2*u*(s*r) by ring,hsr,mul_one] at h'
      exact Real.exp_le_exp.mpr h'
    have h := markov_real_event μ hI' (ae_of_all _ fun _ => Real.exp_nonneg _) hE (Real.exp_pos _) hPt
    apply h.trans
    apply (div_le_iff₀ (Real.exp_pos _)).mpr
    have hLarge := hInt.trans (Real.exp_le_exp.mpr (add_le_add le_rfl hT₁))
    have he : Real.exp (1+u) = δ*Real.exp (2*u) := by
      rw [show 1+u = (1-u)+2*u by ring,Real.exp_add]
      have he : 1-u = -Real.log (1/δ) := by unfold u; ring
      rw [he,Real.exp_neg,Real.exp_log (by positivity),one_div,inv_inv]
    exact hLarge.trans_eq he
  · intro S hS hx k θ hθ c
    exact shallow_relu_multiplier_of_norm_deviation hd D hD h₂ S hx θ hθ c (le_of_not_gt hS)

end
end NeuralGeneralization.Agnostic
