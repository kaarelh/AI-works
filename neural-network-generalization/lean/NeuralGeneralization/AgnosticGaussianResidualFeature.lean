import NeuralGeneralization.AgnosticGaussianResidualMoment
import NeuralGeneralization.LayerGramConcentration
import NeuralGeneralization.AgnosticAllScaleCoverTransfer

/-! Integrated squared norm of a residual activation row sum. The
coordinates describe fresh Gaussian noise after a fixed projection. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory
open BatchTwoContinuousDepthCritical (rowLinear)
open scoped BigOperators ENNReal

noncomputable section
set_option maxHeartbeats 2700000
set_option backward.isDefEq.respectTransparency false

variable {I J X : Type*} [Fintype I] [Fintype J] [MeasurableSpace X]

def gaussianShiftedFeature (φ : ℝ → ℝ) (A : X → J → ℝ) (b : X → ℝ) (v : J → ℝ) (x : X) : ℝ :=
  φ (b x+rowLinear (A x) v)

def gaussianResidualFeature (φ : ℝ → ℝ) (A : X → J → ℝ) (b : X → ℝ)
    (v : J → ℝ) (x : X) : ℝ :=
  gaussianShiftedFeature φ A b v x-∫ u, gaussianShiftedFeature φ A b u x ∂isotropic 1

def gaussianResidualSum (φ : ℝ → ℝ) (A : X → J → ℝ) (b : I → X → ℝ)
    (g : I × J → ℝ) (c : I → ℝ) (x : X) : ℝ :=
  (∑ i, c i*gaussianResidualFeature φ A (b i) (fun j => g (i,j)) x)/Real.sqrt (Fintype.card I)

theorem gaussianResidualFeature_measurable (φ : ℝ → ℝ) (hφ : Measurable φ)
    (A : X → J → ℝ) (hA : ∀ j, Measurable (fun x => A x j)) (b : X → ℝ) (hb : Measurable b) :
    Measurable (fun p : (J → ℝ) × X => gaussianResidualFeature φ A b p.1 p.2) := by
  have hf : Measurable (fun p : (J → ℝ) × X => gaussianShiftedFeature φ A b p.1 p.2) := by
    unfold gaussianShiftedFeature rowLinear
    exact hφ.comp ((hb.comp measurable_snd).add (Finset.measurable_sum _ (fun j _ =>
      ((hA j).comp measurable_snd).mul ((measurable_pi_apply j).comp measurable_fst))))
  have hm : Measurable (fun x => ∫ u, gaussianShiftedFeature φ A b u x ∂isotropic 1) :=
    hf.stronglyMeasurable.integral_prod_left'.measurable
  exact hf.sub (hm.comp measurable_snd)

theorem gaussianResidualSum_measurable (φ : ℝ → ℝ) (hφ : Measurable φ)
    (A : X → J → ℝ) (hA : ∀ j, Measurable (fun x => A x j)) (b : I → X → ℝ)
    (hb : ∀ i, Measurable (b i)) (c : I → ℝ) :
    Measurable (fun p : (I × J → ℝ) × X => gaussianResidualSum φ A b p.1 c p.2) := by
  unfold gaussianResidualSum
  apply Measurable.div_const
  apply Finset.measurable_sum
  intro i _
  have hRow : Measurable (fun p : (I × J → ℝ) × X => (fun j : J => p.1 (i,j),p.2)) :=
    (measurable_pi_lambda (fun (p : (I × J → ℝ) × X) j => p.1 (i,j)) (fun j => (measurable_pi_apply (i,j)).comp
      measurable_fst)).prodMk measurable_snd
  exact ((gaussianResidualFeature_measurable φ hφ A hA (b i) (hb i)).comp
    hRow).const_mul _

omit [MeasurableSpace X] in
theorem gaussianResidualSum_abs_le (φ : ℝ → ℝ) (hB : ∀ u, |φ u| ≤ 1)
    (A : X → J → ℝ) (b : I → X → ℝ) (g : I × J → ℝ) (c : I → ℝ) (x : X) :
    |gaussianResidualSum φ A b g c x| ≤ 2*(∑ i, |c i|)/Real.sqrt (Fintype.card I) := by
  have hBound (i : I) : |gaussianResidualFeature φ A (b i) (fun j => g (i,j)) x| ≤ 2 := by
    unfold gaussianResidualFeature
    apply (abs_sub _ _).trans
    have h : |∫ u, gaussianShiftedFeature φ A (b i) u x ∂isotropic 1| ≤ 1 := by
      have hb₁ : (∫ u, |gaussianShiftedFeature φ A (b i) u x| ∂isotropic 1) ≤ ∫ _u : J → ℝ, (1:ℝ) ∂isotropic 1 :=
        integral_mono_of_nonneg (ae_of_all _ (fun _ => abs_nonneg _)) (integrable_const _)
          (ae_of_all _ (fun _ => hB _))
      exact (abs_integral_le_integral_abs).trans (hb₁.trans_eq (by simp))
    exact (add_le_add (hB _) h).trans_eq (by norm_num)
  unfold gaussianResidualSum
  rw [abs_div,abs_of_nonneg (Real.sqrt_nonneg _)]
  apply div_le_div_of_nonneg_right _ (Real.sqrt_nonneg _)
  apply (Finset.abs_sum_le_sum_abs _ _).trans
  rw [Finset.mul_sum]
  apply Finset.sum_le_sum
  intro i _
  rw [abs_mul,mul_comm (2:ℝ)]
  exact mul_le_mul_of_nonneg_left (hBound i) (abs_nonneg _)

theorem gaussianResidualSum_memLp (ξ : Measure X) [IsProbabilityMeasure ξ]
    (φ : ℝ → ℝ) (hφ : Measurable φ) (hB : ∀ u, |φ u| ≤ 1)
    (A : X → J → ℝ) (hA : ∀ j, Measurable (fun x => A x j)) (b : I → X → ℝ)
    (hb : ∀ i, Measurable (b i)) (g : I × J → ℝ) (c : I → ℝ) :
    MemLp (gaussianResidualSum φ A b g c) 2 ξ := by
  let B := 2*(∑ i, |c i|)/Real.sqrt (Fintype.card I)
  have hm := gaussianResidualSum_measurable φ hφ A hA b hb c
  apply (memLp_const B).mono' (hm.comp (measurable_const.prodMk measurable_id)).aestronglyMeasurable
  exact ae_of_all _ (fun x => by
    rw [Real.norm_eq_abs]
    exact gaussianResidualSum_abs_le φ hB A b g c x)

omit [MeasurableSpace X] in
theorem gaussian_residual_sum_point_second_moment
    (φ : ℝ → ℝ) (hφ : LipschitzWith 1 φ) (hB : ∀ u, |φ u| ≤ 1)
    (A : X → J → ℝ) (b : I → X → ℝ) (c : I → ℝ) (x : X) :
    (∫ g, (gaussianResidualSum φ A b g c x)^2 ∂isotropic 1) ≤
      squareEnergy c*squareEnergy (A x)/(Fintype.card I:ℝ) := by
  let μ := isotropic (I := J) 1
  let f (i : I) (g : J → ℝ) := c i*gaussianResidualFeature φ A (b i) g x
  have hℓ (i : I) := gaussian_centered_activation_square φ hφ hB (A x) (b i x)
  have hMem (i : I) : MemLp (f i) 2 μ := by
    change MemLp ((c i) • fun g => gaussianResidualFeature φ A (b i) g x) 2 μ
    exact (hℓ i).1.const_smul (c i)
  have hMean (i : I) : (∫ g,f i g ∂μ) = 0 := by
    unfold f
    rw [integral_const_mul]
    exact mul_eq_zero_of_right _ (hℓ i).2.1
  let ν : Measure (I → J → ℝ) := Measure.pi (fun _ => μ)
  let e := (MeasurableEquiv.curry I J ℝ).symm
  have he : MeasurePreserving e ν (isotropic 1) :=
    LayerGramConcentration.measurePreserving_uncurry (fun (_ : I) (_ : J) => gaussianReal 0 1)
  have hMap := he.integral_comp' (fun g => (gaussianResidualSum φ A b g c x)^2)
  have hP (g : I → J → ℝ) :
      (gaussianResidualSum φ A b (e g) c x)^2 = (∑ i, f i (g i))^2/(Fintype.card I:ℝ) := by
    unfold gaussianResidualSum
    rw [div_pow,Real.sq_sqrt (Nat.cast_nonneg _)]
    rfl
  rw [← hMap]
  simp_rw [hP]
  rw [integral_div,independent_centered_sum_square μ f hMem hMean]
  apply div_le_div_of_nonneg_right _ (Nat.cast_nonneg _)
  unfold squareEnergy
  rw [Finset.sum_mul]
  apply Finset.sum_le_sum
  intro i _
  unfold f
  simp_rw [mul_pow,integral_const_mul]
  exact mul_le_mul_of_nonneg_left (hℓ i).2.2 (sq_nonneg _)

theorem gaussian_residual_sum_squared_norm_difference (ξ : Measure X) [IsProbabilityMeasure ξ]
    (φ : ℝ → ℝ) (hφ : LipschitzWith 1 φ) (hB : ∀ u, |φ u| ≤ 1)
    (A : X → J → ℝ) (hA : ∀ j, Measurable (fun x => A x j)) (b : I → X → ℝ)
    (hb : ∀ i, Measurable (b i))
    {a : ℝ} (hV : ∀ v : J → ℝ, (∫ x, (rowLinear (A x) v)^2 ∂ξ) ≤ a^2*squareEnergy v)
    (hVI : ∀ v : J → ℝ, Integrable (fun x => (rowLinear (A x) v)^2) ξ)
    (c : I → ℝ) (g g' : I × J → ℝ) :
    (∫ x, (gaussianResidualSum φ A b g c x-gaussianResidualSum φ A b g' c x)^2 ∂ξ) ≤
      a^2*squareEnergy c*squareEnergy (fun ij : I × J => g ij-g' ij)/(Fintype.card I:ℝ) := by
  let u := gaussianResidualSum φ A b g c
  let v := gaussianResidualSum φ A b g' c
  let B := 2*(∑ i, |c i|)/Real.sqrt (Fintype.card I)
  have hB₀ : 0 ≤ B := by unfold B; positivity
  have hC : Measurable (fun x => (u x-v x)^2) := by
    have hq := gaussianResidualSum_measurable φ hφ.continuous.measurable A hA b hb c
    exact ((hq.comp (measurable_const.prodMk measurable_id)).sub
      (hq.comp (measurable_const.prodMk measurable_id))).pow_const _
  have hInt : Integrable (fun x => (u x-v x)^2) ξ := by
    apply (integrable_const ((2*B)^2)).mono' hC.aestronglyMeasurable
    exact ae_of_all _ (fun x => by
      rw [Real.norm_of_nonneg (sq_nonneg _),← sq_abs]
      apply pow_le_pow_left₀ (abs_nonneg _) _ 2
      have hu := gaussianResidualSum_abs_le φ hB A b g c x
      have hv := gaussianResidualSum_abs_le φ hB A b g' c x
      exact (abs_sub _ _).trans ((add_le_add hu hv).trans_eq (by ring)))
  let d (i : I) (x : X) := rowLinear (A x) (fun j => g (i,j)-g' (i,j))
  let f (i : I) (x : X) := gaussianShiftedFeature φ A (b i) (fun j => g (i,j)) x
  let f' (i : I) (x : X) := gaussianShiftedFeature φ A (b i) (fun j => g' (i,j)) x
  have he (x : X) : (u x-v x)^2 = (∑ i, c i*(f i x-f' i x))^2/(Fintype.card I:ℝ) := by
    unfold u v gaussianResidualSum
    rw [← sub_div,div_pow,Real.sq_sqrt (Nat.cast_nonneg _),← Finset.sum_sub_distrib]
    congr 2
    apply Finset.sum_congr rfl
    intro i _
    unfold f f' gaussianResidualFeature
    ring
  have hDif (i : I) (x : X) : (f i x-f' i x)^2 ≤ (d i x)^2 := by
    have h := hφ.dist_le_mul (b i x+rowLinear (A x) (fun j => g (i,j)))
      (b i x+rowLinear (A x) (fun j => g' (i,j)))
    have hd : b i x+rowLinear (A x) (fun j => g (i,j))-
        (b i x+rowLinear (A x) (fun j => g' (i,j))) = d i x := by
      unfold d rowLinear
      simp_rw [mul_sub,Finset.sum_sub_distrib]
      ring
    rw [Real.dist_eq,Real.dist_eq,NNReal.coe_one,one_mul,hd] at h
    have hh := pow_le_pow_left₀ (abs_nonneg _) h 2
    unfold f f' gaussianShiftedFeature
    simpa only [sq_abs] using hh
  have hPt (x : X) : (u x-v x)^2 ≤ squareEnergy c*(∑ i, (d i x)^2)/(Fintype.card I:ℝ) := by
    rw [he]
    apply div_le_div_of_nonneg_right _ (Nat.cast_nonneg _)
    apply (Finset.sum_mul_sq_le_sq_mul_sq Finset.univ c (fun i => f i x-f' i x)).trans
    exact mul_le_mul_of_nonneg_left (Finset.sum_le_sum (fun i _ => hDif i x)) (squareEnergy_nonneg _)
  have hi (i : I) : Integrable (fun x => (d i x)^2) ξ := hVI _
  have hBound := ((integrable_finsetSum Finset.univ (fun i _ => hi i)).const_mul
    (squareEnergy c)).div_const (Fintype.card I:ℝ)
  have h := integral_mono hInt hBound hPt
  change (∫ x, (u x-v x)^2 ∂ξ) ≤ ∫ x, squareEnergy c*(∑ i, (d i x)^2)/(Fintype.card I:ℝ) ∂ξ at h
  rw [integral_div,integral_const_mul,integral_finsetSum _ (fun i _ => hi i)] at h
  apply h.trans
  apply div_le_div_of_nonneg_right _ (Nat.cast_nonneg _)
  have hS := Finset.sum_le_sum (s := Finset.univ) (fun i _ => hV (fun j => g (i,j)-g' (i,j)))
  rw [← Finset.mul_sum] at hS
  apply (mul_le_mul_of_nonneg_left hS (squareEnergy_nonneg _)).trans_eq
  unfold squareEnergy
  rw [Fintype.sum_prod_type]
  ring

end
end NeuralGeneralization.Agnostic
