import NeuralGeneralization.AgnosticPhysicalVarianceHyperprior

/-! Integrated likelihood at a prior on normalized temperature. -/
namespace NeuralGeneralization.Agnostic
open Filter MeasureTheory Set
open scoped NNReal Topology

noncomputable section

local notation "ℝ₊" => Set.Ioi (0 : ℝ)

def repeatedTemperatureWeight (n A y s : ℝ) (t : ℝ≥0) (ℓ : ℝ₊) : ℝ :=
  (ℓ:ℝ)^(-n/2)*Real.sqrt ((ℓ:ℝ)/((ℓ:ℝ)+t))*
    Real.exp (-(A/(n*(ℓ:ℝ))+y^2/((ℓ:ℝ)+t))/(2*s))

def repeatedTemperatureMean (y : ℝ) (t : ℝ≥0) (ℓ : ℝ₊) : ℝ :=
  (t:ℝ)*y/((ℓ:ℝ)+t)

theorem repeated_temperature_weight_and_mean {n s : ℝ} (hn : 0 < n) (hs : 0 < s)
    (A y : ℝ) (t : ℝ≥0) (ℓ : ℝ₊) :
    let q : ℝ≥0 := ⟨s*(t:ℝ),by positivity⟩
    let V : ℝ₊ := ⟨n*s*(ℓ:ℝ),mul_pos (mul_pos hn hs) ℓ.property⟩
    repeatedVarianceWeight n A y q V = (n*s)^(-n/2)*repeatedTemperatureWeight n A y s t ℓ ∧
      repeatedVarianceMean n y q V = repeatedTemperatureMean y t ℓ := by
  intro q V
  have hℓ : 0 < (ℓ:ℝ) := ℓ.property
  have hℓt : 0 < (ℓ:ℝ)+(t:ℝ) := by positivity
  have hQ : (q:ℝ) = s*(t:ℝ) := rfl
  have hV : (V:ℝ) = n*s*(ℓ:ℝ) := rfl
  have hD : (V:ℝ)+n*q = n*s*((ℓ:ℝ)+t) := by rw [hV,hQ]; ring
  unfold repeatedVarianceWeight repeatedVarianceMean repeatedTemperatureWeight repeatedTemperatureMean
  rw [hD,hV,hQ,Real.mul_rpow (by positivity) hℓ.le]
  have hR : n*s*(ℓ:ℝ)/(n*s*((ℓ:ℝ)+t)) = (ℓ:ℝ)/((ℓ:ℝ)+t) := by
    field_simp [hn.ne',hs.ne',hℓt.ne']
  have hE : -A/(2*(n*s*(ℓ:ℝ)))-n*y^2/(2*(n*s*((ℓ:ℝ)+t))) =
      -(A/(n*(ℓ:ℝ))+y^2/((ℓ:ℝ)+t))/(2*s) := by
    field_simp [hn.ne',hs.ne',hℓ.ne',hℓt.ne']
    ring
  rw [hR,hE]
  exact ⟨by ring,by field_simp [hn.ne',hs.ne',hℓt.ne']⟩

theorem measurable_repeated_temperature_weight (n A y s : ℝ) :
    Measurable (fun p : ℝ₊ × ℝ≥0 => repeatedTemperatureWeight n A y s p.2 p.1) := by
  unfold repeatedTemperatureWeight
  fun_prop

theorem measurable_repeated_temperature_mean (y : ℝ) :
    Measurable (fun p : ℝ₊ × ℝ≥0 => repeatedTemperatureMean y p.2 p.1) := by
  unfold repeatedTemperatureMean
  fun_prop

theorem repeated_temperature_mean_bound (y : ℝ) {t : ℝ≥0} (ht : (t:ℝ) ≤ 1) (ℓ : ℝ₊) :
    |repeatedTemperatureMean y t ℓ| ≤ |y|/((ℓ:ℝ)+1) := by
  simpa only [repeatedVarianceMean,repeatedTemperatureMean,one_mul,mul_one,div_eq_mul_inv] using
    repeated_variance_mean_bound (n := 1) (by norm_num) y ht ℓ

theorem repeated_temperature_weight_pos {n s : ℝ} (A y : ℝ) (t : ℝ≥0) (ℓ : ℝ₊) :
    0 < repeatedTemperatureWeight n A y s t ℓ := by
  have hℓ : 0 < (ℓ:ℝ) := ℓ.property
  unfold repeatedTemperatureWeight
  positivity

private theorem repeated_temperature_weight_exp_le {n A s K : ℝ}
    (hn : 0 < n) (hA : 0 < A) (hs : 0 < s) (hs₁ : s ≤ 1)
    (_hK : 0 < K) (y : ℝ) (t : ℝ≥0) (ℓ : ℝ₊) (hℓK : (ℓ:ℝ) ≤ K) :
    repeatedTemperatureWeight n A y s t ℓ ≤
      ((ℓ:ℝ)^(-n/2)*Real.exp (-(A/(4*n))/(ℓ:ℝ)))*Real.exp (-(A/(4*n))/(K*s)) := by
  have hℓ : 0 < (ℓ:ℝ) := ℓ.property
  let b := A/(4*n)
  have hb : 0 < b := by unfold b; positivity
  have hD : 0 < (ℓ:ℝ)+t := by positivity
  have hSQ : Real.sqrt ((ℓ:ℝ)/((ℓ:ℝ)+t)) ≤ 1 :=
    (Real.sqrt_le_sqrt ((div_le_one hD).2 (le_add_of_nonneg_right (NNReal.coe_nonneg _)))).trans_eq Real.sqrt_one
  have hη : b/(ℓ:ℝ) ≤ b/((ℓ:ℝ)*s) :=
    div_le_div_of_nonneg_left hb.le (by positivity) (mul_le_of_le_one_right hℓ.le hs₁)
  have hKη : b/(K*s) ≤ b/((ℓ:ℝ)*s) :=
    div_le_div_of_nonneg_left hb.le (by positivity) (mul_le_mul_of_nonneg_right hℓK hs.le)
  have hEq : A/(n*(ℓ:ℝ))/(2*s) = 2*(b/((ℓ:ℝ)*s)) := by
    unfold b
    field_simp
    ring
  have hExp : -(A/(n*(ℓ:ℝ))+y^2/((ℓ:ℝ)+t))/(2*s) ≤ -(b/(ℓ:ℝ))-(b/(K*s)) := by
    rw [neg_div,add_div,hEq]
    linarith only [hη,hKη,show 0 ≤ y^2/((ℓ:ℝ)+t)/(2*s) by positivity]
  unfold repeatedTemperatureWeight
  calc
    _ ≤ (ℓ:ℝ)^(-n/2)*1*Real.exp (-(b/(ℓ:ℝ))-(b/(K*s))) :=
      mul_le_mul (mul_le_mul_of_nonneg_left hSQ (by positivity))
        (Real.exp_le_exp.mpr hExp) (Real.exp_pos _).le (by positivity)
    _ = _ := by
      rw [sub_eq_add_neg,Real.exp_add,mul_one,mul_assoc]
      simp only [b,neg_div]

theorem repeated_temperature_weight_envelope {n A : ℝ} (hn : 0 < n) (hA : 0 < A) (y : ℝ) :
    ∃ B > (0:ℝ), ∀ {s : ℝ}, 0 < s → s ≤ 1 → ∀ (t : ℝ≥0) (ℓ : ℝ₊),
      repeatedTemperatureWeight n A y s t ℓ ≤ B ∧
      ∀ {K : ℝ}, 0 < K → (ℓ:ℝ) ≤ K →
        repeatedTemperatureWeight n A y s t ℓ ≤ B*Real.exp (-(A/(4*n))/(K*s)) := by
  obtain ⟨B,hB,hUpper⟩ := inv_power_exp_upper (q := n/2) (b := A/(4*n)) (by positivity) (by positivity)
  refine ⟨B,hB,?_⟩
  intro s hs hs₁ t ℓ
  have hℓ : 0 < (ℓ:ℝ) := ℓ.property
  have hTop {K : ℝ} (hK : 0 < K) (hℓK : (ℓ:ℝ) ≤ K) :=
    (repeated_temperature_weight_exp_le hn hA hs hs₁ hK y t ℓ hℓK).trans
      (mul_le_mul_of_nonneg_right (by simpa only [neg_div] using hUpper ℓ hℓ) (Real.exp_pos _).le)
  refine ⟨?_,hTop⟩
  apply (hTop hℓ le_rfl).trans
  apply mul_le_of_le_one_right hB.le
  exact Real.exp_le_one_iff.mpr
    (div_nonpos_of_nonpos_of_nonneg (neg_nonpos.mpr (by positivity)) (by positivity))

theorem repeated_temperature_weight_lower {n A s L U : ℝ}
    (hn : 0 < n) (hA : 0 < A) (hs : 0 < s) (hL : 0 < L) (y : ℝ)
    {t : ℝ≥0} (ht : (t:ℝ) ≤ 1) (ℓ : ℝ₊) (hℓL : L ≤ (ℓ:ℝ)) (hℓU : (ℓ:ℝ) ≤ U) :
    U^(-n/2)*Real.sqrt (L/(U+1))*Real.exp (-(A/n+y^2)/(2*L*s)) ≤
      repeatedTemperatureWeight n A y s t ℓ := by
  have hℓ : 0 < (ℓ:ℝ) := ℓ.property
  have hU : 0 < U := hℓ.trans_le hℓU
  have hℓt : 0 < (ℓ:ℝ)+t := by positivity
  have hD : (ℓ:ℝ)+t ≤ U+1 := add_le_add hℓU ht
  have hPow : U^(-n/2) ≤ (ℓ:ℝ)^(-n/2) :=
    Real.rpow_le_rpow_of_nonpos hℓ hℓU (by linarith)
  have hS : Real.sqrt (L/(U+1)) ≤ Real.sqrt ((ℓ:ℝ)/((ℓ:ℝ)+t)) := by
    apply Real.sqrt_le_sqrt
    exact (div_le_div_of_nonneg_right hℓL (by positivity : 0 ≤ U+1)).trans
      (div_le_div_of_nonneg_left hℓ.le hℓt hD)
  have hExp : -(A/n+y^2)/(2*L*s) ≤ -(A/(n*(ℓ:ℝ))+y^2/((ℓ:ℝ)+t))/(2*s) := by
    have h₁ := div_le_div_of_nonneg_left hA.le (show 0 < n*L by positivity)
      (mul_le_mul_of_nonneg_left hℓL hn.le)
    have h₂ : y^2/((ℓ:ℝ)+t) ≤ y^2/L := div_le_div_of_nonneg_left (sq_nonneg y) hL
      (hℓL.trans (le_add_of_nonneg_right (NNReal.coe_nonneg t)))
    have eA : A/(n*L)+y^2/L = (A/n+y^2)/L := by
      field_simp
    have hT := (add_le_add h₁ h₂).trans_eq eA
    have h := div_le_div_of_nonneg_right hT (show 0 ≤ 2*s by positivity)
    rw [div_div (A/n+y^2),← mul_assoc L 2 s,mul_comm L 2] at h
    simpa only [neg_div] using neg_le_neg h
  unfold repeatedTemperatureWeight
  exact mul_le_mul (mul_le_mul hPow hS (Real.sqrt_nonneg _) (by positivity))
    (Real.exp_le_exp.mpr hExp) (Real.exp_pos _).le (by positivity)

end
end NeuralGeneralization.Agnostic
