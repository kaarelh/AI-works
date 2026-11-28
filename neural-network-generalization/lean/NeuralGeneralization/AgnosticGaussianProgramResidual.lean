import NeuralGeneralization.AgnosticGaussianProgramStability

/-! Transfer the uniform residual operator event to the retained factor
energy and the remaining scalar variance of a layer. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InnerProductSpace
open scoped BigOperators RealInnerProductSpace

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 5000000

variable {I J R X : Type*} [Fintype I] [Fintype J] [Fintype R] [MeasurableSpace X]

theorem gaussian_program_residual_transfer
    (ξ : Measure X) [IsProbabilityMeasure ξ] (hI : 0 < Fintype.card I)
    (b : J → EuclideanSpace ℝ I) (hb : Orthonormal ℝ b)
    (φ : ℝ → ℝ) (hφ : Measurable φ) (hBound : ∀ x, |φ x| ≤ 1)
    (A : X → R → ℝ) (hA : ∀ j, Measurable (fun x => A x j))
    (m : I → X → ℝ) (hm : ∀ i, Measurable (m i)) (g : I × R → ℝ)
    {U V : ℝ}
    (hOperator : ∀ c : I → ℝ, squareEnergy c ≤ 1 → gaussianResidualNorm ξ φ A m g c ≤ U)
    (hDiag : Real.sqrt (∫ x, (gaussianResidualDiagonal φ A m g x)^2 ∂ξ) ≤ V) :
    let h (x : X) (i : I) := gaussianShiftedFeature φ A (m i) (fun j => g (i,j)) x
    let ψ (x : X) (i : I) := gaussianSmoothedFeature φ (m i x) (squareEnergy (A x)).toNNReal
    let χ (x : X) (i : I) := gaussianSmoothedFeature (fun z => (φ z)^2)
      (m i x) (squareEnergy (A x)).toNNReal
    (∫ x, squareEnergy (fun j => gaussianProgramFactor b (h x) j-gaussianProgramFactor b (ψ x) j)
      ∂ξ) ≤ (Fintype.card J:ℝ)*U^2 ∧
    (∫ x, (gaussianProgramVariance b (h x) (fun i => (h x i)^2)-
        gaussianProgramVariance b (ψ x) (χ x))^2 ∂ξ) ≤
      2*V^2+8*(Fintype.card J:ℝ)*U^2 := by
  intro h ψ χ
  let D := gaussianResidualDiagonal φ A m g
  let c (j : J) (i : I) := b j i
  let F (j : J) := gaussianResidualSum φ A m g (c j)
  let S := Real.sqrt (Fintype.card I)
  have hs : 0 < S := Real.sqrt_pos.2 (by exact_mod_cast hI)
  have hs₂ : S^2 = (Fintype.card I:ℝ) := Real.sq_sqrt (Nat.cast_nonneg _)
  have hf (x : X) (j : J) :
      gaussianProgramFactor b (h x) j-gaussianProgramFactor b (ψ x) j = F j x := by
    rw [show gaussianProgramFactor b (h x) j-gaussianProgramFactor b (ψ x) j =
        gaussianProgramFactor b (fun i => h x i-ψ x i) j
      from congrFun (gaussian_program_factor_sub b (h x) (ψ x)) j]
    have he (i : I) : h x i-ψ x i = gaussianResidualFeature φ A (m i) (fun j => g (i,j)) x := by
      unfold gaussianResidualFeature
      rw [gaussian_shifted_feature_mean φ hφ]
    unfold F gaussianResidualSum gaussianProgramFactor gaussianProgramRow c
    simp_rw [he]
    change (∑ i, S*b j i*gaussianResidualFeature φ A (m i) (fun k => g (i,k)) x)/(Fintype.card I:ℝ) =
      (∑ i, b j i*gaussianResidualFeature φ A (m i) (fun k => g (i,k)) x)/S
    simp_rw [mul_assoc,← Finset.mul_sum]
    rw [← hs₂]
    field_simp [hs.ne']
  have hMean (x : X) (i : I) : |ψ x i| ≤ 1 := by
    unfold ψ
    rw [← gaussian_shifted_feature_mean φ hφ A (m i) x]
    apply abs_integral_le_integral_abs.trans
    have hLe := integral_mono_of_nonneg
      (ae_of_all (isotropic (I := R) 1) (fun u => abs_nonneg (gaussianShiftedFeature φ A (m i) u x)))
      (integrable_const (1:ℝ)) (ae_of_all _ (fun u => hBound _))
    exact hLe.trans_eq (by simp)
  have hD (x : X) : (∑ i, ((h x i)^2-χ x i))/(Fintype.card I:ℝ) = D x := by
    unfold D gaussianResidualDiagonal
    congr 1
    apply Finset.sum_congr rfl
    intro i _
    unfold χ
    rw [← gaussian_shifted_feature_mean (fun z => (φ z)^2) (hφ.pow_const 2) A (m i) x]
    rfl
  have hLF (j : J) : MemLp (F j) 2 ξ :=
    gaussianResidualSum_memLp ξ φ hφ hBound A hA m hm g (c j)
  have hFD (j : J) : (∫ x, (F j x)^2 ∂ξ) ≤ U^2 := by
    have hc : squareEnergy (c j) = 1 := by
      change (∑ i, (b j i)^2) = 1
      rw [← EuclideanSpace.real_norm_sq_eq (b j),hb.norm_eq_one,one_pow]
    have he := pow_le_pow_left₀ (Real.sqrt_nonneg _) (hOperator (c j) hc.le) 2
    change Real.sqrt (∫ x, (F j x)^2 ∂ξ)^2 ≤ U^2 at he
    rwa [Real.sq_sqrt (integral_nonneg (fun _ => sq_nonneg _))] at he
  have hSqInt : (∫ x, squareEnergy (fun j => F j x) ∂ξ) ≤ (Fintype.card J:ℝ)*U^2 := by
    unfold squareEnergy
    rw [integral_finsetSum _ (fun j _ => (hLF j).integrable_sq)]
    exact (Finset.sum_le_sum (fun j _ => hFD j)).trans_eq (by simp)
  have hLQ (i : I) : Measurable (fun x => (h x i)^2) := by
    unfold h gaussianShiftedFeature BatchTwoContinuousDepthCritical.rowLinear
    exact (hφ.comp ((hm i).add (Finset.measurable_sum _ (fun j _ => (hA j).mul_const _)))).pow_const 2
  have hLχ (i : I) : Measurable (fun x => χ x i) := by
    have h (x : X) : χ x i = ∫ u,(gaussianShiftedFeature φ A (m i) u x)^2 ∂isotropic 1 :=
      (gaussian_shifted_feature_mean (fun z => (φ z)^2) (hφ.pow_const 2) A (m i) x).symm
    simp_rw [h]
    have he : Measurable (fun p : X × (R → ℝ) => (gaussianShiftedFeature φ A (m i) p.2 p.1)^2) := by
      unfold gaussianShiftedFeature BatchTwoContinuousDepthCritical.rowLinear
      exact (hφ.comp (((hm i).comp measurable_fst).add (Finset.measurable_sum _ (fun j _ =>
        ((hA j).comp measurable_fst).mul ((measurable_pi_apply j).comp measurable_snd))))).pow_const 2
    exact he.stronglyMeasurable.integral_prod_right'.measurable
  have hVχ (x : X) (i : I) : χ x i ∈ Set.Icc (0:ℝ) 1 := by
    unfold χ
    rw [← gaussian_shifted_feature_mean (fun z => (φ z)^2) (hφ.pow_const 2) A (m i) x]
    refine ⟨integral_nonneg (fun _ => sq_nonneg _),?_⟩
    apply (integral_mono_of_nonneg (ae_of_all _ (fun _ => sq_nonneg _)) (integrable_const (1:ℝ))
      (ae_of_all _ (fun u => (sq_le_one_iff_abs_le_one _).2 (hBound _)))).trans_eq (by simp)
  have hD₂ : Integrable (fun x => (D x)^2) ξ := by
    have hM : Measurable D := by
      have he : D = fun x => (∑ i, ((h x i)^2-χ x i))/(Fintype.card I:ℝ) :=
        funext (fun x => (hD x).symm)
      rw [he]
      exact (Finset.measurable_sum _ (fun i _ => (hLQ i).sub (hLχ i))).div_const _
    apply (integrable_const (4:ℝ)).mono' (hM.pow_const 2).aestronglyMeasurable
    apply ae_of_all
    intro x
    have hi (i : I) : |(h x i)^2-χ x i| ≤ 2 := by
      have h1 : (h x i)^2 ≤ 1 := (sq_le_one_iff_abs_le_one _).2 (hBound _)
      exact (abs_sub _ _).trans (by
        rw [abs_of_nonneg (sq_nonneg _),abs_of_nonneg (hVχ x i).1]
        linarith only [h1,(hVχ x i).2])
    have hCard : (0:ℝ) < Fintype.card I := by exact_mod_cast hI
    have habs : |D x| ≤ 2 := by
      rw [← hD,abs_div,abs_of_pos hCard]
      apply (div_le_iff₀ hCard).mpr
      exact (Finset.abs_sum_le_sum_abs _ _).trans
        ((Finset.sum_le_sum (fun i _ => hi i)).trans_eq (by simp [mul_comm]))
    rw [Real.norm_of_nonneg (sq_nonneg _),← sq_abs (D x)]
    exact (pow_le_pow_left₀ (abs_nonneg _) habs 2).trans_eq (by norm_num)
  refine ⟨by simpa only [hf] using hSqInt,?_⟩
  have hVpt (x : X) :
      (gaussianProgramVariance b (h x) (fun i => (h x i)^2)-gaussianProgramVariance b (ψ x) (χ x))^2 ≤
        2*(D x)^2+8*squareEnergy (fun j => F j x) := by
    let R := squareEnergy (gaussianProgramFactor b (h x))-squareEnergy (gaussianProgramFactor b (ψ x))
    have hE : gaussianProgramVariance b (h x) (fun i => (h x i)^2)-
        gaussianProgramVariance b (ψ x) (χ x) = D x-R := by
      unfold gaussianProgramVariance R
      rw [← hD,Finset.sum_sub_distrib,sub_div]
      ring
    have he := gaussian_program_factor_energy_change_relative hI b hb (h x) (ψ x)
      (fun i => hBound _) (hMean x)
    change R^2 ≤ _ at he
    simp_rw [hf] at he
    rw [hE]
    nlinarith only [he,sq_nonneg (D x+R)]
  have hM : Integrable (fun x => squareEnergy (fun j => F j x)) ξ :=
    integrable_finsetSum _ (fun j _ => (hLF j).integrable_sq)
  have hUp := integral_mono_of_nonneg (ae_of_all _ (fun x => sq_nonneg
    (gaussianProgramVariance b (h x) (fun i => (h x i)^2)-gaussianProgramVariance b (ψ x) (χ x))))
    ((hD₂.const_mul 2).add (hM.const_mul 8)) (ae_of_all _ hVpt)
  have hv' := pow_le_pow_left₀ (Real.sqrt_nonneg _) hDiag 2
  rw [Real.sq_sqrt (integral_nonneg (fun _ => sq_nonneg _))] at hv'
  have hi := integral_add (hD₂.const_mul 2) (hM.const_mul 8)
  change (∫ x, 2*(D x)^2+8*squareEnergy (fun j => F j x) ∂ξ) =
    (∫ x, 2*(D x)^2 ∂ξ)+(∫ x, 8*squareEnergy (fun j => F j x) ∂ξ) at hi
  change _ ≤ (∫ x, 2*(D x)^2+8*squareEnergy (fun j => F j x) ∂ξ) at hUp
  rw [hi,integral_const_mul,integral_const_mul] at hUp
  rw [mul_assoc (8:ℝ)]
  exact hUp.trans (add_le_add
    (mul_le_mul_of_nonneg_left hv' (show (0:ℝ) ≤ 2 by norm_num))
    (mul_le_mul_of_nonneg_left hSqInt (show (0:ℝ) ≤ 8 by norm_num)))

end
end NeuralGeneralization.Agnostic
