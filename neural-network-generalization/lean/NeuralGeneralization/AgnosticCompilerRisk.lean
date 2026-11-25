import NeuralGeneralization.AgnosticRawRisk

/-! Population risk transfer for the compiler in `agnostic-raw-width-only`.
A proof-only clipping of the teacher incurs a label-tail cost. The candidate
and learner risks are evaluated on the original labels. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Filter Set

noncomputable section

theorem integral_sq_add_le {Ω : Type*} [MeasurableSpace Ω] (μ : Measure Ω)
    (a b : Ω → ℝ) (ha : MemLp a 2 μ) (hb : MemLp b 2 μ) :
    (∫ w, (a w+b w)^2 ∂μ) ≤
      (Real.sqrt (∫ w, a w^2 ∂μ) + Real.sqrt (∫ w, b w^2 ∂μ))^2 := by
  have hconj : Real.HolderConjugate 2 2 :=
    Real.holderConjugate_iff.mpr (by norm_num)
  have hintA : Integrable (fun w => a w^2) μ :=
    by
      rw [show (fun w => a w^2) = a * a by funext w; exact pow_two (a w)]
      exact ha.integrable_mul ha
  have hintB : Integrable (fun w => b w^2) μ :=
    by
      rw [show (fun w => b w^2) = b * b by funext w; exact pow_two (b w)]
      exact hb.integrable_mul hb
  have hintAB : Integrable (fun w => a w*b w) μ := ha.integrable_mul hb
  have hnormAB : Integrable (fun w => ‖a w‖*‖b w‖) μ := by
    simpa only [Real.norm_eq_abs, abs_mul] using hintAB.norm
  have h := integral_mul_norm_le_Lp_mul_Lq hconj
    (by simpa using ha : MemLp a (ENNReal.ofReal 2) μ)
    (by simpa using hb : MemLp b (ENNReal.ofReal 2) μ)
  have hconvert {k : Ω → ℝ} :
      (∫ w, ‖k w‖ ^ (2:ℝ) ∂μ) ^ (1/(2:ℝ)) = Real.sqrt (∫ w, k w^2 ∂μ) := by
    rw [Real.sqrt_eq_rpow]
    congr 1
    apply integral_congr_ae
    exact Eventually.of_forall fun w => by
      change ‖k w‖ ^ (2:ℝ) = k w ^ (2:ℕ)
      rw [Real.rpow_two, Real.norm_eq_abs, sq_abs]
  have hcross : (∫ w, a w*b w ∂μ) ≤
      Real.sqrt (∫ w, a w^2 ∂μ) * Real.sqrt (∫ w, b w^2 ∂μ) := by
    apply le_trans (integral_mono hintAB hnormAB ?_) (by simpa only [hconvert] using h)
    intro w
    simpa only [Real.norm_eq_abs, ← abs_mul] using le_abs_self (a w*b w)
  have hsum : Integrable (fun w => a w^2 + b w^2) μ := hintA.add hintB
  have hAB2 : Integrable (fun w => 2*(a w*b w)) μ := hintAB.const_mul _
  calc
    _ = ∫ w, (a w^2 + b w^2) + 2*(a w*b w) ∂μ :=
      integral_congr_ae (Eventually.of_forall fun _ => by ring)
    _ = (∫ w, a w^2 ∂μ) + (∫ w, b w^2 ∂μ) + 2*(∫ w, a w*b w ∂μ) := by
      rw [integral_add hsum hAB2, integral_add hintA hintB, integral_const_mul]
    _ ≤ _ := by
      nlinarith [Real.sq_sqrt (integral_nonneg (fun w => sq_nonneg (a w)) (μ := μ)),
        Real.sq_sqrt (integral_nonneg (fun w => sq_nonneg (b w)) (μ := μ))]

/-- The full population (L^2) risk transfer used after coefficient-free
compilation. This also applies on the product of a comparison law and the
test law, so the approximation can hold on average over the comparison. -/
theorem compiler_risk_le {Ω : Type*} [MeasurableSpace Ω] (μ : Measure Ω)
    (f g y : Ω → ℝ) (M : ℝ) (hM : 0 ≤ M)
    (hg : Integrable (fun w => (g w-y w)^2) μ)
    (ht : Integrable (fun w => (max 0 (|y w|-M))^2) μ)
    (hc : MemLp (fun w => clip M (g w)-y w) 2 μ)
    (hd : MemLp (fun w => f w-clip M (g w)) 2 μ) :
    (∫ w, (f w-y w)^2 ∂μ) ≤
      (Real.sqrt ((∫ w, (g w-y w)^2 ∂μ) + (∫ w, (max 0 (|y w|-M))^2 ∂μ)) +
       Real.sqrt (∫ w, (f w-clip M (g w))^2 ∂μ))^2 := by
  let a := fun w => clip M (g w)-y w
  let b := fun w => f w-clip M (g w)
  have hsplit : (fun w => (f w-y w)^2) = fun w => (a w+b w)^2 := by
    funext w
    dsimp [a,b]
    ring
  rw [hsplit]
  have hclip : (∫ w, a w^2 ∂μ) ≤
      (∫ w, (g w-y w)^2 ∂μ) + (∫ w, (max 0 (|y w|-M))^2 ∂μ) := by
    rw [← integral_add hg ht]
    have ha : Integrable (fun w => a w^2) μ := by
      rw [show (fun w => a w^2) = a * a by funext w; exact pow_two (a w)]
      exact hc.integrable_mul hc
    exact integral_mono ha
      (hg.add ht) (fun w => clipped_sq_le M (g w) (y w) hM)
  apply (integral_sq_add_le μ a b hc hd).trans
  exact pow_le_pow_left₀ (by positivity)
    (add_le_add (Real.sqrt_le_sqrt hclip) (le_refl (Real.sqrt (∫ w, b w^2 ∂μ)))) 2

end
end NeuralGeneralization.Agnostic
