import NeuralGeneralization.AgnosticGaussianCold
import NeuralGeneralization.AgnosticShallowRelu
import Mathlib.Analysis.Calculus.LocalExtr.Basic

/-! Exact Gaussian readout posterior means for arbitrary finite feature designs. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Filter Set
open scoped NNReal ENNReal BigOperators Topology

noncomputable section

set_option maxHeartbeats 1500000

variable {I J : Type*} [Fintype I] [Fintype J]

/-- Predictions of a linear readout on a finite design. -/
def designPrediction (A : J → I → ℝ) (w : I → ℝ) (i : J) : ℝ :=
  ∑ j, A i j*w j

/-- Total squared training loss for the Gaussian likelihood on that design. -/
def designLoss (A : J → I → ℝ) (y : J → ℝ) (w : I → ℝ) : ℝ :=
  ∑ i, (designPrediction A w i-y i)^2

private theorem designLoss_nonneg (A : J → I → ℝ) (y : J → ℝ) (w : I → ℝ) :
    0 ≤ designLoss A y w := Finset.sum_nonneg fun _ _ => sq_nonneg _

private theorem designLoss_continuous (A : J → I → ℝ) (y : J → ℝ) :
    Continuous (designLoss A y) := by unfold designLoss designPrediction; fun_prop

omit [Fintype J] in
private theorem designPrediction_perturb (A : J → I → ℝ) (m u : I → ℝ) (t : ℝ) (i : J) :
    designPrediction A (m+t • u) i = designPrediction A m i+t*designPrediction A u i := by
  unfold designPrediction
  simp only [Pi.add_apply, Pi.smul_apply, smul_eq_mul, mul_add, Finset.sum_add_distrib, Finset.mul_sum]
  congr 1
  exact Finset.sum_congr rfl (fun _ _ => by ring)

private theorem ridge_perturbation (A : J → I → ℝ) (y : J → ℝ) (l : ℝ) (m u : I → ℝ)
    (t : ℝ) :
    designLoss A y (m+t • u)+l*squareEnergy (m+t • u) =
    designLoss A y m+l*squareEnergy m +
      t*( (∑ i, 2*(designPrediction A m i-y i)*designPrediction A u i)+l*∑ j, 2*m j*u j) +
      t^2*(squareEnergy (designPrediction A u)+l*squareEnergy u) := by
  have hA (i : J) : (designPrediction A (m+t • u) i-y i)^2 =
      (designPrediction A m i-y i)^2+t*(2*(designPrediction A m i-y i)*designPrediction A u i)+
        t^2*(designPrediction A u i)^2 := by
    rw [designPrediction_perturb]
    ring
  have hQ (i : I) : ((m+t • u) i)^2 = (m i)^2+t*(2*m i*u i)+t^2*(u i)^2 := by
    simp only [Pi.add_apply, Pi.smul_apply, smul_eq_mul]
    ring
  simp only [designLoss, squareEnergy, hA, hQ, Finset.sum_add_distrib, ← Finset.mul_sum]
  ring

private theorem ridge_minimizer_exists (A : J → I → ℝ) (y : J → ℝ) {l : ℝ} (hl : 0 < l) :
    ∃ m : I → ℝ, ∀ u, designLoss A y m+l*squareEnergy m ≤ designLoss A y u+l*squareEnergy u := by
  let F := fun w : I → ℝ => designLoss A y w+l*squareEnergy w
  have hF : Continuous F := (designLoss_continuous _ _).add (squareEnergy_continuous.const_mul l)
  apply minimize_of_compact_sublevel F hF 0
  have hK : IsCompact {w : I → ℝ | squareEnergy w ≤ F 0/l} := by
    have h := WeightedMarginMinimizers.isCompact_energy_sublevel (fun _ : I => (1:ℝ))
      (fun _ => zero_lt_one) (F 0/l)
    simpa only [featureEnergy, div_one, squareEnergy] using h
  apply hK.of_isClosed_subset (isClosed_le hF continuous_const)
  intro w hw
  have hw' : F w ≤ F 0 := hw
  exact (le_div_iff₀ hl).mpr (by
    dsimp [F] at hw' ⊢
    linarith only [hw', designLoss_nonneg A y w])

private theorem ridge_reflection (A : J → I → ℝ) (y : J → ℝ) (l : ℝ) (m : I → ℝ)
    (hm : ∀ u, designLoss A y m+l*squareEnergy m ≤ designLoss A y u+l*squareEnergy u)
    (w : I → ℝ) :
    designLoss A y (2 • m-w)+l*squareEnergy (2 • m-w) = designLoss A y w+l*squareEnergy w := by
  let J₀ := fun a : I → ℝ => designLoss A y a+l*squareEnergy a
  let u := w-m
  let g := fun t : ℝ => J₀ (m+t • u)
  let B := (∑ i, 2*(designPrediction A m i-y i)*designPrediction A u i)+l*∑ j, 2*m j*u j
  let C := squareEnergy (designPrediction A u)+l*squareEnergy u
  have he : g = fun t => J₀ m+t*B+t^2*C := by
    funext t
    exact ridge_perturbation A y l m u t
  have hLoc : IsLocalMin g 0 := by
    apply Eventually.of_forall
    intro t
    change J₀ (m+(0:ℝ) • u) ≤ J₀ (m+t • u)
    simpa only [zero_smul, add_zero] using hm (m+t • u)
  have hD : HasDerivAt g B 0 := by
    rw [he]
    have h₁ := (hasDerivAt_id (0:ℝ)).mul_const B
    have h₂ := ((hasDerivAt_id (0:ℝ)).pow 2).mul_const C
    have h := ((hasDerivAt_const (0:ℝ) (J₀ m)).add h₁).add h₂
    convert h using 1 <;> first | rfl | norm_num [id]
  have hB : B = 0 := hLoc.hasDerivAt_eq_zero hD
  have hg : g (-1) = g 1 := by rw [he,hB]; norm_num
  have hL : m+(-1:ℝ) • u = 2 • m-w := by
    ext i
    simp only [u, Pi.add_apply, Pi.smul_apply, smul_eq_mul, Pi.sub_apply, two_nsmul]
    ring
  have hR : m+(1:ℝ) • u = w := by rw [one_smul]; dsimp [u]; abel
  change J₀ (2 • m-w) = J₀ w
  change J₀ (m+(-1:ℝ) • u) = J₀ (m+(1:ℝ) • u) at hg
  rwa [hL,hR] at hg

/-- The raw mean of each parameter of the exact finite Gaussian readout
posterior equals a minimizer of its ridge objective for arbitrary designs. -/
theorem gaussian_readout_mean_eq_ridge (A : J → I → ℝ) (y : J → ℝ)
    (v : ℝ≥0) (hv : 0 < (v:ℝ)) {T : ℝ} (hT : 0 < T) :
    let p := gibbs (isotropic v) (designLoss A y) T
    let l := T/(2*(v:ℝ))
    ∃ m : I → ℝ, (∀ u, designLoss A y m+l*squareEnergy m ≤ designLoss A y u+l*squareEnergy u) ∧
      ∀ i, (∫ w, w i ∂p) = m i := by
  intro p l
  let L := designLoss A y
  have hL : Measurable L := (designLoss_continuous A y).measurable
  have hl : 0 < l := by dsimp [l]; positivity
  obtain ⟨m,hmin⟩ := ridge_minimizer_exists A y hl
  let J₀ := fun w : I → ℝ => L w+l*squareEnergy w
  have hJ : Measurable J₀ := hL.add (squareEnergy_continuous.measurable.const_mul l)
  let Z := partition (isotropic (I := I) v) L T
  have hZ : 0 < Z := partition_pos (isotropic v) hL (designLoss_nonneg A y) hT
  let C := (Real.sqrt (2*Real.pi*(v:ℝ)))⁻¹ ^ Fintype.card I / Z
  let D := fun w : I → ℝ => ENNReal.ofReal (C*Real.exp (-J₀ w/T))
  have hD : Measurable D := ((Real.measurable_exp.comp (hJ.neg.div_const T)).const_mul C).ennreal_ofReal
  have hp : p = volume.withDensity D := by
    have hv0 : v ≠ 0 := by exact_mod_cast hv.ne'
    change (isotropic v).withDensity (fun w => ENNReal.ofReal (lossWeight L T w/Z)) = volume.withDensity D
    have hW : Measurable (fun w => ENNReal.ofReal (lossWeight L T w/Z)) :=
      ((Real.measurable_exp.comp (hL.neg.div_const T)).div_const Z).ennreal_ofReal
    rw [isotropic, GaussianProductDensity.gaussianPi_eq_withDensity v hv0,
      ← withDensity_mul _ (GaussianProductDensity.measurable_density v).ennreal_ofReal hW]
    congr 1
    funext w
    rw [Pi.mul_apply, ← ENNReal.ofReal_mul (GaussianProductDensity.density_nonneg v w), isotropic_density]
    change ENNReal.ofReal (_*(Real.exp (-L w/T)/Z)) = ENNReal.ofReal (C*Real.exp (-J₀ w/T))
    congr 1
    let c := (Real.sqrt (2*Real.pi*(v:ℝ)))⁻¹ ^ Fintype.card I
    change (c*Real.exp (-squareEnergy w/(2*v)))*(Real.exp (-L w/T)/Z) = c/Z*Real.exp (-J₀ w/T)
    calc
      _ = c/Z*(Real.exp (-squareEnergy w/(2*v))*Real.exp (-L w/T)) := by ring
      _ = _ := by
        rw [← Real.exp_add]
        congr 2
        dsimp [J₀,l]
        field_simp
        ring
  let e := fun w : I → ℝ => (2:ℕ) • m-w
  have he : MeasurePreserving e (volume : Measure (I → ℝ)) volume :=
    (volume : Measure (I → ℝ)).measurePreserving_sub_left ((2:ℕ) • m)
  have hDe (w : I → ℝ) : D (e w) = D w := by
    have h := ridge_reflection A y l m hmin w
    change J₀ (e w) = J₀ w at h
    simp only [D, h]
  have heMap : MeasurePreserving e p p := by
    refine ⟨he.measurable, ?_⟩
    rw [hp]
    apply Measure.ext
    intro S hS
    rw [Measure.map_apply he.measurable hS, withDensity_apply _ (he.measurable hS), withDensity_apply _ hS]
    have hi : (∫⁻ w in e ⁻¹' S, D w) = ∫⁻ w in e ⁻¹' S, D (e w) := by simp_rw [hDe]
    rw [hi, ← setLIntegral_map hS hD he.measurable, he.map_eq]
  refine ⟨m,hmin,?_⟩
  intro i
  letI : IsProbabilityMeasure p := gibbs_probability (isotropic v) hL (designLoss_nonneg A y) hT
  have hPrior : Integrable (fun w : I → ℝ => w i) (isotropic v) :=
    (measurePreserving_eval (fun _ : I => gaussianReal 0 v) i).integrable_comp_of_integrable
      ((memLp_id_gaussianReal' (μ := 0) (v := v) 1 (by norm_num)).integrable (by norm_num))
  have hpI : Integrable (fun w : I → ℝ => w i) p :=
    integrable_gibbs (isotropic v) hL (designLoss_nonneg A y) hT hPrior
  have hs : (∫ w, e w i ∂p) = ∫ w, w i ∂p := by
    rw [← integral_map (f := fun w : I → ℝ => w i) heMap.measurable.aemeasurable
      (measurable_pi_apply i).aestronglyMeasurable, heMap.map_eq]
  have hei (w : I → ℝ) : e w i = (2:ℝ)*m i-w i := by
    simp only [e, Pi.sub_apply, two_nsmul, Pi.add_apply]
    ring
  simp_rw [hei] at hs
  rw [integral_sub (integrable_const ((2:ℝ)*m i)) hpI, integral_const, probReal_univ, one_smul] at hs
  linarith

/-- The exact Gaussian likelihood mean over an arbitrary finite design lies
in the sector of the label vector. -/
theorem gaussian_readout_training_sector (A : J → I → ℝ) (y : J → ℝ)
    (v : ℝ≥0) (hv : 0 < (v:ℝ)) {T : ℝ} (hT : 0 < T) :
    let p := gibbs (isotropic v) (designLoss A y) T
    sector y (fun i => ∫ w, designPrediction A w i ∂p) := by
  intro p
  obtain ⟨m,hmin,hm⟩ := gaussian_readout_mean_eq_ridge A y v hv hT
  change ∀ i, (∫ w, w i ∂p) = m i at hm

  let l := T/(2*(v:ℝ))
  have hl : 0 ≤ l := by dsimp [l]; positivity
  have hI (j : I) : Integrable (fun w : I → ℝ => w j) p :=
    integrable_gibbs (isotropic v) (designLoss_continuous A y).measurable (designLoss_nonneg A y) hT
      ((measurePreserving_eval (fun _ : I => gaussianReal 0 v) j).integrable_comp_of_integrable
        ((memLp_id_gaussianReal' (μ := 0) (v := v) 1 (by norm_num)).integrable (by norm_num)))
  have he (i : J) : (∫ w, designPrediction A w i ∂p) = designPrediction A m i := by
    unfold designPrediction
    rw [integral_finsetSum _ (fun j _ => (hI j).const_mul (A i j))]
    simp only [integral_const_mul, hm]
  simp only [he]
  apply sector_of_readout_scaling_minimum y (designPrediction A m)
    (q := l*squareEnergy m) (mul_nonneg hl (squareEnergy_nonneg m))
  intro t
  have hScale (i : J) : designPrediction A (t • m) i = t*designPrediction A m i := by
    have h := designPrediction_perturb A 0 m t i
    simpa [designPrediction] using h
  have hQ : squareEnergy (t • m) = t^2*squareEnergy m := by
    simp [squareEnergy, smul_eq_mul, mul_pow, Finset.mul_sum]
  have h := hmin (t • m)
  change designLoss A y m+l*squareEnergy m ≤ designLoss A y (t • m)+l*squareEnergy (t • m) at h
  simp only [designLoss, hScale, hQ] at h
  convert h using 1
  all_goals ring

end
end NeuralGeneralization.Agnostic
