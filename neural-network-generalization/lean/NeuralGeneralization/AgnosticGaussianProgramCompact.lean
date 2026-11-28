import NeuralGeneralization.AgnosticGaussianProgramEntropy

/-! The large-width programs and the padded native networks form one
compact family, with a common grid at every resolution. -/

namespace NeuralGeneralization.Agnostic
open Set ConcreteModel BatchTwoContinuous
open scoped NNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 5800000

def gaussianCompactScheduledMap (d r : ℕ) (K a : ℝ)
    (p : GaussianScheduledParameter d r K a → ℝ) : C(RealInput d,ℝ) :=
  ⟨fun x => gaussianProgramOutput (Real.sqrt K) p (augmentedInput x),
    gaussian_program_output_continuous (fun _ => p) augmentedInput
      (fun _ => continuous_const) continuous_augmentedInput _⟩

def gaussianCompactDirectMap (d r : ℕ) (K a : ℝ)
    (w : Weights d (gaussianDirectWidth r K a) r) : C(RealInput d,ℝ) :=
  ⟨gaussianDirectOutput K w,gaussian_direct_output_continuous K w⟩

def gaussianCompactProgramClass (d r : ℕ) (K a : ℝ) : Set C(RealInput d,ℝ) :=
  gaussianCompactScheduledMap d r K a '' (Set.pi Set.univ (fun _ =>
    Set.Icc (-gaussianProgramScheduledBox r K a) (gaussianProgramScheduledBox r K a))) ∪
  gaussianCompactDirectMap d r K a '' (Set.pi Set.univ (fun _ =>
    Set.Icc (-gaussianDirectBox r K a) (gaussianDirectBox r K a)))

theorem gaussian_program_class_compact (d r : ℕ) (K a : ℝ) :
    IsCompact (gaussianCompactProgramClass d r K a) := by
  apply IsCompact.union
  · unfold gaussianCompactScheduledMap
    exact gaussian_program_compact_family (H := r+1)
      (m := gaussianProgramWidths d (gaussianProgramScheduledSamples r K a))
      (v := gaussianProgramScheduledSamples r K a) (gaussianProgramScheduledBox r K a) (Real.sqrt K)
      augmentedInput continuous_augmentedInput
  · apply (isCompact_univ_pi (fun _ : WeightIndex d (gaussianDirectWidth r K a) r => isCompact_Icc)).image
    apply ContinuousMap.continuous_of_continuous_uncurry
    exact (gaussian_program_clip_lipschitz _ _).continuous.comp
      (continuous_output_joint tanh_lipschitzWith.continuous)

theorem gaussian_program_class_bound {d r : ℕ} {K a : ℝ}
    {f : C(RealInput d,ℝ)} (hf : f ∈ gaussianCompactProgramClass d r K a) (x : RealInput d) :
    |f x| ≤ Real.sqrt K := by
  rcases hf with ⟨p,_,rfl⟩ | ⟨p,_,rfl⟩
  · exact gaussian_program_output_bound (Real.sqrt_nonneg _) p _
  · exact gaussian_direct_output_bound K p x

theorem gaussian_program_class_uniform_cover {d r : ℕ} {K a u : ℝ}
    (hK : 1 ≤ K) (ha : 0 < a) (ha₁ : a ≤ 1) (hu : 0 < u) (huK : u ≤ Real.sqrt K)
    {f : C(RealInput d,ℝ)} (hf : f ∈ gaussianCompactProgramClass d r K a) :
    ∃ p : GaussianCommonProgramCodes d r K a u,
      ∀ x : RealInput d, inCube x → |f x-gaussianCommonProgram p x| ≤ u := by
  rcases hf with ⟨p,hp,rfl⟩ | ⟨w,hw,rfl⟩
  · let B := gaussianProgramScheduledBox r K a
    let D := gaussianProgramCoverDimension d r K a
    have hB : K ≤ B := gaussian_scheduled_box_ge_K r hK ha ha₁
    have hU : u ≤ B := huK.trans ((Real.sqrt_le_self_iff.mpr (Or.inr hK)).trans hB)
    obtain ⟨q,hq⟩ := (gaussian_program_uniform_cover (D := D) (B := B)
      (by unfold D gaussianProgramCoverDimension; positivity) (hK.trans hB) hu hU
      (fun l _ => gaussian_scheduled_dimension_bound d r l hK ha ha₁) (Real.sqrt K)).1 p
      (fun j => abs_le.mpr (hp j (mem_univ _)))
    refine ⟨.inl q,fun x hx => hq (augmentedInput x) ?_⟩
    intro i
    refine Fin.cases ?_ (fun j => hx j) i
    simp [augmentedInput]
  · let m := gaussianDirectWidth r K a
    let B := gaussianDirectBox r K a
    let L := gaussianScheduledDirectLipschitz d r K a
    have hB : 1 ≤ B := one_le_mul_of_one_le_of_one_le
      (le_add_of_nonneg_left (Nat.cast_nonneg m)) (le_add_of_nonneg_left (zero_le_one.trans hK))
    have hL : 0 < L := by
      unfold L gaussianScheduledDirectLipschitz gaussianDirectLipschitz
      change 0 < (2*((d:ℝ)+(m:ℝ)+2)*(B+1))^(r+2)
      positivity
    have he : 0 < u/L := div_pos hu hL
    obtain ⟨q,hq⟩ := gaussian_parameter_grid_covers (zero_lt_one.trans_le hB) he w
      (fun j => abs_le.mpr (hw j (mem_univ _)))
    refine ⟨.inr q,?_⟩
    intro x hx
    have h := (gaussian_program_clip_lipschitz (-Real.sqrt K) (Real.sqrt K)).dist_le_mul
      (BatchTwoContinuous.output Real.tanh w x) (BatchTwoContinuous.output Real.tanh (gaussianParameterGrid q) x)
    simp only [Real.dist_eq,NNReal.coe_one,one_mul] at h
    apply h.trans
    exact (gaussian_direct_parameter_perturbation hB he.le w (gaussianParameterGrid q)
      (gaussian_parameter_grid_bound (zero_lt_one.trans_le hB) he q) hq x hx).trans_eq
      (mul_div_cancel₀ _ hL.ne')

end
end NeuralGeneralization.Agnostic
