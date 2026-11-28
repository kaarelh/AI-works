import NeuralGeneralization.AgnosticStudentCompactNetwork

/-! A finite rational parameter grid gives literal tanh dictionary
members. There is one shared integer denominator for all coordinates. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 8100000

abbrev RawStudentDictionaryCodes (d W r B R : ℕ) :=
  GaussianParameterCodes (WeightIndex d W r) (B:ℝ) (1/(R:ℝ))

def rawStudentDictionaryWeights {d W r B R : ℕ} (k : RawStudentDictionaryCodes d W r B R) :
    Weights d W r :=
  gaussianParameterGrid (B := (B:ℝ)) (ε := 1/(R:ℝ)) k

def rawStudentDictionaryOutput {d W r B R : ℕ} (k : RawStudentDictionaryCodes d W r B R) :
    RealInput d → ℝ :=
  BatchTwoContinuous.output Real.tanh (rawStudentDictionaryWeights k)

theorem raw_student_dictionary_output_continuous {d W r B R : ℕ}
    (k : RawStudentDictionaryCodes d W r B R) : Continuous (rawStudentDictionaryOutput k) :=
  continuous_output_input tanh_lipschitzWith.continuous _

theorem raw_student_dictionary_mesh {B R : ℕ} (hR : 0 < R) :
    gaussianParameterMesh (B:ℝ) (1/(R:ℝ)) = 2*B*R := by
  have hRn : (R:ℝ) ≠ 0 := (Nat.cast_pos.mpr hR : (0:ℝ) < R).ne'
  unfold gaussianParameterMesh
  rw [show 2*(B:ℝ)/(1/(R:ℝ)) = ((2*B*R:ℕ):ℝ) by push_cast; field_simp]
  exact Nat.ceil_natCast _

theorem raw_student_dictionary_rational {d W r B R : ℕ} (hB : 0 < B) (hR : 0 < R)
    (k : RawStudentDictionaryCodes d W r B R) (j : WeightIndex d W r) :
    ∃ z : ℤ, |z| ≤ (B:ℤ)*R ∧ rawStudentDictionaryWeights k j = (z:ℝ)/R := by
  let v := (k j).val
  let z := (v:ℤ)-(B:ℤ)*R
  have hK : v ≤ 2*B*R := by
    have h := (k j).isLt
    change v < gaussianParameterMesh (B:ℝ) (1/(R:ℝ))+1 at h
    rw [raw_student_dictionary_mesh (B := B) hR] at h
    exact Nat.le_of_lt_succ h
  have hN : (0:ℤ) ≤ v := Int.natCast_nonneg _
  have hV : (v:ℤ) ≤ 2*(B:ℤ)*(R:ℤ) := by exact_mod_cast hK
  refine ⟨z,abs_le.mpr ⟨by unfold z; linarith only [hN],by unfold z; linarith only [hV]⟩,?_⟩
  have hBn : (B:ℝ) ≠ 0 := (Nat.cast_pos.mpr hB : (0:ℝ) < B).ne'
  have hRn : (R:ℝ) ≠ 0 := (Nat.cast_pos.mpr hR : (0:ℝ) < R).ne'
  unfold rawStudentDictionaryWeights gaussianParameterGrid
  change (B:ℝ)*(2*(v:ℝ)/(gaussianParameterMesh (B:ℝ) (1/(R:ℝ)):ℝ)-1) = (z:ℝ)/R
  rw [raw_student_dictionary_mesh (B := B) hR]
  unfold z
  push_cast
  field_simp

theorem raw_student_dictionary_covers_box {d W r B R : ℕ} (hB : 0 < B) (hR : 0 < R)
    (w : Weights d W r) (hw : boundedWeights (B:ℝ) w) :
    ∃ k : RawStudentDictionaryCodes d W r B R, ∀ x : RealInput d, inCube x →
      |BatchTwoContinuous.output Real.tanh w x-rawStudentDictionaryOutput k x| ≤
        gaussianDirectLipschitz d W r B/R := by
  have hB' : (0:ℝ) < B := Nat.cast_pos.mpr hB
  have hR' : (0:ℝ) < R := Nat.cast_pos.mpr hR
  have hB₁ : (1:ℝ) ≤ B := by exact_mod_cast hB
  have hδ : 0 < 1/(R:ℝ) := one_div_pos.mpr hR'
  obtain ⟨k,hk⟩ := gaussian_parameter_grid_covers hB' hδ w hw
  refine ⟨k,fun x hx => ?_⟩
  apply (gaussian_direct_parameter_perturbation hB₁ hδ.le w (gaussianParameterGrid k)
    (gaussian_parameter_grid_bound hB' hδ k) hk x hx).trans_eq
  ring

theorem raw_student_dictionary_card {d W r B R : ℕ} (hR : 0 < R) :
    Fintype.card (RawStudentDictionaryCodes d W r B R) =
      (2*B*R+1)^(Fintype.card (WeightIndex d W r)) := by
  unfold RawStudentDictionaryCodes GaussianParameterCodes
  rw [Fintype.card_fun,Fintype.card_fin,raw_student_dictionary_mesh hR]

theorem raw_student_dictionary_count_bound {d W r : ℕ} {L J : ℝ} (hL : 1 ≤ L)
    (hJ : 1 ≤ J) (hW : (W:ℝ) ≤ J*L) :
    (Fintype.card (WeightIndex d W r):ℝ) ≤
      (J^2+2*J)*((d:ℝ)*L+((r:ℝ)+1)*L^2) := by
  have hL₀ : 0 ≤ L := zero_le_one.trans hL
  have hJ₀ : 0 ≤ J := zero_le_one.trans hJ
  have hD₀ : 0 ≤ (d:ℝ)*L := mul_nonneg (Nat.cast_nonneg _) hL₀
  have hR₀ : 0 ≤ ((r:ℝ)+1)*L^2 := by positivity
  have hW₂ := pow_le_pow_left₀ (Nat.cast_nonneg (α := ℝ) W) hW 2
  have hw₂ : (W:ℝ)^2 ≤ J^2*L^2 := hW₂.trans_eq (mul_pow _ _ _)
  have h₂W := mul_le_mul_of_nonneg_left hw₂ (Nat.cast_nonneg (α := ℝ) r)
  have h₁ := mul_le_mul_of_nonneg_right hW (Nat.cast_nonneg (α := ℝ) d)
  have hPL : L ≤ L^2 := (le_mul_of_one_le_right hL₀ hL).trans_eq (by ring)
  have h₂ := mul_le_mul_of_nonneg_left hPL hJ₀
  have h₃ : J ≤ J^2+2*J := by nlinarith only [sq_nonneg J,hJ]
  have h₄ := mul_le_mul_of_nonneg_right h₃ hD₀
  have h₅ : (r:ℝ)*(J^2*L^2)+2*(J*L^2) ≤ (J^2+2*J)*(((r:ℝ)+1)*L^2) := by
    have h := mul_nonneg (Nat.cast_nonneg (α := ℝ) r) (show 0 ≤ 2*(J*L^2) by positivity)
    have h' : 0 ≤ J^2*L^2 := by positivity
    nlinarith only [h,h']
  simp only [WeightIndex,Fintype.card_sum,Fintype.card_prod,Fintype.card_fin,
    Nat.cast_add,Nat.cast_mul,Nat.cast_one,pow_two]
  nlinarith only [h₁,h₂,h₂W,h₄,h₅,hW]

end
end NeuralGeneralization.Agnostic
