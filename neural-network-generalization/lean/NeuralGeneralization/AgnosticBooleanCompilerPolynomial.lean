import NeuralGeneralization.AgnosticBooleanCompiler

/-! Polynomial resources for the Boolean compiler, with the bracketed
quantity and arbitrary-depth guarantee used in the two width-only papers. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous GeneralMargin

noncomputable section
set_option maxHeartbeats 3600000
set_option backward.isDefEq.respectTransparency false

private theorem mul_pow_succ_bound {a X : ℕ} (h : a ≤ X) (p : ℕ) : a*X^p ≤ X^(p+1) := by
  rw [pow_succ,mul_comm a]
  exact Nat.mul_le_mul_left _ h

private theorem countedComparisonBudget_power {X n J base : ℕ} (hX : 6 ≤ X)
    (hn : n ≤ X) (hJ : J ≤ 3*X) (hb : base ≤ X) :
    countedComparisonBudget n J base ≤ X^10 := by
  apply (countedComparisonBudget_mono hn hJ hb).trans
  have h : countedComparisonBudget X (3*X) X ≤ 300*X^5 := by
    have h₁ : X^1 ≤ X^5 := Nat.pow_le_pow_right (by omega) (by decide)
    have h₂ : X^2 ≤ X^5 := Nat.pow_le_pow_right (by omega) (by decide)
    have h₃ : X^3 ≤ X^5 := Nat.pow_le_pow_right (by omega) (by decide)
    have h₄ : X^4 ≤ X^5 := Nat.pow_le_pow_right (by omega) (by decide)
    have h₀ : 1 ≤ X^5 := Nat.one_le_pow _ _ (by omega)
    dsimp [countedComparisonBudget]
    ring_nf at h₁ ⊢
    omega
  apply h.trans
  have hF : 300 ≤ X^5 := (by decide : 300 ≤ 6^5).trans (Nat.pow_le_pow_left hX 5)
  rw [show X^10 = X^5*X^5 by ring]
  exact Nat.mul_le_mul_right _ hF

theorem booleanCompilerBudget_power (d m h t : ℕ) (hh : 0 < h) :
    let k := booleanCompilerFeatureCount d m h
    let X := 4*k+t+2
    booleanCompilerBudget d m h t+1 ≤ X^13 := by
  intro k X
  have hk : 0 < k := by unfold k booleanCompilerFeatureCount; positivity
  have hX : 6 ≤ X := by unfold X; omega
  have hx : 0 < X := by omega
  have hm : m+1 ≤ k := by
    unfold k booleanCompilerFeatureCount
    have hp := Nat.pow_le_pow_right (show 0 < m+1 by omega) (show 1 ≤ h by omega)
    exact (by simpa only [pow_one] using hp : m+1 ≤ (m+1)^h).trans (Nat.le_mul_of_pos_left _ (Nat.succ_pos d))
  have hKX : k ≤ X := by unfold X; omega
  have hBX : k+3 ≤ X := by unfold X; omega
  have htX : t ≤ X := by unfold X; omega
  have hX₂ : X^2 ≤ X^11 := Nat.pow_le_pow_right hx (by decide)
  have hX₁ : X ≤ X^11 := by simpa only [pow_one] using Nat.pow_le_pow_right hx (by decide : 1 ≤ 11)
  have hConst : 6 ≤ X^11 := hX.trans hX₁
  have hT : t*(k+3-1) ≤ X^2 := by rw [pow_two]; exact Nat.mul_le_mul htX (by omega)
  have hK₂ : (m+1)*k ≤ X^2 := by rw [pow_two]; exact Nat.mul_le_mul (hm.trans hKX) hKX
  have hComp : countedComparisonBudget k (k+2) (k+3) ≤ X^10 :=
    countedComparisonBudget_power hX hKX (by unfold X; omega) hBX
  have hComp' : countedComparisonBudget k (affineReadoutShift k t+t) (k+3) ≤ X^10 :=
    countedComparisonBudget_power hX hKX (by unfold affineReadoutShift X; omega) hBX
  have hPath : countingReluPathBudget d (m+1) h ≤ X^12 := by
    change k+(m+1+1)*countedComparisonBudget k (k+2) (k+3)+(m+1)*k+2 ≤ _
    have hNx : (m+1+1) ≤ X := by unfold X; omega
    have hProd :
        (m+1+1)*countedComparisonBudget k (k+2) (k+3) ≤ X^11 :=
      (Nat.mul_le_mul hNx hComp).trans (mul_pow_succ_bound le_rfl _)
    have hB : 4*X^11 ≤ X^12 := mul_pow_succ_bound (show 4 ≤ X by omega) 11
    omega
  have hAW : affineReadoutBudget k t ≤ X^12 := by
    let M := max (modularReadoutBudget k (affineReadoutShift k t) t (k+3))
      (countedComparisonBudget k (k+2) (k+3))
    have hM : M ≤ X^11 := by
      have hX' : X ≤ X^10 := by simpa only [pow_one] using Nat.pow_le_pow_right hx (by decide : 1 ≤ 10)
      have hX₂' : X^2 ≤ X^10 := Nat.pow_le_pow_right hx (by decide)
      have hMod : modularReadoutBudget k (affineReadoutShift k t) t (k+3) ≤ X^11 := by
        unfold modularReadoutBudget
        have hSup : 3*X^10 ≤ X^11 := mul_pow_succ_bound (show 3 ≤ X by omega) 10
        omega
      exact max_le hMod (hComp.trans (Nat.pow_le_pow_right hx (by decide)))
    change k+3*M+(t*(k+3-1)+2)+3 ≤ _
    have hSup : 6*X^11 ≤ X^12 := mul_pow_succ_bound hX 11
    omega
  have hR : booleanCompilerBudget d m h t ≤ X^12 :=
    max_le (Nat.one_le_pow _ _ hx) (max_le hPath hAW)
  have hOne : 1 ≤ X^12 := Nat.one_le_pow _ _ hx
  have hTwo : 2*X^12 ≤ X^13 := mul_pow_succ_bound (show 2 ≤ X by omega) 12
  omega

def booleanCompilerPrecision (ε : ℝ) : ℕ := ⌈Real.log (32/ε)/Real.log 2⌉₊

theorem booleanCompilerPrecision_log {ε : ℝ} :
    Real.log (32/ε) ≤ (booleanCompilerPrecision ε:ℝ)*Real.log 2 := by
  have h := Nat.le_ceil (Real.log (32/ε)/Real.log 2)
  exact (div_le_iff₀ (Real.log_pos (by norm_num))).mp h

theorem booleanCompilerPrecision_approximation {ε : ℝ} (hε : 0 < ε) :
    5/(2:ℝ)^booleanCompilerPrecision ε ≤ ε/2 := by
  let t := booleanCompilerPrecision ε
  have h : 32/ε ≤ (2:ℝ)^t := by
    apply (Real.log_le_log_iff (by positivity) (by positivity)).mp
    rw [Real.log_pow]
    exact booleanCompilerPrecision_log
  have hE := (div_le_iff₀ hε).mp h
  apply (div_le_iff₀ (by positivity : 0 < (2:ℝ)^t)).mpr
  linarith only [hE]

theorem countingTanhCoefficientCap_power {S X : ℕ} {ε : ℝ}
    (hε : 0 < ε) (hX : 6 ≤ X) (hS : S+1 ≤ X^13) (ht : booleanCompilerPrecision ε ≤ X) :
    countingTanhCoefficientCap S ε ≤ (X:ℝ)^32 := by
  let T := (X:ℝ)^13
  let R := (S:ℝ)+1
  have hR : 0 < R := by unfold R; positivity
  have hT : 1 ≤ T := by
    unfold T
    exact one_le_pow₀ (by exact_mod_cast (show 1 ≤ X by omega))
  have hX' : (X:ℝ) ≤ T := by
    have h : X ≤ X^13 := by
      simpa only [pow_one] using Nat.pow_le_pow_right (show 0 < X by omega) (by decide : 1 ≤ 13)
    unfold T
    exact_mod_cast h
  have hS' : R ≤ T := by unfold R T; exact_mod_cast hS
  have hLog2 : Real.log 2 ≤ 1 := by
    have h := Real.log_le_sub_one_of_pos (show (0:ℝ) < 2 by norm_num)
    linarith only [h]
  have hL : Real.log (32/ε) ≤ T := by
    have hN := booleanCompilerPrecision_log (ε := ε)
    have hT' : (booleanCompilerPrecision ε:ℝ) ≤ T := (by exact_mod_cast ht : _ ≤ (X:ℝ)).trans hX'
    exact hN.trans ((mul_le_of_le_one_right (Nat.cast_nonneg _) hLog2).trans hT')
  have hLog : Real.log (32*R/ε) ≤ 2*T := by
    rw [show 32*R/ε = (32/ε)*R by ring,Real.log_mul (by positivity) hR.ne']
    have hL' := Real.log_le_sub_one_of_pos hR
    linarith only [hL,hL',hS']
  have hProd : R * Real.log (32*R/ε) ≤ 2*T*T :=
    (mul_le_mul_of_nonneg_left hLog hR.le).trans
      (by rw [mul_comm R]; exact mul_le_mul_of_nonneg_left hS' (by positivity))
  have hSq : 1 ≤ T*T := by nlinarith only [mul_le_mul_of_nonneg_left hT (show 0 ≤ T by linarith only [hT]),hT]
  have hB : (20:ℝ) ≤ (X:ℝ)^2 := by
    exact_mod_cast ((by decide : 20 ≤ (6:ℕ)^2).trans (Nat.pow_le_pow_left hX 2))
  calc
    countingTanhCoefficientCap S ε ≤ 20*(T*T) := by
      unfold countingTanhCoefficientCap
      change 8+6*R*Real.log (32*R/ε) ≤ _
      nlinarith only [hProd,hSq]
    _ ≤ (X:ℝ)^2*(T*T) := mul_le_mul_of_nonneg_right hB (by positivity)
    _ = (X:ℝ)^28 := by unfold T; ring
    _ ≤ (X:ℝ)^32 := pow_le_pow_right₀ (by exact_mod_cast (show 1 ≤ X by omega)) (by decide)

theorem AffineReluTeacher.boolean_tanh_compiler {d m r learner : ℕ}
    (g : AffineReluTeacher d m r) (hDepth : 32*((r+1)+1) ≤ learner+1)
    {ε : ℝ} (hε : 0 < ε) (hε₁ : ε < 1) :
    let X := 4*(d+1)*(m+1)^(r+1)+booleanCompilerPrecision ε+2
    ∃ W : ℕ, 0 < W ∧ W ≤ X^32 ∧
      ∃ w : Weights d W learner, boundedWeights ((X:ℝ)^32) w ∧
        (∀ x : RealInput d, |BatchTwoContinuous.output Real.tanh w x| ≤ 3) ∧
        ∀ x : Cube d,
          |BatchTwoContinuous.output Real.tanh w (fun i => labelReal (x i))-
            clip 1 (g.output (fun i => labelReal (x i)))| ≤ ε ∧
          |BatchTwoContinuous.output Real.tanh w (fun i => labelReal (x i))| ≤ 1+ε := by
  intro X
  let t := booleanCompilerPrecision ε
  let k := booleanCompilerFeatureCount d m (r+1)
  let S := booleanCompilerBudget d m (r+1) t
  have hX : X = 4*k+t+2 := by unfold X k booleanCompilerFeatureCount t; ring
  have hk : 0 < k := by unfold k booleanCompilerFeatureCount; positivity
  have hX₀ : 6 ≤ X := by rw [hX]; omega
  have hBound : S+1 ≤ X^13 := by
    rw [hX]
    exact booleanCompilerBudget_power d m (r+1) t (by omega)
  have ht : t ≤ X := by rw [hX]; omega
  have hCap := countingTanhCoefficientCap_power hε hX₀ hBound ht
  obtain ⟨w,hW,hA,hErr⟩ := g.boolean_tanh_compiler_explicit (learner := learner) (by omega) t hε hε₁.le
    (booleanCompilerPrecision_approximation hε)
  have hWiden : X^13 ≤ X^32 := Nat.pow_le_pow_right (by omega) (by decide)
  exact ⟨S+1,by omega,hBound.trans hWiden,
    w,fun j => (hW j).trans hCap,hA,hErr⟩

end
end NeuralGeneralization.Agnostic
