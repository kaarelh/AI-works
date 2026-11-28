import NeuralGeneralization.AgnosticGaussianAllWidthRelu
import NeuralGeneralization.AgnosticGaussianMultiplierExponential

/-! The bounded-label shallow path oracle with logarithmic confidence dependence. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set ProbabilityTheory BatchTwoContinuous ConcreteModel
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 7000000

theorem shallow_gaussian_relu_bounded_at_scale {d n k : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) (hYB : ∀ᵐ z ∂D, |z.2| ≤ 1)
    {δ : ℝ}
    (hδ : 0 < δ) (hδ₁ : δ < 1/2)
    (θ : Fin k → Fin (d+1) → ℝ) (hθ : ∀ i, (∑ j, (θ i j)^2) = 1) (c : Fin k → ℝ)
    {l : ℝ} (hLower : gaussianWidthLambda d n 1 δ ≤ l) (hLambda : l ≤ 1) :
    let L : ℝ := 1
    let K := gaussianWidthCutoff d n L
    let g := fun x => ∑ i, c i*shallowReluRidge (θ i) x
    let P := ∑ i, |c i|
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, ∀ {N : ℕ} (_ : 0 < N) (_ : k ≤ N) {ν : ℝ} (_ : 0 < ν) (_ : ν ≤ 1),
        let σ := Real.sqrt (ν/N)
        let f := output (d := d) (N := N) (r := 0) BatchTwoActivation.relu
        let F := fun w => empiricalRisk S (f w)
        let π := gibbs (smallPrior d N 0 σ) F (2*l*ν/N)
        risk D (rawMean π f) ≤ (∫ w, risk D (f w) ∂π) ∧
          (∫ w, risk D (f w) ∂π) ≤ risk D g+128*l*(P+K+1) := by
  intro L K g P
  let b := gaussianWidthSquareScale d n L δ
  let u := 1+Real.log (4/δ)
  let Z := 8*(Real.sqrt (u/(n:ℝ))+u/(n:ℝ))
  let t := Real.log (4/δ)
  let μ := iid D n
  have hδ' : δ ≤ 1 := by linarith only [hδ₁]
  have hL : 1 ≤ L := le_rfl
  have hM : 0 ≤ (1:ℝ) := zero_le_one
  have hYsq : ∀ᵐ z : RealInput d × ℝ ∂D, z.2^2 ≤ 1 := hYB.mono fun z hz => by
    simpa only [sq_abs,one_pow] using pow_le_pow_left₀ (abs_nonneg _) hz 2
  have hY : Integrable (fun z => z.2^2) D := (integrable_const (1:ℝ)).mono'
    (measurable_snd.pow_const 2).aestronglyMeasurable (hYsq.mono fun z hz => by
      rw [Real.norm_of_nonneg (sq_nonneg _)]; exact hz)
  have hMom : (∫ z,z.2^2 ∂D) ≤ 1 := (integral_mono_ae hY (integrable_const 1) hYsq).trans_eq (by simp)
  obtain ⟨_,_,hb,_,htb,hK₁,_,_,hlA,hlB⟩ := gaussian_width_scales hd hn hL hδ hδ'
  change 1/(n:ℝ) ≤ b at hb
  change t/(n:ℝ) ≤ b at htb
  change 1 ≤ K at hK₁
  have hlA : 512*Real.sqrt ((L+1)*b) ≤ l := hlA.trans hLower
  have hlB : 512*K*b ≤ l := hlB.trans hLower
  obtain ⟨hl,_,_,_,_⟩ := gaussian_width_budget hn hL hK₁ hb hLambda hlA hlB
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hb₀ : 0 ≤ b := (by positivity : 0 ≤ 1/(n:ℝ)).trans hb
  have ht₁ : 1 ≤ t := by
    have h := Real.log_le_log (Real.exp_pos 1) (show Real.exp 1 ≤ 4/δ by
      apply (le_div_iff₀ hδ).2
      have hE : Real.exp 1 ≤ 4 := by
        have h := Real.exp_bound_div_one_sub_of_interval (by norm_num : 0 ≤ (1/2:ℝ)) (by norm_num : (1/2:ℝ) < 1)
        have h₁ : Real.exp (1/2:ℝ) ≤ 2 := h.trans_eq (by norm_num)
        have hs := pow_le_pow_left₀ (Real.exp_nonneg _) h₁ 2
        rw [pow_two (Real.exp _),← Real.exp_add,show (1/2:ℝ)+1/2 = 1 by norm_num] at hs
        exact hs.trans_eq (by norm_num)
      exact (mul_le_mul hE hδ' hδ.le (by norm_num : (0:ℝ) ≤ 4)).trans_eq (by ring))
    simpa only [Real.log_exp,t] using h
  have hu : u ≤ 2*t := by change 1+t ≤ 2*t; linarith only [ht₁]
  have hZ : Z ≤ l/8 := by
    have h₀ : u/(n:ℝ) ≤ 2*b := by
      apply (div_le_div_of_nonneg_right hu hnR.le).trans
      rw [mul_div_assoc]
      exact mul_le_mul_of_nonneg_left htb (by norm_num)
    have hS := Real.sqrt_le_sqrt h₀
    have hR : Real.sqrt (2*b) ≤ l/512 := by
      rw [show L+1 = 2 by norm_num [L]] at hlA
      linarith only [hlA]
    have hB : b ≤ l/512 := by
      have h := (le_mul_of_one_le_left hb₀ hK₁)
      linarith only [mul_le_mul_of_nonneg_left h (show (0:ℝ) ≤ 512 by norm_num),hlB]
    unfold Z
    linarith only [h₀,hS,hR,hB,hl]
  let Eᵧ : Set (Fin n → RealInput d × ℝ) := {S | L < empiricalRisk S (fun _ => 0)}
  have hYSet : MeasurableSet Eᵧ :=
    measurableSet_lt measurable_const ((Finset.measurable_sum _ (fun i _ =>
      (measurable_const.sub (measurable_snd.comp (measurable_pi_apply i))).pow_const 2)).div_const _)
  have hYProb : μ.real Eᵧ = 0 := by
    have hy : ∀ᵐ S ∂μ, ∀ i, |(S i).2| ≤ 1 := ae_all_iff.mpr fun i =>
      (measurePreserving_eval (fun _ : Fin n => D) i).quasiMeasurePreserving.ae hYB
    have hzero : ∀ᵐ S ∂μ, S ∉ Eᵧ := hy.mono fun S hS => by
      have hP (i : Fin n) : (S i).2^2 ≤ 1 := by
        simpa only [sq_abs,one_pow] using pow_le_pow_left₀ (abs_nonneg _) (hS i) 2
      have h := Finset.sum_le_sum (s := (Finset.univ : Finset (Fin n))) fun i _ => hP i
      simp only [Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul,mul_one] at h
      change ¬1 < empiricalRisk S (fun _ => 0)
      apply not_lt_of_ge
      unfold empiricalRisk
      simp only [zero_sub,neg_sq]
      exact (div_le_div_of_nonneg_right h hnR.le).trans (div_self_le_one _)
    have he := ae_iff.mp hzero
    rw [measureReal_eq_zero_iff]
    simpa only [not_not,Set.setOf_mem_eq] using he
  obtain ⟨E₂,hE₂,hPr₂,hMu⟩ := shallow_relu_bounded_multiplier hd hn D hD hY
    (show 0 < (1:ℝ) by norm_num) hM hMom (show 0 < δ/4 by positivity)
    (show δ/4 ≤ 1 by linarith only [hδ']) hYB
  have hProb : μ.real (Eᵧ ∪ E₂) ≤ δ/4 := by
    have h := (measureReal_union_le (μ := μ) Eᵧ E₂).trans (add_le_add (le_of_eq hYProb) hPr₂)
    simpa only [zero_add] using h
  refine shallow_gaussian_relu_from_label_event hd hn D hD hY hM hMom (le_rfl : (1:ℝ) ≤ L) hL
    hδ hδ₁ θ hθ c hLower hLambda hZ (Eᵧ ∪ E₂) (hYSet.union hE₂) hProb ?_
  intro S hS hx
  have hY : S ∉ Eᵧ := fun h => hS (Or.inl h)
  have hM : S ∉ E₂ := fun h => hS (Or.inr h)
  refine ⟨le_of_not_gt hY,?_⟩
  intro k a ha v
  have he : 1/(δ/4) = 4/δ := by field_simp
  simpa only [Z,u,one_mul,he] using hMu S hM hx a ha v

theorem shallow_gaussian_relu_bounded_teacher_at_scale {d n k : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) (hY : ∀ᵐ z ∂D, |z.2| ≤ 1)
    {δ : ℝ} (hδ : 0 < δ) (hδ₁ : δ < 1/2) (w₀ : Weights d k 0)
    {l : ℝ} (hLower : gaussianWidthLambda d n 1 δ ≤ l) (hLambda : l ≤ 1) :
    let K := gaussianWidthCutoff d n 1
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, ∀ {N : ℕ} (_ : 0 < N) (_ : k ≤ N) {ν : ℝ} (_ : 0 < ν) (_ : ν ≤ 1),
        let f := output (d := d) (N := N) (r := 0) BatchTwoActivation.relu
        let π := gibbs (smallPrior d N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*l*ν/N)
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ risk D (output BatchTwoActivation.relu w₀)+
            128*l*(shallowPathMass w₀+K+1) := by
  intro K
  obtain ⟨θ,c,hθ,hc,hOut⟩ := shallow_relu_path_representation hd w₀
  obtain ⟨E,hE,hP,hGood⟩ := shallow_gaussian_relu_bounded_at_scale hd hn D hD hY hδ hδ₁
    θ hθ c hLower hLambda
  refine ⟨E,hE,hP,?_⟩
  intro S hS N hN hkN ν hν hν₁ f π
  have h := hGood S hS hN hkN hν hν₁
  have he : (fun x => ∑ i,c i*shallowReluRidge (θ i) x) = output BatchTwoActivation.relu w₀ :=
    (funext hOut).symm
  rwa [hc,he] at h

end
end NeuralGeneralization.Agnostic
