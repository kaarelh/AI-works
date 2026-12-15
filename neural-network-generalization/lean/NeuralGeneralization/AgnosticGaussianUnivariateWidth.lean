import NeuralGeneralization.AgnosticGaussianUnivariate

/-! The coefficient-free univariate comparison against the whole
width class, with the resolution balancing the two sources of error. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set BatchTwoContinuous ConcreteModel
open scoped BigOperators NNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 8500000

/-- The oracle charges hidden units only. All incoming biases and the scalar
readout bias of the teacher are arbitrary. The learner still has a linear readout. -/
def gaussianUnivariateWidthRisk (D : Measure (RealInput 1 × ℝ)) (C : ℕ) : ℝ :=
  sInf (range fun g : AffineReluTeacher 1 C 0 => risk D g.output)

theorem gaussian_univariate_width_risk_bounds (D : Measure (RealInput 1 × ℝ)) (C : ℕ) :
    0 ≤ gaussianUnivariateWidthRisk D C ∧ gaussianUnivariateWidthRisk D C ≤ ∫ z,z.2^2 ∂D := by
  let A := range fun g : AffineReluTeacher 1 C 0 => risk D g.output
  have hA0 (r : ℝ) (hr : r ∈ A) : 0 ≤ r := by
    obtain ⟨g,rfl⟩ := hr
    exact integral_nonneg (fun _ => sq_nonneg _)
  let g₀ : AffineReluTeacher 1 C 0 := ⟨0,0,0⟩
  have hz (x : RealInput 1) : g₀.output x = 0 := by
    simp [g₀,AffineReluTeacher.shallow_output,output]
  have hZero : (∫ z,z.2^2 ∂D) ∈ A := by
    refine ⟨g₀,?_⟩
    simp only [risk,hz,zero_sub,neg_sq]
  exact ⟨le_csInf ⟨_,hZero⟩ hA0,csInf_le ⟨0,hA0⟩ hZero⟩

def gaussianUnivariateWidthRate (n C : ℕ) (κ α : ℝ) : ℝ :=
  ((C:ℝ)+1)*κ^((α+1)⁻¹)*(n:ℝ)^(-α/(2*(α+1)))

theorem shallow_gaussian_relu_univariate_width_oracle {n C : ℕ} (hn : 0 < n)
    (D : Measure (RealInput 1 × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1)
    {s δ : ℝ} (hs : 0 < s) (hδ : 0 < δ) (hδ₁ : δ < 1/2)
    (hTail : ∀ a ≥ 0, D.real {z | a < |z.2|} ≤ 2*Real.exp (-a^2/(2*s^2)))
    {κ α : ℝ} (hκ : 1 ≤ κ) (hα : 0 < α) (hα₁ : α ≤ 1)
    (hMass : UnivariateIntervalMassBound (D.map fun z => z.1 0) κ α)
    {l : ℝ} (hl : gaussianWidthLambda 1 n 1 (δ/2) ≤ l) (hl₁ : l ≤ 1) :
    let M := gaussianWidthLabelCap s δ n
    let u := gaussianWidthLabelError s δ n
    let K := gaussianWidthCutoff 1 n 1
    let R := gaussianUnivariateWidthRisk D C
    let e := ((n:ℝ)^2)⁻¹+M^2*(48+128*(51+K)*l*Real.sqrt n)*gaussianUnivariateWidthRate n C κ α
    ∃ E : Set (Fin n → RealInput 1 × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, ∀ {N : ℕ}, 6*C+6 ≤ N → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
        let f := output (d := 1) (N := N) (r := 0) BatchTwoActivation.relu
        let π := gibbs (smallPrior 1 N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*(M*l)*ν/N)
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ R+e+2*u*Real.sqrt (R+e)+u^2 := by
  intro M u K R e
  let t := gaussianUnivariateResolution n κ α
  let η := 4*κ*(3*(C:ℝ)+2)*t^α
  let P := 2+(4+16*(3*(C:ℝ)+2))/t
  let e₀ := M^2*(4*η+128*l*(P+K+1))
  have hn' : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hC : 1 ≤ (C:ℝ)+1 := by linarith only [Nat.cast_nonneg (α := ℝ) C]
  have hu : 0 ≤ u := by unfold u gaussianWidthLabelError; positivity
  have hR₀ := (gaussian_univariate_width_risk_bounds D C).1
  have hI : R < R+((n:ℝ)^2)⁻¹ := lt_add_of_pos_right _ (by positivity)
  have hNE : (range (fun g : AffineReluTeacher 1 C 0 => risk D g.output)).Nonempty :=
    ⟨_,mem_range_self (⟨0,0,0⟩ : AffineReluTeacher 1 C 0)⟩
  obtain ⟨_,⟨g,rfl⟩,hg⟩ := exists_lt_of_csInf_lt hNE hI
  obtain ⟨ht,ht₁,hRate,hBalance⟩ := gaussian_univariate_resolution hn hκ hα
  obtain ⟨E,hE,hPr,hGood⟩ := shallow_gaussian_relu_univariate_at_resolution hn D hD hs hδ hδ₁
    hTail (zero_le_one.trans hκ) hα hα₁ hMass ht ht₁ g hl hl₁
  have hδ' : δ ≤ 1 := by linarith only [hδ₁]
  obtain ⟨_,_,hb,_,_,hK,_,_,hlA,hlB⟩ := gaussian_width_scales (L := 1) (d := 1) (by decide) hn le_rfl
    (show 0 < δ/2 by positivity) (by linarith only [hδ'])
  have hlpos := (gaussian_width_budget hn (le_rfl : (1:ℝ) ≤ 1) hK hb hl₁ (hlA.trans hl) (hlB.trans hl)).1
  let W := gaussianUnivariateWidthRate n C κ α
  have hW : W = ((C:ℝ)+1)*(κ*t^α) := by unfold W gaussianUnivariateWidthRate; rw [hRate,mul_assoc]
  have hU : 4*η ≤ 48*W := by
    have hc : 16*(3*(C:ℝ)+2) ≤ 48*((C:ℝ)+1) := by ring_nf; norm_num
    have h := mul_le_mul_of_nonneg_right hc (show 0 ≤ κ*t^α by positivity [zero_le_one.trans hκ])
    nlinarith only [h,show 4*η = 16*(3*(C:ℝ)+2)*(κ*t^α) by unfold η; ring,hW]
  have hP : P+K+1 ≤ (51+K)*((C:ℝ)+1)/t := by
    apply (le_div_iff₀ ht).2
    have hKp : 0 ≤ 3+K := by change 1 ≤ K at hK; linarith only [hK]
    have hkt := mul_le_mul_of_nonneg_left ht₁ hKp
    have hKC : 0 ≤ K*(C:ℝ) := mul_nonneg (zero_le_one.trans hK) (Nat.cast_nonneg _)
    have hEq : (P+K+1)*t = (3+K)*t+36+48*(C:ℝ) := by
      rw [show P+K+1 = (3+K)+(36+48*(C:ℝ))/t by unfold P; ring,
        add_mul,div_mul_cancel₀ _ ht.ne']
      ring
    rw [hEq]
    nlinarith only [hkt,hKC,Nat.cast_nonneg (α := ℝ) C]
  have hInv : ((C:ℝ)+1)/t = Real.sqrt n*W := by
    change 1/(t*Real.sqrt n) = κ*t^α at hBalance
    rw [hW,← hBalance]
    field_simp [Real.sqrt_ne_zero'.2 hn']
  have hE₀ : e₀ ≤ M^2*(48+128*(51+K)*l*Real.sqrt n)*W := by
    have h := mul_le_mul_of_nonneg_left hP (show 0 ≤ 128*l by positivity)
    rw [div_eq_mul_inv,mul_assoc (51+K),← div_eq_mul_inv,hInv] at h
    have hSum : 4*η+128*l*(P+K+1) ≤ (48+128*(51+K)*l*Real.sqrt n)*W := by nlinarith only [h,hU]
    exact (mul_le_mul_of_nonneg_left hSum (sq_nonneg _)).trans_eq (by ring)
  have hComb : risk D g.output+e₀ ≤ R+e := by
    unfold e
    linarith only [hg,hE₀]
  refine ⟨E,hE,hPr,?_⟩
  intro S hS N hN ν hν hν₁ f π
  obtain ⟨hMean,hPost⟩ := hGood S hS hN hν hν₁
  refine ⟨hMean,hPost.trans ?_⟩
  change risk D g.output+e₀+
    2*u*Real.sqrt (risk D g.output+e₀)+u^2 ≤ _
  have hSq := mul_le_mul_of_nonneg_left (Real.sqrt_le_sqrt hComb) (show 0 ≤ 2*u by positivity)
  linarith only [hComb,hSq]

end
end NeuralGeneralization.Agnostic
