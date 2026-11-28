import NeuralGeneralization.AgnosticRawConditionalMean

/-! Capping the observed label in an auxiliary loss and transferring its
relative first and second moments to the original joint distribution. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set Filter
open scoped BigOperators ProbabilityTheory

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 9000000

variable {X : Type*} [MeasurableSpace X]

def rawCappedLabel (B y : ℝ) : ℝ := GeneralMargin.clip B y

def rawCappedLoss (B : ℝ) (g : X → ℝ) (z : X × ℝ) : ℝ :=
  (g z.1-rawCappedLabel B z.2)^2

def rawCappedRelativeLoss (B : ℝ) (g b : X → ℝ) (z : X × ℝ) : ℝ :=
  rawCappedLoss B g z-rawCappedLoss B b z

theorem raw_capped_label_properties {B : ℝ} (hB : 0 ≤ B) :
    Measurable (rawCappedLabel B) ∧
    (∀ y,|rawCappedLabel B y| ≤ B) ∧
    (∀ y,|rawCappedLabel B y| ≤ |y|) ∧ (∀ y,|y| ≤ B → rawCappedLabel B y = y) := by
  have hm : Measurable (rawCappedLabel B) := measurable_const.max (measurable_const.min measurable_id)
  have hBound (y : ℝ) : |rawCappedLabel B y| ≤ B :=
    abs_le.mpr ⟨le_max_left _ _,max_le (by linarith only [hB]) (min_le_left _ _)⟩
  have hEq (y : ℝ) (hy : |y| ≤ B) : rawCappedLabel B y = y := by
    unfold rawCappedLabel GeneralMargin.clip
    rw [min_eq_right (abs_le.mp hy).2,max_eq_right (abs_le.mp hy).1]
  refine ⟨hm,hBound,fun y => ?_,hEq⟩
  by_cases hy : |y| ≤ B
  · rw [hEq y hy]
  · exact (hBound y).trans (not_le.mp hy).le

theorem raw_square_exponential_label_mass (D : Measure (X × ℝ)) [IsProbabilityMeasure D]
    {K B : ℝ} (_hK : 0 < K) (hB : 0 ≤ B)
    (hY : Integrable (fun z : X × ℝ => Real.exp (z.2^2/K^2)) D)
    (hY₂ : (∫ z,Real.exp (z.2^2/K^2) ∂D) ≤ 2) :
    D.real {z : X × ℝ | B < |z.2|} ≤ 2*Real.exp (-B^2/K^2) := by
  have h := markov_real_event D hY (ae_of_all _ fun _ => Real.exp_nonneg _)
    (measurableSet_lt measurable_const measurable_snd.abs) (Real.exp_pos (B^2/K^2))
    (fun z (hz : B < |z.2|) => Real.exp_le_exp.mpr
      (div_le_div_of_nonneg_right (by simpa only [sq_abs] using pow_le_pow_left₀ hB hz.le 2) (sq_nonneg K)))
  exact h.trans ((div_le_div_of_nonneg_right hY₂ (Real.exp_nonneg _)).trans_eq
    (by rw [neg_div,Real.exp_neg,div_eq_mul_inv]))

theorem raw_capped_label_risk_difference (D : Measure (X × ℝ)) [IsProbabilityMeasure D]
    {K B M : ℝ} (hK : 0 < K) (hB : 0 ≤ B)
    (hY : Integrable (fun z : X × ℝ => Real.exp (z.2^2/K^2)) D)
    (hY₂ : (∫ z,Real.exp (z.2^2/K^2) ∂D) ≤ 2)
    {g : X → ℝ} (hg : Measurable g) (hG : ∀ x,|g x| ≤ M) :
    Integrable (rawCappedLoss B g) D ∧
      |(∫ z,rawCappedLoss B g z ∂D)-risk D g| ≤ (4*M^2+8*K^2)*Real.exp (-B^2/(2*K^2)) := by
  obtain ⟨hCap,hCapB,hCapAbs,hCapEq⟩ := raw_capped_label_properties hB
  obtain ⟨h₂,_,_,hTail⟩ := square_exponential_label_tail D hK hY hY₂ hB
  have hReal := bounded_prediction_loss_integrable D g hg hG h₂
  let E : Set (X × ℝ) := {z | B < |z.2|}
  have hE : MeasurableSet E := measurableSet_lt measurable_const measurable_snd.abs
  have hM (z : X × ℝ) : (g z.1)^2 ≤ M^2 := by
    simpa only [sq_abs] using pow_le_pow_left₀ (abs_nonneg _) (hG z.1) 2
  have hC (z : X × ℝ) : rawCappedLoss B g z ≤ 2*M^2+2*z.2^2 := by
    have h := pow_le_pow_left₀ (abs_nonneg _) (hCapAbs z.2) 2
    rw [sq_abs,sq_abs] at h
    unfold rawCappedLoss
    nlinarith only [h,hM z,sq_nonneg (g z.1+rawCappedLabel B z.2)]
  have hCI : Integrable (rawCappedLoss B g) D := ((integrable_const (2*M^2)).add (h₂.const_mul 2)).mono'
    ((((hg.comp measurable_fst).sub (hCap.comp measurable_snd)).pow_const 2).aestronglyMeasurable)
    (ae_of_all _ fun z => by
      change ‖rawCappedLoss B g z‖ ≤ 2*M^2+2*z.2^2
      rw [Real.norm_of_nonneg (show 0 ≤ rawCappedLoss B g z from sq_nonneg _)]
      exact hC z)
  refine ⟨hCI,?_⟩
  let F (z : X × ℝ) := rawCappedLoss B g z-(g z.1-z.2)^2
  have hFI : Integrable F D := hCI.sub hReal
  have hR : (∫ z,F z ∂D) = (∫ z,rawCappedLoss B g z ∂D)-risk D g := integral_sub hCI hReal
  rw [← hR]
  apply abs_integral_le_integral_abs.trans
  have hBound (z : X × ℝ) : |F z| ≤ E.indicator (fun z => 2*M^2+2*z.2^2) z := by
    by_cases hz : z ∈ E
    · rw [indicator_of_mem hz,abs_le]
      have h := show (g z.1-z.2)^2 ≤ 2*M^2+2*z.2^2 by nlinarith only [hM z,sq_nonneg (g z.1+z.2)]
      have h₀ : 0 ≤ rawCappedLoss B g z := sq_nonneg _
      unfold F
      exact ⟨by linarith only [h,h₀],by linarith only [hC z,sq_nonneg (g z.1-z.2)]⟩
    · rw [indicator_of_notMem hz]
      have h := hCapEq z.2 (not_lt.mp hz)
      simp [F,rawCappedLoss,h]
  have hI : Integrable (fun z : X × ℝ => 2*M^2+2*z.2^2) D :=
    (integrable_const (2*M^2)).add (h₂.const_mul 2)
  have h := integral_mono hFI.abs (hI.indicator hE) hBound
  rw [integral_indicator hE,integral_add (integrable_const _).integrableOn (h₂.const_mul 2).integrableOn,
    setIntegral_const,smul_eq_mul,integral_const_mul,← integral_indicator hE] at h
  have hM' := raw_square_exponential_label_mass D hK hB hY hY₂
  have hExp : Real.exp (-B^2/K^2) ≤ Real.exp (-B^2/(2*K^2)) := Real.exp_le_exp.mpr (by
    rw [neg_div,neg_div,neg_le_neg_iff]
    exact div_le_div_of_nonneg_left (sq_nonneg _) (sq_pos_of_pos hK) (by linarith [sq_nonneg K]))
  have hTail' : (∫ z,E.indicator (fun z => z.2^2) z ∂D) ≤ 4*K^2*Real.exp (-B^2/(2*K^2)) := by
    classical
    simpa only [Set.indicator,E,mem_setOf_eq] using hTail
  apply h.trans
  have hOne := mul_le_mul_of_nonneg_right (hM'.trans (mul_le_mul_of_nonneg_left hExp (by norm_num)))
    (show 0 ≤ 2*M^2 by positivity)
  have hTwo := mul_le_mul_of_nonneg_left hTail' (by norm_num : 0 ≤ (2:ℝ))
  nlinarith only [hOne,hTwo]

theorem raw_capped_relative_moments (D : Measure (X × ℝ)) [IsProbabilityMeasure D]
    {K B M : ℝ} (hK : 0 < K) (hB : 0 ≤ B) (hM : 0 ≤ M)
    (hY : Integrable (fun z : X × ℝ => Real.exp (z.2^2/K^2)) D)
    (hY₂ : (∫ z,Real.exp (z.2^2/K^2) ∂D) ≤ 2)
    {f₀ g : X → ℝ} (hf₀ : Measurable f₀) (hMean : RawConditionalMean D f₀)
    (hg : Measurable g) (hG : ∀ x,|g x| ≤ M) :
    let b := rawCappedLabel B ∘ f₀
    let L := rawCappedRelativeLoss B g b
    let A := risk D g-risk D f₀
    let τ := (4*(M^2+B^2)+20*K^2)*Real.exp (-B^2/(2*K^2))
    Measurable L ∧ 0 ≤ A ∧ (∀ z,|L z| ≤ (M+3*B)^2) ∧
      |(∫ z,L z ∂D)-A| ≤ τ ∧
      (∫ z,(L z)^2 ∂D) ≤ 2*(M+3*B)^2*(A+τ) := by
  intro b L A τ
  let p := D.map Prod.fst
  obtain ⟨hCap,hCapB,_,_⟩ := raw_capped_label_properties hB
  have hb : Measurable b := hCap.comp hf₀
  have hB₀ (x : X) : |b x| ≤ B := hCapB _
  obtain ⟨h₂,_,_,_⟩ := square_exponential_label_tail D hK hY hY₂ hB
  have hZ : Integrable (fun z : X × ℝ => ((0:ℝ)-z.2)^2) D := by simpa only [zero_sub,neg_sq] using h₂
  have hF : Integrable (fun z : X × ℝ => (f₀ z.1-z.2)^2) D := by
    have h := (raw_conditional_mean_risk D h₂ hf₀ hMean (fun _ => 0) measurable_const hZ).1
    exact h.congr (ae_of_all _ fun z => by ring)
  have hGI := bounded_prediction_loss_integrable D g hg hG h₂
  obtain ⟨_,hAI,hAE⟩ := raw_conditional_mean_risk D h₂ hf₀ hMean g hg hGI
  have hBI := bounded_prediction_loss_integrable D b hb hB₀ h₂
  obtain ⟨_,hBI',hBE⟩ := raw_conditional_mean_risk D h₂ hf₀ hMean b hb hBI
  have hA : A = ∫ x,(g x-f₀ x)^2 ∂p := by unfold A; rw [hAE,add_sub_cancel_left]
  let R := risk D b-risk D f₀
  have hR : R = ∫ x,(b x-f₀ x)^2 ∂p := by unfold R; rw [hBE,add_sub_cancel_left]
  have hA₀ : 0 ≤ A := by rw [hA]; exact integral_nonneg fun _ => sq_nonneg _
  have hR₀ : 0 ≤ R := by rw [hR]; exact integral_nonneg fun _ => sq_nonneg _
  have hRB : R ≤ 4*K^2*Real.exp (-B^2/(2*K^2)) := by
    have h := (clipped_risk_label_tail D hK hB hY hY₂ f₀ hf₀ hF).2.2
    change risk D b ≤ _ at h
    unfold R
    linarith only [h]
  have hτ : 4*K^2*Real.exp (-B^2/(2*K^2)) ≤ τ := by
    unfold τ
    exact mul_le_mul_of_nonneg_right (by nlinarith only [sq_nonneg K,sq_nonneg B,sq_nonneg M]) (Real.exp_nonneg _)
  have hL : Measurable L :=
    (((hg.comp measurable_fst).sub (hCap.comp measurable_snd)).pow_const 2).sub
      (((hb.comp measurable_fst).sub (hCap.comp measurable_snd)).pow_const 2)
  have hFact (z : X × ℝ) : L z = (g z.1-b z.1)*(g z.1+b z.1-2*rawCappedLabel B z.2) := by
    unfold L rawCappedRelativeLoss rawCappedLoss
    ring
  have hF₀ (z : X × ℝ) : |g z.1+b z.1-2*rawCappedLabel B z.2| ≤ M+3*B := by
    have h := abs_sub (g z.1+b z.1) (2*rawCappedLabel B z.2)
    rw [abs_mul,abs_of_nonneg (by norm_num : (0:ℝ) ≤ 2)] at h
    have h' := (abs_add_le (g z.1) (b z.1)).trans (add_le_add (hG z.1) (hB₀ z.1))
    nlinarith only [h,h',hCapB z.2]
  have hDiff (z : X × ℝ) : |g z.1-b z.1| ≤ M+B := (abs_sub _ _).trans (add_le_add (hG z.1) (hB₀ z.1))
  have hMag (z : X × ℝ) : |L z| ≤ (M+3*B)^2 := by
    rw [hFact,abs_mul,pow_two]
    exact mul_le_mul ((hDiff z).trans (by linarith only [hB])) (hF₀ z) (abs_nonneg _) (by positivity)
  obtain ⟨hGI',hGR⟩ := raw_capped_label_risk_difference D hK hB hY hY₂ hg hG
  obtain ⟨hBI'',hBR⟩ := raw_capped_label_risk_difference D hK hB hY hY₂ hb hB₀
  refine ⟨hL,hA₀,hMag,?_,?_⟩
  · have hEq : (∫ z,L z ∂D)-A = ((∫ z,rawCappedLoss B g z ∂D)-risk D g)
        -((∫ z,rawCappedLoss B b z ∂D)-risk D b)-R := by
      unfold L rawCappedRelativeLoss A R
      rw [integral_sub hGI' hBI'']
      ring
    rw [hEq]
    apply (abs_sub _ _).trans
    have h := (abs_sub _ _).trans (add_le_add hGR hBR)
    rw [abs_of_nonneg hR₀]
    unfold τ
    nlinarith only [h,hRB]
  · have hL₂ : Integrable (fun z => (L z)^2) D := (integrable_const (((M+3*B)^2)^2)).mono'
      (hL.pow_const 2).aestronglyMeasurable
      (ae_of_all _ fun z => by
        rw [Real.norm_of_nonneg (sq_nonneg _)]
        have h := pow_le_pow_left₀ (abs_nonneg _) (hMag z) 2
        simpa only [sq_abs] using h)
    have hG₀ : Integrable (fun z : X × ℝ => (g z.1-f₀ z.1)^2) D :=
      (integrable_map_measure ((hg.sub hf₀).pow_const 2).aestronglyMeasurable measurable_fst.aemeasurable).mp hAI
    have hB₁ : Integrable (fun z : X × ℝ => (b z.1-f₀ z.1)^2) D :=
      (integrable_map_measure ((hb.sub hf₀).pow_const 2).aestronglyMeasurable measurable_fst.aemeasurable).mp hBI'
    have hU : Integrable (fun z : X × ℝ => 2*(M+3*B)^2*((g z.1-f₀ z.1)^2+(b z.1-f₀ z.1)^2)) D :=
      (hG₀.add hB₁).const_mul _
    have hEqG : (∫ z : X × ℝ,(g z.1-f₀ z.1)^2 ∂D) = A := (
      (integral_map (f := fun x => (g x-f₀ x)^2) measurable_fst.aemeasurable
        ((hg.sub hf₀).pow_const 2).aestronglyMeasurable).symm).trans hA.symm
    have hEqB : (∫ z : X × ℝ,(b z.1-f₀ z.1)^2 ∂D) = R := (
      (integral_map (f := fun x => (b x-f₀ x)^2) measurable_fst.aemeasurable
        ((hb.sub hf₀).pow_const 2).aestronglyMeasurable).symm).trans hR.symm
    have hPt (z : X × ℝ) : (L z)^2 ≤
        2*(M+3*B)^2*((g z.1-f₀ z.1)^2+(b z.1-f₀ z.1)^2) := by
      rw [hFact,mul_pow]
      have hF₁ : (g z.1+b z.1-2*rawCappedLabel B z.2)^2 ≤ (M+3*B)^2 := by
        simpa only [sq_abs] using pow_le_pow_left₀ (abs_nonneg _) (hF₀ z) 2
      have hS : (g z.1-b z.1)^2 ≤ 2*((g z.1-f₀ z.1)^2+(b z.1-f₀ z.1)^2) := by
        nlinarith only [sq_nonneg (g z.1+b z.1-2*f₀ z.1)]
      exact (mul_le_mul hS hF₁ (sq_nonneg _) (by positivity)).trans_eq (by ring)
    have h := integral_mono hL₂ hU hPt
    rw [integral_const_mul,integral_add hG₀ hB₁,hEqG,hEqB] at h
    exact h.trans (mul_le_mul_of_nonneg_left (add_le_add le_rfl (hRB.trans hτ)) (by positivity))

end
end NeuralGeneralization.Agnostic
