import NeuralGeneralization.AgnosticUniformSquareLoss
import NeuralGeneralization.AgnosticAdaptiveTail

/-! A common statistical event for all adaptive learners and all
parameters below the objective-tail cutoff. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set SquaredSampling
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 2300000

def adaptiveStatDeviation (r n J : ℕ) (V κ δ : ℝ) : ℝ :=
  max (Real.sqrt (n:ℝ))⁻¹
    ((2:ℝ)^((r:ℝ)/2)*(2*squareLossDeviation n (max κ V) ((V+1)^2) (squareLossShellConfidence n J δ)))

def adaptiveStatShellCount (r n : ℕ) (M V D₀ : ℝ) : ℕ :=
  Nat.clog 2 ⌈2*M*(n:ℝ)+adaptiveTailCutoff r n V D₀+2⌉₊

def adaptiveStatCoefficient (r n : ℕ) (M V D₀ κ δ : ℝ) : ℝ :=
  adaptiveStatDeviation r n (adaptiveStatShellCount r n M V D₀) V κ δ

private theorem adaptive_stat_one_shell {A X : Type*} [TopologicalSpace A] [SecondCountableTopology A]
    [MeasurableSpace X] (D : Measure (X × ℝ)) [IsProbabilityMeasure D]
    (hY : ∀ᵐ z ∂D, |z.2| ≤ 1)
    (f : A → X → ℝ) (Q : A → ℝ) (hf : ∀ a, Measurable (f a)) (hQ : ∀ a, 0 ≤ Q a)
    {r n J : ℕ} (hn : 0 < n) {V κ δ q : ℝ} (hV : 1 ≤ V) (hq : 1 ≤ q)
    (hδ : 0 < δ) (hδ1 : δ ≤ 1)
    (hAmp : ∀ a x, |f a x| ≤ V*(1+Q a)^((r:ℝ)/2))
    (hRad : ∀ m : ℕ, 0 < m → m ≤ n+n → ∀ x : Fin m → X,
      absoluteRad (fun a : {a // Q a ≤ q} => f a) x ≤ κ*(1+q)^((r:ℝ)/2)/Real.sqrt m)
    (hF : ∀ S : Fin n → X × ℝ, Continuous fun a => empiricalRisk S (f a))
    (hR : Continuous fun a => risk D (f a)) :
    let c := squareLossDeviation n (max κ V) ((V+1)^2) (squareLossShellConfidence n J δ)
    ∃ E : Set (Fin n → X × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ/(2*((J:ℝ)+1)) ∧
      ∀ S ∉ E, ∀ a, Q a ≤ q → risk D (f a) ≤
        empiricalRisk S (f a)+c*(1+q)^((r:ℝ)/2)*Real.sqrt (empiricalRisk S (f a))+
          2*(c*(1+q)^((r:ℝ)/2))^2 := by
  intro c
  let W := {a : A // Q a ≤ q}
  let t := (1+q)^((r:ℝ)/2)
  let b := ((1+V)*t)^2
  let u := squareLossShellConfidence n J δ
  let c' := squareLossDeviation n (max κ V*t) b u
  have hV0 : 0 < V := zero_lt_one.trans_le hV
  have ht : 1 ≤ t := Real.one_le_rpow (by linarith only [hq]) (by positivity)
  have ht0 : 0 < t := zero_lt_one.trans_le ht
  have hb : 0 < b := by unfold b; positivity
  have he : c' = c*t := by
    unfold c' c b u
    rw [show V+1=1+V by ring,square_loss_deviation_scale ht0.le,mul_comm]
  have hOut (a : W) (x : X) : |f a x| ≤ V*t := (hAmp a x).trans
    (mul_le_mul_of_nonneg_left (Real.rpow_le_rpow (by positivity [hQ a])
      (add_le_add_right a.prop 1) (by positivity)) hV0.le)
  have hB : V*t ≤ max κ V*t := mul_le_mul_of_nonneg_right (le_max_right _ _) ht0.le
  have hBb : V*t ≤ Real.sqrt b := by
    unfold b
    rw [Real.sqrt_sq (by positivity)]
    nlinarith only [ht]
  have hLoss (a : W) : ∀ᵐ z ∂D, (f a z.1-z.2)^2 ≤ b := by
    filter_upwards [hY] with z hz
    have h := (abs_sub (f a z.1) z.2).trans (add_le_add (hOut a z.1) hz)
    have h' : |f a z.1-z.2| ≤ (1+V)*t := h.trans (by nlinarith only [ht])
    simpa only [b,sq_abs] using pow_le_pow_left₀ (abs_nonneg _) h' 2
  obtain ⟨hu,huTail⟩ := square_loss_shell_confidence_tail (n := n) (J := J) hδ hδ1
  letI : SecondCountableTopology W := TopologicalSpace.Subtype.secondCountableTopology {a | Q a ≤ q}
  have h := iid_uniform_square_loss_deviation_separable D (fun a : W => f a) (fun a => hf a)
    hn (mul_pos hV0 ht0) hB hb hBb hu hOut (fun m hm hmn x => (hRad m hm hmn x).trans
      (div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_right (le_max_left _ _) ht0.le) (Real.sqrt_nonneg _)))
      hLoss (fun S => (hF S).comp continuous_subtype_val) (hR.comp continuous_subtype_val)
  let E : Set (Fin n → X × ℝ) := {S | ∃ a : W, empiricalRisk S (f a)+c'*Real.sqrt (empiricalRisk S (f a))+
    2*c'^2 < risk D (f a)}
  change MeasurableSet E ∧ _ at h
  refine ⟨E,h.1,h.2.trans huTail,?_⟩
  intro S hS a ha
  have hA := not_lt.mp (fun hh => hS ⟨⟨a,ha⟩,hh⟩ : ¬ empiricalRisk S (f a)+c'*Real.sqrt (empiricalRisk S (f a))+
    2*c'^2 < risk D (f a))
  rwa [he] at hA

/-- The deterministic capacity shells give a single event for the
adaptive posterior. The same event works for all learner indices
included in the parameter space. -/
theorem adaptive_statistical_event {A X : Type*} [TopologicalSpace A] [SecondCountableTopology A]
    [MeasurableSpace X] (D : Measure (X × ℝ)) [IsProbabilityMeasure D]
    (hY : ∀ᵐ z ∂D, |z.2| ≤ 1)
    (f : A → X → ℝ) (Q : A → ℝ) (hf : ∀ a, Measurable (f a)) (hQ : ∀ a, 0 ≤ Q a)
    {r n J : ℕ} (hn : 0 < n) {V κ δ : ℝ} (hV : 1 ≤ V) (hδ : 0 < δ) (hδ1 : δ ≤ 1)
    (hAmp : ∀ a x, |f a x| ≤ V*(1+Q a)^((r:ℝ)/2))
    (hRad : ∀ q : ℝ, 1 ≤ q → ∀ m : ℕ, 0 < m → m ≤ n+n → ∀ x : Fin m → X,
      absoluteRad (fun a : {a // Q a ≤ q} => f a) x ≤ κ*(1+q)^((r:ℝ)/2)/Real.sqrt m)
    (hF : ∀ S : Fin n → X × ℝ, Continuous fun a => empiricalRisk S (f a))
    (hR : Continuous fun a => risk D (f a)) :
    let aₙ := adaptiveStatDeviation r n J V κ δ
    ∃ E : Set (Fin n → X × ℝ), MeasurableSet E ∧ 1-δ ≤ (iid D n).real E ∧
      ∀ S ∈ E, ∀ a, Q a ≤ (2:ℝ)^J → risk D (f a) ≤
        empiricalRisk S (f a)+aₙ*Real.sqrt (empiricalRisk S (f a))*(1+Q a)^((r:ℝ)/2)+
          aₙ^2*(1+Q a)^r := by
  classical
  intro aₙ
  let p := (r:ℝ)/2
  let c := squareLossDeviation n (max κ V) ((V+1)^2) (squareLossShellConfidence n J δ)
  have hκ : 0 ≤ max κ V := (zero_le_one.trans hV).trans (le_max_right _ _)
  have hc : 0 ≤ c := by unfold c squareLossDeviation squareLossComplexityRadius; positivity
  have hp : 0 ≤ p := by unfold p; positivity
  have hK (j : Fin (J+1)) : 1 ≤ (2:ℝ)^(j:ℕ) := one_le_pow₀ (by norm_num)
  choose E hMe hμ hShell using fun j : Fin (J+1) =>
    adaptive_stat_one_shell (r := r) (J := J) D hY f Q hf hQ hn hV (hK j) hδ hδ1 hAmp
      (hRad _ (hK j)) hF hR
  let Bad := ⋃ j, E j
  have hBad : MeasurableSet Bad := MeasurableSet.iUnion hMe
  have hBnd : (iid D n).real Bad ≤ δ/2 := by
    calc
      _ ≤ ∑ j, (iid D n).real (E j) := measureReal_iUnion_fintype_le E
      _ ≤ ∑ _j : Fin (J+1), δ/(2*((J:ℝ)+1)) := Finset.sum_le_sum (fun j _ => hμ j)
      _ = _ := by
        simp only [Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul,Nat.cast_add,Nat.cast_one]
        have hJ : 0 < (J:ℝ)+1 := by positivity
        field_simp
  refine ⟨Badᶜ,hBad.compl,?_,?_⟩
  · rw [probReal_compl_eq_one_sub hBad]
    linarith only [hδ,hBnd]
  intro S hS a ha
  have hIndex : ∃ j : Fin (J+1), Q a ≤ (2:ℝ)^(j:ℕ) ∧ 1+(2:ℝ)^(j:ℕ) ≤ 2*(1+Q a) := by
    rcases le_or_gt (Q a) 1 with h | h
    · refine ⟨⟨0,Nat.succ_pos J⟩,by simpa only [pow_zero] using h, ?_⟩
      change 1+(2:ℝ)^0 ≤ _
      linarith only [hQ a,pow_zero (2:ℝ)]
    obtain ⟨j,hj,hjQ,hj2⟩ := real_dyadic_shell h ha
    have hCeil : ⌈(2:ℝ)^J⌉₊ = 2^J := by exact_mod_cast (Nat.ceil_natCast (2^J))
    rw [hCeil,Nat.clog_pow 2 J (by decide)] at hj
    exact ⟨⟨j,by omega⟩,hjQ,by linarith only [hj2]⟩
  obtain ⟨j,hjQ,hj2⟩ := hIndex
  have hNet := hShell j S (fun hj => hS (mem_iUnion.mpr ⟨j,hj⟩)) a hjQ
  let F := empiricalRisk S (f a)
  let K := (2:ℝ)^(j:ℕ)
  have hP := Real.rpow_le_rpow (show 0 ≤ 1+K by unfold K; positivity) hj2 hp
  rw [Real.mul_rpow (by norm_num : 0 ≤ (2:ℝ)) (by positivity [hQ a])] at hP
  have hA : (2:ℝ)^p*(2*c) ≤ aₙ := le_max_right _ _
  have hC : 2*(c*(1+K)^p) ≤ aₙ*(1+Q a)^p := by
    have h₁ := mul_le_mul_of_nonneg_left hP (show 0 ≤ 2*c by positivity)
    have h₂ := mul_le_mul_of_nonneg_right hA (show 0 ≤ (1+Q a)^p by positivity [hQ a])
    nlinarith only [h₁,h₂]
  have hLin := mul_le_mul_of_nonneg_right hC (Real.sqrt_nonneg F)
  have hSq := pow_le_pow_left₀ (show 0 ≤ 2*(c*(1+K)^p) by positivity) hC 2
  rw [mul_pow (2:ℝ),mul_pow aₙ,← Real.rpow_mul_natCast (by positivity [hQ a]),
    show p*(↑(2:ℕ):ℝ) = r by unfold p; norm_num,Real.rpow_natCast] at hSq
  have h₁ : 0 ≤ c*(1+K)^p*Real.sqrt F := by positivity
  have h₂ : 0 ≤ (c*(1+K)^p)^2 := sq_nonneg _
  change risk D (f a) ≤ F+c*(1+K)^p*Real.sqrt F+2*(c*(1+K)^p)^2 at hNet
  nlinarith only [hNet,hLin,hSq,h₁,h₂]

end
end NeuralGeneralization.Agnostic
