import NeuralGeneralization.AgnosticGaussianUnivariateTanhOracle
import NeuralGeneralization.AgnosticGaussianTanhBalances

/-! The coefficient-capped tanh polynomial for the native posterior. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set BatchTwoContinuous ConcreteModel
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 14500000

def gaussianTanhTeacherBudget (n k : ℕ) (b : ℝ) : ℝ :=
  1+((k:ℝ)*b)^2+Real.log ((n:ℝ)*((k:ℝ)*b+1))

def gaussianTanhRateConstant (p q : ℝ) : ℝ :=
  let D := univariateDesignConstant p q
  let M := univariateMultiplierConstant p q
  let η := fixedIntervalTolerance p q
  let K := gaussianJointEnergyCutoff 1 0
  114+4*D*(1+(K+4)^2)/η^5+64*D/η^5+64*(M^(8/3:ℝ)*32^(2/3:ℝ)+M^2)

theorem univariate_shallow_path_le_coefficient_cap {k : ℕ} (hk : 0 < k)
    (v : Weights 1 k 0) {b : ℝ} (hb : 0 ≤ b) (hv : ∀ j, |v j| ≤ b) :
    shallowPathMass v ≤ 2*((k:ℝ)*b)^2 := by
  have hr (i : Fin k) : shallowRowRadius v i ≤ 2*b := by
    unfold shallowRowRadius
    refine Real.sqrt_le_iff.2 ⟨by positivity,?_⟩
    have hSq (j : Fin 2) : (v (.inl (i,j)))^2 ≤ b^2 := by
      simpa only [sq_abs] using pow_le_pow_left₀ (abs_nonneg _) (hv (.inl (i,j))) 2
    have h := Finset.sum_le_sum (s := (Finset.univ : Finset (Fin 2))) (fun j _ => hSq j)
    have he : (∑ _ : Fin 2,b^2) = 2*b^2 := by simp [nsmul_eq_mul]
    rw [he] at h
    nlinarith only [h,sq_nonneg b]
  have hR (i : Fin k) : Real.sqrt (1:ℕ)*shallowRowRadius v i*|v (.inr (.inr i))| ≤ 2*b^2 := by
    simp only [Nat.cast_one,Real.sqrt_one,one_mul]
    have hh := mul_le_mul (hr i) (hv (.inr (.inr i))) (abs_nonneg _) (show 0 ≤ 2*b by positivity)
    exact hh.trans_eq (by ring)
  unfold shallowPathMass
  apply (Finset.sum_le_sum (fun i _ => hR i)).trans
  rw [Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul]
  have hk' : 1 ≤ (k:ℝ) := by exact_mod_cast hk
  have h := mul_le_mul_of_nonneg_left hk' (show 0 ≤ 2*(k:ℝ)*b^2 by positivity)
  nlinarith only [h]

theorem shallow_gaussian_scaled_tanh_univariate_polynomial
    {a : ℝ} (ha : 0 < a) (ha₁ : a ≤ 1)
    {n k : ℕ} (hn : 0 < n) (hk : 0 < k)
    (D : Measure (RealInput 1 × ℝ)) [IsProbabilityMeasure D]
    {p q : ℝ} (hρ : UnitIntervalDensityBounds (D.map univariateDesignProjection) p q)
    (hY : ∀ᵐ z ∂D, |z.2| ≤ 1) (v : Weights 1 k 0) {b δ : ℝ}
    (hb : 1 ≤ b) (hv : ∀ j, |v j| ≤ b) (hδ : 0 < δ) (hδ₁ : δ ≤ 1)
    (hB : ∀ x ∈ Icc (-1:ℝ) 1, |output (fun z => a*Real.tanh z) v (univariateInput x)| ≤ 1) :
    let t := 1+Real.log (6*(n:ℝ)*((n:ℝ)+1)/δ)
    let A := gaussianTanhTeacherBudget n k b
    let l := gaussianTanhPolynomialScale n A t
    let η := fixedIntervalTolerance p q
    A ≤ (n:ℝ)^(3/2:ℝ) → l ≤ 1 → 2 ≤ (n:ℝ)*η^2/t →
    32*univariateMultiplierConstant p q ≤ (n:ℝ)^(1/2:ℝ) →
    ∃ E : Set (Fin n → RealInput 1 × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, ∀ {N : ℕ}, 4 ≤ (N:ℝ)*l → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
        let f := output (d := 1) (N := N) (r := 0) (fun z => a*Real.tanh z)
        let π := gibbs (smallPrior 1 N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*l*ν/N)
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ risk D (output (fun z => a*Real.tanh z) v)+
            gaussianTanhRateConstant p q*t^3*gaussianTanhPolynomialRate n A := by
  intro t A l η hRange hl₁ hDesign hSample
  let E₀ := gaussianTanhPolynomialRate n A
  let K := gaussianJointEnergyCutoff 1 0
  let L := univariateDesignConstant p q
  let U := univariateMultiplierConstant p q
  let P := shallowPathMass v
  let ε := 1/((n:ℝ)^20*((k:ℝ)*b+1))
  let A₀ := (3/2)*((k:ℝ)*b)^2+1+2*Real.log (1/ε)
  let e := 2*(k:ℝ)*b*ε
  have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn
  have hn' : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hb₀ : 0 ≤ b := zero_le_one.trans hb
  have hb₁ : 1 ≤ (k:ℝ)*b+1 := le_add_of_nonneg_left (by positivity)
  have hq := hρ.upper_nonneg
  have hp := hρ.lower_pos
  have hK : 0 ≤ K := by
    unfold K gaussianJointEnergyCutoff
    norm_num
    positivity
  have hL : 0 < L := by unfold L univariateDesignConstant; positivity
  have hU : 0 < U := univariate_multiplier_constant_pos (p := p) hq
  obtain ⟨hη,hη₁,hTol⟩ := fixed_interval_tolerance hp hq
  change 0 < η at hη
  change η ≤ 1 at hη₁
  change L*η ≤ 1/16 at hTol
  obtain ⟨ht,_,hProb⟩ := interval_failure_parameter hn hδ hδ₁
  have ht' : 0 < t := zero_lt_one.trans_le ht
  have hA₁ : 1 ≤ A := by
    have hArg : 1 ≤ (n:ℝ)*((k:ℝ)*b+1) := one_le_mul_of_one_le_of_one_le hn₁ hb₁
    unfold A gaussianTanhTeacherBudget
    linarith only [sq_nonneg ((k:ℝ)*b),Real.log_nonneg hArg]
  obtain ⟨hl,hlFloor,hBalance,hNoise,hEnergy,hTeacher,hParam⟩ :=
    gaussian_tanh_polynomial_balance hn₁ hA₁ hRange ht
  change 0 < l at hl
  change t*(n:ℝ)^(-3/2:ℝ) ≤ l at hlFloor
  change l*A ≤ t*E₀ at hBalance
  change (n:ℝ)^(-4/3:ℝ)*l^(-2/3:ℝ) ≤ E₀ at hNoise
  change ((n:ℝ)^3)⁻¹*(l^2)⁻¹ ≤ E₀ at hEnergy
  change A^2/(n:ℝ)^3 ≤ E₀ at hTeacher
  change (n:ℝ)⁻¹ ≤ E₀ at hParam
  have hE : 0 ≤ E₀ := (inv_nonneg.mpr hn'.le).trans hParam
  have hMul : U*t ≤ (l/32)*(n:ℝ)^2 := by
    have h := mul_le_mul_of_nonneg_right hlFloor (show 0 ≤ (n:ℝ)^2 by positivity)
    rw [mul_assoc,← Real.rpow_natCast _ 2,← Real.rpow_add hn',
      show (-3/2:ℝ)+(2:ℕ) = 1/2 by norm_num,Real.rpow_natCast] at h
    have h' := mul_le_mul_of_nonneg_left hSample ht'.le
    linarith only [h,h']
  obtain ⟨E,hEmeas,hPr,hGood⟩ := shallow_gaussian_scaled_tanh_univariate_midpoint_at_scale ha ha₁ hn D hρ hY hk v hb hv
    hB hη hη₁ ht hl hDesign hTol hMul
  have hP₀ : 0 ≤ P := shallowPathMass_nonneg _
  have hA₂ : ((k:ℝ)*b)^2+1 ≤ A := by
    unfold A gaussianTanhTeacherBudget
    have hArg := one_le_mul_of_one_le_of_one_le hn₁ hb₁
    linarith only [Real.log_nonneg hArg]
  have hP : P ≤ 2*A := (univariate_shallow_path_le_coefficient_cap hk v hb₀ hv).trans
    (by linarith only [hA₂])
  have hP₂ : P^2 ≤ 4*A^2 := (pow_le_pow_left₀ hP₀ hP 2).trans_eq (by ring)
  have hA₀ : A₀ ≤ 40*A := by
    let x := (k:ℝ)*b+1
    have hx : 0 < x := zero_lt_one.trans_le hb₁
    have hLog : Real.log (1/ε) ≤ 20*Real.log ((n:ℝ)*x) := by
      change Real.log (1/(1/((n:ℝ)^20*x))) ≤ _
      rw [one_div_one_div,Real.log_mul (by positivity) hx.ne',Real.log_pow,
        Real.log_mul hn'.ne' hx.ne']
      norm_num only [Nat.cast_ofNat]
      have hX : 0 ≤ Real.log x := Real.log_nonneg hb₁
      linarith only [hX]
    unfold A₀ A gaussianTanhTeacherBudget
    change (3/2)*((k:ℝ)*b)^2+1+2*Real.log (1/ε) ≤ 40*(1+((k:ℝ)*b)^2+Real.log ((n:ℝ)*x))
    linarith only [hLog,sq_nonneg ((k:ℝ)*b)]
  have hLog2 : Real.log 2 ≤ 1 := by
    have hh := Real.log_le_sub_one_of_pos (show 0 < (2:ℝ) by norm_num)
    linarith only [hh]
  have hC : 2*l*A₀+3*l*Real.log 2+(3/8)*l*(((k:ℝ)*b)^2+1)+(l/4)*P ≤ 100*l*A := by
    have h := mul_le_mul_of_nonneg_left hA₀ hl.le
    have h' := mul_le_mul_of_nonneg_left hLog2 hl.le
    have h'' := mul_le_mul_of_nonneg_left hP hl.le
    have h''' := mul_le_mul_of_nonneg_left hA₂ hl.le
    have h₄ := mul_le_mul_of_nonneg_left hA₁ hl.le
    linarith only [h,h',h'',h''',h₄,show 0 ≤ l*A by positivity]
  have hε : 0 < ε := by unfold ε; positivity
  have he : 0 ≤ e := by unfold e; positivity
  have he₁ : e ≤ 2/(n:ℝ) := by
    have h₁ : (n:ℝ) ≤ (n:ℝ)^20 := le_self_pow₀ hn₁ (by norm_num)
    have h₂ := mul_le_mul_of_nonneg_right h₁ (show 0 ≤ 2*((k:ℝ)*b) by positivity)
    have ht₂ : 2*((k:ℝ)*b)*(n:ℝ) ≤ 2*((n:ℝ)^20*((k:ℝ)*b+1)) := by
      linarith only [h₂,show 0 ≤ (n:ℝ)^20 by positivity]
    unfold e ε
    rw [mul_one_div,div_le_div_iff₀ (by positivity) hn']
    simpa only [mul_assoc] using ht₂
  have he₂ : e ≤ 2 := he₁.trans (by
    apply (div_le_iff₀ hn').2
    linarith only [hn₁])
  have hSmall : 4*e+(3/2)*e^2 ≤ 14*(n:ℝ)⁻¹ := by
    have hh := mul_le_mul_of_nonneg_left he₂ he
    linarith only [hh,he₁,show 2/(n:ℝ)=2*(n:ℝ)⁻¹ by ring]
  have hNorm : 1+(K+4/l)^2 ≤ (1+(K+4)^2)/(l^2) := by
    apply (le_div_iff₀ (by positivity)).2
    have h := mul_le_mul_of_nonneg_left hl₁ hK
    have hS := pow_le_pow_left₀ (show 0 ≤ K*l+4 by positivity)
      (show K*l+4 ≤ K+4 by linarith only [h]) 2
    have h₁ := pow_le_pow_left₀ hl.le hl₁ 2
    have hEq : (1+(K+4/l)^2)*l^2 = l^2+(K*l+4)^2 := by field_simp [hl.ne']
    rw [hEq]
    nlinarith only [hS,h₁]
  have hB₀ : 0 ≤ univariateDesignRemainder n p q t η := by
    rw [univariate_design_remainder_decompose]
    change 0 ≤ L*t^3/(η^5*(n:ℝ)^3)
    positivity
  let C₁ := 4*L*(1+(K+4)^2)/η^5
  let C₂ := 64*L/η^5
  have hDes1 : 4*univariateDesignRemainder n p q t η*(1+(K+4/l)^2) ≤ t^3*C₁*E₀ := by
    have h := mul_le_mul_of_nonneg_left hNorm (show 0 ≤ 4*univariateDesignRemainder n p q t η by positivity)
    rw [univariate_design_remainder_decompose] at h ⊢
    apply h.trans
    have heq : 4*(univariateDesignConstant p q*t^3/(η^5*(n:ℝ)^3))*((1+(K+4)^2)/l^2) =
        (t^3*C₁)*((n:ℝ)^3)⁻¹*(l^2)⁻¹ := by unfold C₁ L; ring
    rw [heq,mul_assoc (t^3*C₁)]
    exact mul_le_mul_of_nonneg_left hEnergy (by unfold C₁; positivity)
  have hDes2 : 16*univariateDesignRemainder n p q t η*P^2 ≤ t^3*C₂*E₀ := by
    have h := mul_le_mul_of_nonneg_left hP₂ (show 0 ≤ 16*univariateDesignRemainder n p q t η by positivity)
    rw [univariate_design_remainder_decompose] at h ⊢
    apply h.trans
    have heq : 16*(univariateDesignConstant p q*t^3/(η^5*(n:ℝ)^3))*(4*A^2) =
        (t^3*C₂)*(A^2/(n:ℝ)^3) := by unfold C₂ L; ring
    rw [heq]
    exact mul_le_mul_of_nonneg_left hTeacher (by unfold C₂; positivity)
  let C₃ := 64*(U^(8/3:ℝ)*32^(2/3:ℝ)+U^2)
  have hMult : 4*univariateMultiplierRemainder n U t (l/32) (1/64) ≤ t^3*C₃*E₀ := by
    have h := univariate_multiplier_remainder_rate hn hU ht hl (by norm_num : 0 < (32:ℝ))
      (by norm_num : (0:ℝ) < 1/64)
    apply h.trans
    have hG := mul_le_mul_of_nonneg_left hNoise (show 0 ≤ U^(8/3:ℝ)*32^(2/3:ℝ) by positivity)
    have hJ := mul_le_mul_of_nonneg_left hParam (sq_nonneg U)
    calc
      _ = (t^3*64)*(U^(8/3:ℝ)*32^(2/3:ℝ)*((n:ℝ)^(-4/3:ℝ)*l^(-2/3:ℝ))+U^2*(n:ℝ)⁻¹) := by ring
      _ ≤ (t^3*64)*(U^(8/3:ℝ)*32^(2/3:ℝ)*E₀+U^2*E₀) :=
        mul_le_mul_of_nonneg_left (add_le_add hG hJ) (by positivity)
      _ = _ := by unfold C₃; ring
  have hT : t ≤ t^3 := le_self_pow₀ ht (by norm_num)
  have hT' : 1 ≤ t^3 := ht.trans hT
  have hC' : 100*l*A ≤ 100*t^3*E₀ := by
    simp only [mul_assoc]
    exact mul_le_mul_of_nonneg_left (hBalance.trans (mul_le_mul_of_nonneg_right hT hE)) (by norm_num)
  have hE' : 14*(n:ℝ)⁻¹ ≤ 14*t^3*E₀ := by
    rw [mul_assoc]
    exact mul_le_mul_of_nonneg_left (hParam.trans (le_mul_of_one_le_left hE hT')) (by norm_num)
  refine ⟨E,hEmeas,hPr.trans hProb,?_⟩
  intro S hS N hN ν hν hν₁ f π
  obtain ⟨hRaw,hPost⟩ := hGood S hS hN hν hν₁
  refine ⟨hRaw,hPost.trans ?_⟩
  change risk D (output (fun z => a*Real.tanh z) v)+(2*l*A₀+3*l*Real.log 2+(3/8)*l*(((k:ℝ)*b)^2+1)+4*e+(3/2)*e^2+
    (l/4)*P+4*univariateDesignRemainder n p q t η*(1+(K+4/l)^2)+
    16*univariateDesignRemainder n p q t η*P^2+4*univariateMultiplierRemainder n U t (l/32) (1/64)) ≤ _
  have hFinal : gaussianTanhRateConstant p q*t^3*E₀ =
      100*t^3*E₀+14*t^3*E₀+t^3*C₁*E₀+t^3*C₂*E₀+t^3*C₃*E₀ := by
    unfold gaussianTanhRateConstant C₁ C₂ C₃ η U L K
    ring
  change _ ≤ risk D (output (fun z => a*Real.tanh z) v)+gaussianTanhRateConstant p q*t^3*E₀
  rw [hFinal]
  linarith only [hC,hC',hSmall,hE',hDes1,hDes2,hMult]

theorem shallow_gaussian_tanh_univariate_polynomial
    {n k : ℕ} (hn : 0 < n) (hk : 0 < k)
    (D : Measure (RealInput 1 × ℝ)) [IsProbabilityMeasure D]
    {p q : ℝ} (hρ : UnitIntervalDensityBounds (D.map univariateDesignProjection) p q)
    (hY : ∀ᵐ z ∂D, |z.2| ≤ 1) (v : Weights 1 k 0) {b δ : ℝ}
    (hb : 1 ≤ b) (hv : ∀ j, |v j| ≤ b) (hδ : 0 < δ) (hδ₁ : δ ≤ 1)
    (hB : ∀ x ∈ Icc (-1:ℝ) 1, |output Real.tanh v (univariateInput x)| ≤ 1) :
    let t := 1+Real.log (6*(n:ℝ)*((n:ℝ)+1)/δ)
    let A := gaussianTanhTeacherBudget n k b
    let l := gaussianTanhPolynomialScale n A t
    let η := fixedIntervalTolerance p q
    A ≤ (n:ℝ)^(3/2:ℝ) → l ≤ 1 → 2 ≤ (n:ℝ)*η^2/t →
    32*univariateMultiplierConstant p q ≤ (n:ℝ)^(1/2:ℝ) →
    ∃ E : Set (Fin n → RealInput 1 × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, ∀ {N : ℕ}, 4 ≤ (N:ℝ)*l → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
        let f := output (d := 1) (N := N) (r := 0) Real.tanh
        let π := gibbs (smallPrior 1 N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*l*ν/N)
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ risk D (output Real.tanh v)+
            gaussianTanhRateConstant p q*t^3*gaussianTanhPolynomialRate n A := by
  simpa only [one_mul] using shallow_gaussian_scaled_tanh_univariate_polynomial
    (a := 1) zero_lt_one le_rfl hn hk D hρ hY v hb hv hδ hδ₁ (by simpa only [one_mul] using hB)

end
end NeuralGeneralization.Agnostic
