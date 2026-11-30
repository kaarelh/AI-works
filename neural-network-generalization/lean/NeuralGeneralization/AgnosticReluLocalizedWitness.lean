import NeuralGeneralization.AgnosticReluLocalizedSeparation

/-! Population separation at any fixed positive localized noise mass. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set ConcreteModel BatchTwoContinuous

noncomputable section
universe u
set_option maxHeartbeats 3500000

def reluLocalizedWitnessNorm {D n : ℕ} (p : ReluLocalizedNoise)
    (w : Fin n → ReluMixtureAtom D × Bool) : ℝ :=
  ∑ j, reluLocalizedMass p D j*
    ((∑ i, if (w i).1 = j then reluMixtureLabel (w i)-2*reluMixtureTarget j else 0)/
      ((n:ℝ)*reluLocalizedMass p D j))^2

theorem relu_localized_witness_budget {D n : ℕ} (p : ReluLocalizedNoise) (hn : 0 < n)
    (hD : 2^D ≤ 2*n) (hCountRate : (n:ℝ)^(2/3:ℝ) ≤ (n:ℝ)*reluLocalizedInnerMass p)
    (w : Fin n → ReluMixtureAtom D × Bool)
    (hSample : ReluLocalizedSampleConditions p (fun i => (w i).1)) :
    reluLocalizedWitnessNorm p w ≤ 9/(p:ℝ) := by
  classical
  let x := fun i => (w i).1
  let y := fun i => reluMixtureLabel (w i)
  let μ := reluLocalizedMass p D
  let r := reluLocalizedInnerMass p
  let J := (2:ℝ)^D
  let C (a : ReluMixtureAtom D) := (atomCount x a:ℝ)
  let V (a : ReluMixtureAtom D) := μ a*((∑ i, if x i = a then y i-2*reluMixtureTarget a else 0)/((n:ℝ)*μ a))^2
  have hy i : |y i-2*reluMixtureTarget (x i)| ≤ 1 := (reluMixtureLabel_residuals (w i)).1
  have hV a : V a ≤ (C a)^2/((n:ℝ)^2*μ a) :=
    relu_witness_atom_norm_le hn x y hy a (relu_localized_mass_pos p D a)
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hp : 0 < (p:ℝ) := p.prop.1
  have hp₁ : (p:ℝ) ≤ 1 := p.prop.2.trans (by norm_num)
  obtain ⟨hr,hrp,_⟩ := relu_localized_inner_budget p
  have hJ : J ≤ 2*(n:ℝ) := by unfold J; exact_mod_cast hD
  have hJ0 : 0 < J := by unfold J; positivity
  have hMN : (∑ z : Cube D, V (.inl z)) ≤ 8/(p:ℝ) := by
    have he (z : Cube D) : (C (.inl z))^2/((n:ℝ)^2*μ (.inl z)) =
        J/((n:ℝ)^2*(p:ℝ))*(C (.inl z))^2 := by
      change (C (.inl z))^2/((n:ℝ)^2*((p:ℝ)/J)) = _
      field_simp
    calc
      _ ≤ ∑ z : Cube D, J/((n:ℝ)^2*(p:ℝ))*(C (.inl z))^2 :=
        Finset.sum_le_sum fun z _ => (hV (.inl z)).trans_eq (he z)
      _ ≤ 2*(n:ℝ)/((n:ℝ)^2*(p:ℝ))*(4*(n:ℝ)) := by
        rw [← Finset.mul_sum]
        exact mul_le_mul (div_le_div_of_nonneg_right hJ (by positivity)) hSample.squared_counts
          (Finset.sum_nonneg fun _ _ => sq_nonneg _) (by positivity)
      _ = _ := by field_simp; ring
  have hAnchor (j : Fin 4) (hj : j = 0 ∨ j = 3) : V (.inr j) = 0 := by
    have h0 : reluMixtureTarget (.inr j : ReluMixtureAtom D) = 0 := by
      rcases hj with rfl | rfl <;> rfl
    have hi (i : Fin n) : (if x i = .inr j then y i-2*reluMixtureTarget (.inr j : ReluMixtureAtom D) else 0) = 0 := by
      split_ifs with he
      · have he' : (w i).1 = Sum.inr j := he
        change (match (w i).1 with
          | .inl _ => labelReal (w i).2
          | .inr a => reluMixtureTarget (.inr a : ReluMixtureAtom D))-2*reluMixtureTarget (.inr j) = 0
        rw [he',h0]
        simpa only [mul_zero,sub_zero] using h0
      · rfl
    simp only [V,hi,Finset.sum_const_zero,zero_div,zero_pow (by decide : (2:ℕ) ≠ 0),mul_zero]
  have hS : (∑ j : Fin 4, V (.inr j)) = V (.inr 1)+V (.inr 2) := by
    rw [Fin.sum_univ_succ,Fin.sum_univ_succ,Fin.sum_univ_succ,Fin.sum_univ_one]
    have h0 := hAnchor 0 (Or.inl rfl)
    have h3 := hAnchor 3 (Or.inr rfl)
    change V (.inr 0)+(V (.inr 1)+(V (.inr 2)+V (.inr 3))) = _
    rw [h0,h3,zero_add,add_zero]
  have hMI (j : Fin 4) (hj : j = 1 ∨ j = 2) : μ (.inr j) = r/2 := by
    simp only [μ,reluLocalizedMass,if_pos hj,r]
  have hC : C (.inr 1)+C (.inr 2) ≤ 2*(n:ℝ)*r := by
    have hCount : (subsetCount (reluInnerCells D) x:ℝ) = C (.inr 1)+C (.inr 2) := by
      rw [relu_inner_subsetCount_eq,Nat.cast_add]
    have h := hSample.inner_count
    change (subsetCount (reluInnerCells D) x:ℝ) ≤ (n:ℝ)*r+(n:ℝ)^(2/3:ℝ) at h
    linarith only [h,hCount,hCountRate]
  have hPow : (C (.inr 1))^2+(C (.inr 2))^2 ≤ (2*(n:ℝ)*r)^2 := by
    have h1 : 0 ≤ C (.inr 1) := Nat.cast_nonneg _
    have h2 : 0 ≤ C (.inr 2) := Nat.cast_nonneg _
    exact (show _ ≤ (C (.inr 1)+C (.inr 2))^2 by nlinarith only [mul_nonneg h1 h2]).trans
      (pow_le_pow_left₀ (add_nonneg h1 h2) hC _)
  have hMS : (∑ j : Fin 4, V (.inr j)) ≤ 8*r := by
    rw [hS]
    have h := add_le_add (hV (.inr 1)) (hV (.inr 2))
    rw [hMI 1 (Or.inl rfl),hMI 2 (Or.inr rfl),← add_div] at h
    calc
      _ ≤ _ := h
      _ ≤ (2*(n:ℝ)*r)^2/((n:ℝ)^2*(r/2)) := div_le_div_of_nonneg_right hPow (by positivity)
      _ = _ := by field_simp; ring
  change (∑ a, V a) ≤ _
  rw [Fintype.sum_sum_type]
  apply (add_le_add hMN hMS).trans
  apply (le_div_iff₀ hp).2
  rw [add_mul,div_mul_cancel₀ _ hp.ne']
  have hpr : (p:ℝ)*r ≤ 1/32 := (mul_le_of_le_one_left hr.le hp₁).trans (hrp.trans (by linarith))
  linarith only [hpr]

/-- All probability mixtures of allowed raw or clipped predictors on the
same sample, including the finite-scale and strong-prior families. -/
def ReluLocalizedMixtureFailure {D n : ℕ} (p : ReluLocalizedNoise) (r Nmin : ℕ) (δ : ℝ)
    (S : Fin n → RealInput (D+2) × ℝ) : Prop :=
  ∀ {Ω : Type u} [MeasurableSpace Ω] (ρ : Measure Ω) [IsProbabilityMeasure ρ]
    (f : Ω → RealInput (D+2) → ℝ) (m : RealInput (D+2) → ℝ),
    Measurable m →
    (∀ i, AEStronglyMeasurable (fun w => f w (S i).1) ρ) →
    (∀ i, m (S i).1 = rawMean ρ f (S i).1) →
    (∀ᵐ w ∂ρ, ReluFiniteComponent r Nmin S (f w) ∨ ReluStrongComponent r Nmin S (f w)) →
    (p:ℝ)+(p:ℝ)^3*Real.exp (-2*(p:ℝ))/600000 ≤ risk (reluLocalizedDataLaw p D δ) m

theorem relu_localized_mixture_failure_on_draw {D r n Nmin : ℕ}
    (p : ReluLocalizedNoise) (hD : 0 < D) (hWidth : gatedMemorizerWidth D ≤ Nmin) (hn : 0 < n)
    (hSize : 2^D ≤ 2*n) {τ δ : ℝ} (hτ : 0 < τ) (hδ : |δ| ≤ 1)
    (hCountRate : (n:ℝ)^(2/3:ℝ) ≤ (n:ℝ)*(reluLocalizedSingletonRate p/128))
    (hPertRate : 1/(n:ℝ) ≤ reluLocalizedSingletonRate p/128)
    (hSmall :
      let e := gatedMemorizerEnergy D r n
      let h := gatedMemorizerNarrowing D r n
      τ*((r+2:ℝ)*e+2*((D:ℝ)+4+2*r)*Real.log ((h:ℝ)⁻¹)) ≤ reluLocalizedSingletonRate p/128)
    (hLarge : Real.exp ((4*(r+2:ℝ)+2)/2)*
      Real.sqrt ((4*δ^2/(D+2:ℝ))*(3+τ⁻¹)^(r+2)) ≤ 1)
    (w : Fin n → ReluMixtureAtom D × Bool)
    (hSample : ReluLocalizedSampleConditions p (fun i => (w i).1)) :
    ReluLocalizedMixtureFailure.{u} p r Nmin δ (fun i => reluMixtureDatum δ (w i)) := by
  classical
  intro Ω _ ρ _ f m hm hMeas hMean hComp
  let x := fun i => (w i).1
  let y := fun i => reluMixtureLabel (w i)
  let F := fun v a => f v (reluMixtureInput δ a)
  let M := m ∘ reluMixtureInput δ
  let c := reluLocalizedSingletonRate p/256
  have hp : 0 < (p:ℝ) := p.prop.1
  have hc : 0 < c := by unfold c reluLocalizedSingletonRate; positivity
  have hParity (i : Fin n) : y i*reluMixtureTarget (x i) = (reluMixtureTarget (x i))^2 :=
    (reluMixtureLabel_residuals (w i)).2
  have hg : dot y (reluMixtureTarget ∘ x)-dot (reluMixtureTarget ∘ x) (reluMixtureTarget ∘ x) ≤ (n:ℝ)*0 := by
    simp only [dot,Function.comp_apply,hParity,sq,sub_self,mul_zero]
    exact le_rfl
  have h := hComp.mono fun v hv =>
    relu_localized_component_separation p hD hWidth hn hτ hδ hCountRate hPertRate hSmall hLarge w hSample (f v) hv
  obtain ⟨hv,hlo⟩ := mixture_separator_observed_only hn x y (reluLocalizedMass p D) reluMixtureTarget M
    (relu_localized_mass_pos p D) ρ F hMeas hc hg (h.mono fun _ h => h.1) (h.mono fun _ h => h.2)
  have hM (a : ReluMixtureAtom D) :
      (if a ∈ Finset.univ.image x then rawMean ρ F a else M a) = M a := by
    split_ifs with ha
    · obtain ⟨i,_,rfl⟩ := Finset.mem_image.mp ha
      exact (hMean i).symm
    · rfl
  simp only [sub_zero,hM] at hlo
  change 0 < reluLocalizedWitnessNorm p w at hv
  change c^2/reluLocalizedWitnessNorm p w ≤ _ at hlo
  have hCount : (n:ℝ)^(2/3:ℝ) ≤ (n:ℝ)*reluLocalizedInnerMass p := by
    unfold reluLocalizedInnerMass
    have hs : 0 ≤ (n:ℝ)*reluLocalizedSingletonRate p := mul_nonneg (Nat.cast_nonneg _) (by
      unfold reluLocalizedSingletonRate; positivity)
    linarith only [hCountRate,hs]
  have hBudget := relu_localized_witness_budget p hn hSize hCount w hSample
  have hCoef : (p:ℝ)^3*Real.exp (-2*(p:ℝ))/600000 ≤ c^2/(9/(p:ℝ)) := by
    have hE : Real.exp (-2*(p:ℝ)) = (Real.exp (-(p:ℝ)))^2 := by rw [show -2*(p:ℝ) = 2 * -(p:ℝ) by ring]; exact Real.exp_nat_mul _ 2
    rw [hE]
    unfold c reluLocalizedSingletonRate
    field_simp
    nlinarith only [mul_nonneg (pow_nonneg hp.le 3) (sq_nonneg (Real.exp (-(p:ℝ))))]
  rw [relu_localized_risk_eq p δ m hm]
  exact add_le_add (le_refl _) (hCoef.trans
    ((div_le_div_of_nonneg_left (sq_nonneg _) hv hBudget).trans hlo))

end
end NeuralGeneralization.Agnostic
