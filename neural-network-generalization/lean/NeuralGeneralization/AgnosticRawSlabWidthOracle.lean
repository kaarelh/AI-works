import NeuralGeneralization.AgnosticRawSlabWidthResources
import NeuralGeneralization.AgnosticRawWidthQuantizedRemainder

/-! The slab case of the coefficient-free hierarchical raw width
oracle with the manuscript's sample-size dependence. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous MeasureTheory ProbabilityTheory Set
open scoped BigOperators
noncomputable section
set_option maxHeartbeats 7000000

def rawSlabOracleResource (d J W h H t : ℕ) (κ α ζ M : ℝ) : ℝ :=
  (rawSlabOracleCount d J W h H t:ℝ)*(rawSlabOracleLog d J W H κ α ζ M)^2+M^2

theorem rawQuantized_marker_cost_le {Q U Λ L M c : ℝ}
    (hQ : Q ≤ 16*U) (hU : 0 ≤ U) (hΛ : 0 ≤ Λ) (hΛ' : Λ ≤ c*L)
    (hL : Real.log 2 ≤ L) (hc : 0 ≤ c) :
    3*Q*Λ+18*M^2 ≤ (48*c/Real.log 2+18)*(U*L^2+M^2) := by
  have hlog : 0 < Real.log 2 := Real.log_pos (by norm_num)
  have hL₀ : 0 ≤ L := hlog.le.trans hL
  have h := mul_le_mul_of_nonneg_left (mul_le_mul hQ hΛ' hΛ (by positivity)) (show 0 ≤ (3:ℝ) by norm_num)
  have hLs : L ≤ L^2/Real.log 2 := by
    apply (le_div_iff₀ hlog).mpr
    nlinarith only [mul_le_mul_of_nonneg_left hL hL₀]
  have hS := mul_le_mul_of_nonneg_left hLs (show 0 ≤ 48*c*U by positivity)
  have hh : 3*Q*Λ ≤ (48*c/Real.log 2)*(U*L^2) :=
    (show 3*Q*Λ ≤ 48*c*U*L by linarith only [h]).trans (hS.trans_eq (by ring))
  have hPos : 0 ≤ (48*c/Real.log 2)*M^2+18*(U*L^2) := by positivity
  nlinarith only [hh,hPos]

theorem shared_raw_slab_width_oracle {ν a θ K : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hK : 0 < K) :
    ∃ t₀ c : ℝ, 0 < t₀ ∧ 0 < c ∧ t₀ = 256*sharedRawSqrtScale hθ hθ₁ hK ∧ ∃ n₀ : ℕ, 2 ≤ n₀ ∧
    ∀ {d m r H N n : ℕ}, 0 < d → n₀ ≤ n → ∀ {κ α : ℝ}, 1 ≤ κ → 0 < α → α ≤ 1 →
      let ζ := rawWidthAccuracy n
      let M := rawWidthLabelRange K n
      let J := rawSlabGridExponent d m (r+1) κ α ζ
      let W := rawBooleanOracleWidth (d*J) m (r+1) n
      let A := rawSlabOracleResource d J W (r+1) (H+1) (rawBooleanOraclePrecision n) κ α ζ M
      2*J+32*(r+2)+3 ≤ H+1 → W ≤ N →
      ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
        Integrable (fun v => Real.exp (v.2^2/K^2)) D →
        (∫ v, Real.exp (v.2^2/K^2) ∂D) ≤ 2 →
        RawSlabRegular (D.map Prod.fst) κ α →
        let μ := sharedRawPrior d N H ν a θ
        let z := fun w (x : RawInputCube d) => sharedRawOutput w x.val
        (∫ S₀, risk D (rawMean (gibbs μ (rawSampleLoss z S₀) (t₀*Real.sqrt n)) z) ∂iid D n) ≤
          sInf (range (fun g : AffineReluTeacher d m r => risk D (fun x => g.output x.val)))+
          c*A/Real.sqrt n+c/((n:ℝ)+1)^2 := by
  obtain ⟨C,m₀,Ctail,hm₀,hTail,hScale,hOracle⟩ := shared_raw_slab_affine_oracle hν ha hθ hθ₁ hK
  obtain ⟨c₁,hc₁,hLog⟩ := rawQuantizedWindowLog_le_log_resources C hν hθ₁
  obtain ⟨n₀,hn₀,hCut⟩ := rawWidthRange_eventually_fits hK hm₀
  let t₀ := 256*m₀
  let c₂ := 48*(6*c₁)/Real.log 2+18
  let c := t₀*c₂+Ctail+rawWidthQuantizedRemainderConstant K
  have hlog₂ : 0 < Real.log 2 := Real.log_pos (by norm_num)
  have hRest := rawWidthQuantizedRemainderConstant_pos hK
  have ht₀ : 0 < t₀ := by unfold t₀; positivity
  have hc₂ : 0 < c₂ := by unfold c₂; positivity
  have hc : 0 < c := by unfold c; positivity
  refine ⟨t₀,c,ht₀,hc,congrArg (256*·) hScale,max 2 n₀,le_max_left _ _,?_⟩
  intro d m r H N n hd hn κ α hκ hα hα₁ ζ M J W A hH hW D _ hY hY₂ hSlab μ z
  have hn' : 0 < n := hn₀.trans_le ((le_max_right _ _).trans hn)
  have hDepth : 2*J+1+(rawBooleanCoreDepth r-1) ≤ H := by unfold rawBooleanCoreDepth; omega
  let s := H-(2*J+1+(rawBooleanCoreDepth r-1))
  have hs : H = rawQuantizedDepth J (rawBooleanLearnerDepth r s) := by
    unfold rawQuantizedDepth rawBooleanLearnerDepth s
    omega
  let t := booleanCompilerPrecision ζ
  let S := rawSlabCompilerSize d J m (r+1) t
  let ρ := rawSlabGridStripRadius d J κ α ζ
  let τ := rawQuantizerScale J ρ
  let k := rawQuantizerGain ρ (rawQuantizedBitTolerance J S ρ ζ)
  let S' := rawQuantizedProxySize S τ k
  let ζ' := rawQuantizedProxyTolerance τ ζ
  let Λ := rawCountingWindowLog C ν θ d S' ζ' M
  let L := rawSlabOracleLog d J W (H+1) κ α ζ M
  let U := rawSlabOracleCount d J W (r+1) (H+1) (rawBooleanOraclePrecision n)
  let Z := 3*(rawSlabMarkerBudget d J S r s t:ℝ)*Λ+18*M^2
  have hM : 1 ≤ M := rawWidthLabelRange_one_le K n
  have hM₀ : 0 ≤ M := zero_le_one.trans hM
  obtain ⟨hζ,hζ₁⟩ := rawWidthAccuracy_properties n
  have hJ : 0 < J := by
    apply Nat.pos_of_ne_zero
    intro he
    have hh : 8 ≤ (2:ℝ)^J := (rawSlabGridExponent_bounds d m (r+1) (zero_lt_one.trans_le hκ) hα hζ).1
    rw [he] at hh
    norm_num at hh
  have hS : S+1 ≤ W := rawSlabCompilerSize_le_width d J m (r+1) n hJ (Nat.succ_pos r)
  have hAN : d*(J+1) ≤ S+1 := (le_max_right _ _).trans (Nat.le_succ S)
  obtain ⟨hρ,hρ₁,_,_⟩ := rawSlabGridStripRadius_bounds (J := J) hd hκ hα hα₁ hζ hζ₁
  obtain ⟨hL,hLX⟩ := rawSlab_resource_log_bounds (J := J) (H := H+1) hd ((Nat.le_succ S).trans hS)
    hκ hα hζ hζ₁ hM₀
  have hΛ' : Λ ≤ (6*c₁)*L := by
    change Real.log (rawQuantizedResourceArgument d S J ζ M ρ) ≤ 6*L at hLX
    exact ((hLog d S J hζ hζ₁ hM₀ hρ hρ₁).trans
      (mul_le_mul_of_nonneg_left hLX hc₁.le)).trans_eq (by ac_rfl)
  have hΛ : 0 ≤ Λ := (rawCountingWindowLog_properties C ν θ d S'
    (lt_min hζ (by unfold τ rawQuantizerScale; positivity)) ((min_le_left _ _).trans hζ₁) hM₀).1
  have hCount : (rawSlabMarkerBudget d J S r s t:ℝ) ≤ 16*(U:ℝ) := by
    have hh := rawSlabMarkerBudget_le_oracleCount d J S r s t W (rawBooleanOraclePrecision n) hS hAN
      (rawBooleanOraclePrecision_ge n)
    rw [← hs] at hh
    exact_mod_cast hh
  have hZ : Z ≤ c₂*A := rawQuantized_marker_cost_le hCount (Nat.cast_nonneg U) hΛ hΛ' hL (by positivity)
  have hZ₀ : 0 ≤ Z := add_nonneg (mul_nonneg (mul_nonneg (by norm_num) (Nat.cast_nonneg _)) hΛ)
    (mul_nonneg (by norm_num) (sq_nonneg M))
  have hA : 0 ≤ A := add_nonneg (mul_nonneg (Nat.cast_nonneg U) (sq_nonneg L)) (sq_nonneg M)
  have hS₀ : 0 < Real.sqrt n := Real.sqrt_pos.2 (Nat.cast_pos.mpr hn')
  have hTemp : t₀*Real.sqrt n/((n:ℝ)+1) ≤ t₀/Real.sqrt n := by
    apply (div_le_div_iff₀ (by positivity) hS₀).mpr
    rw [mul_assoc,← pow_two,Real.sq_sqrt (by positivity)]
    linarith only [ht₀]
  have hC₀ : t₀*c₂ ≤ c := (le_add_of_nonneg_right (add_nonneg hTail.le hRest.le)).trans_eq (by unfold c; ring)
  have hPay : t₀*Real.sqrt n/((n:ℝ)+1)*Z ≤ c*A/Real.sqrt n := by
    calc
      _ ≤ (t₀/Real.sqrt n)*(c₂*A) := mul_le_mul hTemp hZ hZ₀ (div_nonneg ht₀.le hS₀.le)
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
    have h := hOracle (s := s) hd hn' g hκ hα hα₁ hζ hζ₁ hM (hS.trans hW)
      (hCut n ((le_max_right _ _).trans hn)) D hY hY₂ hSlab
    rw [← hs] at h
    change actual ≤ (Real.sqrt (R g+4*K^2*Real.exp (-M^2/(2*K^2)))+
      Real.sqrt (8*M^2*ζ))^2+t₀*Real.sqrt n/((n:ℝ)+1)*Z+Ctail/((n:ℝ)+1)^2 at h
    have hg₀ : 0 ≤ R g := integral_nonneg (fun _ => sq_nonneg _)
    have hr := rawWidth_quantized_inverse_square_remainder hK hg₀ hg n
    change (Real.sqrt (R g+4*K^2*Real.exp (-M^2/(2*K^2)))+Real.sqrt (8*M^2*ζ))^2 ≤
      R g+rawWidthQuantizedRemainderConstant K/((n:ℝ)+1)^2 at hr
    have hC : Ctail+rawWidthQuantizedRemainderConstant K ≤ c := by
      unfold c
      linarith only [mul_nonneg ht₀.le hc₂.le]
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
