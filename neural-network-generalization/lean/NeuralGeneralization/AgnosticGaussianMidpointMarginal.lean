import NeuralGeneralization.AgnosticGaussianMidpointLabelTransfer
import NeuralGeneralization.AgnosticGaussianMidpointBoundedLabels

/-! The sharp uncapped oracle with marginally sub-Gaussian labels. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set BatchTwoContinuous ConcreteModel
open scoped NNReal

noncomputable section
set_option maxHeartbeats 7200000
set_option backward.isDefEq.respectTransparency false

def gaussianMidpointMarginalScale (d n : ℕ) (K s δ : ℝ) : ℝ :=
  (1+(gaussianWidthLabelCap s δ (n^6))^2)*gaussianMidpointSharpScale d n K (δ/2)

def gaussianMidpointMarginalRiskCap (s : ℝ) : ℝ := 8*s^2+4

private theorem gaussian_width_label_cap_mono {s δ : ℝ} (hs : 0 ≤ s) (hδ : 0 < δ)
    {n m : ℕ} (hn : 0 < n) (hm : n ≤ m) :
    gaussianWidthLabelCap s δ n ≤ gaussianWidthLabelCap s δ m := by
  unfold gaussianWidthLabelCap
  apply max_le_max le_rfl (mul_le_mul_of_nonneg_left (Real.sqrt_le_sqrt ?_) hs)
  exact mul_le_mul_of_nonneg_left (Real.log_le_log (by positivity)
    (div_le_div_of_nonneg_right (by gcongr) hδ.le)) (by norm_num)

theorem gaussian_midpoint_marginal_scale_bounds {d n : ℕ} (hn : 0 < n)
    {K s δ : ℝ} (hK : 0 ≤ K) (hδ : 0 < δ) (hδ₁ : δ ≤ 1) :
    let ℓ := Real.log (Real.exp 1*(n:ℝ)/δ)
    let b := gaussianMidpointMarginalScale d n K s δ
    let C := (16:ℝ)^6*10^16*(193*K^2+1)*(2+72*s^2)*((d:ℝ)+1)
    16/(n:ℝ) ≤ b ∧ b ≤ C*ℓ^5/(n:ℝ) := by
  intro ℓ b C
  let M := gaussianWidthLabelCap s δ (n^6)
  let B := gaussianMidpointSharpScale d n K (δ/2)
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn
  have hδ₂ : 0 < δ/2 := by positivity
  have hδ' : δ/2 ≤ 1 := by linarith only [hδ₁]
  have hBase : 16/(n:ℝ) ≤ B :=
    (gaussian_midpoint_sharp_scale_bounds hn hK hδ₂ hδ').1
  have hB : 0 ≤ B := (by positivity : 0 ≤ 16/(n:ℝ)).trans hBase
  have hℓ : 1 ≤ ℓ := by
    have h := (le_mul_of_one_le_right (Real.exp_nonneg 1) hn₁).trans
      (le_div_self (by positivity) hδ hδ₁ : Real.exp 1*(n:ℝ) ≤ Real.exp 1*(n:ℝ)/δ)
    simpa only [ℓ,Real.log_exp] using Real.log_le_log (Real.exp_pos 1) h
  have hLogn := Real.log_nonneg hn₁
  have hLogδ := Real.log_nonpos hδ.le hδ₁
  have hLog2 : Real.log 2 ≤ 1 := by
    linarith only [Real.log_le_sub_one_of_pos (by norm_num : (0:ℝ)<2)]
  have hℓe : ℓ = 1+Real.log (n:ℝ)-Real.log δ := by
    unfold ℓ
    rw [Real.log_div (by positivity) hδ.ne',Real.log_mul (by positivity) hnR.ne',Real.log_exp]
  have hLogB : Real.log (Real.exp 1*(n:ℝ)/(δ/2)) ≤ 2*ℓ := by
    have hEq : Real.exp 1*(n:ℝ)/(δ/2) = 2*(Real.exp 1*(n:ℝ)/δ) := by ring
    rw [hEq,Real.log_mul (by norm_num) (by positivity)]
    change Real.log 2+ℓ ≤ 2*ℓ
    linarith only [hℓ,hLog2]
  have hLogB₀ : 0 ≤ Real.log (Real.exp 1*(n:ℝ)/(δ/2)) := Real.log_nonneg
    (one_le_div₀ hδ₂ |>.2 (by
      have h := one_le_mul_of_one_le_of_one_le (Real.one_le_exp zero_le_one) hn₁
      linarith only [h,hδ']))
  have hLogM : Real.log (8*((n^6:ℕ):ℝ)/δ) ≤ 9*ℓ := by
    rw [Nat.cast_pow,Real.log_div (by positivity) hδ.ne',Real.log_mul (by norm_num) (by positivity),
      Real.log_pow,show (8:ℝ) = 2^3 by norm_num,Real.log_pow]
    norm_num
    linarith only [hℓe,hLogn,hLogδ,hLog2]
  have hLogM₀ : 0 ≤ Real.log (8*((n^6:ℕ):ℝ)/δ) := Real.log_nonneg
    ((le_div_iff₀ hδ).2 (by
      have h := one_le_pow₀ hn₁ (n := 6)
      push_cast
      linarith only [h,hδ₁]))
  have hMbound : 1+M^2 ≤ (2+72*s^2)*ℓ := by
    unfold M gaussianWidthLabelCap
    rcases le_total (s*Real.sqrt (8*Real.log (8*((n^6:ℕ):ℝ)/δ))) 1 with h | h
    · rw [max_eq_left h]
      have hG := mul_le_mul_of_nonneg_left hℓ (show 0 ≤ (2:ℝ)+72*s^2 by positivity)
      linarith only [hG,sq_nonneg s]
    · rw [max_eq_right h,mul_pow,Real.sq_sqrt (by positivity : 0 ≤ 8*Real.log (8*((n^6:ℕ):ℝ)/δ))]
      have hM₁ := mul_le_mul_of_nonneg_left hLogM (show 0 ≤ 8*s^2 by positivity)
      linarith only [hM₁,hℓ]
  have hBBound : B ≤ (16:ℝ)^6*10^16*(193*K^2+1)*((d:ℝ)+1)*ℓ^4/(n:ℝ) := by
    unfold B gaussianMidpointSharpScale
    refine (div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_left
      (pow_le_pow_left₀ hLogB₀ hLogB 4) (by positivity)) hnR.le).trans_eq ?_
    ring
  change 16/(n:ℝ) ≤ (1+M^2)*B ∧ (1+M^2)*B ≤ C*ℓ^5/(n:ℝ)
  refine ⟨hBase.trans (le_mul_of_one_le_left hB (by linarith only [sq_nonneg M])),?_⟩
  apply (mul_le_mul hMbound hBBound hB (by positivity)).trans_eq
  unfold C
  ring

private theorem gaussian_midpoint_transfer_small_tail {n : ℕ} (hn : 0 < n)
    {s u R e G : ℝ} (hs : 0 ≤ s) (hu : 0 ≤ u)
    (hU : u ≤ 2*s/(n:ℝ)^12) (hG : 0 ≤ G) (hB : R+e ≤ G*(n:ℝ)) :
    4*u*Real.sqrt (R+e)+4*u^2 ≤ (8*s*(G+1)+16*s^2)/(n:ℝ)^10 := by
  have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hRoot : Real.sqrt (R+e) ≤ (G+1)*(n:ℝ) := by
    apply (Real.sqrt_le_sqrt hB).trans
    refine Real.sqrt_le_iff.mpr ⟨by positivity,?_⟩
    have hA : G*(n:ℝ) ≤ ((G+1)*(n:ℝ)) := by nlinarith only [hnR]
    have hB : 1 ≤ (G+1)*(n:ℝ) := one_le_mul_of_one_le_of_one_le (by linarith only [hG]) hn₁
    exact hA.trans (by simpa only [pow_one] using pow_le_pow_right₀ hB (by decide : 1 ≤ (2:ℕ)))
  have hFirst := mul_le_mul (mul_le_mul_of_nonneg_left hU (by norm_num : (0:ℝ) ≤ 4)) hRoot
    (Real.sqrt_nonneg _) (by positivity : 0 ≤ 4*(2*s/(n:ℝ)^12))
  have hSecond := mul_le_mul_of_nonneg_left (pow_le_pow_left₀ hu hU 2) (by norm_num : (0:ℝ) ≤ 4)
  apply (add_le_add hFirst hSecond).trans
  rw [show 4*(2*s/(n:ℝ)^12)*((G+1)*(n:ℝ)) = 8*s*(G+1)/(n:ℝ)^11 by field_simp; ring,
    show 4*(2*s/(n:ℝ)^12)^2 = 16*s^2/(n:ℝ)^24 by ring]
  rw [add_div]
  exact add_le_add
    (div_le_div_of_nonneg_left (by positivity) (by positivity)
      (pow_le_pow_right₀ hn₁ (by decide)))
    (div_le_div_of_nonneg_left (by positivity) (by positivity)
      (pow_le_pow_right₀ hn₁ (by decide)))

/-- The marginal-label form of WM2, at every eligible finite width and
Gaussian scale and without a comparison output cap. -/
theorem shallow_gaussian_midpoint_marginal {d n k : ℕ}
    (hd : 0 < d) (hn : 0 < n) (hk : 0 < k)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1)
    {φ : ℝ → ℝ} (hφm : Monotone φ) {a : ℝ≥0} (hφ : LipschitzWith a φ) {K : ℝ}
    (hK : 0 < K) (hB : ∀ s, |φ s| ≤ K) {δ s : ℝ} (hδ : 0 < δ) (hδ₁ : δ < 1/2) (hs : 0 < s)
    (hTail : ∀ t ≥ 0, D.real {z | t < |z.2|} ≤ 2*Real.exp (-t^2/(2*s^2)))
    (w₀ : Weights d k 0) :
    let b := gaussianMidpointMarginalScale d n K s δ
    let H := gaussianMidpointMarginalRiskCap s
    let A := gaussianMidpointResource n w₀
    let C := 4*gaussianVariationComparisonConstant a K+4
    let L := 137*(2*H+2)
    let T := 6+8*s*(H+C+L+7)+16*s^2
    2*H+2 ≤ (n:ℝ) → A*b ≤ 1 →
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, ∀ {N : ℕ} {ν l : ℝ}, 0 < ν → ν ≤ 1 → 256*b ≤ l → l ≤ 1 → 1 ≤ (N:ℝ)*l →
        let f := output (d := d) (N := N) (r := 0) φ
        let π := gibbs (smallPrior d N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*l*ν/N)
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ risk D (output φ w₀)+C*l*A+L*b/l+T/(n:ℝ)^10 := by
  intro b H A C L T hSize hSmall
  let M := gaussianWidthLabelCap s δ (n^6)
  let u := gaussianWidthLabelError s δ (n^6)
  let b₀ := gaussianMidpointSharpScale d n K (δ/2)
  let j := gaussianMonotoneBernsteinLog d n (δ/8)/(n:ℝ)
  let Rcap : ℝ := 4*s^2+1
  let w := if risk D (output φ w₀) ≤ Rcap then w₀ else (0:Weights d k 0)
  let V := shallowReadoutVariation w
  let A' := gaussianMidpointResource n w
  let R := risk D (output φ w)
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn
  have hY := marginal_gaussian_second_moment D hs hTail
  have hδ' : δ ≤ 1 := by linarith only [hδ₁]
  have hH : 1 ≤ H := by unfold H gaussianMidpointMarginalRiskCap; linarith only [sq_nonneg s]
  have hRcap : Rcap ≤ H := by unfold Rcap H gaussianMidpointMarginalRiskCap; linarith only [sq_nonneg s]
  have hM : 0 < M := zero_lt_one.trans_le (le_max_left _ _)
  have hu : 0 ≤ u := by unfold u gaussianWidthLabelError; positivity
  have hN6 : n ≤ n^6 := by
    simpa only [pow_one] using pow_le_pow_right₀ hn (by decide : 1 ≤ (6:ℕ))
  have hU : u ≤ 2*s/(n:ℝ)^12 := by
    let q := δ/(8*((n^6:ℕ):ℝ))
    have hq : q ≤ ((n:ℝ)^6)⁻¹ := by
      unfold q
      rw [Nat.cast_pow,← one_div]
      have he : 1/((n:ℝ)^6) = 8/(8*((n:ℝ)^6)) := by field_simp
      rw [he]
      exact div_le_div_of_nonneg_right (by linarith only [hδ']) (by positivity)
    have h := mul_le_mul_of_nonneg_left (pow_le_pow_left₀ (show 0 ≤ q by unfold q; positivity) hq 2)
      (show 0 ≤ 2*s by positivity)
    apply h.trans_eq
    rw [inv_pow,← pow_mul,show 6*2 = (12:ℕ) by decide,div_eq_mul_inv]
  have hU₁ : u ≤ 1 := hU.trans (by
    apply (div_le_one (by positivity : 0 < (n:ℝ)^12)).2
    have hsN : 2*s ≤ (n:ℝ) := by
      unfold H gaussianMidpointMarginalRiskCap at hSize
      nlinarith only [hSize,sq_nonneg (4*s-1)]
    exact hsN.trans (by simpa only [pow_one] using pow_le_pow_right₀ hn₁ (by decide : 1 ≤ (12:ℕ))))
  have hRiskZero : risk D (output φ (0 : Weights d k 0)) ≤ 4*s^2 := by
    have h := (marginal_gaussian_clip_moment D hs (M := 0) le_rfl hTail).2
    have he (y : ℝ) : clip 0 y = 0 := by unfold clip; simp only [neg_zero,max_eq_left (min_le_left _ _)]
    have hg (x : RealInput d) : output φ (0:Weights d k 0) x = 0 := by simp [output]
    simpa only [he,sub_zero,neg_zero,zero_pow (by decide : (2:ℕ) ≠ 0),zero_div,Real.exp_zero,mul_one,
      risk,hg,zero_sub,neg_sq] using h
  have hR₀ : 0 ≤ R := integral_nonneg fun _ => sq_nonneg _
  have hR : R ≤ Rcap ∧ R ≤ risk D (output φ w₀) := by
    unfold R w
    split_ifs with h
    · exact ⟨h,le_rfl⟩
    · constructor <;> linarith only [hRiskZero,lt_of_not_ge h]
  have hA' : A' ≤ A := by
    unfold A' A w
    split_ifs
    · rfl
    · exact gaussian_midpoint_zero_resource_le hn w₀
  have hV : 0 ≤ V := shallow_readout_variation_nonneg w
  have hAV : 1+V^2 ≤ A' := gaussian_midpoint_resource_ge_variation hn w
  have hA₁ : 1 ≤ A' := (gaussian_midpoint_resource_bounds hn w).1
  obtain ⟨hb₁,_,hj₀,hJB,_⟩ := gaussian_midpoint_sharp_scale_bounds (d := d) hn hK.le
    (show 0 < δ/2 by positivity) (show δ/2 ≤ 1 by linarith only [hδ'])
  rw [show δ/2/4 = δ/8 by ring] at hj₀ hJB
  have hj : 0 ≤ j := div_nonneg hj₀ hnR.le
  have hb₀ : 0 < b₀ := (by positivity : 0 < 16/(n:ℝ)).trans_le hb₁
  have hbb : b₀ ≤ b := le_mul_of_one_le_left hb₀.le (by linarith only [sq_nonneg M])
  have hSmall' : A'*b ≤ 1 := (mul_le_mul_of_nonneg_right hA' (hb₀.le.trans hbb)).trans hSmall
  have hUS : (M+K*V)^2*j ≤ 1 := by
    have h1 : M^2 ≤ M^2*A' := le_mul_of_one_le_right (sq_nonneg _) hA₁
    have h2 : (K*V)^2 ≤ K^2*A' := by
      rw [mul_pow]
      exact mul_le_mul_of_nonneg_left (by linarith only [hAV]) (sq_nonneg _)
    have hU : (M+K*V)^2 ≤ 2*(M^2+K^2)*A' := by
      nlinarith only [h1,h2,sq_nonneg (M-K*V)]
    have hMb : 2*(M^2+K^2) ≤ (1+M^2)*(16*(K^2+1)) := by
      nlinarith only [mul_nonneg (sq_nonneg M) (sq_nonneg K),sq_nonneg M,sq_nonneg K]
    calc
      _ ≤ (2*(M^2+K^2)*A')*j := mul_le_mul_of_nonneg_right hU hj
      _ ≤ ((1+M^2)*(16*(K^2+1))*A')*j :=
        mul_le_mul_of_nonneg_right (mul_le_mul_of_nonneg_right hMb (zero_le_one.trans hA₁)) hj
      _ = (A'*(1+M^2))*(16*(K^2+1)*j) := by ring
      _ ≤ A'*b := (mul_le_mul_of_nonneg_left hJB (by positivity)).trans_eq (by
        change A'*(1+M^2)*b₀ = A'*((1+M^2)*b₀)
        ring)
      _ ≤ 1 := hSmall'
  have hFitCap : (Real.sqrt R+u)^2 ≤ H := by
    have h := (pow_le_pow_left₀ hu hU₁ 2)
    rw [one_pow] at h
    unfold H gaussianMidpointMarginalRiskCap
    nlinarith only [sq_nonneg (Real.sqrt R-u),Real.sq_sqrt hR₀,h,hR.1]
  obtain ⟨hTailB,_⟩ := gaussian_width_label_cap_tail D hs hTail (pow_pos hn 6) hδ hδ'
  have hSample : (iid D n).real {S | ∃ i, M < |(S i).2|} ≤ δ/2 := by
    have hCap := gaussian_width_label_cap_mono hs.le hδ hn hN6
    have hSet : {S : Fin n → RealInput d × ℝ | ∃ i, M < |(S i).2|} ⊆
        {S | ∃ i, gaussianWidthLabelCap s δ n < |(S i).2|} := by
      rintro S ⟨i,hi⟩
      exact ⟨i,hCap.trans_lt hi⟩
    exact (measureReal_mono hSet).trans ((gaussian_width_label_cap_tail D hs hTail hn hδ hδ').2.trans
      (by linarith only [hδ]))
  obtain ⟨E,hE,hMass,hGood⟩ := shallow_gaussian_midpoint_clipped_label_oracle hd hn hk D hD hY hφm hφ hK hB
    hδ hδ₁ hM hu hH hSize hSample (marginal_gaussian_clip_moment D hs hM.le hTail).1 hTailB w hFitCap hUS
  refine ⟨E,hE,hMass,?_⟩
  intro S hS N ν l hν hν₁ hl hl₁ hWidth f π
  have hl' : 256*b₀ ≤ l := (mul_le_mul_of_nonneg_left hbb (by norm_num)).trans hl
  have hl₀ : 0 < l := (show 0 < 256*b₀ by positivity).trans_le hl'
  obtain ⟨hMean,hPost⟩ := hGood S hS hν hν₁ hl' hWidth
  let e := C*l*A'+L*b₀/l+6/((n:ℝ)+1)^30
  let G := H+C+L+6
  have hC : 0 ≤ C := by unfold C; positivity [gaussian_variation_comparison_constant_nonneg a hK.le]
  have hL : 0 ≤ L := by unfold L; positivity [zero_le_one.trans hH]
  have hG : 0 ≤ G := by unfold G; positivity [zero_le_one.trans hH]
  have hAn : A' ≤ (n:ℝ) := by
    rw [← one_mul (n:ℝ)]
    apply (div_le_iff₀ hnR).mp
    rw [div_eq_mul_inv,← one_div]
    have hBase : (1:ℝ)/(n:ℝ) ≤ b := ((show (1:ℝ)/(n:ℝ) ≤ 16/(n:ℝ) from div_le_div_of_nonneg_right (by norm_num) hnR.le).trans hb₁).trans hbb
    simpa only [one_mul] using (mul_le_mul_of_nonneg_left hBase (zero_le_one.trans hA₁)).trans hSmall'
  have he₁ : C*l*A' ≤ C*(n:ℝ) :=
    (mul_le_mul_of_nonneg_right (mul_le_of_le_one_right hC hl₁) (zero_le_one.trans hA₁)).trans
      (mul_le_mul_of_nonneg_left hAn hC)
  have he₂ : L*b₀/l ≤ L := by
    rw [mul_div_assoc]
    exact mul_le_of_le_one_right hL ((div_le_one hl₀).2 (by linarith only [hb₀,hl']))
  have he₃ : (6:ℝ)/((n:ℝ)+1)^30 ≤ 6/(n:ℝ)^10 := div_le_div_of_nonneg_left (by norm_num)
    (by positivity) ((pow_le_pow_right₀ hn₁ (by decide : 10 ≤ (30:ℕ))).trans
      (pow_le_pow_left₀ hnR.le (by linarith) 30))
  have he₄ : (6:ℝ)/(n:ℝ)^10 ≤ 6 :=
    (div_le_self (by norm_num) (one_le_pow₀ hn₁))
  have hAll : R+e ≤ G*(n:ℝ) := by
    have h := mul_le_of_le_one_right hC hl₁
    have hN := le_mul_of_one_le_right (show 0 ≤ H+L+6 by positivity [zero_le_one.trans hH]) hn₁
    unfold G e
    linarith only [hR.1,hRcap,he₁,he₂,he₃,he₄,hN]
  have hErr := gaussian_midpoint_transfer_small_tail hn hs.le hu hU hG hAll
  have heA := mul_le_mul_of_nonneg_left hA' (mul_nonneg hC hl₀.le)
  have heB := div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_left hbb hL) hl₀.le
  change (∫ w,risk D (f w) ∂π) ≤ R+e+4*u*Real.sqrt (R+e)+4*u^2 at hPost
  refine ⟨hMean,hPost.trans ?_⟩
  change R+e+4*u*Real.sqrt (R+e)+4*u^2 ≤ _
  have hE : e ≤ C*l*A+L*b/l+6/(n:ℝ)^10 := by
    unfold e
    linarith only [heA,heB,he₃]
  unfold T
  have heq : (6+8*s*(H+C+L+7)+16*s^2)/(n:ℝ)^10 =
      6/(n:ℝ)^10+(8*s*(G+1)+16*s^2)/(n:ℝ)^10 := by unfold G; ring
  rw [heq]
  linarith only [hR.2,hE,hErr]

end
end NeuralGeneralization.Agnostic
