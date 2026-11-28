import NeuralGeneralization.AgnosticAsinhRawPrior

/-! The exact Dirichlet-weighted readout has width-independent moments
of logarithmic order. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Filter Set BatchTwoContinuous
open scoped BigOperators ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 3000000

theorem shared_asinh_envelope_product_moment {d N H k : ℕ} (hN : 0 < N) (hk : 0 < k)
    (ξ : Measure (RawHiddenLatents d N H × (Fin N → ℝ))) [IsProbabilityMeasure ξ] :
    let G := Measure.pi (fun _ : Fin (N+1) => gaussianReal 0 1)
    let μ := ξ.prod G
    let U := sharedAsinhRawEnvelope (d := d) (N := N) (H := H)
    Integrable (fun w => (U w)^(2*k)) μ ∧
      (∫ w,(U w)^(2*k) ∂μ) ≤ (96*(1+Real.log ((k:ℝ)+1)))^(2*k) := by
  intro G μ U
  let m := 2*k
  let L := 24*(1+Real.log ((k:ℝ)+1))
  have hL : 0 ≤ L := by
    unfold L
    have hlog : 0 ≤ Real.log ((k:ℝ)+1) := Real.log_nonneg (by linarith only [Nat.cast_nonneg (α := ℝ) k])
    positivity
  let a (g : Fin (N+1) → ℝ) (i : Fin (N+1)) := |Real.arsinh (g i)|
  let z := ∫ v,|Real.arsinh v|^m ∂gaussianReal 0 1
  have hz₂ : z ≤ L^m := (arsinh_gaussian_absolute_even_moment hk).2
  have hz₀ : 0 ≤ z := integral_nonneg fun _ => pow_nonneg (abs_nonneg _) _
  have hGi (i : Fin (N+1)) : Integrable (fun g => (a g i)^m) G ∧
      (∫ g,(a g i)^m ∂G) = z := by
    have hp : MeasurePreserving (fun g : Fin (N+1) → ℝ => g i) G (gaussianReal 0 1) :=
      measurePreserving_eval _ i
    have h := (arsinh_gaussian_absolute_even_moment hk).1
    refine ⟨hp.integrable_comp_of_integrable h,?_⟩
    have hm : AEStronglyMeasurable (fun v => |Real.arsinh v|^m) (G.map (fun g => g i)) := by
      rw [hp.map_eq]
      exact h.aestronglyMeasurable
    have he := integral_map hp.aemeasurable hm
    rw [hp.map_eq] at he
    exact he.symm
  let W (w : SharedRawLatents d N H) := (a w.2 0)^m+
    ∑ i : Fin N,normalizedGamma w.1.2 i*(a w.2 i.succ)^m
  have hW₀ (w : SharedRawLatents d N H) : 0 ≤ W w := add_nonneg (pow_nonneg (abs_nonneg _) _)
    (Finset.sum_nonneg fun _ _ => mul_nonneg (normalizedGamma_nonneg _ _) (pow_nonneg (abs_nonneg _) _))
  have hWm : Measurable W := by
    unfold W
    have ha (i : Fin (N+1)) : Measurable (fun w : SharedRawLatents d N H => (a w.2 i)^m) :=
      ((Real.continuous_arsinh.measurable.abs.comp ((measurable_pi_apply i).comp measurable_snd)).pow_const m)
    apply (ha 0).add
    apply Finset.measurable_sum
    intro i _
    exact ((measurable_normalizedGamma i).comp measurable_fst.snd).mul (ha i.succ)
  have hSlice (s : RawHiddenLatents d N H × (Fin N → ℝ)) :
      Integrable (fun g => W (s,g)) G ∧ (∫ g,W (s,g) ∂G) = 2*z := by
    let C (i : Fin N) (g : Fin (N+1) → ℝ) := normalizedGamma s.2 i*(a g i.succ)^m
    have hC (i : Fin N) : Integrable (C i) G := (hGi i.succ).1.const_mul _
    have h₁ : Integrable (fun g => ∑ i,C i g) G := integrable_finsetSum _ (fun _ _ => hC _)
    refine ⟨(hGi 0).1.add h₁,?_⟩
    change (∫ g,(a g 0)^m+∑ i,C i g ∂G) = _
    rw [integral_add (hGi 0).1 h₁,integral_finsetSum _ (fun _ _ => hC _),(hGi 0).2]
    have he (i : Fin N) : (∫ g,C i g ∂G) = normalizedGamma s.2 i*z := by
      unfold C
      rw [integral_const_mul,(hGi i.succ).2]
    simp_rw [he]
    rw [← Finset.sum_mul,normalizedGamma_sum hN,one_mul,two_mul]
  have hWI : Integrable W μ := by
    apply (integrable_prod_iff hWm.aestronglyMeasurable).mpr
    refine ⟨ae_of_all _ fun s => (hSlice s).1,?_⟩
    have hEq (s : RawHiddenLatents d N H × (Fin N → ℝ)) : (∫ g,‖W (s,g)‖ ∂G) = 2*z := by
      simpa only [Real.norm_of_nonneg (hW₀ (s,_))] using (hSlice s).2
    simp_rw [hEq]
    exact integrable_const _
  have hWE : (∫ w,W w ∂μ) = 2*z := by
    rw [integral_prod W hWI]
    simp_rw [(hSlice _).2]
    rw [integral_const,probReal_univ,one_smul]
  have hPoint (w : SharedRawLatents d N H) : (U w)^m ≤ (2:ℝ)^m*W w := by
    let v := ∑ i : Fin N, normalizedGamma w.1.2 i*a w.2 i.succ
    have hV : 0 ≤ v := Finset.sum_nonneg fun _ _ =>
      mul_nonneg (normalizedGamma_nonneg _ _) (abs_nonneg _)
    have h := add_pow_le_double_powers (abs_nonneg (Real.arsinh (w.2 0))) hV m
    change (U w)^m ≤ _ at h
    have hJ := (convexOn_pow (𝕜 := ℝ) m).map_sum_le
      (t := Finset.univ) (w := fun i : Fin N => normalizedGamma w.1.2 i)
      (p := fun i => a w.2 i.succ) (fun i _ => normalizedGamma_nonneg _ _)
      (normalizedGamma_sum hN w.1.2) (fun i _ => show a w.2 i.succ ∈ Ici 0 from mem_Ici.mpr (abs_nonneg _))
    simp only [smul_eq_mul] at hJ
    change v^m ≤ _ at hJ
    apply h.trans
    rw [mul_pow (2:ℝ) (a w.2 0),mul_pow (2:ℝ) v,← mul_add]
    exact mul_le_mul_of_nonneg_left (add_le_add_right hJ _) (by positivity)
  have hU := (hWI.const_mul ((2:ℝ)^m)).mono'
    (sharedAsinhRawEnvelope_measurable.pow_const m).aestronglyMeasurable (ae_of_all _ fun w => by
      rw [Real.norm_of_nonneg (pow_nonneg (sharedAsinhRawEnvelope_nonneg w) _)]
      exact hPoint w)
  refine ⟨hU,?_⟩
  have h := integral_mono hU (hWI.const_mul ((2:ℝ)^m)) hPoint
  rw [integral_const_mul,hWE] at h
  apply h.trans
  have h₂ : (2:ℝ) ≤ (2:ℝ)^m := by
    simpa only [pow_one] using (pow_le_pow_right₀ (by norm_num : (1:ℝ) ≤ 2) (show 1 ≤ m by unfold m; omega))
  have hG := mul_le_mul h₂ hz₂ hz₀ (by positivity : 0 ≤ (2:ℝ)^m)
  apply (mul_le_mul_of_nonneg_left hG (by positivity : 0 ≤ (2:ℝ)^m)).trans_eq
  rw [← mul_pow,← mul_pow]
  congr 1
  unfold L
  ring

theorem shared_asinh_envelope_moment {d N H k : ℕ} (hN : 0 < N) (hk : 0 < k)
    {ν a θ : ℝ} (hν : 0 < ν) (hθ : 0 < θ) :
    let μ := sharedRawPrior d N H ν a θ
    let U := sharedAsinhRawEnvelope (d := d) (N := N) (H := H)
    Integrable (fun w => (U w)^(2*k)) μ ∧
      (∫ w,(U w)^(2*k) ∂μ) ≤ (96*(1+Real.log ((k:ℝ)+1)))^(2*k) := by
  intro μ U
  letI : IsProbabilityMeasure μ := sharedRawPrior_probability hN hν hθ
  let ξ := μ.map Prod.fst
  letI : IsProbabilityMeasure ξ := Measure.isProbabilityMeasure_map measurable_fst.aemeasurable
  have hμ : μ = ξ.prod (Measure.pi fun _ : Fin (N+1) => gaussianReal 0 1) := by
    unfold ξ μ
    rw [sharedRawPrior_eq_parts,Measure.map_fst_prod,measure_univ,one_smul]
  rw [hμ]
  exact shared_asinh_envelope_product_moment hN hk ξ

end
end NeuralGeneralization.Agnostic
