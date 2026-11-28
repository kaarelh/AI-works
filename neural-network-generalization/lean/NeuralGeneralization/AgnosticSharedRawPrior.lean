import NeuralGeneralization.AgnosticGaussianEnergy
import NeuralGeneralization.BatchTwoContinuousDepthCriticalControlRows
import NeuralGeneralization.BatchTwoContinuousModel
import Mathlib.Probability.Distributions.Gamma

/-! The fixed-width Student, gamma and Dirichlet latent law used by the
raw-width manuscript. The ordinary output and likelihood use these latents. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Filter Set ConcreteModel BatchTwoContinuous
open BatchTwoContinuousDepthCritical (rowLinear rowLinear_square_integral rowLinear_memLp)
open scoped BigOperators ENNReal NNReal

noncomputable section

set_option maxHeartbeats 3000000
set_option backward.isDefEq.respectTransparency false


/-- Centered Student law, written as a standard normal divided by the
square root of an independent gamma variable with equal shape and rate. -/
def centeredStudent (ν a : ℝ) : Measure ℝ :=
  ((gaussianReal 0 1).prod (gammaMeasure (ν/2) (ν/2))).map (fun p : ℝ × ℝ => a*p.1/Real.sqrt p.2)

theorem centeredStudent_probability {ν a : ℝ} (hν : 0 < ν) :
    IsProbabilityMeasure (centeredStudent ν a) := by
  letI : IsProbabilityMeasure (gammaMeasure (ν/2) (ν/2)) :=
    isProbabilityMeasure_gammaMeasure (by positivity) (by positivity)
  unfold centeredStudent
  constructor
  rw [Measure.map_apply (by fun_prop : Measurable (fun p : ℝ × ℝ => a*p.1/Real.sqrt p.2))
    MeasurableSet.univ, preimage_univ, measure_univ]

/-- The nonnegative normalized gamma vector. On positive coordinates this
is the usual normalization defining a Dirichlet vector. -/
def normalizedGamma {N : ℕ} (s : Fin N → ℝ) (j : Fin N) : ℝ :=
  let Z := ∑ i, max 0 (s i)
  if Z = 0 then 1/(N:ℝ) else max 0 (s j)/Z

theorem normalizedGamma_nonneg {N : ℕ} (s : Fin N → ℝ) (j : Fin N) :
    0 ≤ normalizedGamma s j := by
  simp only [normalizedGamma]
  split_ifs
  · positivity
  · exact div_nonneg (le_max_left _ _) (Finset.sum_nonneg fun _ _ => le_max_left _ _)

theorem normalizedGamma_sum {N : ℕ} (hN : 0 < N) (s : Fin N → ℝ) :
    ∑ i, normalizedGamma s i = 1 := by
  have hNR : (N:ℝ) ≠ 0 := by exact_mod_cast hN.ne'
  simp only [normalizedGamma]
  split_ifs with h
  · simp [nsmul_eq_mul, hNR]
  · rw [← Finset.sum_div, div_self h]

theorem normalizedGamma_of_pos {N : ℕ} (s : Fin N → ℝ) (hs : ∀ i, 0 < s i) (j : Fin N) :
    normalizedGamma s j = s j/(∑ i, s i) := by
  letI : Nonempty (Fin N) := ⟨j⟩
  have h : 0 < ∑ i, s i := Finset.sum_pos (fun i _ => hs i) Finset.univ_nonempty
  simp only [normalizedGamma, max_eq_right (hs _).le]
  rw [if_neg h.ne']

theorem gamma_positive_ae (a : ℝ) : ∀ᵐ z ∂gammaMeasure a 1, 0 < z := by
  change gammaMeasure a 1 {z : ℝ | 0 < z}ᶜ = 0
  rw [show {z : ℝ | 0 < z}ᶜ = Iic 0 by ext x; simp, gammaMeasure,
    withDensity_apply _ measurableSet_Iic]
  rw [← Measure.restrict_congr_set (Iio_ae_eq_Iic (μ := (volume : Measure ℝ)) (a := 0))]
  exact lintegral_gammaPDF_of_nonpos (le_rfl : (0:ℝ) ≤ 0)

/-- Every gate in the actual finite gamma family is strictly positive almost everywhere. -/
theorem gamma_gate_positive_ae (N : ℕ) {a : ℝ} (ha : 0 < a) :
    ∀ᵐ s ∂Measure.pi (fun _ : Fin N => gammaMeasure a 1), ∀ j, 0 < s j := by
  classical
  letI : IsProbabilityMeasure (gammaMeasure a 1) := isProbabilityMeasure_gammaMeasure ha (by norm_num)
  apply ae_all_iff.mpr
  intro j
  exact (measurePreserving_eval (fun _ : Fin N => gammaMeasure a 1) j).quasiMeasurePreserving.ae
    (gamma_positive_ae a)

abbrev RawLayerLatents (N : ℕ) := (Fin N → ℝ) × ((Fin N × Fin N → ℝ) × (Fin N → ℝ))
abbrev RawHiddenLatents (d N r : ℕ) := (Fin N × Fin (d+1) → ℝ) × (Fin r → RawLayerLatents N)
abbrev SharedRawLatents (d N r : ℕ) := (RawHiddenLatents d N r × (Fin N → ℝ)) × (Fin (N+1) → ℝ)

private def rawLayerLaw (N : ℕ) (ν a θ : ℝ) : Measure (RawLayerLatents N) :=
  (Measure.pi fun _ : Fin N => centeredStudent ν a).prod
    ((Measure.pi fun _ : Fin N × Fin N => centeredStudent ν a).prod
      (Measure.pi fun _ : Fin N => gammaMeasure (θ/N) 1))

def sharedRawLayerPrior (N : ℕ) (ν a θ : ℝ) : Measure (RawLayerLatents N) :=
  rawLayerLaw N ν a θ

theorem sharedRawLayerPrior_eq (N : ℕ) (ν a θ : ℝ) :
    sharedRawLayerPrior N ν a θ =
      (Measure.pi fun _ : Fin N => centeredStudent ν a).prod
        ((Measure.pi fun _ : Fin N × Fin N => centeredStudent ν a).prod
          (Measure.pi fun _ : Fin N => gammaMeasure (θ/(N:ℝ)) 1)) :=
  rfl

private def rawNonGaussianLaw (d N r : ℕ) (ν a θ : ℝ) :
    Measure (RawHiddenLatents d N r × (Fin N → ℝ)) :=
  ((Measure.pi fun _ : Fin N × Fin (d+1) => centeredStudent ν a).prod
    (Measure.pi fun _ : Fin r => rawLayerLaw N ν a θ)).prod
  (Measure.pi fun _ : Fin N => gammaMeasure (θ/N) 1)

private theorem rawNonGaussianLaw_probability {d N r : ℕ} (hN : 0 < N) {ν a θ : ℝ}
    (hν : 0 < ν) (hθ : 0 < θ) : IsProbabilityMeasure (rawNonGaussianLaw d N r ν a θ) := by
  have hNR : 0 < (N:ℝ) := by exact_mod_cast hN
  letI : IsProbabilityMeasure (centeredStudent ν a) := centeredStudent_probability hν
  letI : IsProbabilityMeasure (gammaMeasure (θ/N) 1) :=
    isProbabilityMeasure_gammaMeasure (div_pos hθ hNR) (by norm_num)
  letI : IsProbabilityMeasure (rawLayerLaw N ν a θ) := by unfold rawLayerLaw; infer_instance
  unfold rawNonGaussianLaw
  infer_instance

/-- Latent law at fixed hidden depth `r+1` and width `N`. The final gate
vector is independent of the hidden gates and Gaussian readout. -/
def sharedRawPrior (d N r : ℕ) (ν a θ : ℝ) : Measure (SharedRawLatents d N r) :=
  (rawNonGaussianLaw d N r ν a θ).prod (isotropic 1)

theorem sharedRawPrior_eq_parts (d N r : ℕ) (ν a θ : ℝ) :
    sharedRawPrior d N r ν a θ =
      (((Measure.pi fun _ : Fin N × Fin (d+1) => centeredStudent ν a).prod
        (Measure.pi fun _ : Fin r => sharedRawLayerPrior N ν a θ)).prod
        (Measure.pi fun _ : Fin N => gammaMeasure (θ/(N:ℝ)) 1)).prod
        (Measure.pi fun _ : Fin (N+1) => gaussianReal 0 1) :=
  rfl

theorem sharedRawPrior_probability {d N r : ℕ} (hN : 0 < N) {ν a θ : ℝ}
    (hν : 0 < ν) (hθ : 0 < θ) : IsProbabilityMeasure (sharedRawPrior d N r ν a θ) := by
  letI : IsProbabilityMeasure (rawNonGaussianLaw d N r ν a θ) := rawNonGaussianLaw_probability hN hν hθ
  unfold sharedRawPrior
  infer_instance

/-- The final gamma allocation and Gaussian factors retain their independent
product marginal after integrating out the entire hidden network. -/
theorem sharedRawPrior_readout_marginal {d N r : ℕ} (hN : 0 < N) {ν a θ : ℝ}
    (hν : 0 < ν) (hθ : 0 < θ) :
    MeasurePreserving (fun w : SharedRawLatents d N r => (w.1.2,w.2))
      (sharedRawPrior d N r ν a θ)
      ((Measure.pi (fun _ : Fin N => gammaMeasure (θ/N) 1)).prod (isotropic (I := Fin (N+1)) 1)) := by
  let hidden : Measure (RawHiddenLatents d N r) :=
    (Measure.pi fun _ : Fin N × Fin (d+1) => centeredStudent ν a).prod
      (Measure.pi fun _ : Fin r => rawLayerLaw N ν a θ)
  let gate := Measure.pi (fun _ : Fin N => gammaMeasure (θ/N) 1)
  let G := isotropic (I := Fin (N+1)) 1
  letI : IsProbabilityMeasure (centeredStudent ν a) := centeredStudent_probability hν
  letI : IsProbabilityMeasure (gammaMeasure (θ/N) 1) :=
    isProbabilityMeasure_gammaMeasure (div_pos hθ (Nat.cast_pos.mpr hN)) (by norm_num)
  letI : IsProbabilityMeasure (rawLayerLaw N ν a θ) := by unfold rawLayerLaw; infer_instance
  letI : IsProbabilityMeasure hidden := by unfold hidden; infer_instance
  letI : IsProbabilityMeasure gate := by unfold gate; infer_instance
  have hid : MeasurePreserving id G G := ⟨measurable_id, Measure.map_id⟩
  exact (measurePreserving_snd (μ := hidden) (ν := gate)).prod hid

private def rawTanhFirst {d N : ℕ} (v : Fin N × Fin (d+1) → ℝ) (x : RealInput d) (i : Fin N) : ℝ :=
  Real.tanh (∑ j, v (i,j)*augmentedInput x j)

private def rawTanhLayer {N : ℕ} (h : Fin N → ℝ) (v : RawLayerLatents N) (i : Fin N) : ℝ :=
  Real.tanh (v.1 i + ∑ j, v.2.2 j*v.2.1 (i,j)*h j)

private def rawTanhHidden {d N r : ℕ} (v : RawHiddenLatents d N r) (x : RealInput d) : Fin N → ℝ :=
  (List.finRange r).foldl (fun h s => rawTanhLayer h (v.2 s)) (rawTanhFirst v.1 x)

private theorem rawTanhHidden_bounded {d N r : ℕ} (v : RawHiddenLatents d N r) (x : RealInput d)
    (i : Fin N) : |rawTanhHidden v x i| ≤ 1 := by
  unfold rawTanhHidden
  have h (l : List (Fin r)) (u : Fin N → ℝ) (hu : ∀ i, |u i| ≤ 1) (j : Fin N) :
      |l.foldl (fun h s => rawTanhLayer h (v.2 s)) u j| ≤ 1 := by
    induction l generalizing u with
    | nil => exact hu j
    | cons s l ih => exact ih _ (fun _ => (Real.abs_tanh_lt_one _).le)
  exact h _ _ (fun _ => (Real.abs_tanh_lt_one _).le) i

private def rawReadoutVector {d N r : ℕ} (v : RawHiddenLatents d N r × (Fin N → ℝ))
    (x : RealInput d) : Fin (N+1) → ℝ :=
  Fin.cases 1 (fun j => Real.sqrt (normalizedGamma v.2 j)*rawTanhHidden v.1 x j)

/-- Unclipped tanh-network output with a Gaussian bias and the independent
Gaussian readout factors specified by the hierarchical law. -/
def sharedRawOutput {d N r : ℕ} (w : SharedRawLatents d N r) (x : RealInput d) : ℝ :=
  rowLinear (rawReadoutVector w.1 x) w.2

def sharedRawFirstOutput {d N : ℕ} (w : Fin N × Fin (d+1) → ℝ) (x : RealInput d) : Fin N → ℝ :=
  rawTanhFirst w x

def sharedRawLayerOutput {N : ℕ} (x : Fin N → ℝ) (w : RawLayerLatents N) : Fin N → ℝ :=
  rawTanhLayer x w

theorem sharedRawFirstOutput_eq {d N : ℕ} (w : Fin N × Fin (d+1) → ℝ) (x : RealInput d) (i : Fin N) :
    sharedRawFirstOutput w x i = Real.tanh (∑ j, w (i,j)*augmentedInput x j) :=
  rfl

theorem sharedRawLayerOutput_eq {N : ℕ} (x : Fin N → ℝ) (w : RawLayerLatents N) (i : Fin N) :
    sharedRawLayerOutput x w i = Real.tanh (w.1 i + ∑ j, w.2.2 j*w.2.1 (i,j)*x j) :=
  rfl

def sharedRawHiddenOutput {d N r : ℕ} (w : RawHiddenLatents d N r) (x : RealInput d) : Fin N → ℝ :=
  rawTanhHidden w x

theorem sharedRawHiddenOutput_fold {d N r : ℕ} (w : RawHiddenLatents d N r) (x : RealInput d) :
    sharedRawHiddenOutput w x =
      (List.finRange r).foldl (fun h s => sharedRawLayerOutput h (w.2 s)) (sharedRawFirstOutput w.1 x) :=
  rfl

theorem sharedRawHiddenOutput_bounded {d N r : ℕ} (w : RawHiddenLatents d N r) (x : RealInput d)
    (i : Fin N) : |sharedRawHiddenOutput w x i| ≤ 1 :=
  rawTanhHidden_bounded w x i

theorem sharedRawOutput_sum {d N r : ℕ} (w : SharedRawLatents d N r) (x : RealInput d) :
    sharedRawOutput w x = w.2 0+∑ i, (Real.sqrt (normalizedGamma w.1.2 i)*w.2 i.succ)*
      sharedRawHiddenOutput w.1.1 x i := by
  unfold sharedRawOutput rowLinear
  rw [Fin.sum_univ_succ]
  simp only [rawReadoutVector,Fin.cases_zero,Fin.cases_succ,one_mul,sharedRawHiddenOutput]
  apply congrArg (fun s => w.2 0+s)
  exact Finset.sum_congr rfl (fun i _ => by ring)

private theorem rawReadoutVector_energy {d N r : ℕ} (hN : 0 < N)
    (v : RawHiddenLatents d N r × (Fin N → ℝ)) (x : RealInput d) :
    (∑ i, (rawReadoutVector v x i)^2) ≤ 2 := by
  rw [Fin.sum_univ_succ]
  simp only [rawReadoutVector, Fin.cases_zero, Fin.cases_succ, one_pow, mul_pow,
    Real.sq_sqrt (normalizedGamma_nonneg _ _)]
  have h : (∑ i, normalizedGamma v.2 i * rawTanhHidden v.1 x i ^ 2) ≤ 1 := calc
    _ ≤ ∑ i, normalizedGamma v.2 i*1 := Finset.sum_le_sum fun i _ => by
      have hs := pow_le_pow_left₀ (abs_nonneg _) (rawTanhHidden_bounded v.1 x i) 2
      rw [sq_abs, one_pow] at hs
      exact mul_le_mul_of_nonneg_left hs (normalizedGamma_nonneg _ _)
    _ = _ := by simp only [mul_one]; exact normalizedGamma_sum hN _
  linarith

/-- The conditional prior second moment at every input is at most two.
This bound is independent of the input dimension and all layer widths. -/
theorem sharedRawOutput_conditional_square {d N r : ℕ} (hN : 0 < N)
    (v : RawHiddenLatents d N r × (Fin N → ℝ)) (x : RealInput d) :
    (∫ g, (sharedRawOutput (v,g) x)^2 ∂isotropic 1) ≤ 2 :=
  (rowLinear_square_integral (rawReadoutVector v x)).trans_le (rawReadoutVector_energy hN v x)

/-- The prior is centered at every real input, conditionally on all of its
non-Gaussian coordinates. -/
theorem sharedRawOutput_conditional_mean {d N r : ℕ}
    (v : RawHiddenLatents d N r × (Fin N → ℝ)) (x : RealInput d) :
    (∫ g, sharedRawOutput (v,g) x ∂isotropic 1) = 0 := by
  let c := rawReadoutVector v x
  have hI (i : Fin (N+1)) : Integrable (fun g : Fin (N+1) → ℝ => c i*g i) (isotropic 1) := by
    exact ((measurePreserving_eval (fun _ : Fin (N+1) => gaussianReal 0 1) i).integrable_comp_of_integrable
      ((memLp_id_gaussianReal' (μ := 0) (v := 1) 1 (by norm_num)).integrable (by norm_num))).const_mul _
  change (∫ g, ∑ i, c i*g i ∂isotropic 1) = 0
  rw [integral_finsetSum _ (fun i _ => hI i)]
  have hi (i : Fin (N+1)) : (∫ g : Fin (N+1) → ℝ, g i ∂isotropic 1) = 0 := by
    rw [show (∫ g : Fin (N+1) → ℝ, g i ∂isotropic 1) =
      (∫ y : ℝ, y ∂gaussianReal 0 1) from integral_comp_eval (μ := fun _ : Fin (N+1) => gaussianReal 0 1) (i := i)
        (f := fun y : ℝ => y) measurable_id.aestronglyMeasurable]
    exact integral_id_gaussianReal
  simp [integral_const_mul, hi]

theorem measurable_normalizedGamma {N : ℕ} (j : Fin N) :
    Measurable (fun s : Fin N → ℝ => normalizedGamma s j) := by
  let Z := fun s : Fin N → ℝ => ∑ i, max 0 (s i)
  have hZ : Measurable Z := Finset.measurable_sum _ (fun i _ => measurable_const.max (measurable_pi_apply i))
  refine Measurable.ite (measurableSet_eq_fun hZ measurable_const) measurable_const ?_
  exact (measurable_const.max (measurable_pi_apply j)).div hZ



private theorem measurable_rawTanhHidden {A : Type*} [MeasurableSpace A] {d N r : ℕ}
    {v : A → RawHiddenLatents d N r} {x : A → RealInput d}
    (hv : Measurable v) (hx : Measurable x) : Measurable (fun p => rawTanhHidden (v p) (x p)) := by
  have init : Measurable (fun p => rawTanhFirst (v p).1 (x p)) := by
    apply measurable_pi_iff.mpr
    intro i
    unfold rawTanhFirst
    refine tanh_continuous.measurable.comp (Finset.measurable_sum _ fun j _ => ?_)
    exact ((measurable_pi_apply (i,j)).comp (measurable_fst.comp hv)).mul
      ((continuous_augmentedInput j).measurable.comp hx)
  have step (l : List (Fin r)) (u : A → Fin N → ℝ)
      (hu : Measurable u) : Measurable (fun p => l.foldl (fun h s => rawTanhLayer h ((v p).2 s)) (u p)) := by
    induction l generalizing u with
    | nil => exact hu
    | cons s l ih =>
      apply ih
      apply measurable_pi_iff.mpr
      intro i
      unfold rawTanhLayer
      have hrow : Measurable (fun p => (v p).2 s) :=
        (measurable_pi_apply s).comp (measurable_snd.comp hv)
      have hb := (measurable_pi_apply i).comp (measurable_fst.comp hrow)
      refine tanh_continuous.measurable.comp (hb.add (Finset.measurable_sum _ fun j _ => ?_))
      have hgate := (measurable_pi_apply j).comp (measurable_snd.comp (measurable_snd.comp hrow))
      have hG := (measurable_pi_apply (i,j)).comp (measurable_fst.comp (measurable_snd.comp hrow))
      exact (hgate.mul hG).mul ((measurable_pi_apply j).comp hu)
  exact step _ _ init

theorem measurable_sharedRawHiddenOutput {A : Type*} [MeasurableSpace A] {d N r : ℕ}
    {v : A → RawHiddenLatents d N r} {x : A → RealInput d}
    (hv : Measurable v) (hx : Measurable x) :
    Measurable (fun p => sharedRawHiddenOutput (v p) (x p)) :=
  measurable_rawTanhHidden hv hx

/-- Joint measurability of the actual prediction on parameters and inputs. -/
theorem sharedRawOutput_measurable {d N r : ℕ} :
    Measurable (fun p : SharedRawLatents d N r × RealInput d => sharedRawOutput p.1 p.2) := by
  unfold sharedRawOutput rowLinear
  apply Finset.measurable_sum
  intro i _
  apply Measurable.mul _ ((measurable_pi_apply i).comp (measurable_snd.comp measurable_fst))
  refine Fin.cases ?_ (fun j => ?_) i
  · exact measurable_const
  · change Measurable (fun p : SharedRawLatents d N r × RealInput d =>
      Real.sqrt (normalizedGamma p.1.1.2 j)*rawTanhHidden p.1.1.1 p.2 j)
    have hgate : Measurable (fun p : SharedRawLatents d N r × RealInput d => p.1.1.2) :=
      measurable_snd.comp (measurable_fst.comp measurable_fst)
    have hv : Measurable (fun p : SharedRawLatents d N r × RealInput d => p.1.1.1) :=
      measurable_fst.comp (measurable_fst.comp measurable_fst)
    have ha : Measurable (fun p : SharedRawLatents d N r × RealInput d =>
        Real.sqrt (normalizedGamma p.1.1.2 j)) :=
      Real.continuous_sqrt.measurable.comp ((measurable_normalizedGamma j).comp hgate)
    have hh : Measurable (fun p : SharedRawLatents d N r × RealInput d => rawTanhHidden p.1.1.1 p.2) :=
      measurable_rawTanhHidden (d := d) (N := N) (r := r) hv measurable_snd
    have hb : Measurable (fun p : SharedRawLatents d N r × RealInput d =>
        rawTanhHidden p.1.1.1 p.2 j) := (measurable_pi_apply j).comp hh
    exact ha.mul hb

private theorem sharedRawOutput_product_moments {d N r : ℕ} (hN : 0 < N)
    (ξ : Measure (RawHiddenLatents d N r × (Fin N → ℝ))) [IsProbabilityMeasure ξ]
    (x : RealInput d) :
    Integrable (fun w => (sharedRawOutput w x)^2) (ξ.prod (isotropic 1)) ∧
      (∫ w, sharedRawOutput w x ∂ξ.prod (isotropic 1)) = 0 ∧
      (∫ w, (sharedRawOutput w x)^2 ∂ξ.prod (isotropic 1)) ≤ 2 := by
  let I := Fin (N+1)
  let H := RawHiddenLatents d N r × (Fin N → ℝ)
  let F := fun w : SharedRawLatents d N r => sharedRawOutput w x
  have hF : Measurable F := by
    let input := fun w : SharedRawLatents d N r => (w,x)
    have hInput : Measurable input := measurable_id.prodMk measurable_const
    change Measurable ((fun p : SharedRawLatents d N r × RealInput d => sharedRawOutput p.1 p.2) ∘ input)
    exact (sharedRawOutput_measurable (d := d) (N := N) (r := r)).comp hInput
  have hFs (w : H × (I → ℝ)) : (F w)^2 ≤ 2*squareEnergy w.2 := by
    let c := rawReadoutVector w.1 x
    have hc := rawReadoutVector_energy hN w.1 x
    change (∑ i, c i*w.2 i)^2 ≤ 2*squareEnergy w.2
    unfold squareEnergy
    exact (Finset.sum_mul_sq_le_sq_mul_sq Finset.univ c w.2).trans
      (mul_le_mul_of_nonneg_right hc (Finset.sum_nonneg fun _ _ => sq_nonneg _))
  have hQ : Integrable (squareEnergy (I := I)) (isotropic 1) := by
    simpa only [pow_one] using (isotropic_power_bound (I := I) 1 1 (by decide)).1
  have hF2 : Integrable (fun w => (F w)^2) (ξ.prod (isotropic 1)) := by
    apply ((hQ.const_mul 2).comp_snd (μ := ξ)).mono' (hF.pow_const 2).aestronglyMeasurable
    exact Eventually.of_forall fun w => by
      change ‖(F w)^2‖ ≤ 2*squareEnergy w.2
      rw [Real.norm_eq_abs, abs_of_nonneg (sq_nonneg _)]
      exact hFs w
  have hFI : Integrable F (ξ.prod (isotropic 1)) := by
    apply ((integrable_const (1:ℝ)).add hF2).mono' hF.aestronglyMeasurable
    exact Eventually.of_forall fun w => by
      change ‖F w‖ ≤ 1+(F w)^2
      rw [Real.norm_eq_abs, ← sq_abs]
      nlinarith [sq_nonneg (|F w|-1)]
  refine ⟨hF2, ?_, ?_⟩
  · change (∫ w, F w ∂ξ.prod (isotropic 1)) = 0
    rw [integral_prod F hFI]
    simp only [F, sharedRawOutput_conditional_mean, integral_zero]
  · change (∫ w, (F w)^2 ∂ξ.prod (isotropic 1)) ≤ 2
    rw [integral_prod _ hF2]
    have h := integral_mono hF2.integral_prod_left (integrable_const (2:ℝ))
      (fun v => sharedRawOutput_conditional_square hN v x)
    simpa using h

/-- First and second population moments of the actual native prior at each
input. This is the dimension-free variance used in the likelihood normalizer. -/
theorem sharedRawOutput_moments {d N r : ℕ} (hN : 0 < N) {ν a θ : ℝ}
    (hν : 0 < ν) (hθ : 0 < θ) (x : RealInput d) :
    let μ := sharedRawPrior d N r ν a θ
    Integrable (fun w => (sharedRawOutput w x)^2) μ ∧
      (∫ w, sharedRawOutput w x ∂μ) = 0 ∧ (∫ w, (sharedRawOutput w x)^2 ∂μ) ≤ 2 := by
  letI : IsProbabilityMeasure (rawNonGaussianLaw d N r ν a θ) := rawNonGaussianLaw_probability hN hν hθ
  exact sharedRawOutput_product_moments hN (rawNonGaussianLaw d N r ν a θ) x

/-- The native absolute readout envelope used in the raw-tail argument. -/
def sharedRawEnvelope {d N r : ℕ} (w : SharedRawLatents d N r) : ℝ :=
  |w.2 0|+∑ j : Fin N, Real.sqrt (normalizedGamma w.1.2 j)*|w.2 j.succ|

theorem sharedRawEnvelope_nonneg {d N r : ℕ} (w : SharedRawLatents d N r) : 0 ≤ sharedRawEnvelope w :=
  add_nonneg (abs_nonneg _) (Finset.sum_nonneg fun _ _ => mul_nonneg (Real.sqrt_nonneg _) (abs_nonneg _))

theorem sharedRawEnvelope_measurable {d N r : ℕ} : Measurable (sharedRawEnvelope (d := d) (N := N) (r := r)) := by
  unfold sharedRawEnvelope
  have hg (j : Fin (N+1)) : Measurable (fun w : SharedRawLatents d N r => |w.2 j|) :=
    continuous_abs.measurable.comp ((measurable_pi_apply j).comp measurable_snd)
  apply (hg 0).add
  apply Finset.measurable_sum
  intro j _
  have hP : Measurable (fun w : SharedRawLatents d N r => normalizedGamma w.1.2 j) :=
    (measurable_normalizedGamma j).comp (measurable_snd.comp measurable_fst)
  exact (Real.continuous_sqrt.measurable.comp hP).mul (hg j.succ)

theorem sharedRawOutput_le_envelope {d N r : ℕ} (w : SharedRawLatents d N r) (x : RealInput d) :
    |sharedRawOutput w x| ≤ sharedRawEnvelope w := by
  change |∑ i, rawReadoutVector w.1 x i*w.2 i| ≤ _
  apply (Finset.abs_sum_le_sum_abs _ _).trans
  rw [Fin.sum_univ_succ, sharedRawEnvelope]
  simp only [rawReadoutVector, Fin.cases_zero, Fin.cases_succ, one_mul]
  apply add_le_add_right
  apply Finset.sum_le_sum
  intro j _
  rw [abs_mul, abs_mul, abs_of_nonneg (Real.sqrt_nonneg _)]
  exact mul_le_mul_of_nonneg_right (mul_le_of_le_one_right (Real.sqrt_nonneg _)
    (rawTanhHidden_bounded w.1.1 x j)) (abs_nonneg _)

theorem sharedRawEnvelope_integrable {d N r : ℕ} (hN : 0 < N) {ν a θ : ℝ} (hν : 0 < ν) (hθ : 0 < θ) :
    Integrable (sharedRawEnvelope (d := d) (N := N) (r := r)) (sharedRawPrior d N r ν a θ) := by
  let ξ := rawNonGaussianLaw d N r ν a θ
  let ϕ := isotropic (I := Fin (N+1)) 1
  letI : IsProbabilityMeasure ξ := rawNonGaussianLaw_probability hN hν hθ
  have hg (j : Fin (N+1)) : Integrable (fun w : Fin (N+1) → ℝ => |w j|) ϕ := by
    apply Integrable.abs
    exact (measurePreserving_eval (fun _ : Fin (N+1) => gaussianReal 0 1) j).integrable_comp_of_integrable
      ((memLp_id_gaussianReal' (μ := 0) (v := 1) 1 (by norm_num)).integrable (by norm_num))
  have hG : Integrable (fun w : Fin (N+1) → ℝ => ∑ j, |w j|) ϕ :=
    integrable_finsetSum _ (fun _ _ => hg _)
  change Integrable sharedRawEnvelope (ξ.prod ϕ)
  refine (hG.comp_snd (μ := ξ)).mono' (sharedRawEnvelope_measurable (d := d) (N := N) (r := r)).aestronglyMeasurable ?_
  exact ae_of_all _ fun w => by
    rw [Real.norm_eq_abs, abs_of_nonneg (sharedRawEnvelope_nonneg w)]
    change sharedRawEnvelope w ≤ ∑ i : Fin (N+1), |w.2 i|
    rw [sharedRawEnvelope, Fin.sum_univ_succ]
    apply add_le_add_right
    apply Finset.sum_le_sum
    intro j _
    have hPos (i : Fin N) : 0 ≤ normalizedGamma w.1.2 i := normalizedGamma_nonneg _ _
    have hP : normalizedGamma w.1.2 j ≤ 1 := by
      rw [← normalizedGamma_sum hN w.1.2]
      exact Finset.single_le_sum (fun i _ => hPos i) (Finset.mem_univ j)
    exact mul_le_of_le_one_left (abs_nonneg _) (by simpa using Real.sqrt_le_sqrt hP)

/-- For fixed latent parameters, the raw tanh prediction is continuous in its input. -/
theorem sharedRawOutput_continuous_input {d N r : ℕ} (w : SharedRawLatents d N r) :
    Continuous (sharedRawOutput w) := by
  let v := w.1.1
  have h₀ : Continuous (rawTanhFirst v.1) := by
    apply continuous_pi
    intro i
    exact tanh_continuous.comp (continuous_finsetSum _ fun j _ => (continuous_augmentedInput j).const_mul _)
  have hfold (l : List (Fin r)) (u : RealInput d → Fin N → ℝ) (hu : Continuous u) :
      Continuous (fun x => l.foldl (fun h s => rawTanhLayer h (v.2 s)) (u x)) := by
    induction l generalizing u with
    | nil => exact hu
    | cons s l ih =>
      apply ih
      apply continuous_pi
      intro i
      exact tanh_continuous.comp (continuous_const.add
        (continuous_finsetSum _ fun j _ => ((continuous_apply j).comp hu).const_mul _))
  have hHidden : Continuous (rawTanhHidden v) := hfold _ _ h₀
  unfold sharedRawOutput rowLinear
  apply continuous_finsetSum
  intro i _
  apply Continuous.mul_const
  refine Fin.cases ?_ (fun j => ?_) i
  · exact continuous_const
  · exact ((continuous_apply j).comp hHidden).const_mul _

/-- The manuscript's input cube with its induced topology and measurable space. -/
abbrev RawInputCube (d : ℕ) := {x : RealInput d // ∀ i, |x i| ≤ 1}

/-- The exact set of parameters whose outputs are bounded on the whole input cube. -/
def sharedRawCubeCutoff {d N r : ℕ} (M : ℝ) : Set (SharedRawLatents d N r) :=
  {w | ∀ x : RawInputCube d, |sharedRawOutput w x.1| ≤ M}

theorem sharedRawCubeCutoff_measurable {d N r : ℕ} (M : ℝ) :
    MeasurableSet (sharedRawCubeCutoff (d := d) (N := N) (r := r) M) := by
  obtain ⟨s,hs,hD⟩ := TopologicalSpace.exists_countable_dense (RawInputCube d)
  letI : Countable s := hs.to_subtype
  have he : sharedRawCubeCutoff (d := d) (N := N) (r := r) M =
      ⋂ y : s, {w | |sharedRawOutput w y.1.1| ≤ M} := by
    ext w
    simp only [sharedRawCubeCutoff, mem_setOf_eq, mem_iInter]
    constructor
    · exact fun h y => h y.1
    · intro h y
      let S : Set (RawInputCube d) := {x | |sharedRawOutput w x.1| ≤ M}
      have hS : IsClosed S := isClosed_le
        ((sharedRawOutput_continuous_input w).comp continuous_subtype_val |>.abs) continuous_const
      have hsub : s ⊆ S := fun x hx => h ⟨x,hx⟩
      exact hS.closure_subset_iff.mpr hsub (by rw [hD.closure_eq]; exact mem_univ _)
  rw [he]
  apply MeasurableSet.iInter
  intro y
  have hf : Measurable (fun w : SharedRawLatents d N r => sharedRawOutput w y.1.1) := by
    let T := fun w : SharedRawLatents d N r => (w,y.1.1)
    have hT : Measurable T := measurable_id.prodMk measurable_const
    change Measurable ((fun p : SharedRawLatents d N r × RealInput d => sharedRawOutput p.1 p.2) ∘ T)
    exact (sharedRawOutput_measurable (d := d) (N := N) (r := r)).comp hT
  exact measurableSet_le (continuous_abs.measurable.comp hf) measurable_const

/-- The native cube prediction is jointly measurable. -/
theorem sharedRawCubeOutput_measurable {d N r : ℕ} :
    Measurable (fun p : SharedRawLatents d N r × RawInputCube d => sharedRawOutput p.1 p.2.1) := by
  let T := fun p : SharedRawLatents d N r × RawInputCube d => (p.1,p.2.1)
  have hT : Measurable T := measurable_fst.prodMk (measurable_subtype_coe.comp measurable_snd)
  change Measurable ((fun p : SharedRawLatents d N r × RealInput d => sharedRawOutput p.1 p.2) ∘ T)
  exact (sharedRawOutput_measurable (d := d) (N := N) (r := r)).comp hT

end
end NeuralGeneralization.Agnostic
