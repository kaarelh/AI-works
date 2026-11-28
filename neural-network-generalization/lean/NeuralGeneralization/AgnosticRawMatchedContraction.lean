import NeuralGeneralization.AgnosticRawMatchedDictionaryTests
import NeuralGeneralization.AgnosticRawMatchedWeighted

/-! Combine the prior-weighted Gaussian tests with the comparison evidence.
The estimated risk is for the full, unmodified posterior. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set Filter
open scoped BigOperators NNReal ProbabilityTheory

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 7000000

variable {W X : Type*} [MeasurableSpace W] [MeasurableSpace X]

def rawMatchedThreshold (n card : ℕ) (σ₂ B ε k η : ℝ) : ℝ :=
  4*ε^2+4*(16*σ₂+B^2)/n*(k+Real.log (1+(card:ℝ))+η+2*Real.log n+1)

theorem raw_matched_contraction (μ : Measure W) [IsProbabilityMeasure μ]
    (P : Measure X) [IsProbabilityMeasure P] {σ₂ : ℝ≥0} (hσ : 0 < (σ₂:ℝ))
    {n : ℕ} (hn : 0 < n) {e : W → X → ℝ}
    (he : Measurable (fun z : W × X => e z.1 z.2))
    {U : W → ℝ} (hU : Measurable U) (hE : ∀ w x,|e w x| ≤ U w)
    (hUI : Integrable (fun w => (U w)^2) μ)
    {J : Type*} [Fintype J] (g : J → X → ℝ) (hg : ∀ j,Measurable (g j))
    {B ε k η : ℝ} (_hB : 0 ≤ B) (hG : ∀ j x,|g j x| ≤ B) (hε : 0 ≤ ε)
    (hεn : (n:ℝ)*ε^2 ≤ (σ₂:ℝ)) (hk : 0 ≤ k) (hη : 0 ≤ η)
    {G : Set W} (hGM : MeasurableSet G) (hUG : ∀ w ∈ G,U w ≤ B)
    (hClose : ∀ w ∈ G,∃ j,∀ x,|e w x-g j x| ≤ ε)
    (hTail : (∫ w in Gᶜ,(U w)^2 ∂μ) ≤ Real.exp (-k-η)/(n:ℝ)^2)
    (hEvidence : (iid (P ⊗ₘ rawGaussianNoise X σ₂) n).real
      {S | rawMatchedEvidence μ σ₂ e S < Real.exp (-k)} ≤ Real.exp (-η)) :
    let I := iid (P ⊗ₘ rawGaussianNoise X σ₂) n
    let s := rawMatchedThreshold n (Fintype.card J) σ₂ B ε k η
    let R (S : Fin n → X × ℝ) := ∫ w,∫ x,(e w x)^2 ∂P ∂gibbs μ (rawSampleLoss e S) (2*(σ₂:ℝ))
    I.real {S | s+(1+B^2)/(n:ℝ)^2 < R S} ≤ 4*Real.exp (-η) := by
  classical
  intro I s R
  let A w := ∫ x,(e w x)^2 ∂P
  let r := (n:ℝ)^2
  let l := Real.log (1+(Fintype.card J:ℝ))
  let a := k+l+η+2*Real.log n+1
  let b := (n:ℝ)*s/(4*(16*(σ₂:ℝ)+B^2))
  let τ := Real.exp (-k)/r
  have hn₀ : (0:ℝ) < n := Nat.cast_pos.mpr hn
  have hn₁ : (1:ℝ) ≤ n := by exact_mod_cast hn
  have hr : 0 < r := pow_pos hn₀ 2
  have hτ : 0 < τ := div_pos (Real.exp_pos _) hr
  have hD : 0 < 4*(16*(σ₂:ℝ)+B^2) := by positivity
  have hl : 0 ≤ l := Real.log_nonneg (le_add_of_nonneg_right (Nat.cast_nonneg _))
  have hlog := Real.log_nonneg hn₁
  have ha : 0 ≤ a := by unfold a; positivity
  have hs : 4*ε^2 ≤ s := le_add_of_nonneg_right
    (mul_nonneg (div_nonneg hD.le hn₀.le) ha)
  have hs₀ : 0 ≤ s := (mul_nonneg (by norm_num) (sq_nonneg _)).trans hs
  have hba : a ≤ b := by
    apply (le_div_iff₀ hD).mpr
    have hEq : (n:ℝ)*s = (n:ℝ)*(4*ε^2)+4*(16*(σ₂:ℝ)+B^2)*a := by
      unfold s rawMatchedThreshold a l
      field_simp
    rw [hEq]
    nlinarith only [mul_nonneg hn₀.le (sq_nonneg ε)]
  obtain ⟨Reject,hReject,hTypeI,hTypeII⟩ :=
    raw_matched_dictionary_test P hσ n g hg hG hε hs hεn
  change I.real Reject ≤ (Fintype.card J:ℝ)*Real.exp (-b) at hTypeI
  have hRejectBound : I.real Reject ≤ Real.exp (-η) := by
    apply hTypeI.trans
    have hh : l+η ≤ b := by dsimp [a] at hba; linarith only [hba,hk,hlog]
    calc
      _ ≤ (1+(Fintype.card J:ℝ))*Real.exp (-b) :=
        mul_le_mul_of_nonneg_right (le_add_of_nonneg_left (by norm_num)) (Real.exp_nonneg _)
      _ = Real.exp (l-b) := by
        unfold l
        rw [Real.exp_sub,Real.exp_neg,Real.exp_log (by positivity : 0 < 1+(Fintype.card J:ℝ)),div_eq_mul_inv]
      _ ≤ _ := Real.exp_le_exp.mpr (by linarith only [hh])
  have hA : Measurable A := (he.pow_const 2).stronglyMeasurable.integral_prod_right'.measurable
  have hA₀ (w : W) : 0 ≤ A w := integral_nonneg fun _ => sq_nonneg _
  have hAU (w : W) : A w ≤ (U w)^2 := (raw_fixed_temperature_square_le_envelope P
    (he.comp (measurable_const.prodMk measurable_id)) (hE w)).2
  have hAI : Integrable A μ := hUI.mono' hA.aestronglyMeasurable
    (ae_of_all _ fun w => by rw [Real.norm_of_nonneg (hA₀ w)]; exact hAU w)
  let W₀ := Gᶜ.indicator (fun w => (U w)^2)
  let F := G ∩ {w | s < A w}
  let W₁ := F.indicator (fun _ : W => (1:ℝ))
  have hF : MeasurableSet F := hGM.inter (measurableSet_lt measurable_const hA)
  have hW₀ : Measurable W₀ := (hU.pow_const 2).indicator hGM.compl
  have hW₁ : Measurable W₁ := measurable_const.indicator hF
  have hW₀I : Integrable W₀ μ := hUI.indicator hGM.compl
  have hW₁I : Integrable W₁ μ := (integrable_const 1).indicator hF
  have hW₀₀ (w : W) : 0 ≤ W₀ w := indicator_nonneg (fun w _ => sq_nonneg _) w
  have hW₁₀ (w : W) : 0 ≤ W₁ w := indicator_nonneg (fun _ _ => zero_le_one) w
  have hW₁₁ (w : W) : W₁ w ≤ 1 := by simp only [W₁,Set.indicator]; split_ifs <;> norm_num
  let J₀ (S : Fin n → X × ℝ) := ∫ w,rawMatchedRatio σ₂ (e w) S*W₀ w ∂μ
  let J₁ (S : Fin n → X × ℝ) := ∫ w,rawMatchedRatio σ₂ (e w) S*W₁ w ∂μ
  obtain ⟨hJ₀,hJ₀I,hJ₀B⟩ := raw_matched_weighted_ratio μ P hσ he hW₀ hW₀I hW₀₀
    MeasurableSet.univ (c := 1) (fun w _ => by
      rw [Measure.restrict_univ]
      exact (raw_matched_ratio_expectation P hσ (he.comp (measurable_const.prodMk measurable_id)) n).2.le)
  simp only [indicator_univ,Measure.restrict_univ,one_mul] at hJ₀I hJ₀B
  obtain ⟨hJ₁,hJ₁I,hJ₁B⟩ := raw_matched_weighted_ratio μ P hσ he hW₁ hW₁I hW₁₀
    hReject.compl (c := Real.exp (1-b)) (fun w hw => by
      have hwF : w ∈ F := by
        by_contra hwF
        rw [show W₁ w = 0 from indicator_of_notMem hwF _] at hw
        exact lt_irrefl _ hw
      exact hTypeII (he.comp (measurable_const.prodMk measurable_id)) hwF.2 (hClose w hwF.1))
  have hJ₀K : (∫ S,J₀ S ∂I) ≤ τ*Real.exp (-η) := by
    apply hJ₀B.trans
    unfold W₀
    rw [integral_indicator hGM.compl]
    exact hTail.trans_eq (by unfold τ r; rw [Real.exp_sub,Real.exp_neg η]; ring)
  have hJ₁K : (∫ S,Rejectᶜ.indicator J₁ S ∂I) ≤ τ*Real.exp (-η) := by
    rw [integral_indicator hReject.compl]
    apply hJ₁B.trans
    have hW₁A : (∫ w,W₁ w ∂μ) ≤ 1 := by
      simpa only [integral_const,probReal_univ,one_smul] using integral_mono hW₁I (integrable_const 1) hW₁₁
    apply (mul_le_mul_of_nonneg_left hW₁A (Real.exp_nonneg _)).trans
    rw [mul_one]
    have hEq : τ*Real.exp (-η) = Real.exp (-k-η-2*Real.log n) := by
      unfold τ r
      rw [Real.exp_sub _ (2*Real.log n),two_mul,Real.exp_add,Real.exp_log hn₀,← sq,Real.exp_sub,Real.exp_neg η]
      ring
    rw [hEq]
    exact Real.exp_le_exp.mpr (by dsimp [a] at hba; linarith only [hba,hl])
  let D₀ := {S | τ < J₀ S}
  let D₁ := {S | τ < Rejectᶜ.indicator J₁ S}
  let DZ := {S : Fin n → X × ℝ | rawMatchedEvidence μ σ₂ e S < Real.exp (-k)}
  have hD₀ : I.real D₀ ≤ Real.exp (-η) := by
    have h := markov_real_event I hJ₀I (ae_of_all _ fun S =>
      integral_nonneg (fun w => mul_nonneg (Real.exp_nonneg _) (hW₀₀ w)))
      (measurableSet_lt measurable_const hJ₀) hτ (fun S (hS : S ∈ D₀) => hS.le)
    exact h.trans ((div_le_iff₀ hτ).mpr (hJ₀K.trans_eq (mul_comm _ _)))
  have hD₁ : I.real D₁ ≤ Real.exp (-η) := by
    have h := markov_real_event I hJ₁I (ae_of_all _ fun S =>
      indicator_nonneg (fun S _ => integral_nonneg (fun w => mul_nonneg (Real.exp_nonneg _) (hW₁₀ w))) S)
      (measurableSet_lt measurable_const (hJ₁.indicator hReject.compl)) hτ
      (fun S (hS : S ∈ D₁) => hS.le)
    exact h.trans ((div_le_iff₀ hτ).mpr (hJ₁K.trans_eq (mul_comm _ _)))
  have hSub : {S | s+(1+B^2)/r < R S} ⊆ ((DZ ∪ Reject) ∪ D₀) ∪ D₁ := by
    intro S hS
    by_contra hOut
    have hZ : Real.exp (-k) ≤ rawMatchedEvidence μ σ₂ e S :=
      not_lt.mp fun h => hOut (Or.inl (Or.inl (Or.inl h)))
    have hAccept : S ∈ Rejectᶜ := fun h => hOut (Or.inl (Or.inl (Or.inr h)))
    have hJ₀S : J₀ S ≤ τ := not_lt.mp fun h => hOut (Or.inl (Or.inr h))
    have hJ₁S : J₁ S ≤ τ := by
      have h : Rejectᶜ.indicator J₁ S ≤ τ := not_lt.mp fun h => hOut (Or.inr h)
      rwa [indicator_of_mem hAccept] at h
    let π := gibbs μ (rawSampleLoss e S) (2*(σ₂:ℝ))
    have hLS : Measurable (rawSampleLoss e S) :=
      (measurable_rawSampleLoss he n).comp (measurable_id.prodMk measurable_const)
    have hLS₀ (w : W) : 0 ≤ rawSampleLoss e S w := Finset.sum_nonneg fun _ _ => sq_nonneg _
    have hT : 0 < 2*(σ₂:ℝ) := by positivity
    letI : IsProbabilityMeasure π := gibbs_probability μ hLS hLS₀ hT
    have hPt (w : W) : A w ≤ s+W₀ w+B^2*W₁ w := by
      by_cases hw : w ∈ G
      · have hW : A w ≤ B^2 := (hAU w).trans (pow_le_pow_left₀
          ((abs_nonneg _).trans (hE w (S ⟨0,hn⟩).1)) (hUG w hw) 2)
        rw [show W₀ w = 0 from indicator_of_notMem (show w ∉ Gᶜ from not_not_intro hw) _,add_zero]
        by_cases haW : s < A w
        · rw [show W₁ w = 1 from indicator_of_mem (show w ∈ F from ⟨hw,haW⟩) _,mul_one]
          exact hW.trans (le_add_of_nonneg_left hs₀)
        · exact (not_lt.mp haW).trans (le_add_of_nonneg_right (mul_nonneg (sq_nonneg _) (hW₁₀ w)))
      · rw [show W₀ w = (U w)^2 from indicator_of_mem (show w ∈ Gᶜ from hw) _]
        exact (hAU w).trans (by linarith only [hs₀,mul_nonneg (sq_nonneg B) (hW₁₀ w)])
    have hW₀π := integrable_gibbs μ hLS hLS₀ hT hW₀I
    have hW₁π := integrable_gibbs μ hLS hLS₀ hT hW₁I
    have hWπ : Integrable (fun w => s+W₀ w+B^2*W₁ w) π :=
      ((integrable_const s).add hW₀π).add (hW₁π.const_mul _)
    have hRisk := integral_mono (integrable_gibbs μ hLS hLS₀ hT hAI) hWπ hPt
    change R S ≤ ∫ w,s+W₀ w+B^2*W₁ w ∂π at hRisk
    have hSum : Integrable (fun w => s+W₀ w) π := (integrable_const s).add hW₀π
    rw [integral_add hSum (hW₁π.const_mul (B^2)),
      integral_add (integrable_const s) hW₀π,integral_const,probReal_univ,one_smul,integral_const_mul,
      raw_matched_integral_gibbs μ hσ he S W₀,raw_matched_integral_gibbs μ hσ he S W₁] at hRisk
    have hD (J : ℝ) (hJ : J ≤ τ) : J/rawMatchedEvidence μ σ₂ e S ≤ 1/r := by
      have hZ₀ := (Real.exp_pos (-k)).trans_le hZ
      apply (div_le_iff₀ hZ₀).mpr
      calc
        J ≤ τ := hJ
        _ = (1/r)*Real.exp (-k) := by unfold τ; rw [one_div,div_eq_mul_inv,mul_comm]
        _ ≤ _ := mul_le_mul_of_nonneg_left hZ (one_div_nonneg.mpr hr.le)
    have hBnd := add_le_add (add_le_add (le_refl s) (hD _ hJ₀S))
      (mul_le_mul_of_nonneg_left (hD _ hJ₁S) (sq_nonneg B))
    have hR : R S ≤ s+(1+B^2)/r := by
      apply hRisk.trans (hBnd.trans_eq ?_)
      ring
    exact (not_lt_of_ge hR) hS
  have h := (measureReal_mono (μ := I) hSub).trans (measureReal_union_le _ _)
  have h₀ := (measureReal_union_le (μ := I) (DZ ∪ Reject) D₀).trans
    (add_le_add (measureReal_union_le _ _) le_rfl)
  linarith only [h,h₀,hEvidence,hRejectBound,hD₀,hD₁]

end
end NeuralGeneralization.Agnostic
