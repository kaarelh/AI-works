import NeuralGeneralization.AgnosticGammaSumLaw

/-! A width-independent lower bound for small total inactive gamma
mass after selecting a prescribed number of vertices. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 2700000
set_option backward.isDefEq.respectTransparency false

theorem gamma_inactive_sum_small {θ : ℝ} (hθ : 0 < θ) :
    ∃ c : ℝ, 0 < c ∧ ∀ (I : Type*) [Fintype I] (N m : ℕ),
      0 < N → m ≤ N → Fintype.card I = N-m → ∀ ε ∈ Ioc (0:ℝ) 1,
      c/(m+1:ℝ)*(ε/2)^θ ≤
        (Measure.pi fun _ : I => gammaMeasure (θ/(N:ℝ)) 1).real {s | (∑ i, s i) ≤ ε} := by
  obtain ⟨C,hC,hMass⟩ := gamma_relative_interval_lower hθ (show (0:ℝ) < 1 by norm_num)
  let c := min 1 (C*θ)
  have hc : 0 < c := lt_min zero_lt_one (mul_pos hC hθ)
  refine ⟨c,hc,?_⟩
  intro I _ N m hN hm hCard ε hε
  let a := θ/(N:ℝ)
  let A := a*Fintype.card I
  let μ := Measure.pi (fun _ : I => gammaMeasure a 1)
  have ha : 0 < a := div_pos hθ (Nat.cast_pos.mpr hN)
  letI : IsProbabilityMeasure (gammaMeasure a 1) := isProbabilityMeasure_gammaMeasure ha (by norm_num)
  letI : IsProbabilityMeasure μ := inferInstanceAs (IsProbabilityMeasure (Measure.pi _))
  let b := ε/2
  have hb : b ∈ Ioc (0:ℝ) 1 := ⟨by unfold b; positivity [hε.1],by unfold b; linarith only [hε.2]⟩
  have hM1 : 1 ≤ (m:ℝ)+1 := by linarith only [Nat.cast_nonneg (α := ℝ) m]
  by_cases hI : Nonempty I
  · letI : Nonempty I := hI
    have hI0 : 0 < Fintype.card I := Fintype.card_pos
    have hA : 0 < A := mul_pos ha (Nat.cast_pos.mpr hI0)
    have hNR : 0 < (N:ℝ) := Nat.cast_pos.mpr hN
    have hCeil : A ≤ θ := by
      unfold A a
      rw [div_mul_eq_mul_div]
      refine (div_le_iff₀ hNR).mpr ?_
      exact mul_le_mul_of_nonneg_left (by exact_mod_cast (hCard ▸ Nat.sub_le N m)) hθ.le
    have hFloor : θ/((m:ℝ)+1) ≤ A := by
      have h' : N ≤ (m+1)*Fintype.card I := by
        rw [hCard] at hI0 ⊢
        have h := Nat.mul_le_mul_left m hI0
        nlinarith only [h, Nat.sub_add_cancel hm]
      have h'R : (N:ℝ) ≤ ((m:ℝ)+1)*(Fintype.card I:ℝ) := by exact_mod_cast h'
      unfold A a
      rw [div_mul_eq_mul_div]
      apply (div_le_div_iff₀ (zero_lt_one.trans_le hM1) hNR).mpr
      nlinarith only [mul_le_mul_of_nonneg_left h'R hθ.le]
    let Z := fun s : I → ℝ => ∑ i, s i
    have hZ : Measurable Z := Finset.measurable_sum _ (fun i _ => measurable_pi_apply i)
    have hLaw : μ.map Z = gammaMeasure A 1 := gammaGate_sum_map ha (by norm_num)
    have he : μ.real (Z ⁻¹' Icc b (2*b)) = (gammaMeasure A 1).real (Icc b (2*b)) := by
      rw [← hLaw]
      unfold Measure.real
      rw [Measure.map_apply hZ measurableSet_Icc]
    have hSub : Z ⁻¹' Icc b (2*b) ⊆ {s | Z s ≤ ε} := by
      intro z hz
      change Z z ≤ ε
      have hh := hz.2
      unfold b at hh
      linarith only [hh]
    have hG := hMass A ⟨hA,hCeil⟩ b hb
    have hbPow : b^θ ≤ b^A := Real.rpow_le_rpow_of_exponent_ge hb.1 hb.2 hCeil
    have hcθ : c/(m+1:ℝ) ≤ C*A := by
      have h := mul_le_mul_of_nonneg_left hFloor hC.le
      have hh := div_le_div_of_nonneg_right (min_le_right 1 (C*θ)) (zero_le_one.trans hM1)
      exact hh.trans (by rw [mul_div_assoc]; exact h)
    have hprod := mul_le_mul hcθ hbPow (Real.rpow_nonneg hb.1.le _) (mul_nonneg hC.le hA.le)
    change c/(m+1:ℝ)*b^θ ≤ μ.real {s | Z s ≤ ε}
    exact hprod.trans (hG.trans (he.symm.trans_le (measureReal_mono hSub)))
  · letI : IsEmpty I := ⟨fun i => hI ⟨i⟩⟩
    have hSet : {s : I → ℝ | (∑ i, s i) ≤ ε} = univ := by
      ext s
      simp [hε.1.le]
    rw [hSet]
    change c/(m+1:ℝ)*b^θ ≤ μ.real univ
    rw [probReal_univ]
    have hc₁ : c ≤ 1 := min_le_left _ _
    have hCq : c/(m+1:ℝ) ≤ 1 := (div_le_self hc.le hM1).trans hc₁
    exact (mul_le_of_le_one_right (by positivity) (Real.rpow_le_one hb.1.le hb.2 hθ.le)).trans hCq

end
end NeuralGeneralization.Agnostic
