import NeuralGeneralization.AgnosticVariationReadout
import Mathlib.Analysis.SpecialFunctions.Gaussian.GaussianIntegral

/-! The independent factor law and comparison energy for the Student
paper's power-readout family. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open scoped ENNReal

noncomputable section
set_option maxHeartbeats 4300000

def powerReadoutDensity (p x : ℝ) : ℝ := Real.exp (-|x|^p)

def powerReadoutNormalizer (p : ℝ) : ℝ := ∫ x, powerReadoutDensity p x

def powerReadoutLaw (p : ℝ) : Measure ℝ :=
  volume.withDensity fun x => ENNReal.ofReal (powerReadoutDensity p x/powerReadoutNormalizer p)

theorem powerReadoutDensity_continuous {p : ℝ} (hp : 0 ≤ p) : Continuous (powerReadoutDensity p) :=
  Real.continuous_exp.comp (((Real.continuous_rpow_const hp).comp continuous_abs).neg)

private theorem integrable_even_of_positive {f : ℝ → ℝ} (he : ∀ x, f (-x) = f x)
    (h : IntegrableOn f (Ioi 0)) : Integrable f := by
  have h' := (MeasurePreserving.integrableOn_comp_preimage (Measure.measurePreserving_neg (volume : Measure ℝ))
    (Homeomorph.neg ℝ).measurableEmbedding).2 h
  have hn : IntegrableOn f (Iio 0) := by
    have he' : (f ∘ Neg.neg) = f := funext he
    have hSet : Neg.neg ⁻¹' Ioi (0:ℝ) = Iio 0 := by ext x; simp
    simpa only [he',hSet] using h'
  rw [← integrableOn_univ,← Iio_union_Ici (a := (0:ℝ))]
  exact hn.union ((integrableOn_Ici_iff_integrableOn_Ioi (by finiteness)).mpr h)

theorem powerReadoutDensity_integrable {p : ℝ} (hp : 1 ≤ p) :
    Integrable (powerReadoutDensity p) := by
  apply integrable_even_of_positive (fun x => by simp [powerReadoutDensity])
  apply (integrableOn_rpow_mul_exp_neg_rpow (s := 0) (by norm_num) hp).congr_fun _ measurableSet_Ioi
  intro x hx
  simp only [Real.rpow_zero,one_mul,powerReadoutDensity,abs_of_nonneg (show 0 ≤ x from hx.le)]

theorem powerReadoutLaw_probability {p : ℝ} (hp : 1 ≤ p) : IsProbabilityMeasure (powerReadoutLaw p) := by
  have hI := powerReadoutDensity_integrable hp
  have hZ : 0 < powerReadoutNormalizer p := integral_exp_pos hI
  constructor
  rw [powerReadoutLaw,withDensity_apply _ MeasurableSet.univ,Measure.restrict_univ,
    ← ofReal_integral_eq_lintegral_ofReal (hI.div_const _)
      (ae_of_all _ fun x => div_nonneg (Real.exp_nonneg _) hZ.le),integral_div,← powerReadoutNormalizer,
    div_self hZ.ne',ENNReal.ofReal_one]

theorem powerReadoutLaw_absolute_moment {p : ℝ} (hp : 1 ≤ p) :
    Integrable (fun x : ℝ => |x|) (powerReadoutLaw p) := by
  have hZ : 0 < powerReadoutNormalizer p := integral_exp_pos (powerReadoutDensity_integrable hp)
  have h := integrableOn_rpow_mul_exp_neg_rpow (s := 1) (by norm_num) hp
  have hI : Integrable (fun x : ℝ => |x| * powerReadoutDensity p x) := by
    apply integrable_even_of_positive (fun x => by simp [powerReadoutDensity])
    apply h.congr_fun _ measurableSet_Ioi
    intro x hx
    simp only [Real.rpow_one,powerReadoutDensity,abs_of_nonneg (show 0 ≤ x from hx.le)]
  unfold powerReadoutLaw
  rw [integrable_withDensity_iff ((powerReadoutDensity_continuous (zero_le_one.trans hp)).measurable.div_const _).ennreal_ofReal
    (ae_of_all _ fun _ => ENNReal.ofReal_lt_top)]
  have hEq (x : ℝ) :
      |x| * (ENNReal.ofReal (powerReadoutDensity p x/powerReadoutNormalizer p)).toReal =
        (|x| * powerReadoutDensity p x)/powerReadoutNormalizer p := by
    have hnn : 0 ≤ powerReadoutDensity p x/powerReadoutNormalizer p := div_nonneg (Real.exp_nonneg _) hZ.le
    rw [ENNReal.toReal_ofReal hnn,mul_div_assoc]
  simpa only [hEq] using hI.div_const (powerReadoutNormalizer p)


/-- The normalization and the local window lower bound are independent
of learner width. -/
theorem powerReadoutLaw_window {p : ℝ} (hp : 1 ≤ p) :
    ∃ c > (0:ℝ), ∀ (v ε : ℝ), ε ∈ Ioc (0:ℝ) 1 →
      c*ε*Real.exp (-(2:ℝ)^p*|v|^p) ≤ (powerReadoutLaw p).real (Icc (v-ε) (v+ε)) := by
  have hI := powerReadoutDensity_integrable hp
  let Z := powerReadoutNormalizer p
  have hZ : 0 < Z := integral_exp_pos hI
  let c := 2*Real.exp (-(2:ℝ)^p)/Z
  refine ⟨c,by unfold c; positivity,?_⟩
  intro v ε hε
  let E := Icc (v-ε) (v+ε)
  let B := Real.exp (-(2:ℝ)^p*(|v|^p+1))/Z
  have hPoint (x : ℝ) (hx : x ∈ E) : B ≤ powerReadoutDensity p x/Z := by
    have hX : |x| ≤ |v|+1 := by
      have hA : |x-v| ≤ ε := abs_le.mpr ⟨by linarith only [hx.1],by linarith only [hx.2]⟩
      have hT := (abs_add_le (x-v) v).trans (add_le_add hA (le_refl _))
      rw [sub_add_cancel] at hT
      linarith only [hT,hε.2]
    have hP : |x|^p ≤ (2:ℝ)^p*(|v|^p+1) := by
      have hY : |x| ≤ 2*max 1 |v| := hX.trans (by
        linarith only [le_max_left (1:ℝ) |v|,le_max_right (1:ℝ) |v|])
      apply (Real.rpow_le_rpow (abs_nonneg _) hY (zero_le_one.trans hp)).trans
      rw [Real.mul_rpow (by norm_num) (zero_le_one.trans (le_max_left _ _))]
      apply mul_le_mul_of_nonneg_left _ (by positivity)
      rcases le_total 1 |v| with h | h
      · rw [max_eq_right h]
        linarith
      · rw [max_eq_left h,Real.one_rpow]
        linarith only [Real.rpow_nonneg (abs_nonneg v) p]
    exact div_le_div_of_nonneg_right (Real.exp_le_exp.mpr (by linarith only [hP])) hZ.le
  have hVol : (volume : Measure ℝ).real E = 2*ε := by
    rw [Measure.real,Real.volume_Icc,ENNReal.toReal_ofReal (by linarith only [hε.1])]
    ring
  letI : IsFiniteMeasure ((volume : Measure ℝ).restrict E) := by
    apply isFiniteMeasure_restrict.mpr
    unfold E
    rw [Real.volume_Icc]
    exact ENNReal.ofReal_ne_top
  have hLower := setIntegral_mono_on (integrable_const B) (hI.div_const Z).integrableOn measurableSet_Icc hPoint
  have hMass : (powerReadoutLaw p).real E = ∫ x in E, powerReadoutDensity p x/Z := by
    rw [powerReadoutLaw,Measure.real,withDensity_apply _ measurableSet_Icc,
      ← ofReal_integral_eq_lintegral_ofReal (hI.div_const Z).integrableOn
        (ae_of_all _ fun _ => div_nonneg (Real.exp_nonneg _) hZ.le)]
    exact ENNReal.toReal_ofReal (integral_nonneg fun _ => div_nonneg (Real.exp_nonneg _) hZ.le)
  change c*ε*Real.exp (-(2:ℝ)^p*|v|^p) ≤ (powerReadoutLaw p).real E
  rw [hMass]
  apply le_trans _ hLower
  rw [setIntegral_const,smul_eq_mul,hVol]
  unfold c B
  rw [show -(2:ℝ)^p*(|v|^p+1) = -(2:ℝ)^p+(-(2:ℝ)^p*|v|^p) by ring,Real.exp_add]
  ring_nf
  exact le_rfl

def powerReadoutExponent (p : ℝ) : ℝ := 1-1/p

def variationPowerCenter {m : ℕ} (p : ℝ) (v : Fin m → ℝ) (i : Fin m) : ℝ :=
  v i/(variationGateCenter v i)^(powerReadoutExponent p)

/-- A width-free magnitude cost at the selected power-readout centers. -/
theorem variationPowerCenter_energy {m : ℕ} (hm : 0 < m) {p : ℝ} (hp : 1 < p)
    (v : Fin m → ℝ) :
    ∑ i, |variationPowerCenter p v i|^p ≤ (2:ℝ)^(p-1)*(readoutVariation v)^p := by
  let L := readoutVariation v
  have hL₀ : 0 ≤ L := readoutVariation_nonneg v
  have hp₀ : 0 < p := zero_lt_one.trans hp
  have hP : 0 < p-1 := sub_pos.mpr hp
  by_cases hL : L = 0
  · have hv (j : Fin m) : v j = 0 := by
      apply abs_eq_zero.mp
      have h : |v j| ≤ L := Finset.single_le_sum (fun i _ => abs_nonneg (v i)) (Finset.mem_univ j)
      exact le_antisymm (h.trans_eq hL) (abs_nonneg _)
    change (∑ i, |variationPowerCenter p v i|^p) ≤ (2:ℝ)^(p-1)*L^p
    simp only [variationPowerCenter,hv,zero_div,abs_zero,Real.zero_rpow hp₀.ne',Finset.sum_const_zero,hL,mul_zero,le_refl]
  have hL' : 0 < L := lt_of_le_of_ne hL₀ (Ne.symm hL)
  have hEach (i : Fin m) : |variationPowerCenter p v i|^p ≤ (2*L)^(p-1)*|v i| := by
    let q := variationGateCenter v i
    have hq := variationGateCenter_pos hm v i
    have hq' : |v i|/q ≤ 2*L := by
      have hb : |v i|/(2*L) ≤ q := by
        unfold q variationGateCenter
        change _ ≤ if L = 0 then _ else _
        rw [if_neg hL]
        exact div_le_div_of_nonneg_right (le_add_of_nonneg_right (div_nonneg hL₀ (Nat.cast_nonneg _)))
          (by positivity)
      apply (div_le_iff₀ hq).2
      rw [mul_comm]
      exact (div_le_iff₀ (by positivity : 0 < 2*L)).1 hb
    by_cases hv : v i = 0
    · simp only [variationPowerCenter,hv,zero_div,abs_zero,Real.zero_rpow hp₀.ne',mul_zero,le_refl]
    have hvi : 0 < |v i| := abs_pos.mpr hv
    change |v i/q^(powerReadoutExponent p)|^p ≤ _
    rw [abs_div,abs_of_nonneg (Real.rpow_nonneg hq.le _),Real.div_rpow (abs_nonneg _) (Real.rpow_nonneg hq.le _),
      ← Real.rpow_mul hq.le,show powerReadoutExponent p*p = p-1 by unfold powerReadoutExponent; field_simp]
    calc
      _ = (|v i|/q)^(p-1)*|v i| := by
        rw [Real.div_rpow (abs_nonneg _) hq.le,div_mul_eq_mul_div]
        have he : |v i|^(p-1)*|v i| = |v i|^p := by
          calc
            _ = |v i|^(p-1)*|v i|^(1:ℝ) := by rw [Real.rpow_one]
            _ = _ := by rw [← Real.rpow_add hvi,sub_add_cancel]
        rw [he]
      _ ≤ _ := mul_le_mul_of_nonneg_right (Real.rpow_le_rpow (by positivity) hq' hP.le) (abs_nonneg _)
  apply (Finset.sum_le_sum fun i _ => hEach i).trans_eq
  rw [← Finset.mul_sum]
  change (2*L)^(p-1)*L = _
  rw [Real.mul_rpow (by norm_num) hL₀,mul_assoc]
  have he : L^(p-1)*L = L^p := by
    calc
      _ = L^(p-1)*L^(1:ℝ) := by rw [Real.rpow_one]
      _ = _ := by rw [← Real.rpow_add hL',sub_add_cancel]
  rw [he]

end
end NeuralGeneralization.Agnostic
