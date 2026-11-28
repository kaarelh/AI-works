import NeuralGeneralization.AgnosticGaussianAllWidthComparison
import NeuralGeneralization.AgnosticGaussianMultiplier
import NeuralGeneralization.AgnosticComparatorConcentration

/-! The Gaussian width-only paper's finite-variance shallow ReLU theorem,
with one event at every eligible width and every native prior scale. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set ProbabilityTheory
open BatchTwoContinuous ConcreteModel
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 3800000

theorem shallow_relu_comparator_square_event {d n k : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1)
    (θ : Fin k → Fin (d+1) → ℝ) (hθ : ∀ i, (∑ j, (θ i j)^2) = 1) (c : Fin k → ℝ)
    {t : ℝ} (ht : 0 < t) :
    let g := fun x => ∑ i, c i*shallowReluRidge (θ i) x
    let P := ∑ i, |c i|
    let E₂ := gaussianPopulationSquare D g
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ Real.exp (-t) ∧
      ∀ S ∉ E, gaussianEmpiricalSquare S g ≤ E₂+Real.sqrt (2*(4*P^2)*E₂*t/n)+4*P^2*t/(3*n) := by
  intro g P E₂
  have hP : 0 ≤ P := Finset.sum_nonneg fun _ _ => abs_nonneg _
  by_cases hP₀ : P = 0
  · have hc : ∀ i, c i = 0 := fun i => abs_eq_zero.mp
      ((Finset.sum_eq_zero_iff_of_nonneg (fun j _ => abs_nonneg (c j))).mp hP₀ i (Finset.mem_univ i))
    refine ⟨∅,MeasurableSet.empty,by rw [measureReal_empty]; positivity,?_⟩
    simp [g,hc,hP₀,E₂,gaussianPopulationSquare,gaussianEmpiricalSquare]
  let f (z : RealInput d × ℝ) := (g z.1)^2
  have hg : Measurable g :=
    (continuous_finsetSum _ (fun i _ => (shallowReluRidge_continuous (θ i)).const_mul (c i))).measurable
  have hf : Measurable f := (hg.comp measurable_fst).pow_const _
  have hb : 0 < 4*P^2 := mul_pos (by norm_num) (sq_pos_of_ne_zero hP₀)
  have hB : ∀ᵐ z ∂D, f z ≤ 4*P^2 := hD.mono (fun z hz => by
    have h := pow_le_pow_left₀ (abs_nonneg _) (shallow_relu_ridge_sum_abs_le hd θ hθ c z.1 hz) 2
    rw [sq_abs,mul_pow] at h
    exact h.trans_eq (by ring))
  have h := iid_upper_loss_tail D f hf (fun _ => sq_nonneg _) hn hb ht hB
  let E : Set (Fin n → RealInput d × ℝ) :=
    {S | E₂+Real.sqrt (2*(4*P^2)*E₂*t/n)+4*P^2*t/(3*n) < gaussianEmpiricalSquare S g}
  have hE : MeasurableSet E :=
    measurableSet_lt measurable_const ((Finset.measurable_sum _ (fun i _ =>
      hf.comp (measurable_pi_apply i))).div_const _)
  exact ⟨E,hE,h,fun _ hS => le_of_not_gt hS⟩

private theorem gaussian_width_comparator_deviation {n : ℕ} (hn : 0 < n)
    {P E b l L t Z : ℝ} (hP : 0 ≤ P) (hL : 1 ≤ L)
    (hb : 0 ≤ b) (ht : 0 < t) (hl : 0 < l) (htb : t/n ≤ b)
    (hE₄ : E ≤ 4*(L+1)) (hZ : Z ≤ l/8)
    (hB : (L+1)*b ≤ (l/512)^2) (hP₁ : l*(P+1) ≤ L) :
    Real.sqrt (2*(4*P^2)*E*t/n)+4*P^2*t/(3*n)+2*P*Z ≤ l*P := by
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hProd := mul_le_mul hE₄ htb (show 0 ≤ t/(n:ℝ) by positivity) (by positivity : 0 ≤ 4*(L+1))
  have hProd' := mul_le_mul_of_nonneg_left hProd (show 0 ≤ 2*(4*P^2) by positivity)
  have hScale := mul_le_mul_of_nonneg_left hB (show 0 ≤ 32*P^2 by positivity)
  have hRoot : Real.sqrt (2*(4*P^2)*E*t/n) ≤ l*P/16 := by
    apply Real.sqrt_le_iff.mpr
    refine ⟨by positivity,?_⟩
    have h₀ : 0 ≤ l^2*P^2 := by positivity
    rw [div_eq_mul_inv] at hProd' ⊢
    nlinarith only [hProd',hScale,h₀]
  have hP₂ : l*(P*b) ≤ (l/512)^2 := by
    have h₀ : l*P ≤ L+1 := by linarith only [hP₁,hl]
    have h := mul_le_mul_of_nonneg_right h₀ hb
    exact (by ring : l*(P*b) = l*P*b).trans_le (h.trans hB)
  have hPB : b*P ≤ l/256 := by
    apply le_of_mul_le_mul_left _ hl
    nlinarith only [hP₂,sq_nonneg l]
  have hLin : 4*P^2*t/(3*n) ≤ l*P/16 := by
    have h := mul_le_mul_of_nonneg_left htb (show 0 ≤ 4*P^2/3 by positivity)
    have hP' := mul_le_mul_of_nonneg_right hPB hP
    have hLP := mul_nonneg hl.le hP
    rw [show 4*P^2*t/(3*n) = (4*P^2/3)*(t/n) by field_simp]
    exact h.trans (by nlinarith only [hP',hLP])
  have hY := mul_le_mul_of_nonneg_left hZ (show 0 ≤ 2*P by positivity)
  nlinarith only [hRoot,hLin,hY,mul_nonneg hl.le hP]

theorem shallow_gaussian_relu_from_label_event {d n k : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) (hY : Integrable (fun z => z.2^2) D)
    {M L Z δ : ℝ} (hM : 0 ≤ M) (hMom : (∫ z, z.2^2 ∂D) ≤ M) (hML : M ≤ L) (hL : 1 ≤ L)
    (hδ : 0 < δ) (hδ₁ : δ < 1/2)
    (θ : Fin k → Fin (d+1) → ℝ) (hθ : ∀ i, (∑ j, (θ i j)^2) = 1) (c : Fin k → ℝ)
    {l : ℝ} (hLower : gaussianWidthLambda d n L δ ≤ l) (hLambda : l ≤ 1) (hZ : Z ≤ l/8)
    (Eᵧ : Set (Fin n → RealInput d × ℝ)) (hEᵧ : MeasurableSet Eᵧ) (hPrᵧ : (iid D n).real Eᵧ ≤ δ/4)
    (hGoodᵧ : ∀ S ∉ Eᵧ, (∀ i j, |(S i).1 j| ≤ 1) →
      empiricalRisk S (fun _ => 0) ≤ L ∧
      ∀ {m : ℕ} (θ : Fin m → Fin (d+1) → ℝ) (_ : ∀ i, (∑ j,(θ i j)^2) = 1) (c : Fin m → ℝ),
        let f := fun x => ∑ i,c i*shallowReluRidge (θ i) x
        |gaussianEmpiricalMultiplier S f-gaussianPopulationMultiplier D f| ≤ (∑ i,|c i|)*Z) :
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
  intro K g P
  let b := gaussianWidthSquareScale d n L δ
  let A := 2*reluShellDeviation d 0 n 0 (δ/2)
  let t := Real.log (4/δ)
  let μ := iid D n
  have hδ' : δ ≤ 1 := by linarith only [hδ₁]
  obtain ⟨hA₀,hA,hb,ht,htb,hK₁,hK,hKlog,hlA,hlB⟩ := gaussian_width_scales hd hn hL hδ hδ'
  change 0 ≤ A at hA₀
  change A^2 ≤ b at hA
  change 1/(n:ℝ) ≤ b at hb
  change 0 < t at ht
  change t/(n:ℝ) ≤ b at htb
  change 1 ≤ K at hK₁
  change gaussianJointEnergyCutoff d n ≤ K at hK
  change 61*((d:ℝ)+2)*Real.log (((n:ℝ)+1)*((d:ℝ)+L+1)) ≤ K at hKlog
  have hlA : 512*Real.sqrt ((L+1)*b) ≤ l := hlA.trans hLower
  have hlB : 512*K*b ≤ l := hlB.trans hLower
  obtain ⟨hl,_,_,hLB,_⟩ := gaussian_width_budget hn hL hK₁ hb hLambda hlA hlB
  have hb₀ : 0 ≤ b := (by positivity : 0 ≤ 1/(n:ℝ)).trans hb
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
  obtain ⟨E₁,hE₁,hPr₁,hSq⟩ := shallow_relu_relative_square_event hd hn D hD
    (show 0 < δ/2 by positivity) (by linarith only [hδ'])
  obtain ⟨E₃,hE₃,hPr₃,hG⟩ := shallow_relu_comparator_square_event hd hn D hD θ hθ c ht
  let E := Eₓ ∪ (Eᵧ ∪ (E₁ ∪ E₃))
  have hProb : μ.real E ≤ δ := by
    have hT : Real.exp (-t) = δ/4 := by unfold t; rw [Real.exp_neg,Real.exp_log (by positivity),inv_div]
    have h := (measureReal_union_le (μ := μ) Eₓ _).trans
      (add_le_add (le_of_eq hX) ((measureReal_union_le Eᵧ _).trans
        (add_le_add hPrᵧ ((measureReal_union_le E₁ E₃).trans (add_le_add hPr₁ hPr₃)))))
    rw [hT] at h
    change μ.real E ≤ 0+(δ/4+(δ/2/2+δ/4)) at h
    linarith only [h,hδ]
  refine ⟨E,hXSet.union (hEᵧ.union (hE₁.union hE₃)),hProb,?_⟩
  intro S hS N hN hkN ν hν hν₁ σ f F π
  have hGood : S ∉ Eₓ ∧ S ∉ Eᵧ ∧ S ∉ E₁ ∧ S ∉ E₃ := by
    simpa only [E,mem_union,not_or] using hS
  have hx : ∀ i j, |(S i).1 j| ≤ 1 := not_not.mp hGood.1
  obtain ⟨hL0,hMu⟩ := hGoodᵧ S hGood.2.1 hx
  have hgSq := hG S hGood.2.2.2
  have hgM := hMu θ hθ c
  have hgB (x : RealInput d) (hx : ∀ j, |x j| ≤ 1) : |g x| ≤ 2*P :=
    shallow_relu_ridge_sum_abs_le hd θ hθ c x hx
  have hgMeas : Measurable g :=
    (continuous_finsetSum _ (fun i _ => (shallowReluRidge_continuous (θ i)).const_mul (c i))).measurable
  have hP₀ : 0 ≤ P := Finset.sum_nonneg fun _ _ => abs_nonneg _
  have hgPop := gaussian_finite_variance_population_loss D hY g hgMeas
    (hD.mono (fun z hz => hgB z.1 hz))
  have hComp : risk D g ≤ risk D (fun _ => 0)+1 → l*(P+1) ≤ L →
      empiricalRisk S g-empiricalRisk S (fun _ => 0) ≤ risk D g-risk D (fun _ => 0)+l*P := by
    intro hR hPP
    have hr0 : risk D (fun _ => 0) ≤ M := by simpa [risk] using hMom
    have hgPop₂ : gaussianPopulationSquare D g ≤ 4*(L+1) := by
      have h := hgPop.2
      linarith only [h,hR,hr0,hMom,hML]
    have h := gaussian_width_comparator_deviation hn hP₀ hL hb₀ ht hl htb hgPop₂ hZ hLB hPP
    have hR' := hgPop.1
    have hF' := (gaussian_empirical_loss_centered S g).1
    change |gaussianEmpiricalMultiplier S g-gaussianPopulationMultiplier D g| ≤ P*Z at hgM
    have hM' := (neg_le_abs _).trans hgM
    change gaussianEmpiricalSquare S g ≤ gaussianPopulationSquare D g+
      Real.sqrt (2*(4*P^2)*gaussianPopulationSquare D g*t/n)+4*P^2*t/(3*n) at hgSq
    linarith only [h,hR',hF',hM',hgSq]
  have hN' : 0 < (N:ℝ) := Nat.cast_pos.mpr hN
  have hσ : 0 < σ := Real.sqrt_pos.2 (by positivity)
  have hσ₂ : σ^2 = ν/N := Real.sq_sqrt (by positivity)
  have hSigma : (N:ℝ)*σ^2 ≤ 1 := by
    rw [hσ₂,mul_comm (N:ℝ),div_mul_cancel₀ _ hN'.ne']
    exact hν₁
  have h := shallow_gaussian_relu_oracle_on_event (l := l) hd hn hN hkN D hD hY hM hMom
    hML hσ hSigma hL hK₁ hK hKlog hb hLambda hlA hlB hA₀ hA hZ
    S hx hL0 (hSq S hGood.2.2.1 hx) hMu θ hθ c hComp
  have he : 2*l*σ^2 = 2*l*ν/N := by rw [hσ₂,mul_div_assoc]
  rw [he] at h
  exact h

theorem shallow_gaussian_relu_finite_variance_at_scale {d n k : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) (hY : Integrable (fun z => z.2^2) D)
    {M δ : ℝ} (hM : 0 ≤ M) (hMom : (∫ z, z.2^2 ∂D) ≤ M)
    (hδ : 0 < δ) (hδ₁ : δ < 1/2)
    (θ : Fin k → Fin (d+1) → ℝ) (hθ : ∀ i, (∑ j, (θ i j)^2) = 1) (c : Fin k → ℝ)
    {l : ℝ} (hLower : gaussianWidthLambda d n (8*(M+1)/δ) δ ≤ l) (hLambda : l ≤ 1) :
    let L := 8*(M+1)/δ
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
  let Z := 4*Real.sqrt (M/((n:ℝ)*(δ/8)))
  let μ := iid D n
  have hδ' : δ ≤ 1 := by linarith only [hδ₁]
  have hML : M+1 ≤ L := (by linarith only [hM] : M+1 ≤ 8*(M+1)).trans
    (le_div_self (by positivity) hδ hδ')
  have hL : 1 ≤ L := (by linarith only [hM] : 1 ≤ M+1).trans hML
  obtain ⟨_,_,hb,_,_,hK₁,_,_,hlA,hlB⟩ := gaussian_width_scales hd hn hL hδ hδ'
  have hlA : 512*Real.sqrt ((L+1)*b) ≤ l := hlA.trans hLower
  have hlB : 512*K*b ≤ l := hlB.trans hLower
  obtain ⟨hl,_,_,_,_⟩ := gaussian_width_budget (L := L) (K := K) (b := b) hn hL hK₁ hb hLambda hlA hlB
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hZ : Z ≤ l/8 := by
    have hEq : M/((n:ℝ)*(δ/8)) = (8*M/δ)/(n:ℝ) := by field_simp
    have h := div_le_div_of_nonneg_right (show 8*M/δ ≤ L from
      div_le_div_of_nonneg_right (by linarith) hδ.le) hnR.le
    have h' : L/(n:ℝ) ≤ (L+1)*b := by
      rw [div_eq_mul_one_div]
      exact mul_le_mul (by linarith : L ≤ L+1) hb (by positivity) (by positivity)
    unfold Z
    rw [hEq]
    have hS := Real.sqrt_le_sqrt (h.trans h')
    linarith only [hS,hlA,hl]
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
  obtain ⟨E₂,hE₂,hPr₂,hMu⟩ := shallow_relu_finite_variance_multiplier hd hn D hD hY hM hMom
    (show 0 < δ/8 by positivity)
  have hProb : μ.real (Eᵧ ∪ E₂) ≤ δ/4 := by
    calc
      _ ≤ μ.real Eᵧ + μ.real E₂ := measureReal_union_le _ _
      _ ≤ δ/8+δ/8 := add_le_add hYProb hPr₂
      _ = _ := by ring
  refine shallow_gaussian_relu_from_label_event hd hn D hD hY hM hMom (by linarith only [hML]) hL
    hδ hδ₁ θ hθ c hLower hLambda hZ (Eᵧ ∪ E₂) (hYSet.union hE₂) hProb ?_
  intro S hS hx
  have hY : S ∉ Eᵧ := fun h => hS (Or.inl h)
  have hM : S ∉ E₂ := fun h => hS (Or.inr h)
  exact ⟨le_of_not_gt hY,hMu S hM hx⟩

theorem shallow_gaussian_relu_finite_variance_oracle {d n k : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) (hY : Integrable (fun z => z.2^2) D)
    {M δ : ℝ} (hM : 0 ≤ M) (hMom : (∫ z, z.2^2 ∂D) ≤ M)
    (hδ : 0 < δ) (hδ₁ : δ < 1/2)
    (θ : Fin k → Fin (d+1) → ℝ) (hθ : ∀ i, (∑ j, (θ i j)^2) = 1) (c : Fin k → ℝ)
    (hLambda : gaussianWidthLambda d n (8*(M+1)/δ) δ ≤ 1) :
    let L := 8*(M+1)/δ
    let K := gaussianWidthCutoff d n L
    let l := gaussianWidthLambda d n L δ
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
  exact shallow_gaussian_relu_finite_variance_at_scale hd hn D hD hY hM hMom hδ hδ₁ θ hθ c le_rfl hLambda

end
end NeuralGeneralization.Agnostic
