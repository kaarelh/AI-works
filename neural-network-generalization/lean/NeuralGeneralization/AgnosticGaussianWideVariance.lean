import NeuralGeneralization.AgnosticGaussianWideVarianceTransfer
import NeuralGeneralization.AgnosticGaussianAllWidthRelu

/-! A teacher-independent likelihood at width at least the sample
size, with the fourth logarithmic power of the finite-variance schedule. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open BatchTwoContinuous ConcreteModel
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6800000

def gaussianWideVarianceLambda (d n : ℕ) (L δ : ℝ) : ℝ :=
  let b := gaussianWidthSquareScale d n L δ
  1048576*(Real.sqrt (L*b)+((d:ℝ)+2)*b)

theorem gaussian_wide_variance_scales {d n : ℕ} (hd : 0 < d) (hn : 0 < n)
    {L δ : ℝ} (hL : 1 ≤ L) (hδ : 0 < δ) (hδ₁ : δ ≤ 1) :
    let b := gaussianWidthSquareScale d n L δ
    let l := gaussianWideVarianceLambda d n L δ
    let A := 2*reluShellDeviation d 0 n 0 (δ/2)
    A^2 ≤ b ∧ 1/(n:ℝ) ≤ b ∧ 512*Real.sqrt ((L+1)*b) ≤ l ∧ 512*(512*((d:ℝ)+2))*b ≤ l := by
  intro b l A
  obtain ⟨_,hA,hb,_,_,_,_,_,_,_⟩ := gaussian_width_scales hd hn hL hδ hδ₁
  have hb₀ : 0 ≤ b := (by positivity : 0 ≤ 1/(n:ℝ)).trans hb
  have hL₀ : 0 ≤ L := zero_le_one.trans hL
  have hS : Real.sqrt ((L+1)*b) ≤ 2*Real.sqrt (L*b) := by
    apply (Real.sqrt_le_iff).mpr
    refine ⟨by positivity,?_⟩
    rw [mul_pow,Real.sq_sqrt (mul_nonneg hL₀ hb₀)]
    rw [show (2:ℝ)^2*(L*b) = (4*L)*b by ring]
    exact mul_le_mul_of_nonneg_right (by linarith only [hL]) hb₀
  have hB := mul_nonneg (show 0 ≤ (d:ℝ)+2 by positivity) hb₀
  refine ⟨hA,hb,?_,?_⟩ <;> unfold l gaussianWideVarianceLambda
  · linarith only [hS,hB,Real.sqrt_nonneg (L*b)]
  · linarith only [hB,Real.sqrt_nonneg (L*b)]

theorem shallow_gaussian_relu_wide_finite_variance_near_at_scale {d n k : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) (hY : Integrable (fun z => z.2^2) D)
    {M δ : ℝ} (hM : 0 ≤ M) (hMom : (∫ z,z.2^2 ∂D) ≤ M) (hδ : 0 < δ) (hδ₁ : δ < 1/2)
    (θ : Fin k → Fin (d+1) → ℝ) (hθ : ∀ i, (∑ j,(θ i j)^2) = 1) (c : Fin k → ℝ) {l : ℝ} :
    let L := 8*(M+1)/δ
    let g := fun x => ∑ i,c i*shallowReluRidge (θ i) x
    let P := ∑ i,|c i|
    gaussianWideVarianceLambda d n L δ ≤ l → l ≤ 1 → risk D g ≤ M+1 → l*(P+1) ≤ L →
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, ∀ {N : ℕ}, n ≤ N → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
        let σ := Real.sqrt (ν/N)
        let f := output (d := d) (N := N) (r := 0) BatchTwoActivation.relu
        let F := fun w => empiricalRisk S (f w)
        let π := gibbs (smallPrior d N 0 σ) F (2*l*ν/N)
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ risk D g+
            4096*l*(P+1+((d:ℝ)+2)*Real.log (((n:ℝ)+1)*((d:ℝ)+L+1))) := by
  intro L g P hLower hLambda hR hP
  let b := gaussianWidthSquareScale d n L δ
  let A := 2*reluShellDeviation d 0 n 0 (δ/2)
  let Z := 4*Real.sqrt ((M+1)/((n:ℝ)*(δ/8)))
  let a (z : RealInput d × ℝ) := z.2-g z.1
  let μ := iid D n
  have hδ' : δ ≤ 1 := by linarith only [hδ₁]
  have hML : M+1 ≤ L := (by linarith only [hM] : M+1 ≤ 8*(M+1)).trans
    (le_div_self (by positivity) hδ hδ')
  have hL : 1 ≤ L := (by linarith only [hM] : 1 ≤ M+1).trans hML
  obtain ⟨hA,hb,hlA₀,hlB₀⟩ := gaussian_wide_variance_scales hd hn hL hδ hδ'
  have hlA := hlA₀.trans hLower
  have hlB := hlB₀.trans hLower
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hZ : Z ≤ l/8 := by
    have hEq : (M+1)/((n:ℝ)*(δ/8)) = L/(n:ℝ) := by unfold L; field_simp
    have h' : L/(n:ℝ) ≤ (L+1)*b := by
      rw [div_eq_mul_one_div]
      exact mul_le_mul (by linarith : L ≤ L+1) hb (by positivity) (by positivity)
    unfold Z
    rw [hEq]
    have hS := Real.sqrt_le_sqrt h'
    have hZ₀ := Real.sqrt_nonneg (L/(n:ℝ))
    linarith only [hS,hlA,hZ₀]
  have hP₀ : 0 ≤ P := Finset.sum_nonneg fun _ _ => abs_nonneg _
  have hg : Measurable g :=
    (continuous_finsetSum _ (fun i _ => (shallowReluRidge_continuous (θ i)).const_mul (c i))).measurable
  have ha : Measurable a := measurable_snd.sub (hg.comp measurable_fst)
  have haI : Integrable (fun z => (a z)^2) D := by
    apply ((integrable_const ((2*P)^2)).add hY |>.const_mul 2).mono' (ha.pow_const 2).aestronglyMeasurable
    filter_upwards [hD] with z hz
    have hB := pow_le_pow_left₀ (abs_nonneg _) (shallow_relu_ridge_sum_abs_le hd θ hθ c _ hz) 2
    rw [sq_abs] at hB
    change ‖(z.2-g z.1)^2‖ ≤ 2*((2*P)^2+z.2^2)
    rw [Real.norm_of_nonneg (sq_nonneg _)]
    nlinarith only [hB,sq_nonneg (z.2+g z.1)]
  have haM : (∫ z,(a z)^2 ∂D) ≤ M+1 := by
    have he : (∫ z,(a z)^2 ∂D) = risk D g := by
      unfold a risk
      exact integral_congr_ae (ae_of_all _ fun _ => by ring)
    rw [he]
    exact hR
  let Eₓ : Set (Fin n → RealInput d × ℝ) := {S | ¬ ∀ i j, |(S i).1 j| ≤ 1}
  have hXSet : MeasurableSet Eₓ := by
    change MeasurableSet ({S : Fin n → RealInput d × ℝ | ∀ i j, |(S i).1 j| ≤ 1}ᶜ)
    apply MeasurableSet.compl
    have he : {S : Fin n → RealInput d × ℝ | ∀ i j, |(S i).1 j| ≤ 1} =
        ⋂ (i : Fin n) (j : Fin d), {S | |(S i).1 j| ≤ 1} := by ext S; simp
    rw [he]
    exact MeasurableSet.iInter (fun i => MeasurableSet.iInter (fun j => measurableSet_le
      (show Measurable (fun S : Fin n → RealInput d × ℝ => |(S i).1 j|) from
        ((measurable_pi_apply j).comp (measurable_fst.comp (measurable_pi_apply i))).abs) measurable_const))
  have hX : μ.real Eₓ = 0 := by
    have hae : ∀ᵐ S ∂μ, ∀ i j, |(S i).1 j| ≤ 1 := ae_all_iff.mpr (fun i =>
      (measurePreserving_eval (fun _ : Fin n => D) i).quasiMeasurePreserving.ae hD)
    have hEmpty : Eₓ =ᵐ[μ] (∅ : Set (Fin n → RealInput d × ℝ)) := by
      filter_upwards [hae] with S hS
      apply propext
      change (¬∀ i j, |(S i).1 j| ≤ 1) ↔ False
      exact iff_false_intro (not_not_intro hS)
    rw [measureReal_congr hEmpty,measureReal_empty]
  let Eᵧ : Set (Fin n → RealInput d × ℝ) := {S | L < empiricalRisk S (fun _ => 0)}
  have hYSet : MeasurableSet Eᵧ :=
    measurableSet_lt measurable_const ((Finset.measurable_sum _ (fun i _ =>
      (measurable_const.sub (measurable_snd.comp (measurable_pi_apply i))).pow_const 2)).div_const _)
  obtain ⟨hYI,hYAvg⟩ := iid_empirical_label_second_moment hn D hY
  have hYProb : μ.real Eᵧ ≤ δ/8 := by
    have hMarkov := markov_real_event μ hYI (ae_of_all _ (fun S =>
      div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (Nat.cast_nonneg _))) hYSet
      (show 0 < L by linarith only [hL]) (fun _ h => (show L < _ from h).le)
    rw [hYAvg] at hMarkov
    apply hMarkov.trans
    apply (div_le_iff₀ (show 0 < L by linarith only [hL])).2
    have he : δ/8*L = M+1 := by unfold L; field_simp
    rw [he]
    linarith only [hMom]
  obtain ⟨E₁,hE₁,hPr₁,hSq⟩ := shallow_relu_relative_square_event hd hn D hD
    (show 0 < δ/2 by positivity) (by linarith only [hδ'])
  obtain ⟨E₂,hE₂,hPr₂,hMu⟩ := shallow_relu_relabel_multiplier_event hd hn D hD a ha haI
    (show 0 ≤ M+1 by linarith only [hM]) haM (show 0 < δ/8 by positivity)
  let E := Eₓ ∪ (Eᵧ ∪ (E₁ ∪ E₂))
  have hProb : μ.real E ≤ δ := by
    have h := (measureReal_union_le (μ := μ) Eₓ _).trans
      (add_le_add (le_of_eq hX) ((measureReal_union_le Eᵧ _).trans
        (add_le_add hYProb ((measureReal_union_le E₁ E₂).trans (add_le_add hPr₁ hPr₂)))))
    exact h.trans (by linarith only [hδ])
  refine ⟨E,hXSet.union (hYSet.union (hE₁.union hE₂)),hProb,?_⟩
  intro S hS N hnN ν hν hν₁ σ f F π
  have hN := hn.trans_le hnN
  have hGood : S ∉ Eₓ ∧ S ∉ Eᵧ ∧ S ∉ E₁ ∧ S ∉ E₂ := by
    simpa only [E,mem_union,not_or] using hS
  have hx : ∀ i j, |(S i).1 j| ≤ 1 := not_not.mp hGood.1
  have hL₀ : empiricalRisk S (fun _ => 0) ≤ L := le_of_not_gt hGood.2.1
  have hσ : 0 < σ := Real.sqrt_pos.2 (by positivity)
  have hσ₂ : σ^2 = ν/N := Real.sq_sqrt (by positivity)
  have hScale : (N:ℝ)*σ^2 ≤ 1 := by
    rw [hσ₂,mul_comm (N:ℝ),div_mul_cancel₀ _ (Nat.cast_ne_zero.mpr hN.ne')]
    exact hν₁
  have h := shallow_gaussian_relu_wide_variance_on_event hd hn hN hnN D hD hY hM hMom
    (by linarith only [hML]) hσ hScale hL hb hLambda hlA hlB hA hZ S hx hL₀ θ hθ c
    hP haI (hSq S hGood.2.2.1 hx) (hMu S hGood.2.2.2 hx)
  have he : 2*l*σ^2 = 2*l*ν/N := by rw [hσ₂,mul_div_assoc]
  rw [he] at h
  exact h


theorem shallow_gaussian_relu_wide_finite_variance_near {d n k : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) (hY : Integrable (fun z => z.2^2) D)
    {M δ : ℝ} (hM : 0 ≤ M) (hMom : (∫ z,z.2^2 ∂D) ≤ M) (hδ : 0 < δ) (hδ₁ : δ < 1/2)
    (θ : Fin k → Fin (d+1) → ℝ) (hθ : ∀ i, (∑ j,(θ i j)^2) = 1) (c : Fin k → ℝ) :
    let L := 8*(M+1)/δ
    let l := gaussianWideVarianceLambda d n L δ
    let g := fun x => ∑ i,c i*shallowReluRidge (θ i) x
    let P := ∑ i,|c i|
    l ≤ 1 → risk D g ≤ M+1 → l*(P+1) ≤ L →
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, ∀ {N : ℕ}, n ≤ N → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
        let σ := Real.sqrt (ν/N)
        let f := output (d := d) (N := N) (r := 0) BatchTwoActivation.relu
        let F := fun w => empiricalRisk S (f w)
        let π := gibbs (smallPrior d N 0 σ) F (2*l*ν/N)
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ risk D g+
            4096*l*(P+1+((d:ℝ)+2)*Real.log (((n:ℝ)+1)*((d:ℝ)+L+1))) := by
  intro L l g P
  exact shallow_gaussian_relu_wide_finite_variance_near_at_scale hd hn D hD hY hM hMom hδ hδ₁ θ hθ c le_rfl

theorem shallow_gaussian_relu_wide_finite_variance_at_scale {d n k : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) (hY : Integrable (fun z => z.2^2) D)
    {M δ : ℝ} (hM : 0 ≤ M) (hMom : (∫ z,z.2^2 ∂D) ≤ M) (hδ : 0 < δ) (hδ₁ : δ < 1/2)
    (θ : Fin k → Fin (d+1) → ℝ) (hθ : ∀ i, (∑ j,(θ i j)^2) = 1) (c : Fin k → ℝ) {l : ℝ} :
    let L := 8*(M+1)/δ
    let g := fun x => ∑ i,c i*shallowReluRidge (θ i) x
    let P := ∑ i,|c i|
    gaussianWideVarianceLambda d n L δ ≤ l → l ≤ 1 →
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, ∀ {N : ℕ}, n ≤ N → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
        let σ := Real.sqrt (ν/N)
        let f := output (d := d) (N := N) (r := 0) BatchTwoActivation.relu
        let F := fun w => empiricalRisk S (f w)
        let π := gibbs (smallPrior d N 0 σ) F (2*l*ν/N)
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ risk D g+
            4097*l*(P+1+((d:ℝ)+2)*Real.log (((n:ℝ)+1)*((d:ℝ)+L+1))) := by
  intro L g P hLower hLambda
  let J := ((d:ℝ)+2)*Real.log (((n:ℝ)+1)*((d:ℝ)+L+1))
  have hδ' : δ ≤ 1 := by linarith only [hδ₁]
  have hML : M+1 ≤ L := (by linarith only [hM] : M+1 ≤ 8*(M+1)).trans
    (le_div_self (by positivity) hδ hδ')
  have hL : 1 ≤ L := (by linarith only [hM] : 1 ≤ M+1).trans hML
  obtain ⟨_,_,hA₀,hB₀⟩ := gaussian_wide_variance_scales hd hn hL hδ hδ'
  have hA := hA₀.trans hLower
  have hB := hB₀.trans hLower
  have hK : 1 ≤ 512*((d:ℝ)+2) := by linarith only [Nat.cast_nonneg (α := ℝ) d]
  have hb : 1/(n:ℝ) ≤ gaussianWidthSquareScale d n L δ :=
    (gaussian_wide_variance_scales hd hn hL hδ hδ').2.1
  have hl := (gaussian_width_budget hn hL hK hb hLambda hA hB).1
  have hJ : 0 ≤ J := by
    unfold J
    apply mul_nonneg (by positivity)
    apply Real.log_nonneg
    exact one_le_mul_of_one_le_of_one_le (by linarith only [Nat.cast_nonneg (α := ℝ) n])
      (by linarith only [hL,Nat.cast_nonneg (α := ℝ) d])
  have hP₀ : 0 ≤ P := Finset.sum_nonneg fun _ _ => abs_nonneg _
  by_cases h : risk D g ≤ M+1 ∧ l*(P+1) ≤ L
  · obtain ⟨E,hE,hPr,hEv⟩ := shallow_gaussian_relu_wide_finite_variance_near_at_scale hd hn D hD hY
      hM hMom hδ hδ₁ θ hθ c hLower hLambda h.1 h.2
    refine ⟨E,hE,hPr,?_⟩
    intro S hS N hN ν hν hν₁ σ f F π
    obtain ⟨hMean,hBound⟩ := hEv S hS hN hν hν₁
    refine ⟨hMean,hBound.trans ?_⟩
    change risk D g+4096*l*(P+1+J) ≤ risk D g+4097*l*(P+1+J)
    nlinarith only [mul_nonneg hl.le hP₀,mul_nonneg hl.le hJ,hl]
  · let g₀ : RealInput d → ℝ := fun _ => 0
    have hR₀ : risk D g₀ ≤ M := by simpa only [g₀,risk,zero_sub,neg_sq] using hMom
    have h0 : l*(0+1) ≤ L := by linarith only [hL,hLambda]
    obtain ⟨E,hE,hPr,hEv⟩ := shallow_gaussian_relu_wide_finite_variance_near_at_scale (k := 0) hd hn D hD hY
      hM hMom hδ hδ₁ (fun i => i.elim0) (fun i => i.elim0) (fun i => i.elim0) hLower hLambda
      (by simpa using hR₀.trans (le_add_of_nonneg_right zero_le_one)) (by simpa using h0)
    refine ⟨E,hE,hPr,?_⟩
    intro S hS N hN ν hν hν₁ σ f F π
    obtain ⟨hMean,hBound⟩ := hEv S hS hN hν hν₁
    refine ⟨hMean,hBound.trans ?_⟩
    have hRg₀ : 0 ≤ risk D g := integral_nonneg fun _ => sq_nonneg _
    have hComp : risk D g₀ ≤ risk D g+l*(P+1) := by
      by_cases ha : risk D g ≤ M+1
      · have hp : L < l*(P+1) := lt_of_not_ge (fun hh => h ⟨ha,hh⟩)
        linarith only [hR₀,hML,hp,hRg₀]
      · linarith only [lt_of_not_ge ha,hR₀,mul_nonneg hl.le hP₀,hl]
    simp only [Finset.univ_eq_empty,Finset.sum_empty,zero_add]
    change risk D g₀+4096*l*(1+J) ≤ risk D g+4097*l*(P+1+J)
    nlinarith only [hComp,mul_nonneg hl.le hP₀,mul_nonneg hl.le hJ,hl]


theorem shallow_gaussian_relu_wide_finite_variance_oracle {d n k : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) (hY : Integrable (fun z => z.2^2) D)
    {M δ : ℝ} (hM : 0 ≤ M) (hMom : (∫ z,z.2^2 ∂D) ≤ M) (hδ : 0 < δ) (hδ₁ : δ < 1/2)
    (θ : Fin k → Fin (d+1) → ℝ) (hθ : ∀ i, (∑ j,(θ i j)^2) = 1) (c : Fin k → ℝ) :
    let L := 8*(M+1)/δ
    let l := gaussianWideVarianceLambda d n L δ
    let g := fun x => ∑ i,c i*shallowReluRidge (θ i) x
    let P := ∑ i,|c i|
    l ≤ 1 →
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, ∀ {N : ℕ}, n ≤ N → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
        let σ := Real.sqrt (ν/N)
        let f := output (d := d) (N := N) (r := 0) BatchTwoActivation.relu
        let F := fun w => empiricalRisk S (f w)
        let π := gibbs (smallPrior d N 0 σ) F (2*l*ν/N)
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ risk D g+
            4097*l*(P+1+((d:ℝ)+2)*Real.log (((n:ℝ)+1)*((d:ℝ)+L+1))) := by
  intro L l g P
  exact shallow_gaussian_relu_wide_finite_variance_at_scale hd hn D hD hY hM hMom hδ hδ₁ θ hθ c le_rfl

theorem shallow_gaussian_relu_wide_finite_variance_teacher_at_scale {d n k : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) (hY : Integrable (fun z => z.2^2) D)
    {M δ : ℝ} (hM : 0 ≤ M) (hMom : (∫ z,z.2^2 ∂D) ≤ M) (hδ : 0 < δ) (hδ₁ : δ < 1/2)
    (w₀ : Weights d k 0) {l : ℝ} :
    let L := 8*(M+1)/δ
    let g := output BatchTwoActivation.relu w₀
    gaussianWideVarianceLambda d n L δ ≤ l → l ≤ 1 →
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, ∀ {N : ℕ}, n ≤ N → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
        let σ := Real.sqrt (ν/N)
        let f := output (d := d) (N := N) (r := 0) BatchTwoActivation.relu
        let F := fun w => empiricalRisk S (f w)
        let π := gibbs (smallPrior d N 0 σ) F (2*l*ν/N)
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ risk D g+
            4097*l*(shallowPathMass w₀+1+((d:ℝ)+2)*Real.log (((n:ℝ)+1)*((d:ℝ)+L+1))) := by
  intro L g hLower hL
  obtain ⟨θ,c,hθ,hP,he⟩ := shallow_relu_path_representation hd w₀
  have h := shallow_gaussian_relu_wide_finite_variance_at_scale hd hn D hD hY hM hMom hδ hδ₁ θ hθ c hLower hL
  rw [hP,← funext he] at h
  exact h

theorem shallow_gaussian_relu_wide_finite_variance_teacher {d n k : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) (hY : Integrable (fun z => z.2^2) D)
    {M δ : ℝ} (hM : 0 ≤ M) (hMom : (∫ z,z.2^2 ∂D) ≤ M) (hδ : 0 < δ) (hδ₁ : δ < 1/2)
    (w₀ : Weights d k 0) :
    let L := 8*(M+1)/δ
    let l := gaussianWideVarianceLambda d n L δ
    let g := output BatchTwoActivation.relu w₀
    l ≤ 1 →
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, ∀ {N : ℕ}, n ≤ N → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
        let σ := Real.sqrt (ν/N)
        let f := output (d := d) (N := N) (r := 0) BatchTwoActivation.relu
        let F := fun w => empiricalRisk S (f w)
        let π := gibbs (smallPrior d N 0 σ) F (2*l*ν/N)
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ risk D g+
            4097*l*(shallowPathMass w₀+1+((d:ℝ)+2)*Real.log (((n:ℝ)+1)*((d:ℝ)+L+1))) := by
  intro L l g
  exact shallow_gaussian_relu_wide_finite_variance_teacher_at_scale hd hn D hD hY hM hMom hδ hδ₁ w₀ le_rfl


end
end NeuralGeneralization.Agnostic
