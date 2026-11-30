import NeuralGeneralization.AgnosticReluSharpLower

/-! The mixture counterexample defeats every jointly polynomial
distribution-uniform sample bound. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set Filter ConcreteModel BatchTwoContinuous
open CompressionSampling (iidSamples)
open scoped Topology

noncomputable section
universe u
set_option maxHeartbeats 3000000

private theorem logarithmic_dimension_le_small_power {s : ℝ} (hs : 0 < s)
    {n : ℕ} (hn : 1 < n) :
    (Nat.clog 2 n:ℝ)+3 ≤ (4+1/(s*Real.log 2))*(n:ℝ)^s := by
  have hlog := Real.log_pos (by norm_num : (1:ℝ) < 2)
  have hn₁ : (1:ℝ) ≤ n := by exact_mod_cast hn.le
  have h := relu_lower_clog_le_log hn
  have hLog := div_le_div_of_nonneg_right (Real.log_le_rpow_div (Nat.cast_nonneg n) hs) hlog.le
  rw [div_div] at hLog
  have hPow := Real.one_le_rpow hn₁ hs.le
  have hC := le_mul_of_one_le_right (show 0 ≤ (4:ℝ) by norm_num) hPow
  rw [add_mul,one_div_mul_eq_div]
  linarith only [h,hLog,hC]

/-- The stated sample guarantee fails even if its coefficient may depend
arbitrarily on depth, provided the dimension and width degrees are fixed.
The counterexamples have a unit-capped teacher and permit all mixtures. -/
theorem relu_no_joint_sample_polynomial (D W : ℕ) (bound : ℕ → ℕ → ℕ → ℝ)
    (hBound : ∀ r, ∃ K ≥ 0, ∀ d m, bound r d m ≤ K*((d:ℝ)+1)^D*((m:ℝ)+1)^W) :
    ∃ r : ℕ, ∃ a > (0:ℝ), ∀ᶠ n : ℕ in atTop,
      let d := Nat.clog 2 n+2
      let m := ⌊(n:ℝ)^a⌋₊
      let δ := 2/((m/4:ℕ):ℝ)^(r+1)
      let Nmin := max m (gatedMemorizerWidth (Nat.clog 2 n))
      bound r d m < (n:ℝ) ∧
      (∃ w : Weights d m r, (∀ i, |w i| ≤ 1) ∧
        (∀ x : RealInput d, |output BatchTwoActivation.relu w x| ≤ 1) ∧
        ∀ f : RealInput d → ℝ, Measurable f →
          risk (reluMixtureDataLaw (Nat.clog 2 n) δ) f =
            9/10+∑ j : ReluMixtureAtom (Nat.clog 2 n), reluMixtureMass (Nat.clog 2 n) j*
              (f (reluMixtureInput δ j)-output BatchTwoActivation.relu w (reluMixtureInput δ j))^2) ∧
      ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧
        1/2 ≤ (iidSamples (reluMixtureDataLaw (Nat.clog 2 n) δ) n).real E ∧
        ∀ S ∈ E, ReluSharpMixtureFailure.{u} r Nmin δ S := by
  let r := 2*(W+1)
  let a := 1/(2*((W:ℝ)+1))
  let s := 1/(4*((D:ℝ)+1))
  have ha : 0 < a := by unfold a; positivity
  have hs : 0 < s := by unfold s; positivity
  have hGrow : 1/2 < (r+1:ℝ)*a+(r+2:ℝ)*(0:ℝ) := by
    unfold r a
    push_cast
    rw [mul_zero,add_zero,mul_one_div]
    apply (lt_div_iff₀ (by positivity)).2
    linarith only [Nat.cast_nonneg (α := ℝ) W]
  obtain ⟨K,hK,hpoly⟩ := hBound r
  let C := 4+1/(s*Real.log 2)
  let Q := K*C^D*(2:ℝ)^W
  have hC : 0 ≤ C := by unfold C; positivity [Real.log_pos (by norm_num : (1:ℝ) < 2)]
  have hQ : 0 ≤ Q := by unfold Q; positivity
  have hPow : ∀ᶠ n : ℕ in atTop, Q < (n:ℝ)^((1:ℝ)/4) :=
    ((tendsto_rpow_atTop (by norm_num : (0:ℝ) < 1/4)).comp
      tendsto_natCast_atTop_atTop).eventually_gt_atTop Q
  have hsD : s*(D:ℝ) ≤ 1/4 := by
    unfold s
    rw [one_div_mul_eq_div]
    exact (div_le_iff₀ (by positivity)).2 (by linarith)
  have haW : a*(W:ℝ) ≤ 1/2 := by
    unfold a
    rw [one_div_mul_eq_div]
    exact (div_le_iff₀ (by positivity)).2 (by linarith)
  have hT : Tendsto (fun n : ℕ => Real.exp (-(n:ℝ)^(1/3:ℝ)/2)) atTop (𝓝 0) := by
    have h := (tendsto_rpow_atTop (by norm_num : (0:ℝ) < 1/3)).comp tendsto_natCast_atTop_atTop
    have h' := (tendsto_neg_atTop_atBot.comp h).atBot_div_const (by norm_num : (0:ℝ)<2)
    exact Real.tendsto_exp_atBot.comp h'
  have hT' : Tendsto (fun n : ℕ => Real.exp (-(n:ℝ)/320)) atTop (𝓝 0) :=
    Real.tendsto_exp_atBot.comp ((tendsto_neg_atTop_atBot.comp tendsto_natCast_atTop_atTop).atBot_div_const (by norm_num))
  have hInv : Tendsto (fun n : ℕ => 1/(n:ℝ)) atTop (𝓝 0) :=
    tendsto_one_div_atTop_nhds_zero_nat
  refine ⟨r,a,ha,?_⟩
  filter_upwards [relu_mixture_failure.{u} r ha (show 0 ≤ (0:ℝ) from le_rfl) hGrow,
    eventually_ge_atTop (2:ℕ),hPow,hT.eventually (gt_mem_nhds (by norm_num : (0:ℝ)<1/10)),
    hT'.eventually (gt_mem_nhds (by norm_num : (0:ℝ)<1/10)),
    hInv.eventually (gt_mem_nhds (by norm_num : (0:ℝ)<1/10))] with n hn hn₂ hP hE₁ hE₂ hI
  intro d m δ Nmin
  have hn₁ : (1:ℝ) ≤ n := by exact_mod_cast (show 1 ≤ n by omega)
  have hn₀ : 0 < (n:ℝ) := zero_lt_one.trans_le hn₁
  have hDim : (d:ℝ)+1 ≤ C*(n:ℝ)^s := by
    unfold d C
    push_cast
    have h := logarithmic_dimension_le_small_power hs (show 1 < n by omega)
    linarith only [h]
  have hm : (m:ℝ)+1 ≤ 2*(n:ℝ)^a := by
    have h := Nat.floor_le (show 0 ≤ (n:ℝ)^a by positivity)
    change (m:ℝ) ≤ _ at h
    linarith only [h,Real.one_le_rpow hn₁ ha.le]
  have hp : bound r d m ≤ Q*(n:ℝ)^(3/4:ℝ) := by
    apply (hpoly d m).trans
    have h1 := pow_le_pow_left₀ (by positivity) hDim D
    have h2 := pow_le_pow_left₀ (by positivity) hm W
    have h := mul_le_mul_of_nonneg_left (mul_le_mul h1 h2 (by positivity) (by positivity)) hK
    rw [mul_pow,mul_pow,← Real.rpow_mul_natCast hn₀.le,← Real.rpow_mul_natCast hn₀.le] at h
    rw [mul_assoc]
    apply h.trans
    have he : K*(C^D*(n:ℝ)^(s*(D:ℝ))*((2:ℝ)^W*(n:ℝ)^(a*(W:ℝ)))) =
        Q*(n:ℝ)^(s*(D:ℝ)+a*(W:ℝ)) := by
      rw [Real.rpow_add hn₀]; unfold Q; ring
    rw [he]
    exact mul_le_mul_of_nonneg_left (Real.rpow_le_rpow_of_exponent_le hn₁ (by linarith only [hsD,haW])) hQ
  have hp' : bound r d m < n := hp.trans_lt (by
    have h := mul_lt_mul_of_pos_right hP (Real.rpow_pos_of_pos hn₀ (3/4:ℝ))
    rw [← Real.rpow_add hn₀,show ((1:ℝ)/4+3/4) = 1 by norm_num,Real.rpow_one] at h
    exact h)
  have hn' := hn
  simp only [Real.rpow_zero,one_pow,div_one] at hn'
  obtain ⟨hTeacher,E,hMe,hMass,hGood⟩ := hn'
  exact ⟨hp',hTeacher,E,hMe,by linarith only [hMass,hE₁,hE₂,hI],hGood⟩

end
end NeuralGeneralization.Agnostic
