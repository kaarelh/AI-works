import NeuralGeneralization.AgnosticRawWidthLabelRange
import NeuralGeneralization.AgnosticRawWindowPolynomial

/-! The Boolean case of the coefficient-free hierarchical raw width
oracle, with the paper's width, depth and sample-size dependence. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous MeasureTheory ProbabilityTheory Set
open scoped BigOperators
noncomputable section
set_option maxHeartbeats 3800000

def rawBooleanOracleWidth (d m h n : ℕ) : ℕ :=
  (4*((d+1)*(m+1)^h)+booleanCompilerPrecision (rawWidthAccuracy n)+2)^32

def rawBooleanOraclePrecision (n : ℕ) : ℕ :=
  ⌈Real.log (128/rawWidthAccuracy n)/Real.log 2⌉₊

def rawBooleanOracleLog (d m h H n : ℕ) (K : ℝ) : ℝ :=
  Real.log (((H:ℝ)+2)*((rawBooleanOracleWidth d m h n:ℝ)+2)*
    ((d:ℝ)+2)*3*(rawWidthLabelRange K n+2)/rawWidthAccuracy n)

def rawBooleanOracleCount (d m h H n : ℕ) : ℕ :=
  (d+1)*(h+1)*(rawBooleanOracleWidth d m h n+1)^2+(H+1)*(rawBooleanOraclePrecision n+2)^2

def rawBooleanOracleResource (d m h H n : ℕ) (K : ℝ) : ℝ :=
  ((d+1:ℕ):ℝ)^2*2^4*(rawBooleanOracleLog d m h H n K)^2+
    (rawBooleanOracleCount d m h H n:ℝ)*(rawBooleanOracleLog d m h H n K)^2+(rawWidthLabelRange K n)^2

theorem rawBooleanOraclePrecision_ge (n : ℕ) :
    booleanCompilerPrecision (rawWidthAccuracy n) ≤ rawBooleanOraclePrecision n := by
  unfold rawBooleanOraclePrecision booleanCompilerPrecision
  apply Nat.ceil_le_ceil
  apply div_le_div_of_nonneg_right _ (Real.log_pos (by norm_num)).le
  apply Real.log_le_log (by positivity [(rawWidthAccuracy_properties n).1])
  exact div_le_div_of_nonneg_right (by norm_num) (rawWidthAccuracy_properties n).1.le

theorem rawBooleanMarkerBudget_le_oracleCount (d m r s n : ℕ) :
    let ζ := rawWidthAccuracy n
    let t := booleanCompilerPrecision ζ
    let S := binaryCompilerBudget d m (r+1) t
    let H := rawBooleanLearnerDepth r s
    rawBooleanMarkerBudget d S r s t ≤ 15*rawBooleanOracleCount d m (r+1) (H+1) n := by
  intro ζ t S H
  let W := rawBooleanOracleWidth d m (r+1) n
  let u := rawBooleanOraclePrecision n
  let X := 4*((d+1)*(m+1)^(r+1))+t+2
  have hX : 0 < X := by unfold X; omega
  have hW : S+1 ≤ W :=
    (binaryCompilerBudget_power d m (r+1) t (Nat.succ_pos r)).trans
      (Nat.pow_le_pow_right hX (by decide : 14 ≤ 32))
  have ht : t ≤ u := rawBooleanOraclePrecision_ge n
  have hD : rawBooleanCoreDepth r ≤ 14*(r+2) := by unfold rawBooleanCoreDepth; omega
  have hFirst : (S+1)*(d+1) ≤ (d+1)*(r+2)*(W+1)^2 := by
    have h : S+1 ≤ (r+2)*(W+1)^2 := by
      calc
        _ ≤ W+1 := by omega
        _ ≤ (W+1)*(W+1) := Nat.le_mul_of_pos_right _ (Nat.succ_pos W)
        _ ≤ _ := by rw [pow_two]; exact Nat.le_mul_of_pos_left _ (by omega)
    simpa only [mul_comm (S+1) (d+1),mul_assoc] using Nat.mul_le_mul_left (d+1) h
  have hCore : rawBooleanCoreDepth r*((S+1)*(S+2)) ≤ 14*((d+1)*(r+2)*(W+1)^2) := by
    have hMul : (S+1)*(S+2) ≤ (W+1)^2 := by rw [pow_two]; exact Nat.mul_le_mul (by omega) (by omega)
    have hh := Nat.mul_le_mul hD hMul
    calc
      _ ≤ 14*((r+2)*(W+1)^2) := hh.trans_eq (by ring)
      _ ≤ _ := Nat.mul_le_mul_left 14 (by rw [mul_assoc]; exact Nat.le_mul_of_pos_left _ (Nat.succ_pos d))
  have htu : t+3 ≤ 2*(u+2) := by omega
  have hMul : (t+2)*(t+3) ≤ 2*(u+2)^2 :=
    (Nat.mul_le_mul (show t+2 ≤ u+2 by omega) htu).trans_eq (by ring)
  have hPad : H*((t+2)*(t+3))+(t+3) ≤ 2*((H+1+1)*(u+2)^2) := by
    have hLast : t+3 ≤ 2*(u+2)^2 := (Nat.le_mul_of_pos_left (t+3) (by omega : 0 < t+2)).trans hMul
    calc
      _ ≤ H*(2*(u+2)^2)+2*(u+2)^2 := Nat.add_le_add (Nat.mul_le_mul_left H hMul) hLast
      _ ≤ 2*((H+1)*(u+2)^2)+2*(u+2)^2 := by
        apply Nat.add_le_add_right
        exact (Nat.mul_le_mul_right _ (show H ≤ H+1 by omega)).trans_eq (by ring)
      _ = _ := by ring
  unfold rawBooleanMarkerBudget rawBooleanOracleCount
  change (S+1)*(d+1)+rawBooleanCoreDepth r*((S+1)*(S+2))+H*((t+2)*(t+3))+(t+3) ≤
    15*((d+1)*(r+2)*(W+1)^2+(H+1+1)*(u+2)^2)
  omega

private theorem resource_log_mono (d S W H : ℕ) {ζ M : ℝ}
    (hW : S ≤ W) (hζ : 0 < ζ) (hM : 0 ≤ M) :
    Real.log (rawCountingResourceArgument d S ζ M) ≤
      Real.log (((H:ℝ)+2)*((W:ℝ)+2)*((d:ℝ)+2)*3*(M+2)/ζ) := by
  unfold rawCountingResourceArgument
  apply Real.log_le_log (by positivity)
  apply div_le_div_of_nonneg_right _ hζ.le
  have hS : (S:ℝ)+2 ≤ (W:ℝ)+2 := by
    exact add_le_add (show (S:ℝ) ≤ (W:ℝ) from Nat.cast_le.mpr hW) le_rfl
  have h := mul_le_mul_of_nonneg_right
    (mul_le_mul_of_nonneg_left hS (show 0 ≤ (d:ℝ)+2 by positivity)) (show 0 ≤ M+2 by positivity)
  have hh : 1 ≤ ((H:ℝ)+2)*3 := by linarith only [Nat.cast_nonneg (α := ℝ) H]
  have he := le_mul_of_one_le_left (show 0 ≤ ((d:ℝ)+2)*((W:ℝ)+2)*(M+2) by positivity) hh
  exact h.trans (he.trans_eq (by ring))

private theorem marker_cost_le_resource {Q U Λ L M A c₁ : ℝ}
    (hQ : Q ≤ 15*U) (hU : 0 ≤ U) (hΛ : 0 ≤ Λ) (hΛ' : Λ ≤ c₁*L)
    (hL : Real.log 2 ≤ L) (hc₁ : 0 ≤ c₁) (hUL : U*L^2 ≤ A) (hM : M^2 ≤ A) :
    3*Q*Λ+18*M^2 ≤ (45*c₁/Real.log 2+18)*A := by
  have hlog₂ : 0 < Real.log 2 := Real.log_pos (by norm_num)
  have hL₀ : 0 ≤ L := hlog₂.le.trans hL
  have hLs : L ≤ L^2/Real.log 2 := by
    apply (le_div_iff₀ hlog₂).mpr
    nlinarith only [mul_le_mul_of_nonneg_left hL hL₀]
  have h := mul_le_mul hQ hΛ' hΛ (by positivity)
  have hh := mul_le_mul_of_nonneg_left hLs (show 0 ≤ 45*c₁*U by positivity)
  have h₁ := mul_le_mul_of_nonneg_left hUL (show 0 ≤ 45*c₁/Real.log 2 by positivity)
  have h₂ := mul_le_mul_of_nonneg_left hM (show 0 ≤ (18:ℝ) by norm_num)
  calc
    _ ≤ 45*c₁*U*L+18*M^2 := by linarith only [mul_le_mul_of_nonneg_left h (show (0:ℝ) ≤ 3 by norm_num)]
    _ ≤ (45*c₁/Real.log 2)*(U*L^2)+18*M^2 := by
      exact add_le_add (hh.trans_eq (by ring)) le_rfl
    _ ≤ _ := (add_le_add h₁ h₂).trans_eq (by ring)

theorem shared_raw_boolean_width_oracle {ν a θ K : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hK : 0 < K) :
    ∃ t₀ c : ℝ, 0 < t₀ ∧ 0 < c ∧ t₀ = 256*sharedRawSqrtScale hθ hθ₁ hK ∧ ∃ n₀ : ℕ, 2 ≤ n₀ ∧
    ∀ {d m r H N n : ℕ}, n₀ ≤ n → 32*(r+2) ≤ H+1 →
      rawBooleanOracleWidth d m (r+1) n ≤ N →
      ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
        Integrable (fun v : RawInputCube d × ℝ => Real.exp (v.2^2/K^2)) D →
        (∫ v, Real.exp (v.2^2/K^2) ∂D) ≤ 2 →
        (∀ᵐ v ∂D, ∃ x : Cube d, v.1 = booleanRawInput x) →
        let μ := sharedRawPrior d N H ν a θ
        let z := fun w (x : RawInputCube d) => sharedRawOutput w x.val
        (∫ S, risk D (rawMean (gibbs μ (rawSampleLoss z S) (t₀*Real.sqrt n)) z) ∂iid D n) ≤
          sInf (range (fun g : AffineReluTeacher d m r => risk D (fun x => g.output x.val)))+
          c*rawBooleanOracleResource d m (r+1) (H+1) n K/Real.sqrt n+c/((n:ℝ)+1)^2 := by
  obtain ⟨C,m₀,Ctail,hm₀,hTail,hScale,hOracle⟩ := shared_raw_boolean_affine_oracle hν ha hθ hθ₁ hK
  obtain ⟨c₁,hc₁,hLog⟩ := rawCountingWindowLog_le_log_resources C hν hθ₁
  obtain ⟨n₀,hn₀,hCut⟩ := rawWidthRange_eventually_fits hK hm₀
  let t₀ := 256*m₀
  let c₂ := 45*c₁/Real.log 2+18
  let c := t₀*c₂+Ctail+rawWidthRemainderConstant K
  have hlog₂ : 0 < Real.log 2 := Real.log_pos (by norm_num)
  have hRest := rawWidthRemainderConstant_pos hK
  have hc₂ : 0 < c₂ := by unfold c₂; positivity
  have hc : 0 < c := by unfold c t₀; positivity
  refine ⟨t₀,c,by unfold t₀; positivity,hc,congrArg (256*·) hScale,max 2 n₀,le_max_left _ _,?_⟩
  intro d m r H N n hn hH hW D _ hY hY₂ hBoolean μ z
  have hn' : 0 < n := hn₀.trans_le ((le_max_right _ _).trans hn)
  have hdepth : rawBooleanCoreDepth r-1 ≤ H := by unfold rawBooleanCoreDepth; omega
  obtain ⟨s,hs⟩ : ∃ s, H = rawBooleanLearnerDepth r s :=
    ⟨H-(rawBooleanCoreDepth r-1),by unfold rawBooleanLearnerDepth; omega⟩
  let ζ := rawWidthAccuracy n
  let M := rawWidthLabelRange K n
  let t := booleanCompilerPrecision ζ
  let S := binaryCompilerBudget d m (r+1) t
  let W := rawBooleanOracleWidth d m (r+1) n
  let L := rawBooleanOracleLog d m (r+1) (H+1) n K
  let P := rawCountingResourceArgument d S ζ M
  let U := rawBooleanOracleCount d m (r+1) (H+1) n
  let A := rawBooleanOracleResource d m (r+1) (H+1) n K
  let Λ := rawCountingWindowLog C ν θ d S ζ M
  let Z := 3*(rawBooleanMarkerBudget d S r s t:ℝ)*Λ+18*M^2
  have hM : 1 ≤ M := rawWidthLabelRange_one_le K n
  have hM₀ : 0 ≤ M := zero_le_one.trans hM
  obtain ⟨hζ,hζ₁⟩ := rawWidthAccuracy_properties n
  have hSW : S+1 ≤ W := (binaryCompilerBudget_power d m (r+1) t (Nat.succ_pos r)).trans
    (Nat.pow_le_pow_right (by omega : 0 < 4*((d+1)*(m+1)^(r+1))+t+2) (by decide))
  have hP : 2 ≤ P := (rawCountingResourceArgument_bounds d S hζ hζ₁ hM₀).1
  have hL : Real.log P ≤ L := resource_log_mono d S W (H+1) (Nat.le_succ S |>.trans hSW) hζ hM₀
  have hL₂ : Real.log 2 ≤ L := (Real.log_le_log (by norm_num) hP).trans hL
  have hΛ : 0 ≤ Λ := (rawCountingWindowLog_properties C ν θ d S hζ hζ₁ hM₀).1
  have hΛ' : Λ ≤ c₁*L := (hLog d S hζ hζ₁ hM₀).trans (mul_le_mul_of_nonneg_left hL hc₁.le)
  have hCount : (rawBooleanMarkerBudget d S r s t:ℝ) ≤ 15*(U:ℝ) := by
    have hh := rawBooleanMarkerBudget_le_oracleCount d m r s n
    change rawBooleanMarkerBudget d S r s t ≤
      15*rawBooleanOracleCount d m (r+1) (rawBooleanLearnerDepth r s+1) n at hh
    rw [← hs] at hh
    exact_mod_cast hh
  have hZ : Z ≤ c₂*A := by
    have hdpart : 0 ≤ ((d+1:ℕ):ℝ)^2*(2:ℝ)^4*L^2 :=
      mul_nonneg (mul_nonneg (sq_nonneg _) (pow_nonneg (by norm_num) _)) (sq_nonneg _)
    have hpart : 0 ≤ (U:ℝ)*L^2 := mul_nonneg (Nat.cast_nonneg U) (sq_nonneg L)
    have hU : (U:ℝ)*L^2 ≤ A := by
      change (U:ℝ)*L^2 ≤ ((d+1:ℕ):ℝ)^2*2^4*L^2+(U:ℝ)*L^2+M^2
      linarith only [hdpart,sq_nonneg M]
    have hMm : M^2 ≤ A := by
      change M^2 ≤ ((d+1:ℕ):ℝ)^2*2^4*L^2+(U:ℝ)*L^2+M^2
      exact le_add_of_nonneg_left (add_nonneg hdpart hpart)
    exact marker_cost_le_resource hCount (Nat.cast_nonneg U) hΛ hΛ' hL₂ hc₁.le hU hMm
  have hA : 0 ≤ A := by
    change 0 ≤ ((d+1:ℕ):ℝ)^2*2^4*L^2+(U:ℝ)*L^2+M^2
    exact add_nonneg (add_nonneg (mul_nonneg (mul_nonneg (sq_nonneg _) (pow_nonneg (by norm_num) _))
      (sq_nonneg _)) (mul_nonneg (Nat.cast_nonneg U) (sq_nonneg _))) (sq_nonneg _)
  have hS₀ : 0 < Real.sqrt n := Real.sqrt_pos.2 (by exact_mod_cast hn')
  have hTemp : t₀*Real.sqrt n/((n:ℝ)+1) ≤ t₀/Real.sqrt n := by
    have h : 0 < t₀ := by unfold t₀; positivity
    apply (div_le_div_iff₀ (by positivity) hS₀).mpr
    rw [mul_assoc,← pow_two,Real.sq_sqrt (by positivity)]
    linarith only [h]
  have hZ₀ : 0 ≤ Z :=
    add_nonneg (mul_nonneg (mul_nonneg (by norm_num) (Nat.cast_nonneg _)) hΛ)
      (mul_nonneg (by norm_num) (sq_nonneg M))
  have ht₀ : 0 ≤ t₀ := mul_nonneg (by norm_num) hm₀.le
  have hC₀ : t₀*c₂ ≤ c := le_add_of_nonneg_right (add_nonneg hTail.le hRest.le) |>.trans_eq (by unfold c; ring)
  have hPay : t₀*Real.sqrt n/((n:ℝ)+1)*Z ≤ c*A/Real.sqrt n := by
    calc
      _ ≤ (t₀/Real.sqrt n)*(c₂*A) := mul_le_mul hTemp hZ hZ₀ (div_nonneg ht₀ hS₀.le)
      _ = (t₀*c₂)*(A/Real.sqrt n) := by simp only [div_eq_mul_inv]; ac_rfl
      _ ≤ _ := (mul_le_mul_of_nonneg_right hC₀ (div_nonneg hA hS₀.le)).trans_eq (by rw [mul_div_assoc])
  let g₀ : AffineReluTeacher d m r := ⟨fun _ => 0,fun _ _ => 0,0⟩
  letI : Nonempty (AffineReluTeacher d m r) := ⟨g₀⟩
  let R := fun g : AffineReluTeacher d m r => risk D (fun x => g.output x.val)
  have hg₀ : R g₀ ≤ 2*K^2 := by
    have he (x : RawInputCube d) : g₀.output x.val = 0 := by simp [g₀,AffineReluTeacher.output]
    simpa only [R,risk,he,zero_sub,neg_sq] using (square_exponential_label_tail D hK hY hY₂ hM₀).2.1
  let actual := ∫ S₀, risk D (rawMean (gibbs μ (rawSampleLoss z S₀) (t₀*Real.sqrt n)) z) ∂iid D n
  let penalty := c*A/Real.sqrt n+c/((n:ℝ)+1)^2
  have hSmall (g : AffineReluTeacher d m r) (hg : R g ≤ 2*K^2+1) : actual ≤ R g+penalty := by
    have h := hOracle (s := s) hn' g hζ hζ₁ hM (hSW.trans hW)
      (hCut n ((le_max_right _ _).trans hn)) D hY hY₂ hBoolean
    rw [← hs] at h
    change actual ≤ (Real.sqrt (R g+4*K^2*Real.exp (-M^2/(2*K^2)))+(3/4)*M*ζ)^2+
      t₀*Real.sqrt n/((n:ℝ)+1)*Z+Ctail/((n:ℝ)+1)^2 at h
    have hg₀ : 0 ≤ R g := integral_nonneg (fun _ => sq_nonneg _)
    have hr := rawWidth_inverse_square_remainder hK hg₀ hg n
    change (Real.sqrt (R g+4*K^2*Real.exp (-M^2/(2*K^2)))+(3/4)*M*ζ)^2 ≤
      R g+rawWidthRemainderConstant K/((n:ℝ)+1)^2 at hr
    have hC : Ctail+rawWidthRemainderConstant K ≤ c := by
      unfold c
      linarith only [show 0 ≤ t₀*c₂ by unfold t₀; positivity]
    have hRem := div_le_div_of_nonneg_right hC (show 0 ≤ ((n:ℝ)+1)^2 by positivity)
    rw [add_div] at hRem
    unfold penalty
    linarith only [h,hr,hPay,hRem]
  have hAll (g : AffineReluTeacher d m r) : actual ≤ R g+penalty := by
    by_cases hg : R g ≤ 2*K^2+1
    · exact hSmall g hg
    · have h := hSmall g₀ (by linarith only [hg₀])
      linarith only [h,hg₀,lt_of_not_ge hg]
  exact (le_comparator_inf R hAll).trans_eq (by unfold penalty; ring)

end
end NeuralGeneralization.Agnostic
