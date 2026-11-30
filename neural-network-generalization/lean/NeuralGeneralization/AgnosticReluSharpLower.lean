import NeuralGeneralization.AgnosticReluLowerGrowth
import NeuralGeneralization.AgnosticReluLowerMinimizers
import NeuralGeneralization.AgnosticReluMixtureCovariance

/-! The sharp agnostic ReLU paper's failure theorem for arbitrary
data-dependent mixtures. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set Filter
open ConcreteModel BatchTwoContinuous
open CompressionSampling (iidSamples)
open scoped Topology

noncomputable section
universe u
set_option maxHeartbeats 2200000

/-- A raw or clipped predictor from a global minimizer of the
strong-prior objective. -/
def ReluStrongComponent {D n : ℕ} (r Nmin : ℕ) (S : Fin n → RealInput (D+2) × ℝ)
    (f : RealInput (D+2) → ℝ) : Prop :=
  ∃ (N : ℕ) (l : ℝ) (w : Weights (D+2) N r) (clipped : Bool),
    Nmin ≤ N ∧ 0 < l ∧ (∀ v : Weights (D+2) N r, reluStrongObjective S l w ≤ reluStrongObjective S l v) ∧
    f = fun x => maybeClipped clipped (output BatchTwoActivation.relu w x)

def ReluSharpMixtureFailure {D n : ℕ} (r Nmin : ℕ) (δ : ℝ)
    (S : Fin n → RealInput (D+2) × ℝ) : Prop :=
  ReluMixtureFailureOf.{u} δ S (fun f => ReluFiniteComponent r Nmin S f ∨ ReluStrongComponent r Nmin S f)

private theorem relu_sharp_mixture_failure_on_draw {D r n Nmin : ℕ}
    (hD : 0 < D) (hWidth : gatedMemorizerWidth D ≤ Nmin) (hn : 40 ≤ n)
    (hSize : 2^D ≤ 2*n) {τ δ : ℝ} (hτ : 0 < τ) (hδ : |δ| ≤ 1)
    (hSmall :
      let e := gatedMemorizerEnergy D r n
      let h := gatedMemorizerNarrowing D r n
      τ*((r+2:ℝ)*e+2*((D:ℝ)+4+2*r)*Real.log ((h:ℝ)⁻¹)) ≤ 1/20)
    (hLarge : Real.exp ((4*(r+2:ℝ)+2)/2)*
      Real.sqrt ((4*δ^2/(D+2:ℝ))*(3+τ⁻¹)^(r+2)) ≤ 1)
    (s : Fin n → ReluMixtureAtom D × Bool)
    (hSample : ReluLowerSampleConditions (fun i => (s i).1)) :
    ReluSharpMixtureFailure.{u} r Nmin δ (fun i => reluMixtureDatum δ (s i)) := by
  intro Ω _ ρ _ f m hm hMeas hMean hComponents
  have hn0 : 0 < n := by omega
  have hStrong : τ*((r+2:ℝ)*gatedMemorizerEnergy D r n) ≤ 1/20 := by
    obtain ⟨hh,hh₁,_⟩ := gatedMemorizerNarrowing_comparison (D := D) (r := r) hn0
    have hLog := Real.log_nonneg ((one_le_inv₀ hh).mpr hh₁)
    dsimp only at hSmall
    nlinarith only [hSmall, mul_nonneg hτ.le (mul_nonneg (by positivity : 0 ≤ 2*((D:ℝ)+4+2*r)) hLog)]
  have h : ∀ᵐ w ∂ρ, sector (fun i => reluMixtureLabel (s i))
      (fun i => f w (reluMixtureInput δ (s i).1)) ∧
      (n:ℝ)/160 ≤ ∑ i, (f w (reluMixtureInput δ (s i).1)-reluMixtureTarget (s i).1)^2 := by
    filter_upwards [hComponents] with j hj
    rcases hj with hf | hm
    · obtain ⟨N,σ,l,c,hN,hσ,hscale,hl,hf⟩ := hf
      rw [hf]
      exact relu_lower_posterior_sample_separation hD (hWidth.trans hN) hn hσ hscale hl
        hτ hδ s hSample hSmall hLarge c
    · obtain ⟨N,l,w,c,hN,hl,hmin,hm⟩ := hm
      rw [hm]
      exact relu_lower_minimizer_sample_separation hD (hWidth.trans hN) hn0 hl hτ
        s hSample hStrong hLarge w hmin c
  exact relu_lower_population_from_sample hn0 hSize δ s hSample ρ f m hm hMeas hMean
    (h.mono fun _ hw => hw.1) (h.mono fun _ hw => hw.2)

/-- A canonical scale with exponent at least one is an allowed
finite-scale component at every positive learner width. -/
theorem relu_canonical_scale_allowed {N : ℕ} (hN : 0 < N) {γ : ℝ} (hγ : 1 ≤ γ) :
    0 < Real.sqrt ((N:ℝ)^(-γ)) ∧
      (N:ℝ)*(Real.sqrt ((N:ℝ)^(-γ)))^2 ≤ 1 := by
  have hNR : 0 < (N:ℝ) := Nat.cast_pos.mpr hN
  have hN₁ : 1 ≤ (N:ℝ) := by exact_mod_cast hN
  have hP : 0 < (N:ℝ)^(-γ) := Real.rpow_pos_of_pos hNR _
  have h := Real.rpow_le_rpow_of_exponent_le hN₁ (neg_le_neg hγ)
  rw [Real.rpow_neg_one] at h
  refine ⟨Real.sqrt_pos.2 hP,?_⟩
  rw [Real.sq_sqrt hP.le]
  exact (mul_le_mul_of_nonneg_left h hNR.le).trans_eq (mul_inv_cancel₀ hNR.ne')

/-- Failure of all data-dependent mixtures, with the manuscript's
width, coefficient, exponent, excess-risk, and probability constants.
A depth parameter `r` denotes `r+1` hidden layers. -/
theorem relu_mixture_failure (r : ℕ) {a b : ℝ} (ha : 0 < a) (hb : 0 ≤ b)
    (hGrowth : 1/2 < (r+1:ℝ)*a+(r+2:ℝ)*b) :
    ∀ᶠ n : ℕ in atTop,
      let D := Nat.clog 2 n
      let m := ⌊(n:ℝ)^a⌋₊
      let B := (n:ℝ)^b
      let δ := 2/((m/4:ℕ):ℝ)^(r+1)/B^(r+2)
      let Nmin := max m (gatedMemorizerWidth D)
      (∃ w : Weights (D+2) m r, (∀ i, |w i| ≤ B) ∧
        (∀ x : RealInput (D+2), |output BatchTwoActivation.relu w x| ≤ 1) ∧
        ∀ f : RealInput (D+2) → ℝ, Measurable f →
          risk (reluMixtureDataLaw D δ) f =
            9/10+∑ j : ReluMixtureAtom D, reluMixtureMass D j*
              (f (reluMixtureInput δ j)-output BatchTwoActivation.relu w (reluMixtureInput δ j))^2) ∧
      ∃ E : Set (Fin n → RealInput (D+2) × ℝ), MeasurableSet E ∧
        1-2*Real.exp (-(n:ℝ)^(1/3:ℝ)/2)-2*Real.exp (-(n:ℝ)/320)-1/(n:ℝ) ≤
          (iidSamples (reluMixtureDataLaw D δ) n).real E ∧
        ∀ S ∈ E, ReluSharpMixtureFailure.{u} r Nmin δ S := by
  let L := (r+2:ℝ)
  let s := (r+1:ℝ)*a+L*b
  let δ (n : ℕ) := 2/((⌊(n:ℝ)^a⌋₊/4:ℕ):ℝ)^(r+1)/((n:ℝ)^b)^(r+2)
  let C := 2*(8:ℝ)^(r+1)
  have hL : 0 < L := by unfold L; positivity
  have hS : 1/2 < s := hGrowth
  have hCut : 1/L < 2*s/L := (div_lt_div_iff_of_pos_right hL).2 (by linarith only [hS])
  obtain ⟨t,ht,htS⟩ := exists_between hCut
  have ht0 : 0 < t := (one_div_pos.mpr hL).trans ht
  have hts : t*L < 2*s := (lt_div_iff₀ hL).1 htS
  have hRate := relu_lower_tent_margin_rate r ha hb
  have hδ : ∀ᶠ n : ℕ in atTop, |δ n| ≤ C*(n:ℝ)^(-s) := hRate.mono fun _ h =>
    (abs_of_pos h.2.2.1).trans_le h.2.2.2
  have hsmallδ : ∀ᶠ n : ℕ in atTop, C*(n:ℝ)^(-s) < 1/2 :=
    (((tendsto_rpow_neg_atTop (by linarith only [hS] : 0 < s)).comp
      tendsto_natCast_atTop_atTop).const_mul C).eventually (gt_mem_nhds (by norm_num))
  filter_upwards [eventually_ge_atTop (40:ℕ), hRate, hsmallδ, relu_small_temperature_cutoff r ht,
    relu_large_temperature_cutoff r ht0 hts (show 0 < C by unfold C; positivity) δ hδ,
    relu_lower_sample_probability_relaxation] with n hn hnRate hnδ hSmall hLarge hProb
  intro D m B δn Nmin
  obtain ⟨hm,hB,hδ0,hδUpper⟩ := hnRate
  have hδHalf : δn ≤ 1/2 := hδUpper.trans hnδ.le
  have hδAbs : |δn| ≤ 1 := (abs_of_pos hδ0).trans_le (hδHalf.trans (by norm_num))
  obtain ⟨w,hw,hBound,hRealized⟩ := reluMixtureTarget_realized (D := D) (r := r) hm hB hδHalf
  refine ⟨⟨w,hw,hBound,?_⟩,?_⟩
  · intro f hf
    rw [reluMixtureRisk_eq δn f hf]
    congr 1
    apply Finset.sum_congr rfl
    intro j _
    exact congrArg (fun y => reluMixtureMass D j*(f (reluMixtureInput δn j)-y)^2) (hRealized j).symm
  · obtain ⟨hD,hSize1,hSize2⟩ := relu_lower_clog_bounds (n := n) (by omega)
    have hτ : 0 < (n:ℝ)^(-t) := Real.rpow_pos_of_pos (Nat.cast_pos.mpr (by omega)) _
    obtain ⟨E,hE,hMass,hGood⟩ := relu_lower_draw_event_transfer (by omega : 0 < n) hSize1 δn
      (ReluSharpMixtureFailure.{u} r Nmin δn)
      (relu_sharp_mixture_failure_on_draw hD (le_max_right _ _) hn hSize2.le hτ hδAbs hSmall hLarge)
    exact ⟨E,hE,by linarith only [hMass,hProb,Real.exp_nonneg (-(n:ℝ)/320)],hGood⟩

/-- Width four alone gives no distribution-uniform guarantee, even
against all allowed posterior mixtures and strong-prior minimizers. -/
theorem relu_mixture_failure_width_four (r : ℕ) {b : ℝ}
    (hb : 1/(2*(r+2:ℝ)) < b) :
    ∀ᶠ n : ℕ in atTop,
      let D := Nat.clog 2 n
      let B := (n:ℝ)^b
      let δ := 2/B^(r+2)
      let Nmin := max 4 (gatedMemorizerWidth D)
      (∃ w : Weights (D+2) 4 r, (∀ i, |w i| ≤ B) ∧
        (∀ x : RealInput (D+2), |output BatchTwoActivation.relu w x| ≤ 1) ∧
        ∀ f : RealInput (D+2) → ℝ, Measurable f →
          risk (reluMixtureDataLaw D δ) f =
            9/10+∑ j : ReluMixtureAtom D, reluMixtureMass D j*
              (f (reluMixtureInput δ j)-output BatchTwoActivation.relu w (reluMixtureInput δ j))^2) ∧
      ∃ E : Set (Fin n → RealInput (D+2) × ℝ), MeasurableSet E ∧
        1-2*Real.exp (-(n:ℝ)^(1/3:ℝ)/2)-2*Real.exp (-(n:ℝ)/320)-1/(n:ℝ) ≤
          (iidSamples (reluMixtureDataLaw D δ) n).real E ∧
        ∀ S ∈ E, ReluSharpMixtureFailure.{u} r Nmin δ S := by
  let L := (r+2:ℝ)
  let s := L*b
  let δ (n : ℕ) := 2/((n:ℝ)^b)^(r+2)
  have hL : 0 < L := by unfold L; positivity
  have hb₀ := (one_div_pos.mpr (by positivity : 0 < 2*L)).trans hb
  have hS : 1/2 < s := by
    have h := (div_lt_iff₀ (by positivity : 0 < 2*L)).mp hb
    unfold s
    nlinarith only [h]
  obtain ⟨t,ht,htS⟩ := exists_between ((div_lt_div_iff_of_pos_right hL).2
    (show (1:ℝ) < 2*s by linarith only [hS]))
  have ht₀ : 0 < t := (one_div_pos.mpr hL).trans ht
  have hts : t*L < 2*s := (lt_div_iff₀ hL).1 htS
  have hδEq (n : ℕ) : δ n = 2*(n:ℝ)^(-s) := by
    unfold δ s L
    rw [← Real.rpow_mul_natCast (Nat.cast_nonneg n),show b*((r+2:ℕ):ℝ) = (r+2:ℝ)*b by push_cast; ring,
      Real.rpow_neg (Nat.cast_nonneg n),div_eq_mul_inv]
  have hδ : ∀ᶠ n : ℕ in atTop, |δ n| ≤ 2*(n:ℝ)^(-s) :=
    .of_forall fun n => by rw [hδEq,abs_of_nonneg (by positivity)]
  have hHalf : ∀ᶠ n : ℕ in atTop, δ n < 1/2 := by
    have hlim : Tendsto (fun n : ℕ => 2*(n:ℝ)^(-s)) atTop (𝓝 0) := by
      simpa only [mul_zero,Function.comp_apply] using
        (((tendsto_rpow_neg_atTop (by linarith only [hS] : 0 < s)).comp
          tendsto_natCast_atTop_atTop).const_mul 2)
    have h := hlim.eventually (gt_mem_nhds (by norm_num : (0:ℝ)<1/2))
    filter_upwards [h] with n hn
    rwa [hδEq]
  filter_upwards [eventually_ge_atTop (40:ℕ), hHalf, relu_small_temperature_cutoff r ht,
    relu_large_temperature_cutoff r ht₀ hts (by norm_num : (0:ℝ)<2) δ hδ,
    relu_lower_sample_probability_relaxation] with n hn hδHalf hSmall hLarge hProb
  intro D B δn Nmin
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr (by omega)
  have hB : 1 ≤ B := Real.one_le_rpow (by exact_mod_cast (show 1 ≤ n by omega)) hb₀.le
  have hδ₀ : 0 < δn := by change 0 < δ n; rw [hδEq]; positivity
  have hδAbs : |δn| ≤ 1 := (abs_of_pos hδ₀).trans_le (by change δ n ≤ 1; linarith only [hδHalf])
  have hToReal (x : ℝ) : 2/((4/4:ℕ):ℝ)^(r+1)/x^(r+2) = 2/x^(r+2) := by norm_num
  obtain ⟨w,hw,hBound,hRealized⟩ := reluMixtureTarget_realized (D := D) (r := r) (by decide : 4 ≤ 4)
    hB (show 2/((4/4:ℕ):ℝ)^(r+1)/B^(r+2) ≤ 1/2 by rw [hToReal]; exact hδHalf.le)
  simp only [hToReal] at hRealized
  refine ⟨⟨w,hw,hBound,?_⟩,?_⟩
  · intro f hf
    rw [reluMixtureRisk_eq δn f hf]
    congr 1
    apply Finset.sum_congr rfl
    intro j _
    exact congrArg (fun y => reluMixtureMass D j*(f (reluMixtureInput δn j)-y)^2) (hRealized j).symm
  · obtain ⟨hD,hSize1,hSize2⟩ := relu_lower_clog_bounds (n := n) (by omega)
    have hτ : 0 < (n:ℝ)^(-t) := Real.rpow_pos_of_pos hnR _
    obtain ⟨E,hE,hMass,hGood⟩ := relu_lower_draw_event_transfer (by omega : 0 < n) hSize1 δn
      (ReluSharpMixtureFailure.{u} r Nmin δn)
      (relu_sharp_mixture_failure_on_draw hD (le_max_right _ _) hn hSize2.le hτ hδAbs hSmall hLarge)
    exact ⟨E,hE,by linarith only [hMass,hProb,Real.exp_nonneg (-(n:ℝ)/320)],hGood⟩

end
end NeuralGeneralization.Agnostic
