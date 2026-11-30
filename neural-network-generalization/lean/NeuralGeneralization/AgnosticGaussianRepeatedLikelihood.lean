import NeuralGeneralization.AgnosticGaussianShrinkage
import Mathlib.Analysis.SpecialFunctions.Pow.Asymptotics
import Mathlib.MeasureTheory.Integral.DominatedConvergence

/-! Exact integrated likelihood for repeated-input Gaussian regression.
The hidden weights enter through their conditional Gaussian readout variance. -/
namespace NeuralGeneralization.Agnostic
open Filter MeasureTheory ProbabilityTheory Set
open scoped NNReal Topology

noncomputable section

local notation "ℝ₊" => Set.Ioi (0 : ℝ)

def repeatedVarianceWeight (n A y : ℝ) (q : ℝ≥0) (V : ℝ₊) : ℝ :=
  (V:ℝ)^(-n/2) * Real.sqrt ((V:ℝ)/((V:ℝ)+n*q)) *
    Real.exp (-A/(2*(V:ℝ))-n*y^2/(2*((V:ℝ)+n*q)))

def repeatedVarianceMean (n y : ℝ) (q : ℝ≥0) (V : ℝ₊) : ℝ :=
  n*q*y/((V:ℝ)+n*q)

theorem repeated_variance_weight_and_mean {n : ℝ} (hn : 0 < n) (A y : ℝ)
    (q : ℝ≥0) (V : ℝ₊) :
    let F := fun z : ℝ => (V:ℝ)^(-n/2)*Real.exp (-(A+n*(z-y)^2)/(2*(V:ℝ)))
    (∫ z,F z ∂gaussianReal 0 q) = repeatedVarianceWeight n A y q V ∧
      (∫ z,F z*z ∂gaussianReal 0 q) =
        repeatedVarianceWeight n A y q V * repeatedVarianceMean n y q V := by
  intro F
  let t := 2*(V:ℝ)/n
  let C := (V:ℝ)^(-n/2)*Real.exp (-A/(2*(V:ℝ)))
  have hV : 0 < (V:ℝ) := V.property
  have ht : 0 < t := by unfold t; positivity
  have hD : 0 < (V:ℝ)+n*q := by positivity
  have hT : 0 < t+2*q := by positivity
  have hF (z : ℝ) : F z = C*lossWeight (repeatedLoss y) t z := by
    unfold F C lossWeight repeatedLoss
    rw [mul_assoc,← Real.exp_add]
    congr 2
    unfold t
    field_simp
    ring_nf
  have hR : t/(t+2*q) = (V:ℝ)/((V:ℝ)+n*q) := by
    dsimp [t]
    field_simp [hn.ne',hT.ne',hD.ne']
  have hE : -y^2/(t+2*q) = -n*y^2/(2*((V:ℝ)+n*q)) := by
    dsimp [t]
    field_simp [hn.ne',hT.ne',hD.ne']
  have hM : 2*(q:ℝ)*y/(t+2*q) = repeatedVarianceMean n y q V := by
    unfold t repeatedVarianceMean
    field_simp [hn.ne',hT.ne',hD.ne']
  obtain ⟨hZ,hMean⟩ := gaussian_repeated_evidence_and_mean q y ht
  have hCW : C*partition (gaussianReal 0 q) (repeatedLoss y) t = repeatedVarianceWeight n A y q V := by
    rw [hZ,hR,hE,repeatedVarianceWeight,sub_eq_add_neg,Real.exp_add]
    unfold C
    rw [neg_div]
    ring_nf
  have hMeas : Measurable (repeatedLoss y) := by unfold repeatedLoss; fun_prop
  have hPos : 0 < partition (gaussianReal 0 q) (repeatedLoss y) t := by
    rw [hZ]
    positivity
  rw [integral_gibbs _ hMeas (fun _ => sq_nonneg _) ht,hM] at hMean
  have hInt : (∫ z,lossWeight (repeatedLoss y) t z*z ∂gaussianReal 0 q) =
      partition (gaussianReal 0 q) (repeatedLoss y) t * repeatedVarianceMean n y q V := by
    exact ((div_eq_iff hPos.ne').mp hMean).trans (mul_comm _ _)
  simp_rw [hF]
  refine ⟨?_,?_⟩
  · rw [integral_const_mul]
    exact hCW
  · simp_rw [mul_assoc C]
    rw [integral_const_mul,hInt,← mul_assoc,hCW]

theorem inv_power_exp_upper {q b : ℝ} (hq : 0 ≤ q) (hb : 0 < b) :
    ∃ B > (0:ℝ), ∀ v > 0, v^(-q)*Real.exp (-b/v) ≤ B := by
  have hT := tendsto_rpow_mul_exp_neg_mul_atTop_nhds_zero q b hb
  obtain ⟨R,hR⟩ := eventually_atTop.1 (hT.eventually_lt_const (show (0:ℝ) < 1 by norm_num))
  let U := max R 1
  refine ⟨U^q,Real.rpow_pos_of_pos (zero_lt_one.trans_le (le_max_right _ _)) _,?_⟩
  intro v hv
  let x := v⁻¹
  have hx : 0 < x := inv_pos.mpr hv
  have hEq : v^(-q)*Real.exp (-b/v) = x^q*Real.exp (-b*x) := by
    rw [Real.rpow_neg hv.le,Real.inv_rpow hv.le,div_eq_mul_inv]
  rw [hEq]
  by_cases h : U ≤ x
  · exact (hR x ((le_max_left _ _).trans h)).le.trans (Real.one_le_rpow (le_max_right _ _) hq)
  · have hPow := Real.rpow_le_rpow hx.le (le_of_not_ge h) hq
    have hExp : Real.exp (-b*x) ≤ 1 := Real.exp_le_one_iff.mpr
      (mul_nonpos_of_nonpos_of_nonneg (neg_nonpos.mpr hb.le) hx.le)
    exact (mul_le_mul hPow hExp (Real.exp_pos _).le (Real.rpow_nonneg (by dsimp [U]; positivity) _)).trans_eq
      (mul_one _)

theorem repeated_variance_weight_bounds {n A : ℝ} (hn : 0 < n) (hA : 0 < A) (y : ℝ) :
    ∃ B > (0:ℝ), ∀ (q : ℝ≥0) (V : ℝ₊),
      0 < repeatedVarianceWeight n A y q V ∧ repeatedVarianceWeight n A y q V ≤ B := by
  obtain ⟨B,hB,hUp⟩ := inv_power_exp_upper (q := n/2) (b := A/2) (by positivity) (by positivity)
  refine ⟨B,hB,?_⟩
  intro q V
  have hV : 0 < (V:ℝ) := V.property
  have hD : 0 < (V:ℝ)+n*q := by positivity
  have hSQ : Real.sqrt ((V:ℝ)/((V:ℝ)+n*q)) ≤ 1 :=
    (Real.sqrt_le_sqrt ((div_le_one hD).2 (le_add_of_nonneg_right (by positivity)))).trans_eq Real.sqrt_one
  have hEx : Real.exp (-A/(2*(V:ℝ))-n*y^2/(2*((V:ℝ)+n*q))) ≤ Real.exp (-(A/2)/(V:ℝ)) :=
    Real.exp_le_exp.mpr (by nlinarith only [show 0 ≤ n*y^2/(2*((V:ℝ)+n*q)) by positivity,
      show -A/(2*(V:ℝ)) = -(A/2)/(V:ℝ) by ring])
  constructor
  · unfold repeatedVarianceWeight
    positivity
  · unfold repeatedVarianceWeight
    calc
      _ ≤ (V:ℝ)^(-n/2)*1*Real.exp (-(A/2)/(V:ℝ)) :=
        mul_le_mul (mul_le_mul_of_nonneg_left hSQ (by positivity)) hEx (Real.exp_pos _).le (by positivity)
      _ ≤ B := by simpa only [mul_one,neg_div] using hUp V hV

theorem repeated_variance_mean_bound {n : ℝ} (hn : 0 < n) (y : ℝ)
    {s : ℝ} {q : ℝ≥0} (hq : (q:ℝ) ≤ s) (V : ℝ₊) :
    |repeatedVarianceMean n y q V| ≤ |y| * (n*s/((V:ℝ)+n*s)) := by
  have hV : 0 < (V:ℝ) := V.property
  have hs : 0 ≤ s := (NNReal.coe_nonneg _).trans hq
  have hq' : 0 ≤ n*(q:ℝ) := by positivity
  have hF : n*(q:ℝ)/((V:ℝ)+n*q) ≤ n*s/((V:ℝ)+n*s) := by
    apply (div_le_div_iff₀ (by positivity) (by positivity)).2
    nlinarith only [mul_le_mul_of_nonneg_left hq (show 0 ≤ n*(V:ℝ) by positivity)]
  unfold repeatedVarianceMean
  rw [abs_div,abs_mul,abs_of_nonneg hq',abs_of_pos (show 0 < (V:ℝ)+n*q by positivity)]
  rw [mul_comm (n*(q:ℝ)),mul_div_assoc]
  exact mul_le_mul_of_nonneg_left hF (abs_nonneg _)

end
end NeuralGeneralization.Agnostic
