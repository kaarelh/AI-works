import NeuralGeneralization.AgnosticReluTeacher
import NeuralGeneralization.AgnosticStrongRelu
import NeuralGeneralization.AgnosticAdaptivePopulation

/-! Deterministic risk minimizers for bounded teacher classes. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set ConcreteModel BatchTwoContinuous
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 1700000

theorem boundedWeights_isCompact {d m r : ℕ} (B : ℝ) :
    IsCompact {w : Weights d m r | boundedWeights B w} := by
  have he : {w : Weights d m r | boundedWeights B w} =
      Icc (fun _ : WeightIndex d m r => -B) (fun _ => B) := by
    ext w
    simp only [mem_setOf_eq,boundedWeights,mem_Icc]
    exact ⟨fun h => ⟨fun i => (abs_le.mp (h i)).1,fun i => (abs_le.mp (h i)).2⟩,
      fun h i => abs_le.mpr ⟨h.1 i,h.2 i⟩⟩
  rw [he]
  exact isCompact_Icc

/-- A coefficient box at width m represents precisely all narrower
bounded networks after zero padding. -/
theorem bounded_output_pad {d m N r : ℕ} (hmN : m ≤ N) (φ : ℝ → ℝ)
    (w : Weights d m r) {b : ℝ} (hb : 0 ≤ b) (hw : boundedWeights b w) :
    ∃ v : Weights d N r, boundedWeights b v ∧ ∀ x : RealInput d, output φ v x = output φ w x := by
  exact ⟨widthPaddedWeights hmN w,widthPaddedWeights_bounded hmN hb w hw,
    output_clonedWeights (by decide : 0 < 1) φ (widthPaddingEquiv hmN) w⟩

/-- The population comparator is chosen before sampling the data. -/
theorem bounded_observable_teacher_risk_minimizer {d m r : ℕ} (f : Weights d m r → RealInput d → ℝ) (hf₀ : ∀ x, f 0 x = 0)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hY : ∀ᵐ z ∂D, |z.2| ≤ 1)
    (hC : Continuous fun w : Weights d m r => risk D (f w))
    {B : ℝ} (hB : 0 ≤ B) :
    ∃ g : Weights d m r, boundedWeights B g ∧ risk D (f g) ≤ 1 ∧
      ∀ w : Weights d m r, boundedWeights B w →
        risk D (f g) ≤ risk D (f w) := by
  let K := {w : Weights d m r | boundedWeights B w}
  let R := fun w : Weights d m r => risk D (f w)
  have hZero : (0 : Weights d m r) ∈ K := by
    intro i
    simpa only [Pi.zero_apply,abs_zero] using hB
  obtain ⟨w,hw,hMin⟩ := (boundedWeights_isCompact B).exists_isMinOn ⟨0,hZero⟩
    hC.continuousOn
  have hR0 : R 0 ≤ 1 := by
    unfold R risk
    simp only [hf₀,zero_sub,neg_sq]
    have h := integral_mono_of_nonneg (μ := D) (f := fun z => z.2^2) (g := fun _ => (1:ℝ))
      (ae_of_all _ (fun _ => sq_nonneg _)) (integrable_const _)
      (by
        filter_upwards [hY] with z hz
        simpa only [sq_abs,one_pow] using pow_le_pow_left₀ (abs_nonneg _) hz 2)
    simpa only [integral_const,probReal_univ,one_smul] using h
  exact ⟨w,hw,(hMin hZero).trans hR0,fun _ hw => hMin hw⟩

theorem bounded_teacher_risk_minimizer {d m r : ℕ} (φ : ℝ → ℝ)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hY : ∀ᵐ z ∂D, |z.2| ≤ 1)
    (hC : Continuous fun w : Weights d m r => risk D (output φ w))
    {B : ℝ} (hB : 0 ≤ B) :
    ∃ g : Weights d m r, boundedWeights B g ∧ risk D (output φ g) ≤ 1 ∧
      ∀ w : Weights d m r, boundedWeights B w →
        risk D (output φ g) ≤ risk D (output φ w) :=
  bounded_observable_teacher_risk_minimizer (output φ) (fun x => by simp [output]) D hY hC hB

theorem relu_teacher_risk_minimizer {d m r : ℕ} (hd : 0 < d) (hm : 0 < m)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    {B : ℝ} (hB : 0 ≤ B) :
    ∃ g : Weights d m r, boundedWeights B g ∧ risk D (output BatchTwoActivation.relu g) ≤ 1 ∧
      ∀ w : Weights d m r, boundedWeights B w →
        risk D (output BatchTwoActivation.relu g) ≤ risk D (output BatchTwoActivation.relu w) :=
  bounded_teacher_risk_minimizer BatchTwoActivation.relu D (hD.mono fun _ h => h.2)
    (relu_risk_continuous hd hm D hD) hB

theorem adaptive_common_half_confidence {Ω : Type*} [MeasurableSpace Ω]
    (μ : Measure Ω) [IsProbabilityMeasure μ] {A B : Set Ω}
    (hA : MeasurableSet A) (hB : MeasurableSet B) {δ : ℝ}
    (ha : 1-δ/2 ≤ μ.real A) (hb : 1-δ/2 ≤ μ.real B) :
    1-δ ≤ μ.real (A ∩ B) := by
  have he := probReal_compl_eq_one_sub (μ := μ) (hA.inter hB)
  rw [compl_inter] at he
  have h₁ := probReal_compl_eq_one_sub (μ := μ) hA
  have h₂ := probReal_compl_eq_one_sub (μ := μ) hB
  have h := measureReal_union_le (μ := μ) Aᶜ Bᶜ
  linarith only [he,h₁,h₂,h,ha,hb]

theorem adaptive_oracle_cap_inf {N : ℕ} (hN : 0 < N) (O : ℕ × ℕ → ℝ) {x y ε : ℝ}
    (h : ∀ p : ℕ × ℕ, p.1+1 ≤ N → x ≤ O p+ε ∧ y ≤ O p+ε) :
    let G := sInf (O '' {p : ℕ × ℕ | p.1+1 ≤ N})+ε
    x ≤ G ∧ y ≤ G := by
  let T := O '' {p : ℕ × ℕ | p.1+1 ≤ N}
  have hT : T.Nonempty := ⟨O (0,0),⟨(0,0),hN,rfl⟩⟩
  have hx : x-ε ≤ sInf T := by
    apply le_csInf hT
    rintro _ ⟨p,hp,rfl⟩
    linarith only [(h p hp).1]
  have hy : y-ε ≤ sInf T := by
    apply le_csInf hT
    rintro _ ⟨p,hp,rfl⟩
    linarith only [(h p hp).2]
  exact ⟨by linarith only [hx],by linarith only [hy]⟩

private theorem sum_inverse_cap_sq_le (k : ℕ) :
    (∑ i : Fin k, (((i.val:ℝ)+2)^2)⁻¹) ≤ 1 := by
  have h (k : ℕ) : (∑ i : Fin k, (((i.val:ℝ)+2)^2)⁻¹) ≤ 1-((k:ℝ)+1)⁻¹ := by
    induction k with
    | zero => norm_num
    | succ k ih =>
      rw [Fin.sum_univ_castSucc]
      simp only [Fin.val_castSucc,Fin.val_last,Nat.cast_succ]
      have hp : 0 < (k:ℝ)+1 := by positivity
      have hp' : 0 < (k:ℝ)+2 := by positivity
      have hStep : (((k:ℝ)+2)^2)⁻¹ ≤ ((k:ℝ)+1)⁻¹-((k:ℝ)+2)⁻¹ := by
        field_simp
        nlinarith only [Nat.cast_nonneg (α := ℝ) k,sq_nonneg (k:ℝ)]
      have he : (k:ℝ)+1+1 = (k:ℝ)+2 := by ring
      rw [he]
      linarith only [ih,hStep]
  exact (h k).trans (sub_le_self _ (by positivity))

/-- Countable Bonferroni allocation over the positive integer width
and coefficient caps, with both indices shifted down by one. -/
theorem measureReal_two_cap_union_le {Ω : Type*} [MeasurableSpace Ω]
    (μ : Measure Ω) [IsFiniteMeasure μ] (E : ℕ × ℕ → Set Ω)
    {c : ℝ} (hc : 0 ≤ c) (hE : ∀ p : ℕ × ℕ,
      μ.real (E p) ≤ c*(((p.1:ℝ)+2)^2)⁻¹*(((p.2:ℝ)+2)^2)⁻¹) :
    μ.real (⋃ p, E p) ≤ c := by
  let A (k : ℕ) := ⋃ p : Fin k × Fin k, E (p.1.val,p.2.val)
  have hEq : (⋃ p, E p) = ⋃ k, A k := by
    ext w
    simp only [mem_iUnion,A]
    constructor
    · rintro ⟨⟨m,b⟩,h⟩
      exact ⟨m+b+1,⟨⟨m,by omega⟩,⟨b,by omega⟩⟩,h⟩
    · rintro ⟨k,⟨m,b⟩,h⟩
      exact ⟨(m.val,b.val),h⟩
  have hMono : Monotone A := by
    intro j k hj w hw
    obtain ⟨⟨m,b⟩,h⟩ := mem_iUnion.mp hw
    exact mem_iUnion.mpr ⟨⟨⟨m.val,m.isLt.trans_le hj⟩,⟨b.val,b.isLt.trans_le hj⟩⟩,h⟩
  have hAk (k : ℕ) : μ.real (A k) ≤ c := by
    let v (i : Fin k) := (((i.val:ℝ)+2)^2)⁻¹
    have hv : 0 ≤ ∑ i, v i := Finset.sum_nonneg (fun i _ => by unfold v; positivity)
    calc
      _ ≤ ∑ p : Fin k × Fin k, μ.real (E (p.1.val,p.2.val)) := measureReal_iUnion_fintype_le _
      _ ≤ ∑ p : Fin k × Fin k, c*v p.1*v p.2 := Finset.sum_le_sum fun p _ => hE _
      _ = c*(∑ i, v i)*(∑ i, v i) := by
        rw [Fintype.sum_prod_type]
        simp_rw [← Finset.mul_sum]
        rw [← Finset.sum_mul,← Finset.mul_sum]
      _ ≤ c*1*1 := mul_le_mul (mul_le_mul_of_nonneg_left (sum_inverse_cap_sq_le k) hc)
        (sum_inverse_cap_sq_le k) hv (by simpa only [mul_one] using hc)
      _ = _ := by ring
  have hFin (k) : μ (A k) ≤ ENNReal.ofReal c := by
    rw [← ENNReal.ofReal_toReal (measure_ne_top μ (A k))]
    exact ENNReal.ofReal_le_ofReal (hAk k)
  rw [hEq,measureReal_def,hMono.measure_iUnion]
  apply (ENNReal.toReal_mono (ENNReal.ofReal_ne_top) (iSup_le hFin)).trans_eq
  exact ENNReal.toReal_ofReal hc

end
end NeuralGeneralization.Agnostic
