import NeuralGeneralization.AgnosticSharedRawEntropy
import NeuralGeneralization.AgnosticRawCountingOracle

/-! Explicit window precisions enforce the digital margin and bound
the final raw output at the intended readout range. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous CountingGate MeasureTheory ProbabilityTheory Set
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 5000000
set_option backward.isDefEq.respectTransparency false

def rawBitTolerance (S : ℕ) (ζ : ℝ) : ℝ := ζ/(16*((S:ℝ)+1))

def rawCountingGain (S : ℕ) (ζ : ℝ) : ℝ := 1+Real.log (2/rawBitTolerance S ζ)

def rawCountingCoefficientCap (S : ℕ) (ζ : ℝ) : ℝ := rawCountingGain S ζ*(3*(S:ℝ)+3)

def rawHiddenWindowPrecision (d S : ℕ) (ζ K : ℝ) : ℝ :=
  ζ/(32*((d:ℝ)+1+internalHiddenErrorCap (S+1) (S+1) (rawCountingCoefficientCap S ζ) K+1))

def rawReadoutWindowPrecision (m : ℕ) (ζ L K : ℝ) : ℝ :=
  ζ/(32*(variationReadoutErrorCap m L K+(m:ℝ)+1))

theorem rawCountingGain_properties (S : ℕ) {ζ : ℝ} (hζ : 0 < ζ) (hζ₁ : ζ ≤ 1) :
    let δ := rawBitTolerance S ζ
    let G := rawCountingGain S ζ
    0 < δ ∧ δ ≤ ζ/16 ∧ 1 ≤ G ∧ 2*Real.exp (-(3/2)*G) ≤ δ ∧ (S:ℝ)*δ ≤ 1/8 := by
  intro δ G
  have he : 0 < 16*((S:ℝ)+1) := by positivity
  have hδ : 0 < δ := by unfold δ rawBitTolerance; positivity
  have hδζ : δ ≤ ζ/16 := div_le_div_of_nonneg_left hζ.le (by norm_num)
    (by nlinarith only [Nat.cast_nonneg (α := ℝ) S])
  have hδ₁ : δ ≤ 1 := hδζ.trans (by linarith only [hζ₁])
  have hG : 1 ≤ G := by
    unfold G rawCountingGain
    have h := Real.log_nonneg (show (1:ℝ) ≤ 2/δ from (le_div_iff₀ hδ).mpr (by linarith only [hδ₁]))
    linarith only [h]
  have hGExp : 2*Real.exp (-(3/2)*G) ≤ δ := by
    calc
      _ ≤ 2*Real.exp (-Real.log (2/δ)) := mul_le_mul_of_nonneg_left (Real.exp_le_exp.mpr (by
        change 1 ≤ 1+Real.log (2/δ) at hG
        change -(3/2)*(1+Real.log (2/δ)) ≤ -Real.log (2/δ)
        linarith only [hG])) (by norm_num)
      _ = δ := by rw [Real.exp_neg,Real.exp_log (by positivity)]; field_simp
  refine ⟨hδ,hδζ,hG,hGExp,?_⟩
  change (S:ℝ)*(ζ/(16*((S:ℝ)+1))) ≤ 1/8
  rw [← mul_div_assoc]
  apply (div_le_iff₀ he).mpr
  have h := mul_le_mul_of_nonneg_left hζ₁ (Nat.cast_nonneg (α := ℝ) S)
  linarith only [h,Nat.cast_nonneg (α := ℝ) S]

theorem raw_counting_coefficients_bounded {d r S : ℕ} (P : RawCountingTrace d r)
    (hF₀ : ∀ i, (P.first i).fanIn ≤ S ∧ (P.first i).threshold ≤ S+1)
    (hF : ∀ j i, (P.internal j i).fanIn ≤ S ∧ (P.internal j i).threshold ≤ S+1)
    (v : Fin (P.width (Fin.last r)) → ℝ) (b : ℝ)
    {ζ : ℝ} (hζ : 0 < ζ) (hζ₁ : ζ ≤ 1) :
    let T := P.markerTeacher (rawCountingGain S ζ) v b
    let B := rawCountingCoefficientCap S ζ
    0 ≤ B ∧ (∀ p, |T.first p| ≤ B) ∧ (∀ s i, |T.bias s i| ≤ B) ∧
      (∀ s p, |T.hidden s p| ≤ B) := by
  intro T B
  let G := rawCountingGain S ζ
  have hG : 0 ≤ G := zero_le_one.trans (rawCountingGain_properties S hζ hζ₁).2.2.1
  have hG₁ : 0 ≤ 3*(S:ℝ)+3 := by positivity
  have hOff {k : ℕ} (g : CountingGate (Fin k)) (h : g.fanIn ≤ S ∧ g.threshold ≤ S+1) :
      |-G*g.offset| ≤ B := by
    rw [abs_mul,abs_neg,abs_of_nonneg hG]
    exact mul_le_mul_of_nonneg_left (counting_gate_offset_bound g h.1 h.2) hG
  have hCoe {k : ℕ} (g : CountingGate (Fin k)) (h : g.fanIn ≤ S) (j : Fin k) :
      |G*g.coefficient j| ≤ B := by
    rw [abs_mul,abs_of_nonneg hG]
    refine mul_le_mul_of_nonneg_left ((counting_gate_coefficient_bound g h j).trans ?_) hG
    linarith only [Nat.cast_nonneg (α := ℝ) S]
  refine ⟨mul_nonneg hG hG₁,?_,fun s i => hOff _ (hF s i),fun s p => hCoe _ (hF s p.1).1 p.2⟩
  rintro ⟨i,j⟩
  refine Fin.cases ?_ (fun j => ?_) j
  · exact hOff _ (hF₀ i)
  · exact hCoe _ (hF₀ i).1 j

theorem rawHiddenWindowPrecision_properties {d S : ℕ} {ζ K : ℝ}
    (hζ : 0 < ζ) (hζ₁ : ζ ≤ 1) (hK : 0 < K) :
    let G := rawCountingGain S ζ
    let B := rawCountingCoefficientCap S ζ
    let e := rawHiddenWindowPrecision d S ζ K
    e ∈ Ioc (0:ℝ) (1/4) ∧ ((d:ℝ)+1)*e ≤ G/8 ∧
      ∀ {m q : ℕ}, m ≤ S+1 → q ≤ S+1 → internalHiddenErrorCap m q B K*e ≤ G/8 := by
  intro G B e
  have hG : 1 ≤ G := (rawCountingGain_properties S hζ hζ₁).2.2.1
  have hB : 0 ≤ B := mul_nonneg (zero_le_one.trans hG) (by positivity)
  let U := internalHiddenErrorCap (S+1) (S+1) B K
  let D := (d:ℝ)+1+U+1
  have hU : 0 ≤ U := by unfold U internalHiddenErrorCap; positivity
  have hD : 1 ≤ D := by unfold D; linarith only [hU,Nat.cast_nonneg (α := ℝ) d]
  have hD₀ : 0 < D := zero_lt_one.trans_le hD
  have hn : e = ζ/(32*D) := rfl
  have he : 0 < e := by rw [hn]; positivity
  have hED : e*D = ζ/32 := by rw [hn]; field_simp
  have hED' : D*e ≤ G/8 := by rw [mul_comm,hED]; linarith only [hG,hζ₁]
  have hSmall : e ≤ 1/4 := by
    have h := mul_le_mul_of_nonneg_right hD he.le
    rw [one_mul,mul_comm D e,hED] at h
    linarith only [h,hζ₁]
  refine ⟨⟨he,hSmall⟩,(mul_le_mul_of_nonneg_right ?_ he.le).trans hED',?_⟩
  · unfold D
    linarith only [hU]
  intro m q hm hq
  have hU' : internalHiddenErrorCap m q B K ≤ U := by
    unfold U internalHiddenErrorCap
    have hm' : (m:ℝ) ≤ ((S+1:ℕ):ℝ) := by exact_mod_cast hm
    have hq' : (q:ℝ) ≤ ((S+1:ℕ):ℝ) := by exact_mod_cast hq
    exact add_le_add (add_le_add le_rfl (mul_le_mul_of_nonneg_right hm' (by positivity)))
      (mul_le_mul_of_nonneg_left hq' hK.le)
  have hUd : U ≤ D := by unfold D; linarith only [Nat.cast_nonneg (α := ℝ) d]
  exact (mul_le_mul_of_nonneg_right (hU'.trans hUd) he.le).trans hED'

theorem rawReadoutWindowPrecision_properties {m : ℕ} (hm : 0 < m) {ζ L K : ℝ}
    (hζ : 0 < ζ) (hζ₁ : ζ ≤ 1) (hL : 0 ≤ L) (hK : 0 < K) :
    let e := rawReadoutWindowPrecision m ζ L K
    e ∈ Ioc (0:ℝ) (1/(4*(m:ℝ))) ∧ variationReadoutErrorCap m L K*e ≤ ζ/32 := by
  intro e
  let U := variationReadoutErrorCap m L K
  let D := U+(m:ℝ)+1
  have hU : 0 ≤ U := by unfold U variationReadoutErrorCap; positivity
  have hmR : 0 < (m:ℝ) := Nat.cast_pos.mpr hm
  have hD : 0 < D := by unfold D; positivity
  have hn : e = ζ/(32*D) := rfl
  have he : 0 < e := by rw [hn]; positivity
  have hED : D*e = ζ/32 := by rw [hn]; field_simp
  have hMD : (m:ℝ) ≤ D := by unfold D; linarith only [hU]
  have hUD : U ≤ D := by unfold D; linarith only [hmR]
  have hM := mul_le_mul_of_nonneg_right hMD he.le
  rw [hED] at hM
  have hE := (mul_le_mul_of_nonneg_right hUD he.le).trans_eq hED
  refine ⟨⟨he,?_⟩,hE⟩
  apply (le_div_iff₀ (by positivity : 0 < 4*(m:ℝ))).mpr
  nlinarith only [hM,hζ₁]

end
end NeuralGeneralization.Agnostic
