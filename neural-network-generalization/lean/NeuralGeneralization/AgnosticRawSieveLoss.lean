import NeuralGeneralization.AgnosticRawDictionaryRelative
import NeuralGeneralization.AgnosticRawDictionaryMultiplier

/-! Centering removes the label square from the generalization gap.
All remaining integrals use just the first or second label moment. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 7900000

variable {Ω X : Type*} [MeasurableSpace Ω] [MeasurableSpace X]

theorem iid_average_loss_expectation (D : Measure Ω) [IsProbabilityMeasure D]
    {L : Ω → ℝ} (hL : Integrable L D) {n : ℕ} (hn : 0 < n) :
    Integrable (averageLoss (n := n) L) (iid D n) ∧
      (∫ S,averageLoss L S ∂iid D n) = ∫ z,L z ∂D := by
  let μ := iid D n
  have hE (i : Fin n) : MeasurePreserving (fun S : Fin n → Ω => S i) μ D := measurePreserving_eval _ i
  have hI (i : Fin n) : Integrable (fun S => L (S i)) μ := (hE i).integrable_comp_of_integrable hL
  have hV (i : Fin n) : (∫ S,L (S i) ∂μ) = ∫ z,L z ∂D := by
    have hMap : AEStronglyMeasurable L (μ.map (fun S => S i)) := by rw [(hE i).map_eq]; exact hL.aestronglyMeasurable
    have h := integral_map (hE i).aemeasurable hMap
    rw [(hE i).map_eq] at h
    exact h.symm
  refine ⟨(integrable_finsetSum _ (fun i _ => hI i)).div_const _,?_⟩
  unfold averageLoss
  rw [integral_div,integral_finsetSum _ (fun i _ => hI i)]
  simp_rw [hV]
  simp only [Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul]
  exact mul_div_cancel_left₀ _ (Nat.cast_ne_zero.mpr hn.ne')

omit [MeasurableSpace Ω] in
theorem average_loss_nonneg {n : ℕ} {L : Ω → ℝ} (hL : ∀ z, 0 ≤ L z)
    (S : Fin n → Ω) : 0 ≤ averageLoss L S :=
  div_nonneg (Finset.sum_nonneg (fun _ _ => hL _)) (Nat.cast_nonneg _)

omit [MeasurableSpace Ω] in
theorem average_loss_mono {n : ℕ} {F G : Ω → ℝ} (hFG : ∀ z, F z ≤ G z)
    (S : Fin n → Ω) : averageLoss F S ≤ averageLoss G S :=
  div_le_div_of_nonneg_right (Finset.sum_le_sum (fun _ _ => hFG _)) (Nat.cast_nonneg _)

omit [MeasurableSpace Ω] in
theorem average_loss_add {n : ℕ} (F G : Ω → ℝ) (S : Fin n → Ω) :
    averageLoss (fun z => F z+G z) S = averageLoss F S+averageLoss G S := by
  unfold averageLoss
  rw [Finset.sum_add_distrib,add_div]

omit [MeasurableSpace Ω] in
theorem average_loss_sub {n : ℕ} (F G : Ω → ℝ) (S : Fin n → Ω) :
    averageLoss (fun z => F z-G z) S = averageLoss F S-averageLoss G S := by
  unfold averageLoss
  rw [Finset.sum_sub_distrib,sub_div]

omit [MeasurableSpace Ω] in
theorem average_loss_mul {n : ℕ} (a : ℝ) (F : Ω → ℝ) (S : Fin n → Ω) :
    averageLoss (fun z => a*F z) S = a*averageLoss F S := by
  unfold averageLoss
  rw [← Finset.mul_sum,mul_div_assoc]

omit [MeasurableSpace Ω] in
theorem average_loss_const {n : ℕ} (hn : 0 < n) (a : ℝ) (S : Fin n → Ω) :
    averageLoss (fun _ => a) S = a := by
  unfold averageLoss
  simp only [Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul]
  exact mul_div_cancel_left₀ _ (Nat.cast_ne_zero.mpr hn.ne')

def rawCenteredLoss (f : X → ℝ) (z : X × ℝ) : ℝ := (f z.1)^2-2*(f z.1*z.2)

def rawCenteredGap (D : Measure (X × ℝ)) {n : ℕ} (S : Fin n → X × ℝ) (f : X → ℝ) : ℝ :=
  (∫ z,rawCenteredLoss f z ∂D)-averageLoss (rawCenteredLoss f) S

omit [MeasurableSpace X] in
theorem raw_centered_loss_abs {f : X → ℝ} {U : ℝ} (hU : ∀ x, |f x| ≤ U) (z : X × ℝ) :
    |rawCenteredLoss f z| ≤ U^2+2*U*|z.2| := by
  have hU₀ : 0 ≤ U := (abs_nonneg _).trans (hU z.1)
  have hG := (sq_le_sq₀ (abs_nonneg _) hU₀).mpr (hU z.1)
  rw [sq_abs] at hG
  apply (abs_sub _ _).trans
  rw [abs_of_nonneg (sq_nonneg (f z.1)),abs_mul,abs_mul,abs_of_pos (by norm_num : (0:ℝ) < 2)]
  rw [← mul_assoc]
  exact add_le_add hG (mul_le_mul_of_nonneg_right
    (mul_le_mul_of_nonneg_left (hU z.1) (by norm_num : 0 ≤ (2:ℝ))) (abs_nonneg _))

theorem raw_label_abs_integrable (D : Measure (X × ℝ)) [IsProbabilityMeasure D]
    (h₂ : Integrable (fun z => z.2^2) D) :
    Integrable (fun z => |z.2|) D ∧ (∫ z,|z.2| ∂D) ≤ Real.sqrt (∫ z,z.2^2 ∂D) := by
  have hY := ((memLp_two_iff_integrable_sq (f := fun z : X × ℝ => z.2)
    measurable_snd.aestronglyMeasurable).2 h₂).integrable (by norm_num)
  refine ⟨hY.abs,?_⟩
  have hA : Integrable (fun z : X × ℝ => |z.2|^2) D := by simpa only [sq_abs] using h₂
  have hC := sq_integral_le_integral_sq D (fun z => |z.2|) hY.abs hA
  simp only [sq_abs] at hC
  apply (sq_le_sq₀ (integral_nonneg (fun _ => abs_nonneg _)) (Real.sqrt_nonneg _)).mp
  have h0 : 0 ≤ (∫ z : X × ℝ, z.2^2 ∂D) := integral_nonneg (fun z => sq_nonneg z.2)
  rw [Real.sq_sqrt h0]
  exact hC

theorem raw_centered_loss_integrable (D : Measure (X × ℝ)) [IsProbabilityMeasure D]
    {f : X → ℝ} (hf : Measurable f) {U : ℝ} (hU : ∀ x, |f x| ≤ U)
    (hY : Integrable (fun z : X × ℝ => |z.2|) D) :
    Integrable (rawCenteredLoss f) D := by
  have hM : Measurable (rawCenteredLoss f) :=
    ((hf.comp measurable_fst).pow_const 2).sub (((hf.comp measurable_fst).mul measurable_snd).const_mul 2)
  exact ((integrable_const (U^2)).add (hY.const_mul (2*U))).mono' hM.aestronglyMeasurable
    (ae_of_all _ fun z => raw_centered_loss_abs hU z)

theorem raw_centered_gap_abs (D : Measure (X × ℝ)) [IsProbabilityMeasure D]
    {n : ℕ} (hn : 0 < n) (S : Fin n → X × ℝ) {f : X → ℝ} (hf : Measurable f)
    {U : ℝ} (hU : ∀ x, |f x| ≤ U)
    (hY : Integrable (fun z : X × ℝ => |z.2|) D) :
    |rawCenteredGap D S f| ≤ 2*U^2+2*U*((∫ z,|z.2| ∂D)+averageLoss (fun z => |z.2|) S) := by
  let C := fun z : X × ℝ => U^2+2*U*|z.2|
  have hI := raw_centered_loss_integrable D hf hU hY
  have hC := (integrable_const (U^2)).add (hY.const_mul (2*U))
  have hInt : |∫ z,rawCenteredLoss f z ∂D| ≤ U^2+2*U*(∫ z,|z.2| ∂D) := by
    apply (abs_integral_le_integral_abs (f := rawCenteredLoss f)).trans
    have h := integral_mono hI.abs hC (raw_centered_loss_abs hU)
    change (∫ z,|rawCenteredLoss f z| ∂D) ≤ (∫ z,U^2+2*U*|z.2| ∂D) at h
    rw [integral_add (integrable_const _) (hY.const_mul _),integral_const,probReal_univ,
      one_smul,integral_const_mul] at h
    exact h
  have hEmp : |averageLoss (rawCenteredLoss f) S| ≤ U^2+2*U*averageLoss (fun z => |z.2|) S := by
    have h := average_loss_mono (raw_centered_loss_abs hU) S
    rw [average_loss_add,average_loss_const hn,average_loss_mul] at h
    unfold averageLoss
    rw [abs_div,abs_of_nonneg (Nat.cast_nonneg (α := ℝ) n)]
    exact (div_le_div_of_nonneg_right (Finset.abs_sum_le_sum_abs _ _) (Nat.cast_nonneg _)).trans h
  exact (abs_sub _ _).trans ((add_le_add hInt hEmp).trans_eq (by ring))

omit [MeasurableSpace X] in
theorem raw_centered_loss_difference {f g : X → ℝ} {M e : ℝ} (he : 0 ≤ e)
    (hf : ∀ x, |f x| ≤ M) (hg : ∀ x, |g x| ≤ M)
    (hClose : ∀ x, |f x-g x| ≤ e) (z : X × ℝ) :
    |rawCenteredLoss f z-rawCenteredLoss g z| ≤ 2*e*(M+|z.2|) := by
  let a := f z.1
  let b := g z.1
  have hM : 0 ≤ M := (abs_nonneg _).trans (hf z.1)
  have heq : rawCenteredLoss f z-rawCenteredLoss g z = (a-b)*(a+b-2*z.2) := by
    unfold rawCenteredLoss a b
    ring
  rw [heq,abs_mul]
  have hB : |a+b-2*z.2| ≤ 2*(M+|z.2|) := by
    have h := (abs_sub (a+b) (2*z.2)).trans (add_le_add_left (abs_add_le a b) _)
    rw [abs_mul,abs_of_pos (by norm_num : (0:ℝ) < 2)] at h
    linarith only [hf z.1,hg z.1,h]
  exact (mul_le_mul (hClose z.1) hB (abs_nonneg _) he).trans_eq (by ring)

theorem raw_centered_gap_difference (D : Measure (X × ℝ)) [IsProbabilityMeasure D]
    {n : ℕ} (hn : 0 < n) (S : Fin n → X × ℝ) {f g : X → ℝ} (hFm : Measurable f) (hGm : Measurable g)
    {M e : ℝ} (he : 0 ≤ e) (hf : ∀ x, |f x| ≤ M) (hg : ∀ x, |g x| ≤ M) (hClose : ∀ x, |f x-g x| ≤ e)
    (hY : Integrable (fun z : X × ℝ => |z.2|) D) :
    rawCenteredGap D S f ≤ rawCenteredGap D S g+
      2*e*(2*M+(∫ z,|z.2| ∂D)+averageLoss (fun z => |z.2|) S) := by
  let F := rawCenteredLoss f
  let G := rawCenteredLoss g
  let C (z : X × ℝ) := 2*e*(M+|z.2|)
  have hFi := raw_centered_loss_integrable D hFm hf hY
  have hGi := raw_centered_loss_integrable D hGm hg hY
  have hCi : Integrable C D := ((integrable_const M).add hY).const_mul _
  have hI : ((∫ z,F z ∂D)-(∫ z,G z ∂D)) ≤ 2*e*(M+(∫ z,|z.2| ∂D)) := by
    have h := integral_mono (hFi.sub hGi) hCi (fun z =>
      (le_abs_self _).trans (raw_centered_loss_difference he hf hg hClose z))
    change (∫ z,F z-G z ∂D) ≤ (∫ z,2*e*(M+|z.2|) ∂D) at h
    rw [integral_sub hFi hGi,integral_const_mul,integral_add (integrable_const _) hY,
      integral_const,probReal_univ,one_smul] at h
    exact h
  have hA : averageLoss G S-averageLoss F S ≤ 2*e*(M+averageLoss (fun z => |z.2|) S) := by
    have h := average_loss_mono (F := fun z => G z-F z) (G := C) (fun z => by
      apply (le_abs_self _).trans
      rw [abs_sub_comm]
      exact raw_centered_loss_difference he hf hg hClose z) S
    unfold C at h
    rwa [average_loss_sub,average_loss_mul,average_loss_add,average_loss_const hn] at h
  unfold rawCenteredGap
  change (∫ z,F z ∂D)-averageLoss F S ≤ (∫ z,G z ∂D)-averageLoss G S+_
  linarith only [hI,hA]

end
end NeuralGeneralization.Agnostic
