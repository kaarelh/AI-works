import NeuralGeneralization.AgnosticIndependentDensityAffine
import NeuralGeneralization.AgnosticIndependentSlabAffine
import NeuralGeneralization.AgnosticIndependentWidthResources

/-! Uniform comparison with the best raw ReLU teacher at one prescribed
dense architecture. The count charges extra depth only for output-bit padding. -/
namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous MeasureTheory ProbabilityTheory Set
open scoped BigOperators
noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 4600000

def independentWidthRisk (d H N n : ℕ) (c p θ m₀ : ℝ) (D : Measure (RawInputCube d × ℝ)) : ℝ :=
  let μ := independentNetworkPrior (independentFanIn d N H) N c p θ
  let z := fun (w : IndependentDenseLatents d N H) (x : RawInputCube d) => independentDenseOutput w x.val
  ∫ S, risk D (rawMean (gibbs μ (rawSampleLoss z S) (256*(m₀*(n:ℝ)^(1/3:ℝ))^2)) z) ∂iid D n

def independentTeacherRisk (d m r : ℕ) (D : Measure (RawInputCube d × ℝ)) : ℝ :=
  sInf (range (fun g : AffineReluTeacher d m r => risk D (fun x => g.output x.val)))

theorem independent_density_width_oracle {c p θ K : ℝ} (hc : 0 < c) (hp : 2 < p) (hθ : 0 < θ) (hK : 0 < K) :
    ∃ m₀ B : ℝ, 0 < m₀ ∧ 0 < B ∧ ∃ n₀ : ℕ, 2 ≤ n₀ ∧
    ∀ {d m r H N n : ℕ}, 0 < d → n₀ ≤ n → ∀ {κ : ℝ},
      let ζ := rawWidthAccuracy n
      let M := rawWidthLabelRange K n
      let J := rawDensityGridExponent d m (r+1) κ ζ
      let W := rawBooleanOracleWidth (d*J) m (r+1) n
      let A := rawSlabOracleResource d J W (r+1) (H+1) (rawBooleanOraclePrecision n) κ 1 ζ M
      2*J+32*(r+2)+3 ≤ H+1 → W ≤ N →
      ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
        Integrable (fun v => Real.exp (v.2^2/K^2)) D →
        (∫ v, Real.exp (v.2^2/K^2) ∂D) ≤ 2 →
        RawDensityAtMost (D.map Prod.fst) κ →
        independentWidthRisk d H N n c p θ m₀ D ≤ independentTeacherRisk d m r D+
          B*(1+A)*(1+Real.log ((N:ℝ)+2))/(n:ℝ)^(1/3:ℝ)+B/((n:ℝ)+1)^2 := by
  obtain ⟨a,m₀,C,ha,hm,hC,hOracle⟩ := independent_density_affine_oracle hc hp hθ hK
  obtain ⟨n₀,hn₀,hCut⟩ := independent_width_range_fits hK hm
  let B := 256*m₀^2*(256*a+6)+C+4*rawWidthQuantizedRemainderConstant K
  have hRest := rawWidthQuantizedRemainderConstant_pos hK
  have ha₀ := zero_le_one.trans ha
  have hB : 0 < B := by unfold B; positivity
  refine ⟨m₀,B,hm,hB,max 2 n₀,le_max_left _ _,?_⟩
  intro d m r H N n hd hn κ ζ M J W A hH hW D _ hY hY₂ hDensity
  letI : IsProbabilityMeasure (D.map Prod.fst) := Measure.isProbabilityMeasure_map measurable_fst.aemeasurable
  have hκ : 1 ≤ κ := hDensity.one_le
  have hn' : 0 < n := hn₀.trans_le ((le_max_right _ _).trans hn)
  have hDepth : 2*J+1+(rawBooleanCoreDepth r-1) ≤ H := by unfold rawBooleanCoreDepth; omega
  let s := H-(2*J+1+(rawBooleanCoreDepth r-1))
  have hs : H = rawQuantizedDepth J (rawBooleanLearnerDepth r s) := by
    unfold rawQuantizedDepth rawBooleanLearnerDepth s
    omega
  let t := booleanCompilerPrecision ζ
  let S := rawSlabCompilerSize d J m (r+1) t
  let ρ := rawSlabGridStripRadius d J κ 1 ζ
  let L := rawSlabOracleLog d J W (H+1) κ 1 ζ M
  let U := rawSlabOracleCount d J W (r+1) (H+1) (rawBooleanOraclePrecision n)
  let Z := a*(rawSlabMarkerBudget d J S r s t:ℝ)*(1+Real.log (rawQuantizedResourceArgument d S J ζ M ρ)+Real.log ((N:ℝ)+2))+6*M
  have hM : 1 ≤ M := rawWidthLabelRange_one_le K n
  have hM₀ : 0 ≤ M := zero_le_one.trans hM
  obtain ⟨hζ,hζ₁⟩ := rawWidthAccuracy_properties n
  have hJ : 0 < J := (rawDensityGridExponent_bounds m (r+1) hd hκ hζ hζ₁).1
  have hS : S+1 ≤ W := rawSlabCompilerSize_le_width d J m (r+1) n hJ (Nat.succ_pos r)
  have hAN : d*(J+1) ≤ S+1 := (le_max_right _ _).trans (Nat.le_succ S)
  obtain ⟨hρ,hρ₁,_,_⟩ := rawSlabGridStripRadius_bounds (J := J) hd hκ zero_lt_one le_rfl hζ hζ₁
  obtain ⟨hL,hLX⟩ := rawSlab_resource_log_bounds (J := J) (H := H+1) hd ((Nat.le_succ S).trans hS)
    hκ zero_lt_one hζ hζ₁ hM₀
  have hCount : (rawSlabMarkerBudget d J S r s t:ℝ) ≤ 16*(U:ℝ) := by
    have hh := rawSlabMarkerBudget_le_oracleCount d J S r s t W (rawBooleanOraclePrecision n) hS hAN
      (rawBooleanOraclePrecision_ge n)
    rw [← hs] at hh
    exact_mod_cast hh
  let ZN := Real.log ((N:ℝ)+2)
  have hnlog : 0 ≤ ZN := Real.log_nonneg (by linarith only [Nat.cast_nonneg (α := ℝ) N])
  have hZ : Z ≤ (256*a+6)*(1+A)*(1+ZN) := independent_width_cost hCount (Nat.cast_nonneg U)
    (Nat.cast_nonneg _) ha hM hL hLX hnlog
  have hA : 0 ≤ A := add_nonneg (mul_nonneg (Nat.cast_nonneg U) (sq_nonneg L)) (sq_nonneg M)
  have hOne : 1 ≤ (1+A)*(1+ZN) := one_le_mul_of_one_le_of_one_le (by linarith) (by linarith)
  have hBC : 256*m₀^2*(256*a+6)+C ≤ B := by unfold B; linarith only [hRest]
  have hPay : 256*m₀^2*Z+C ≤ B*(1+A)*(1+ZN) := by
    have hz := mul_le_mul_of_nonneg_left hZ (show 0 ≤ 256*m₀^2 by positivity)
    have hh := mul_le_mul_of_nonneg_right hBC (zero_le_one.trans hOne)
    nlinarith only [hz,hh,le_mul_of_one_le_right hC.le hOne]
  have hRem : 4*rawWidthQuantizedRemainderConstant K ≤ B := by
    unfold B
    linarith only [hC,show 0 ≤ 256*m₀^2*(256*a+6) by positivity]
  let g₀ : AffineReluTeacher d m r := ⟨fun _ => 0,fun _ _ => 0,0⟩
  letI : Nonempty (AffineReluTeacher d m r) := ⟨g₀⟩
  let R := fun g : AffineReluTeacher d m r => risk D (fun x => g.output x.val)
  have hg₀ : R g₀ ≤ 2*K^2 := by
    have he (x : RawInputCube d) : g₀.output x.val = 0 := by simp [g₀,AffineReluTeacher.output]
    simpa only [R,risk,he,zero_sub,neg_sq] using (square_exponential_label_tail D hK hY hY₂ hM₀).2.1
  let actual := independentWidthRisk d H N n c p θ m₀ D
  let penalty := B*(1+A)*(1+ZN)/(n:ℝ)^(1/3:ℝ)+B/((n:ℝ)+1)^2
  have hSmall (g : AffineReluTeacher d m r) (hg : R g ≤ 2*K^2+1) : actual ≤ R g+penalty := by
    have h := hOracle (s := s) hd hn' g hκ hζ hζ₁ hM (hS.trans hW)
      (hCut n ((le_max_right _ _).trans hn)) D hY hY₂ hDensity
    rw [← hs] at h
    change actual ≤ (Real.sqrt (R g+4*K^2*Real.exp (-M^2/(2*K^2)))+
      Real.sqrt (32*M^2*ζ))^2+(256*m₀^2*Z+C)/(n:ℝ)^(1/3:ℝ) at h
    have hr := independent_width_approximation hK (show 0 ≤ R g from integral_nonneg (fun _ => sq_nonneg _)) hg n
    change (Real.sqrt (R g+4*K^2*Real.exp (-M^2/(2*K^2)))+Real.sqrt (32*M^2*ζ))^2 ≤
      R g+4*rawWidthQuantizedRemainderConstant K/((n:ℝ)+1)^2 at hr
    unfold penalty
    linarith only [h,hr,div_le_div_of_nonneg_right hPay (Real.rpow_nonneg (Nat.cast_nonneg n) (1/3:ℝ)),
      div_le_div_of_nonneg_right hRem (sq_nonneg ((n:ℝ)+1))]
  have hAll (g : AffineReluTeacher d m r) : actual ≤ R g+penalty := by
    by_cases hg : R g ≤ 2*K^2+1
    · exact hSmall g hg
    · have h := hSmall g₀ (by linarith only [hg₀])
      linarith only [h,hg₀,lt_of_not_ge hg]
  exact (le_comparator_inf R hAll).trans_eq (by unfold penalty independentTeacherRisk R; ring)

theorem independent_slab_width_oracle {c p θ K : ℝ} (hc : 0 < c) (hp : 2 < p) (hθ : 0 < θ) (hK : 0 < K) :
    ∃ m₀ B : ℝ, 0 < m₀ ∧ 0 < B ∧ ∃ n₀ : ℕ, 2 ≤ n₀ ∧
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
        independentWidthRisk d H N n c p θ m₀ D ≤ independentTeacherRisk d m r D+
          B*(1+A)*(1+Real.log ((N:ℝ)+2))/(n:ℝ)^(1/3:ℝ)+B/((n:ℝ)+1)^2 := by
  obtain ⟨a,m₀,C,ha,hm,hC,hOracle⟩ := independent_slab_affine_oracle hc hp hθ hK
  obtain ⟨n₀,hn₀,hCut⟩ := independent_width_range_fits hK hm
  let B := 256*m₀^2*(256*a+6)+C+4*rawWidthQuantizedRemainderConstant K
  have hRest := rawWidthQuantizedRemainderConstant_pos hK
  have ha₀ := zero_le_one.trans ha
  have hB : 0 < B := by unfold B; positivity
  refine ⟨m₀,B,hm,hB,max 2 n₀,le_max_left _ _,?_⟩
  intro d m r H N n hd hn κ α hκ hα hα₁ ζ M J W A hH hW D _ hY hY₂ hSlab
  have hn' : 0 < n := hn₀.trans_le ((le_max_right _ _).trans hn)
  have hDepth : 2*J+1+(rawBooleanCoreDepth r-1) ≤ H := by unfold rawBooleanCoreDepth; omega
  let s := H-(2*J+1+(rawBooleanCoreDepth r-1))
  have hs : H = rawQuantizedDepth J (rawBooleanLearnerDepth r s) := by
    unfold rawQuantizedDepth rawBooleanLearnerDepth s
    omega
  let t := booleanCompilerPrecision ζ
  let S := rawSlabCompilerSize d J m (r+1) t
  let ρ := rawSlabGridStripRadius d J κ α ζ
  let L := rawSlabOracleLog d J W (H+1) κ α ζ M
  let U := rawSlabOracleCount d J W (r+1) (H+1) (rawBooleanOraclePrecision n)
  let Z := a*(rawSlabMarkerBudget d J S r s t:ℝ)*(1+Real.log (rawQuantizedResourceArgument d S J ζ M ρ)+Real.log ((N:ℝ)+2))+6*M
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
  have hCount : (rawSlabMarkerBudget d J S r s t:ℝ) ≤ 16*(U:ℝ) := by
    have hh := rawSlabMarkerBudget_le_oracleCount d J S r s t W (rawBooleanOraclePrecision n) hS hAN
      (rawBooleanOraclePrecision_ge n)
    rw [← hs] at hh
    exact_mod_cast hh
  let ZN := Real.log ((N:ℝ)+2)
  have hnlog : 0 ≤ ZN := Real.log_nonneg (by linarith only [Nat.cast_nonneg (α := ℝ) N])
  have hZ : Z ≤ (256*a+6)*(1+A)*(1+ZN) := independent_width_cost hCount (Nat.cast_nonneg U)
    (Nat.cast_nonneg _) ha hM hL hLX hnlog
  have hA : 0 ≤ A := add_nonneg (mul_nonneg (Nat.cast_nonneg U) (sq_nonneg L)) (sq_nonneg M)
  have hOne : 1 ≤ (1+A)*(1+ZN) := one_le_mul_of_one_le_of_one_le (by linarith) (by linarith)
  have hBC : 256*m₀^2*(256*a+6)+C ≤ B := by unfold B; linarith only [hRest]
  have hPay : 256*m₀^2*Z+C ≤ B*(1+A)*(1+ZN) := by
    have hz := mul_le_mul_of_nonneg_left hZ (show 0 ≤ 256*m₀^2 by positivity)
    have hh := mul_le_mul_of_nonneg_right hBC (zero_le_one.trans hOne)
    nlinarith only [hz,hh,le_mul_of_one_le_right hC.le hOne]
  have hRem : 4*rawWidthQuantizedRemainderConstant K ≤ B := by
    unfold B
    linarith only [hC,show 0 ≤ 256*m₀^2*(256*a+6) by positivity]
  let g₀ : AffineReluTeacher d m r := ⟨fun _ => 0,fun _ _ => 0,0⟩
  letI : Nonempty (AffineReluTeacher d m r) := ⟨g₀⟩
  let R := fun g : AffineReluTeacher d m r => risk D (fun x => g.output x.val)
  have hg₀ : R g₀ ≤ 2*K^2 := by
    have he (x : RawInputCube d) : g₀.output x.val = 0 := by simp [g₀,AffineReluTeacher.output]
    simpa only [R,risk,he,zero_sub,neg_sq] using (square_exponential_label_tail D hK hY hY₂ hM₀).2.1
  let actual := independentWidthRisk d H N n c p θ m₀ D
  let penalty := B*(1+A)*(1+ZN)/(n:ℝ)^(1/3:ℝ)+B/((n:ℝ)+1)^2
  have hSmall (g : AffineReluTeacher d m r) (hg : R g ≤ 2*K^2+1) : actual ≤ R g+penalty := by
    have h := hOracle (s := s) hd hn' g hκ hα hα₁ hζ hζ₁ hM (hS.trans hW)
      (hCut n ((le_max_right _ _).trans hn)) D hY hY₂ hSlab
    rw [← hs] at h
    change actual ≤ (Real.sqrt (R g+4*K^2*Real.exp (-M^2/(2*K^2)))+
      Real.sqrt (32*M^2*ζ))^2+(256*m₀^2*Z+C)/(n:ℝ)^(1/3:ℝ) at h
    have hr := independent_width_approximation hK (show 0 ≤ R g from integral_nonneg (fun _ => sq_nonneg _)) hg n
    change (Real.sqrt (R g+4*K^2*Real.exp (-M^2/(2*K^2)))+Real.sqrt (32*M^2*ζ))^2 ≤
      R g+4*rawWidthQuantizedRemainderConstant K/((n:ℝ)+1)^2 at hr
    unfold penalty
    linarith only [h,hr,div_le_div_of_nonneg_right hPay (Real.rpow_nonneg (Nat.cast_nonneg n) (1/3:ℝ)),
      div_le_div_of_nonneg_right hRem (sq_nonneg ((n:ℝ)+1))]
  have hAll (g : AffineReluTeacher d m r) : actual ≤ R g+penalty := by
    by_cases hg : R g ≤ 2*K^2+1
    · exact hSmall g hg
    · have h := hSmall g₀ (by linarith only [hg₀])
      linarith only [h,hg₀,lt_of_not_ge hg]
  exact (le_comparator_inf R hAll).trans_eq (by unfold penalty independentTeacherRisk R; ring)

end
end NeuralGeneralization.Agnostic
