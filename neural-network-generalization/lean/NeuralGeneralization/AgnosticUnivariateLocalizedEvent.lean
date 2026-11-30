import NeuralGeneralization.AgnosticUnivariateRelativeLoss
import NeuralGeneralization.AgnosticUniformGridMultiplierSchedule

/-! A common finite-sample event for localized Gaussian path comparisons.
It uses weighted interval tails and linear interpolation on the same
input law for both signs of the comparison residual. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set SquaredSampling BatchTwoContinuous ConcreteModel
open scoped ENNReal BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 9500000

def univariateDesignRemainder (n : ℕ) (p q t η : ℝ) : ℝ :=
  univariateDesignConstant p q*((t/(n:ℝ))^3/η^5)

theorem iid_univariate_localized_relative_loss (D : Measure (RealInput 1 × ℝ))
    [IsProbabilityMeasure D] {p q : ℝ}
    (hρ : UnitIntervalDensityBounds (D.map univariateDesignProjection) p q)
    (hY : ∀ᵐ z ∂D, |z.2| ≤ 1) {n : ℕ} (hn : 0 < n)
    (g : ℝ → ℝ) (hg : Continuous g) (hB : ∀ x ∈ Icc (-1:ℝ) 1, |g x| ≤ 1)
    {η τ θ t : ℝ} (hη : 0 < η) (hη₁ : η ≤ 1) (hτ : 0 < τ)
    (hθ : 0 < θ) (ht : 1 ≤ t) (hDesign : 2 ≤ (n:ℝ)*η^2/t)
    (hMul : univariateMultiplierConstant p q*t ≤ θ*(n:ℝ)^2) :
    let X := univariateDesignProjection
    let ζ := univariateDesignConstant p q*η
    let B := univariateDesignRemainder n p q t η
    let M := univariateMultiplierRemainder n (univariateMultiplierConstant p q) t θ τ
    ∃ E : Set (Fin n → RealInput 1 × ℝ), MeasurableSet E ∧
      (iid D n).real E ≤ 6*(n:ℝ)*((n:ℝ)+1)*Real.exp (-t) ∧
      ∀ S ∉ E, (∀ i, X (S i) ∈ Ioc (-1:ℝ) 1 ∧ |(S i).2| ≤ 1) ∧
        ∀ (f : ℝ → ℝ), Continuous f → ∀ V, GridSecantVariation (fun x => f x-g x) V →
          let h := fun x => f x-g x
          let F := fun x : RealInput 1 => f (x 0)
          let G := fun x : RealInput 1 => g (x 0)
          let R := ∫ x,(h x)^2 ∂D.map X
          let P := averageLoss (fun z => (h (X z))^2) S
          |P-R| ≤ ζ*R+B*V^2 ∧
          risk D F-risk D G ≤ empiricalRisk S F-empiricalRisk S G+
            (ζ+4*τ)*R+B*V^2+4*θ*V+4*M := by
  intro X ζ B M
  let u := univariateResidualMultiplier g
  have hX := univariate_design_projection_measurable
  have hu : Measurable u := univariate_residual_multiplier_measurable hg.measurable
  have hU := univariate_residual_multiplier_abs_le g
  let I := iid D n
  obtain ⟨E,hE,hProb,hGood⟩ := iid_uniform_grid_design_relative D X hX hρ hn hη hη₁ ht hDesign
  obtain ⟨F,hF,hPr,hOk⟩ := iid_uniform_grid_signed_absorbed D X hX hρ hn u hu hU ht hτ hθ hMul
  let Y : Set (Fin n → RealInput 1 × ℝ) := {S | ∀ i, |(S i).2| ≤ 1}
  have hYSet : MeasurableSet Y := by
    have he : Y = ⋂ i : Fin n, {S : Fin n → RealInput 1 × ℝ | |(S i).2| ≤ 1} := by ext S; simp [Y]
    rw [he]
    exact MeasurableSet.iInter fun i =>
      measurableSet_le (measurable_snd.comp (measurable_pi_apply i)).abs measurable_const
  have hY₀ : I.real Yᶜ = 0 := by
    have hAE : ∀ᵐ S ∂I, ∀ i, |(S i).2| ≤ 1 := ae_all_iff.mpr
      fun i => (measurePreserving_eval (fun _ : Fin n => D) i).quasiMeasurePreserving.ae hY
    rw [measureReal_def,show I Yᶜ = 0 from ae_iff.mp hAE,ENNReal.toReal_zero]
  refine ⟨E ∪ (F ∪ Yᶜ),hE.union (hF.union hYSet.compl),?_,?_⟩
  · have h := measureReal_union_le (μ := I) F Yᶜ
    rw [hY₀,add_zero] at h
    exact ((measureReal_union_le (μ := I) E (F ∪ Yᶜ)).trans
      (add_le_add hProb (h.trans hPr))).trans_eq (by ring)
  intro S hS
  have hES : S ∉ E := fun h => hS (Or.inl h)
  have hFS : S ∉ F := fun h => hS (Or.inr (Or.inl h))
  have hYS : S ∈ Y := by
    by_contra h
    exact hS (Or.inr (Or.inr h))
  have hx := (hGood S hES).1
  refine ⟨fun i => ⟨hx i,hYS i⟩,?_⟩
  intro f hf V hV h F' G' R P
  have hD := (hGood S hES).2 h (hf.sub hg) V hV
  have hSqr : |P-R| ≤ ζ*R+B*V^2 := by
    exact hD.trans_eq (by unfold ζ B univariateDesignRemainder; ring)
  have hMult := (hOk S hFS).2 h (hf.sub hg) V hV
  have hX' : ∀ᵐ z ∂D, X z ∈ Icc (-1:ℝ) 1 :=
    ((ae_map_iff hX.aemeasurable measurableSet_Ioc).1 hρ.support).mono
      fun _ hz => ⟨hz.1.le,hz.2⟩
  obtain ⟨hR,hP⟩ := univariate_relative_loss_identities D S f g hf hg hX' hY
    (fun i => ⟨(hx i).1.le,(hx i).2⟩) hYS hB
  change risk D F'-risk D G' = R-4*(∫ z,u z*h (X z) ∂D) at hR
  change empiricalRisk S F'-empiricalRisk S G' = P-4*averageLoss (fun z => u z*h (X z)) S at hP
  change |averageLoss (fun z => u z*h (X z)) S-(∫ z,u z*h (X z) ∂D)| ≤ τ*R+θ*V+M at hMult
  refine ⟨hSqr,?_⟩
  rw [hR,hP]
  linarith only [(abs_le.mp hSqr).1,(le_abs_self _).trans hMult]

theorem univariate_relative_loss_absorb_norm {r p ζ B τ V : ℝ}
    (hr : 0 ≤ r) (hp : 0 ≤ p) (hζ : ζ ≤ 1/16) (hB : 0 ≤ B) (hτ : τ ≤ 1/64)
    (hDesign : |p-r| ≤ ζ*r+B*V^2) :
    (ζ+4*τ)*r+B*V^2 ≤ p/4+2*B*V^2 := by
  have hS := mul_le_mul_of_nonneg_right hζ hr
  have hT := mul_le_mul_of_nonneg_right hτ hr
  have hV := mul_nonneg hB (sq_nonneg V)
  linarith only [hS,hT,hp,hV,(abs_le.mp hDesign).1]

end
end NeuralGeneralization.Agnostic
