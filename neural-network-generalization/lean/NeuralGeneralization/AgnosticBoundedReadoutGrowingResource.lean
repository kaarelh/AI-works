import NeuralGeneralization.AgnosticBoundedReadoutContinuous
import NeuralGeneralization.AgnosticRawCompilerResourceGrowth

/-! The paper's reference width fits every prescribed learner width
at least n, while the depth can be as large as the square root of n. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open scoped ProbabilityTheory

noncomputable section
set_option maxHeartbeats 10000000
set_option backward.isDefEq.respectTransparency false

def rawBoundedGrowingTeacherWidth (r n : ℕ) : ℕ :=
  rawGrowingTeacherWidth (4*32) (r+1) n

theorem raw_bounded_growing_resource (d r : ℕ) {K α A B : ℝ}
    (hK : 1 ≤ K) (hα : 0 < α) (hA : 0 ≤ A) (hB : 0 ≤ B) :
    ∃ C > (0:ℝ), ∃ n₀ : ℕ, 4 ≤ n₀ ∧
    ∀ {n d' J H : ℕ}, n₀ ≤ n → (d':ℝ) ≤ A*rawSampleLog n →
      (J:ℝ) ≤ B*rawSampleLog n → (H:ℝ) ≤ Real.sqrt n →
      let m := rawBoundedGrowingTeacherWidth r n
      let W := rawBooleanOracleWidth d' m (r+1) n
      W ≤ n ∧ rawSlabOracleResource d J W (r+1) (H+1) (rawBooleanOraclePrecision n) K α
          (rawWidthAccuracy n) 1 ≤ C*(rawSampleLog n)^66*Real.sqrt n := by
  obtain ⟨V,hV,hWidth⟩ := raw_compiler_width_growth_bound (c := 4*32) (h := r+1)
    (by decide) (Nat.succ_pos _) hA
  obtain ⟨n₁,_,hFit⟩ := raw_growing_compiler_width_fits (c := 4*32) (h := r+1)
    (by decide) (Nat.succ_pos _) (by norm_num) hA
  obtain ⟨C,hC,hResource⟩ := raw_compiler_resource_growth d (r+1)
    (A := V) hK hα hB (zero_le_one : (0:ℝ) ≤ 1)
  refine ⟨6*C,by positivity,max 4 n₁,le_max_left _ _,?_⟩
  intro n d' J H hn hd' hJ hH m W
  have hn₄ := (le_max_left _ _).trans hn
  have hn₀ : 0 < n := (by decide : (0:ℕ) < 4).trans_le hn₄
  have hnR : (4:ℝ) ≤ n := by exact_mod_cast hn₄
  have hN : W ≤ n := hFit ((le_max_right _ _).trans hn) hd'
  let X := (n:ℝ)+2
  let L := rawSampleLog n
  let Y := Real.sqrt (2*Real.sqrt X)
  have hX : 0 ≤ X := by unfold X; positivity
  have hY : Y^2 = 2*Real.sqrt X := Real.sq_sqrt (by positivity)
  have hY₀ : 0 ≤ Y := Real.sqrt_nonneg _
  have hx₁ : (1:ℝ) ≤ Real.sqrt X := by
    rw [← Real.sqrt_one]
    apply Real.sqrt_le_sqrt
    unfold X
    linarith only [hnR]
  have hY₁ : 1 ≤ Y := (sq_le_sq₀ zero_le_one hY₀).1 (by rw [hY]; linarith only [hx₁])
  have hWp : (W:ℝ) ≤ V*L^32*X^(1/4:ℝ) := by
    simpa only [W,m,rawBoundedGrowingTeacherWidth,L,X,show (32:ℝ)/((4*32:ℕ):ℝ) = 1/4 by norm_num] using hWidth hn₀ hd'
  have hWy : X^(1/4:ℝ) ≤ Y := by
    apply (sq_le_sq₀ (Real.rpow_nonneg hX _) hY₀).mp
    rw [← Real.rpow_natCast,← Real.rpow_mul hX,hY,show (1/4:ℝ)*(2:ℕ) = 1/2 by norm_num,
      ← Real.sqrt_eq_rpow]
    linarith only [hx₁]
  have hW : (W:ℝ) ≤ V*L^32*Y := hWp.trans (mul_le_mul_of_nonneg_left hWy (by positivity))
  have hHy : ((H+1:ℕ):ℝ) ≤ Y^2 := by
    rw [hY,Nat.cast_add,Nat.cast_one]
    have hh := Real.sqrt_le_sqrt (show (n:ℝ) ≤ X by unfold X; linarith)
    linarith only [hH,hh,hx₁]
  have hD : H+1 ≤ n := by
    have hh : Real.sqrt (n:ℝ) ≤ (n:ℝ)/2 := by
      apply (sq_le_sq₀ (Real.sqrt_nonneg _) (by positivity)).1
      rw [Real.sq_sqrt (Nat.cast_nonneg _)]
      nlinarith only [mul_nonneg (show 0 ≤ (n:ℝ)-4 by linarith only [hnR]) (Nat.cast_nonneg (α := ℝ) n)]
    have h : (H:ℝ)+1 ≤ (n:ℝ) := by linarith only [hH,hh,hnR]
    exact_mod_cast h
  have hMSq : (1:ℝ)^2 ≤ 1*(L^66*Y^2) := by
    simpa only [one_pow,one_mul] using
      one_le_mul_of_one_le_of_one_le (one_le_pow₀ (raw_sample_log_ge_one n)) (one_le_pow₀ hY₁)
  have h := hResource hY₁ (zero_le_one : (0:ℝ) ≤ 1) (show (1:ℝ) ≤ n by linarith only [hnR]) hD hN hW hJ hHy hMSq
  refine ⟨hN,h.trans ?_⟩
  have hXn : Real.sqrt X ≤ 3*Real.sqrt (n:ℝ) := by
    simpa only [← Real.sqrt_eq_rpow] using raw_sample_rpow_convert hn₀ (a := 1/2) (by norm_num) (by norm_num)
  rw [hY]
  exact (mul_le_mul_of_nonneg_left (mul_le_mul_of_nonneg_left hXn (show 0 ≤ (2:ℝ) by norm_num))
    (show 0 ≤ C*L^66 by positivity)).trans_eq (by ring)

def RawBoundedReadoutGrowingBound (d r H N n : ℕ) (ν a θ T C : ℝ)
    (P : Measure (RawInputCube d)) (κ : Kernel (RawInputCube d) ℝ) (f₀ : RawInputCube d → ℝ) : Prop :=
  let D := (P ⊗ₘ κ).map (rawFixedShiftLabel f₀)
  let μ := sharedRawBoundedReadoutPrior d N H ν a θ
  let f (w : SharedRawLatents d N H) (x : RawInputCube d) := sharedRawBoundedReadoutOutput w x.val
  (∫ S,risk D (rawMean (gibbs μ (rawSampleLoss f S) T) f) ∂iid D n) ≤
    sInf (range (fun g : AffineReluTeacher d (rawBoundedGrowingTeacherWidth r n) r =>
      risk D (fun x => g.output x.val)))+C*(rawSampleLog n)^66/Real.sqrt n

theorem raw_bounded_growing_from_resource {d r H N n : ℕ} (hn : 0 < n)
    {ν a θ T c R C : ℝ} (hT : 0 ≤ T) (hc : 0 ≤ c) (hC : 0 ≤ C)
    (hR : R ≤ C*(rawSampleLog n)^66*Real.sqrt n)
    {P : Measure (RawInputCube d)} {κ : Kernel (RawInputCube d) ℝ} {f₀ : RawInputCube d → ℝ}
    (h : RawBoundedReadoutWidthBound d (rawBoundedGrowingTeacherWidth r n) r H N n ν a θ T (c*R) P κ f₀) :
    RawBoundedReadoutGrowingBound d r H N n ν a θ T (T*c*C+51) P κ f₀ := by
  let L := rawSampleLog n
  let x := (n:ℝ)
  let y := Real.sqrt x
  have hy : 0 < y := Real.sqrt_pos.2 (Nat.cast_pos.mpr hn)
  have hy₂ : y^2 = x := Real.sq_sqrt (Nat.cast_nonneg _)
  have hx : 1 ≤ x := by
    unfold x
    exact_mod_cast (show 1 ≤ n by omega)
  have hy₁ : 1 ≤ y := by rw [← Real.sqrt_one]; exact Real.sqrt_le_sqrt hx
  have hLy : x+1 ≥ y^2 := by rw [hy₂]; linarith
  have hR₁ := mul_le_mul_of_nonneg_left (mul_le_mul_of_nonneg_left hR hc)
    (show 0 ≤ T/(x+1) by positivity)
  have hR₂ : T/(x+1)*(c*(C*L^66*y)) ≤ T*c*C*L^66/y := by
    calc
      _ = T*c*C*L^66*y/(x+1) := by ring
      _ ≤ T*c*C*L^66*y/y^2 := div_le_div_of_nonneg_left (by positivity) (by positivity) hLy
      _ = _ := by field_simp
  have hyX : y ≤ (x+1)^2 := by
    have hh := le_self_pow₀ hy₁ (show 2 ≠ 0 by decide)
    rw [hy₂] at hh
    exact hh.trans (by nlinarith only [hx,sq_nonneg x])
  have hTail : 51/(x+1)^2 ≤ 51*L^66/y := by
    apply (div_le_div_of_nonneg_left (by norm_num) hy hyX).trans
    exact div_le_div_of_nonneg_right (le_mul_of_one_le_right (by norm_num) (one_le_pow₀
      (raw_sample_log_ge_one n))) hy.le
  have hTotal := add_le_add (hR₁.trans hR₂) hTail
  have hEq : T*c*C*L^66/y+51*L^66/y = (T*c*C+51)*L^66/y := by ring
  rw [hEq] at hTotal
  unfold RawBoundedReadoutWidthBound at h
  unfold RawBoundedReadoutGrowingBound
  exact h.trans (by
    change _+T/(x+1)*(c*R)+51/(x+1)^2 ≤ _+(T*c*C+51)*L^66/y
    linarith only [hTotal])

end
end NeuralGeneralization.Agnostic
