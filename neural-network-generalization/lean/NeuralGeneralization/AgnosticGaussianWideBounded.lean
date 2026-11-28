import NeuralGeneralization.AgnosticGaussianWideVariance
import NeuralGeneralization.AgnosticGaussianMultiplierExponential

/-! Coefficient-one Gaussian midpoint oracle with bounded labels.
The likelihood is fixed before the comparison function is chosen. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open BatchTwoContinuous ConcreteModel
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6800000

theorem shallow_relu_relabel_bounded_multiplier_event {d n : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1)
    (a : RealInput d × ℝ → ℝ) (ha : Measurable a) (h₂ : Integrable (fun p => (a p)^2) D)
    {U M δ : ℝ} (hU : 0 < U) (hBound : ∀ᵐ p ∂D, |a p| ≤ U)
    (hM : 0 ≤ M) (hMom : (∫ z,(a z)^2 ∂D) ≤ M) (hδ : 0 < δ) (hδ₁ : δ ≤ 1) :
    let Q := D.map (rawRelabel a)
    let u := 1+Real.log (1/δ)
    let B := 8*(Real.sqrt (M*u/n)+U*u/n)
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, (∀ i j, |(S i).1 j| ≤ 1) →
        ∀ {k : ℕ} (θ : Fin k → Fin (d+1) → ℝ) (_ : ∀ i, (∑ j,(θ i j)^2) = 1) (c : Fin k → ℝ),
          let f := fun x => ∑ i,c i*shallowReluRidge (θ i) x
          |gaussianEmpiricalMultiplier (fun i => rawRelabel a (S i)) f-gaussianPopulationMultiplier Q f| ≤
            (∑ i,|c i|)*B := by
  intro Q u B
  let Φ := rawRelabel a
  let Ψ (S : Fin n → RealInput d × ℝ) (i : Fin n) := Φ (S i)
  have hΦ : Measurable Φ := raw_relabel_measurable ha
  have hΨ : Measurable Ψ := measurable_pi_iff.mpr fun i => hΦ.comp (measurable_pi_apply i)
  letI : IsProbabilityMeasure Q := Measure.isProbabilityMeasure_map hΦ.aemeasurable
  have hD' := raw_relabel_preserves_cube D hD ha
  obtain ⟨hI,hE₂⟩ := raw_relabel_second_moment D ha h₂
  have hB' : ∀ᵐ z ∂Q, |z.2| ≤ U :=
    (ae_map_iff hΦ.aemeasurable (measurableSet_le measurable_snd.abs measurable_const)).2 hBound
  obtain ⟨E,hE,hPr,hEv⟩ :=
    shallow_relu_bounded_multiplier hd hn Q hD' hI hU hM (hE₂.le.trans hMom) hδ hδ₁ hB'
  refine ⟨Ψ ⁻¹' E,hE.preimage hΨ,?_,?_⟩
  · have hMap : (iid D n).map Ψ = iid Q n := raw_relabel_iid D ha n
    rw [Measure.real,← Measure.map_apply hΨ hE,hMap]
    exact hPr
  · intro S hS hx k θ hθ c
    exact hEv (Ψ S) hS hx θ hθ c

theorem gaussian_bounded_label_second_moment {X : Type*} [MeasurableSpace X]
    (D : Measure (X × ℝ)) [IsProbabilityMeasure D] (hB : ∀ᵐ z ∂D, |z.2| ≤ 1) :
    Integrable (fun z => z.2^2) D ∧ (∫ z,z.2^2 ∂D) ≤ 1 := by
  have h : ∀ᵐ z ∂D, z.2^2 ≤ 1 := hB.mono fun z hz => by
    simpa only [sq_abs,one_pow] using pow_le_pow_left₀ (abs_nonneg _) hz 2
  have hI : Integrable (fun z => z.2^2) D := (integrable_const (1:ℝ)).mono'
    (measurable_snd.pow_const 2).aestronglyMeasurable
    (h.mono fun z hz => by rw [Real.norm_of_nonneg (sq_nonneg _)]; exact hz)
  exact ⟨hI,(integral_mono_ae hI (integrable_const _) h).trans_eq (by simp)⟩

theorem gaussian_bounded_wide_multiplier_budget {n : ℕ} (hn : 0 < n) {l b t P : ℝ}
    (hl : 0 < l) (ht : 1 ≤ t) (hP : 0 ≤ P) (hPP : l*(P+1) ≤ 1)
    (htb : t/(n:ℝ) ≤ b) (hLB : 2*b ≤ (l/512)^2) :
    let u := 1+t
    8*(Real.sqrt (2*u/n)+(2*P+1)*u/n) ≤ l/8 := by
  intro u
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hU : u ≤ 2*t := by unfold u; linarith only [ht]
  have hT₀ : 0 ≤ t/(n:ℝ) := by positivity
  have hb := hT₀.trans htb
  have hUb : u/(n:ℝ) ≤ 2*b := by
    have h := div_le_div_of_nonneg_right hU hnR.le
    rw [mul_div_assoc] at h
    exact h.trans (mul_le_mul_of_nonneg_left htb (by norm_num))
  have hR : Real.sqrt (2*u/n) ≤ l/256 := by
    rw [mul_div_assoc]
    apply Real.sqrt_le_iff.mpr
    refine ⟨by positivity,?_⟩
    have h := mul_le_mul_of_nonneg_left hUb (by norm_num : (0:ℝ) ≤ 2)
    nlinarith only [h,hLB,sq_nonneg l]
  have hP' : (2*P+1)*u/n ≤ l/512 := by
    rw [mul_div_assoc]
    apply le_of_mul_le_mul_left _ hl
    have h := mul_le_mul_of_nonneg_left hUb (show 0 ≤ l*(2*P+1) by positivity)
    have hx : l*(2*P+1) ≤ 2 := by linarith only [hPP,hl]
    have hy := mul_le_mul_of_nonneg_right hx (show 0 ≤ 2*b by positivity)
    nlinarith only [h,hy,hLB,sq_nonneg l]
  linarith only [hR,hP',hl]

def gaussianWideBoundedSquareScale (d n : ℕ) (δ : ℝ) : ℝ :=
  16*gaussianWidthSquareScale d n 0 δ

def gaussianWideBoundedLambda (d n : ℕ) (δ : ℝ) : ℝ :=
  let b := gaussianWideBoundedSquareScale d n δ
  1048576*(Real.sqrt b+((d:ℝ)+2)*b)

theorem gaussian_wide_bounded_scales {d n : ℕ} (hd : 0 < d) (hn : 0 < n)
    {δ : ℝ} (hδ : 0 < δ) (hδ' : δ ≤ 1) :
    let b := gaussianWideBoundedSquareScale d n δ
    let l := gaussianWideBoundedLambda d n δ
    let A := 2*reluShellDeviation d 0 n 0 (δ/2)
    A^2 ≤ b ∧ 1/(n:ℝ) ≤ b ∧ Real.log (4/δ)/(n:ℝ) ≤ b ∧
      512*Real.sqrt ((1+1)*b) ≤ l ∧ 512*(512*((d:ℝ)+2))*b ≤ l := by
  intro b l A
  let x := gaussianWidthBase d n 0/δ
  let y := gaussianWidthBase d n 1/δ
  have hn₁ : 1 ≤ (n:ℝ)+1 := by linarith only [Nat.cast_nonneg (α := ℝ) n]
  have hd₀ : 0 ≤ (d:ℝ) := Nat.cast_nonneg _
  have hd₁ : 1 ≤ (d:ℝ)+1 := by linarith only [hd₀]
  have hx : 2 ≤ x := by
    have h : (2:ℝ) ≤ Real.exp 1 := by linarith only [Real.add_one_le_exp (1:ℝ)]
    unfold x gaussianWidthBase
    simp only [add_zero]
    exact (h.trans ((le_mul_of_one_le_right (Real.exp_nonneg _) hn₁).trans
      (le_mul_of_one_le_right (by positivity) hd₁))).trans (le_div_self (by positivity) hδ hδ')
  have hxy : x ≤ y := by
    unfold x y gaussianWidthBase
    exact div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_left (by linarith)
      (by positivity)) hδ.le
  have hy : y ≤ 2*x := by
    have h : (d:ℝ)+1+1 ≤ 2*((d:ℝ)+0+1) := by linarith only [hd₀]
    have hMul := div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_left h
      (show 0 ≤ Real.exp 1*((n:ℝ)+1) by positivity)) hδ.le
    exact hMul.trans_eq (by unfold x gaussianWidthBase; ring)
  have hLog : Real.log y ≤ 2*Real.log x := by
    have hx' : 0 < x := by linarith only [hx]
    have hyx : y ≤ x^2 := hy.trans ((mul_le_mul_of_nonneg_right hx hx'.le).trans_eq (by ring))
    have h := Real.log_le_log (hx'.trans_le hxy) hyx
    rw [Real.log_pow] at h
    exact h
  have hy₀ : 0 ≤ Real.log y := Real.log_nonneg (by linarith only [hx,hxy])
  have h₂ : gaussianWidthSquareScale d n 1 δ ≤ b := by
    change 10^16*(Real.log y)^4/(n:ℝ) ≤ 16*(10^16*(Real.log x)^4/(n:ℝ))
    exact (div_le_div_of_nonneg_right
      (mul_le_mul_of_nonneg_left (pow_le_pow_left₀ hy₀ hLog 4) (by norm_num))
      (Nat.cast_nonneg _)).trans_eq (by ring)
  obtain ⟨_,h₁,hb,_,htb,_,_,_,_,_⟩ := gaussian_width_scales hd hn (le_rfl : (1:ℝ) ≤ 1) hδ hδ'
  have hb₀ : 0 ≤ b := (by positivity : 0 ≤ 1/(n:ℝ)).trans (hb.trans h₂)
  have hS : Real.sqrt ((1+1)*b) ≤ 2*Real.sqrt b := by
    apply (Real.sqrt_le_iff).mpr
    refine ⟨by positivity,?_⟩
    rw [mul_pow,Real.sq_sqrt hb₀]
    nlinarith only [hb₀]
  have hB := mul_nonneg (show 0 ≤ (d:ℝ)+2 by positivity) hb₀
  refine ⟨h₁.trans h₂,hb.trans h₂,htb.trans h₂,?_,?_⟩
  · change _ ≤ 1048576*(Real.sqrt b+((d:ℝ)+2)*b)
    linarith only [hS,hB,Real.sqrt_nonneg b]
  · change _ ≤ 1048576*(Real.sqrt b+((d:ℝ)+2)*b)
    linarith only [hB,Real.sqrt_nonneg b]

theorem shallow_gaussian_relu_wide_bounded_near_at_scale {d n k : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) (hLabels : ∀ᵐ z ∂D, |z.2| ≤ 1)
    {δ : ℝ} (hδ : 0 < δ) (hδ₁ : δ < 1/2)
    (θ : Fin k → Fin (d+1) → ℝ) (hθ : ∀ i, (∑ j,(θ i j)^2) = 1) (c : Fin k → ℝ)
    {l : ℝ} (hLower : gaussianWideBoundedLambda d n δ ≤ l) :
    let L := (1:ℝ)
    let g := fun x => ∑ i,c i*shallowReluRidge (θ i) x
    let P := ∑ i,|c i|
    l ≤ 1 → risk D g ≤ 2 → l*(P+1) ≤ L →
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, ∀ {N : ℕ}, n ≤ N → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
        let σ := Real.sqrt (ν/N)
        let f := output (d := d) (N := N) (r := 0) BatchTwoActivation.relu
        let F := fun w => empiricalRisk S (f w)
        let π := gibbs (smallPrior d N 0 σ) F (2*l*ν/N)
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ risk D g+
            4096*l*(P+1+((d:ℝ)+2)*Real.log (((n:ℝ)+1)*((d:ℝ)+L+1))) := by
  intro L g P hLambda hR hP
  let b := gaussianWideBoundedSquareScale d n δ
  let A := 2*reluShellDeviation d 0 n 0 (δ/2)
  let U := 2*P+1
  let t := Real.log (4/δ)
  let Z := 8*(Real.sqrt (2*(1+t)/n)+U*(1+t)/n)
  let a (z : RealInput d × ℝ) := z.2-g z.1
  let μ := iid D n
  have hδ' : δ ≤ 1 := by linarith only [hδ₁]
  have hL : 1 ≤ L := le_rfl
  obtain ⟨hY,hMom⟩ := gaussian_bounded_label_second_moment D hLabels
  obtain ⟨hA,hb,htb,hlA,hlB⟩ := gaussian_wide_bounded_scales hd hn hδ hδ'
  have hK : 1 ≤ 512*((d:ℝ)+2) := by linarith only [Nat.cast_nonneg (α := ℝ) d]
  obtain ⟨hl,_,_,hLB,_⟩ := gaussian_width_budget hn hL hK hb hLambda (hlA.trans hLower) (hlB.trans hLower)
  have ht : 1 ≤ t := by
    have hneg := Real.log_le_sub_one_of_pos (by norm_num : (0:ℝ) < (2:ℝ)⁻¹)
    rw [Real.log_inv] at hneg
    have h₂ : (1:ℝ)/2 ≤ Real.log 2 := by norm_num at hneg ⊢; linarith only [hneg]
    have h₄ : Real.log 4 ≤ t := Real.log_le_log (by norm_num) (le_div_self (by norm_num) hδ hδ')
    rw [show (4:ℝ)=2^2 by norm_num,Real.log_pow] at h₄
    norm_num only [Nat.cast_ofNat] at h₄
    linarith only [h₂,h₄]
  have hP₀ : 0 ≤ P := Finset.sum_nonneg fun _ _ => abs_nonneg _
  have hLB' : 2*b ≤ (l/512)^2 := by
    change (L+1)*b ≤ (l/512)^2 at hLB
    norm_num [L] at hLB
    exact hLB
  have hZ : Z ≤ l/8 := gaussian_bounded_wide_multiplier_budget hn hl ht hP₀ hP htb hLB'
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
  have haM : (∫ z,(a z)^2 ∂D) ≤ 2 := by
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
  have hYProb : μ.real Eᵧ = 0 := by
    have hae : ∀ᵐ S ∂μ, ∀ i, |(S i).2| ≤ 1 := ae_all_iff.mpr (fun i =>
      (measurePreserving_eval (fun _ : Fin n => D) i).quasiMeasurePreserving.ae hLabels)
    have hZero : Eᵧ =ᵐ[μ] (∅ : Set (Fin n → RealInput d × ℝ)) := by
      filter_upwards [hae] with S hS
      have h : empiricalRisk S (fun _ => 0) ≤ L := by
        unfold empiricalRisk
        simp only [zero_sub,neg_sq]
        apply (div_le_iff₀ (Nat.cast_pos.mpr hn : (0:ℝ) < n)).mpr
        have hBound := Finset.sum_le_sum (s := Finset.univ) (fun i _ => by
          simpa only [sq_abs,one_pow] using pow_le_pow_left₀ (abs_nonneg _) (hS i) 2)
        simpa [L] using hBound
      apply propext
      exact iff_false_intro (not_lt.mpr h)
    rw [measureReal_congr hZero,measureReal_empty]
  obtain ⟨E₁,hE₁,hPr₁,hSq⟩ := shallow_relu_relative_square_event hd hn D hD
    (show 0 < δ/2 by positivity) (by linarith only [hδ'])
  have hBound : ∀ᵐ z ∂D, |a z| ≤ U := by
    filter_upwards [hD,hLabels] with z hz hZ
    exact (abs_sub _ _).trans ((add_le_add hZ (shallow_relu_ridge_sum_abs_le hd θ hθ c _ hz)).trans_eq (by unfold U; ring))
  obtain ⟨E₂,hE₂,hPr₂,hMu⟩ := shallow_relu_relabel_bounded_multiplier_event hd hn D hD a ha haI
    (show 0 < U by unfold U; positivity) hBound (by norm_num) haM
    (show 0 < δ/4 by positivity) (show δ/4 ≤ 1 by linarith only [hδ'])
  have hLog : Real.log (1/(δ/4)) = t := by
    unfold t
    congr 1
    field_simp
  simp_rw [hLog] at hMu
  let E := Eₓ ∪ (Eᵧ ∪ (E₁ ∪ E₂))
  have hProb : μ.real E ≤ δ := by
    have h := (measureReal_union_le (μ := μ) Eₓ _).trans
      (add_le_add (le_of_eq hX) ((measureReal_union_le Eᵧ _).trans
        (add_le_add (le_of_eq hYProb) ((measureReal_union_le E₁ E₂).trans (add_le_add hPr₁ hPr₂)))))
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
  have h := shallow_gaussian_relu_wide_variance_on_event hd hn hN hnN D hD hY (show (0:ℝ) ≤ 1 by norm_num) hMom
    (show (1:ℝ) ≤ L from le_rfl) hσ hScale hL hb hLambda (hlA.trans hLower) (hlB.trans hLower) hA hZ S hx hL₀ θ hθ c
    hP haI (hSq S hGood.2.2.1 hx) (hMu S hGood.2.2.2 hx)
  have he : 2*l*σ^2 = 2*l*ν/N := by rw [hσ₂,mul_div_assoc]
  rw [he] at h
  exact h

theorem shallow_gaussian_relu_wide_bounded_near {d n k : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) (hLabels : ∀ᵐ z ∂D, |z.2| ≤ 1)
    {δ : ℝ} (hδ : 0 < δ) (hδ₁ : δ < 1/2)
    (θ : Fin k → Fin (d+1) → ℝ) (hθ : ∀ i, (∑ j,(θ i j)^2) = 1) (c : Fin k → ℝ) :
    let L := (1:ℝ)
    let l := gaussianWideBoundedLambda d n δ
    let g := fun x => ∑ i,c i*shallowReluRidge (θ i) x
    let P := ∑ i,|c i|
    l ≤ 1 → risk D g ≤ 2 → l*(P+1) ≤ L →
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, ∀ {N : ℕ}, n ≤ N → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
        let σ := Real.sqrt (ν/N)
        let f := output (d := d) (N := N) (r := 0) BatchTwoActivation.relu
        let F := fun w => empiricalRisk S (f w)
        let π := gibbs (smallPrior d N 0 σ) F (2*l*ν/N)
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ risk D g+
            4096*l*(P+1+((d:ℝ)+2)*Real.log (((n:ℝ)+1)*((d:ℝ)+L+1))) := by
  intro L l g P hL hR hP
  exact shallow_gaussian_relu_wide_bounded_near_at_scale hd hn D hD hLabels hδ hδ₁ θ hθ c
    (show gaussianWideBoundedLambda d n δ ≤ l from le_rfl) hL hR hP

theorem shallow_gaussian_relu_wide_bounded_oracle_at_scale {d n k : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) (hLabels : ∀ᵐ z ∂D, |z.2| ≤ 1)
    {δ : ℝ} (hδ : 0 < δ) (hδ₁ : δ < 1/2)
    (θ : Fin k → Fin (d+1) → ℝ) (hθ : ∀ i, (∑ j,(θ i j)^2) = 1) (c : Fin k → ℝ)
    {l : ℝ} (hLower : gaussianWideBoundedLambda d n δ ≤ l) :
    let L := (1:ℝ)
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
  intro L g P hLambda
  let J := ((d:ℝ)+2)*Real.log (((n:ℝ)+1)*((d:ℝ)+L+1))
  have hδ' : δ ≤ 1 := by linarith only [hδ₁]
  have hL : 1 ≤ L := le_rfl
  obtain ⟨_,hMom⟩ := gaussian_bounded_label_second_moment D hLabels
  obtain ⟨_,hb,_,hA,hB⟩ := gaussian_wide_bounded_scales hd hn hδ hδ'
  have hK : 1 ≤ 512*((d:ℝ)+2) := by linarith only [Nat.cast_nonneg (α := ℝ) d]
  have hl := (gaussian_width_budget hn hL hK hb hLambda (hA.trans hLower) (hB.trans hLower)).1
  have hJ : 0 ≤ J := by
    unfold J
    apply mul_nonneg (by positivity)
    apply Real.log_nonneg
    exact one_le_mul_of_one_le_of_one_le (by linarith only [Nat.cast_nonneg (α := ℝ) n])
      (by linarith only [hL,Nat.cast_nonneg (α := ℝ) d])
  have hP₀ : 0 ≤ P := Finset.sum_nonneg fun _ _ => abs_nonneg _
  by_cases h : risk D g ≤ 2 ∧ l*(P+1) ≤ L
  · obtain ⟨E,hE,hPr,hEv⟩ := shallow_gaussian_relu_wide_bounded_near_at_scale hd hn D hD hLabels hδ hδ₁ θ hθ c hLower hLambda h.1 h.2
    refine ⟨E,hE,hPr,?_⟩
    intro S hS N hN ν hν hν₁ σ f F π
    obtain ⟨hMean,hBound⟩ := hEv S hS hN hν hν₁
    refine ⟨hMean,hBound.trans ?_⟩
    change risk D g+4096*l*(P+1+J) ≤ risk D g+4097*l*(P+1+J)
    nlinarith only [mul_nonneg hl.le hP₀,mul_nonneg hl.le hJ,hl]
  · let g₀ : RealInput d → ℝ := fun _ => 0
    have hR₀ : risk D g₀ ≤ 1 := by simpa only [g₀,risk,zero_sub,neg_sq] using hMom
    have h0 : l*(0+1) ≤ L := by linarith only [hL,hLambda]
    obtain ⟨E,hE,hPr,hEv⟩ := shallow_gaussian_relu_wide_bounded_near_at_scale (k := 0) hd hn D hD hLabels hδ hδ₁ (fun i => i.elim0) (fun i => i.elim0) (fun i => i.elim0) hLower hLambda
      (by simpa [g₀] using hR₀.trans (show (1:ℝ) ≤ 2 by norm_num)) (by simpa using h0)
    refine ⟨E,hE,hPr,?_⟩
    intro S hS N hN ν hν hν₁ σ f F π
    obtain ⟨hMean,hBound⟩ := hEv S hS hN hν hν₁
    refine ⟨hMean,hBound.trans ?_⟩
    have hRg₀ : 0 ≤ risk D g := integral_nonneg fun _ => sq_nonneg _
    have hComp : risk D g₀ ≤ risk D g+l*(P+1) := by
      by_cases ha : risk D g ≤ 2
      · have hp : L < l*(P+1) := lt_of_not_ge (fun hh => h ⟨ha,hh⟩)
        change 1 < l*(P+1) at hp
        linarith only [hR₀,hp,hRg₀]
      · linarith only [lt_of_not_ge ha,hR₀,mul_nonneg hl.le hP₀,hl]
    simp only [Finset.univ_eq_empty,Finset.sum_empty,zero_add]
    change risk D g₀+4096*l*(1+J) ≤ risk D g+4097*l*(P+1+J)
    nlinarith only [hComp,mul_nonneg hl.le hP₀,mul_nonneg hl.le hJ,hl]

theorem shallow_gaussian_relu_wide_bounded_oracle {d n k : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) (hLabels : ∀ᵐ z ∂D, |z.2| ≤ 1)
    {δ : ℝ} (hδ : 0 < δ) (hδ₁ : δ < 1/2)
    (θ : Fin k → Fin (d+1) → ℝ) (hθ : ∀ i, (∑ j,(θ i j)^2) = 1) (c : Fin k → ℝ) :
    let L := (1:ℝ)
    let l := gaussianWideBoundedLambda d n δ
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
  intro L l g P hL
  exact shallow_gaussian_relu_wide_bounded_oracle_at_scale hd hn D hD hLabels hδ hδ₁ θ hθ c
    (show gaussianWideBoundedLambda d n δ ≤ l from le_rfl) hL

theorem shallow_gaussian_relu_wide_bounded_teacher_at_scale {d n k : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) (hLabels : ∀ᵐ z ∂D, |z.2| ≤ 1)
    {δ : ℝ} (hδ : 0 < δ) (hδ₁ : δ < 1/2)
    (w₀ : Weights d k 0) {l : ℝ} (hLower : gaussianWideBoundedLambda d n δ ≤ l) :
    let L := (1:ℝ)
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
  intro L g hL
  obtain ⟨θ,c,hθ,hP,he⟩ := shallow_relu_path_representation hd w₀
  have h := shallow_gaussian_relu_wide_bounded_oracle_at_scale hd hn D hD hLabels hδ hδ₁ θ hθ c hLower hL
  rw [hP,← funext he] at h
  exact h

theorem shallow_gaussian_relu_wide_bounded_teacher {d n k : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) (hLabels : ∀ᵐ z ∂D, |z.2| ≤ 1)
    {δ : ℝ} (hδ : 0 < δ) (hδ₁ : δ < 1/2)
    (w₀ : Weights d k 0) :
    let L := (1:ℝ)
    let l := gaussianWideBoundedLambda d n δ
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
  intro L l g hL
  exact shallow_gaussian_relu_wide_bounded_teacher_at_scale hd hn D hD hLabels hδ hδ₁ w₀
    (show gaussianWideBoundedLambda d n δ ≤ l from le_rfl) hL

end
end NeuralGeneralization.Agnostic
