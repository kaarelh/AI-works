import NeuralGeneralization.AgnosticUniformSquareLoss
import NeuralGeneralization.AgnosticReluCapacity
import NeuralGeneralization.AgnosticStrongRelu

/-! Uniform statistical certificates for the paper's dyadic ReLU energy
classes. The class at each radius includes every positive width. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set SquaredSampling
open ConcreteModel BatchTwoContinuous
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 2800000

def reluDepthPower (r : ℕ) : ℝ := (r+2:ℝ)/2
def reluUnitAmplitude (d r : ℕ) : ℝ := Real.sqrt (((d:ℝ)+1)/d)/(r+2:ℝ)^(reluDepthPower r)
def reluUnitCapacity (d r : ℕ) : ℝ := 2^(r+1)*reluUnitAmplitude d r

def reluShellConfidence (n J : ℕ) (δ : ℝ) : ℝ :=
  1+Real.log (4*((Nat.clog 2 (n+n):ℝ)+1)^2*((J:ℝ)+1)/δ)

def reluShellDeviation (d r n J : ℕ) (δ : ℝ) : ℝ :=
  2*squareLossDeviation n (reluUnitCapacity d r) ((1+reluUnitAmplitude d r)^2)
    (reluShellConfidence n J δ)

private def unitInput {d : ℕ} (x : RealInput d) : RealInput d := fun j => clip 1 (x j)

private theorem unitInput_bound {d : ℕ} (x : RealInput d) (j : Fin d) :
    |unitInput x j| ≤ 1 := by
  exact abs_le.mpr ⟨le_max_left _ _,max_le (by norm_num) (min_le_left _ _)⟩

private theorem unitInput_eq {d : ℕ} (x : RealInput d) (hx : ∀ j, |x j| ≤ 1) :
    unitInput x = x := by
  funext j
  have hj := abs_le.mp (hx j)
  simp only [unitInput,clip,min_eq_right hj.2,max_eq_right hj.1]

private theorem continuous_unitInput (d : ℕ) : Continuous (unitInput (d := d)) :=
  continuous_pi fun j => continuous_const.max (continuous_const.min (continuous_apply j))

private theorem relu_capacity_pos {d r : ℕ} (hd : 0 < d) : 0 < reluUnitCapacity d r := by
  have hdR : 0 < (d:ℝ) := Nat.cast_pos.mpr hd
  unfold reluUnitCapacity reluUnitAmplitude
  positivity

private theorem relu_capacity_bound {d r : ℕ} :
    reluUnitAmplitude d r ≤ reluUnitCapacity d r := by
  unfold reluUnitCapacity
  simpa only [one_mul] using mul_le_mul_of_nonneg_right
    (one_le_pow₀ (by norm_num : (1:ℝ) ≤ 2)) (show 0 ≤ reluUnitAmplitude d r by
      unfold reluUnitAmplitude
      positivity)

private theorem relu_shellDeviation_scale {n : ℕ} {κ v u t : ℝ} (ht : 0 ≤ t) :
    squareLossDeviation n (κ*t) (((1+v)*t)^2) u =
      t*squareLossDeviation n κ ((1+v)^2) u := by
  unfold squareLossDeviation squareLossComplexityRadius
  have he : 2*((1+v)*t)^2*Real.log 2/(n:ℝ) = t^2*(2*(1+v)^2*Real.log 2/(n:ℝ)) := by ring
  rw [he,Real.sqrt_mul (sq_nonneg t),Real.sqrt_sq ht,Real.sqrt_sq_eq_abs,Real.sqrt_sq_eq_abs,abs_mul,abs_of_nonneg ht]
  ring

private theorem relu_shellConfidence_tail {n J : ℕ} {δ : ℝ} (hδ : 0 < δ) (hδ1 : δ ≤ 1) :
    1 ≤ reluShellConfidence n J δ ∧
    2*((Nat.clog 2 (n+n):ℝ)+1)^2*Real.exp (-reluShellConfidence n J δ) ≤ δ/(2*((J:ℝ)+1)) := by
  let P := 4*((Nat.clog 2 (n+n):ℝ)+1)^2*((J:ℝ)+1)
  have hJ : 1 ≤ (J:ℝ)+1 := by linarith only [Nat.cast_nonneg (α := ℝ) J]
  have hj : 1 ≤ ((Nat.clog 2 (n+n):ℝ)+1)^2 := by
    nlinarith only [Nat.cast_nonneg (α := ℝ) (Nat.clog 2 (n+n)),sq_nonneg (Nat.clog 2 (n+n):ℝ)]
  have hP : 4 ≤ P := by
    unfold P
    nlinarith only [mul_le_mul hj hJ (by norm_num : 0 ≤ (1:ℝ)) (sq_nonneg ((Nat.clog 2 (n+n):ℝ)+1))]
  have hRatio : 1 ≤ P/δ := (le_div_iff₀ hδ).2 (by linarith only [hP,hδ1])
  change 1 ≤ 1+Real.log (P/δ) ∧ _
  refine ⟨by linarith only [Real.log_nonneg hRatio],?_⟩
  change 2*((Nat.clog 2 (n+n):ℝ)+1)^2*Real.exp (-(1+Real.log (P/δ))) ≤ _
  have hexp : Real.exp (-(1+Real.log (P/δ))) ≤ δ/P := by
    calc
      _ ≤ Real.exp (-Real.log (P/δ)) := Real.exp_le_exp.mpr (by linarith)
      _ = _ := by
        rw [Real.exp_neg,Real.exp_log (zero_lt_one.trans_le hRatio),inv_div]
  apply (mul_le_mul_of_nonneg_left hexp (by positivity)).trans_eq
  unfold P
  have hpos : 0 < (Nat.clog 2 (n+n):ℝ)+1 := by positivity
  have hpos' : 0 < (J:ℝ)+1 := by positivity
  field_simp
  ring

/-- At a single fixed energy radius, a measurable exceptional set
suffices for all positive-width ReLU networks in that class. -/
theorem relu_uniform_energy_shell {d r n J : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    {δ K : ℝ} (hδ : 0 < δ) (hδ1 : δ ≤ 1) (hK : 1 ≤ K) :
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ/(2*((J:ℝ)+1)) ∧
      ∀ S ∉ E, (∀ i j, |(S i).1 j| ≤ 1) → ∀ {N : ℕ} (_hN : 0 < N) (w : Weights d N r),
        weightedSquaredNorm w ≤ K →
        let R := risk D (output BatchTwoActivation.relu w)
        let F := empiricalRisk S (output BatchTwoActivation.relu w)
        let A := reluShellDeviation d r n J δ
        let p := reluDepthPower r
        R ≤ F+Real.sqrt F*A*K^p+A^2*K^(2*p) := by
  classical
  let W := {p : (Σ N : ℕ, Weights d N r) // 0 < p.1 ∧ weightedSquaredNorm p.2 ≤ K}
  let f (w : W) (x : RealInput d) := output BatchTwoActivation.relu w.1.2 (unitInput x)
  let p := reluDepthPower r
  let v := reluUnitAmplitude d r
  let κ := reluUnitCapacity d r
  let t := K^p
  let B := v*t
  let b := ((1+v)*t)^2
  let u := reluShellConfidence n J δ
  let A := reluShellDeviation d r n J δ
  let c := squareLossDeviation n (κ*t) b u
  have hK0 : 0 < K := zero_lt_one.trans_le hK
  have hK' : K ≥ 0 := hK0.le
  have hdR : 0 < (d:ℝ) := Nat.cast_pos.mpr hd
  have hv : 0 < v := by unfold v reluUnitAmplitude; positivity
  have hp : 0 ≤ p := by unfold p reluDepthPower; positivity
  have ht : 1 ≤ t := Real.one_le_rpow hK hp
  have ht0 : 0 < t := zero_lt_one.trans_le ht
  have hB : 0 < B := mul_pos hv ht0
  have hb : 0 < b := by unfold b; positivity
  have hφ : Continuous BatchTwoActivation.relu := continuous_const.max continuous_id
  have hOut (w : W) (x : RealInput d) (hx : ∀ j, |x j| ≤ 1) :
      |output BatchTwoActivation.relu w.1.2 x| ≤ B := by
    have ha := deep_relu_energy_amplitude hd w.2.1 w.1.2 hK0 w.2.2 x hx
    unfold B v reluUnitAmplitude t p
    rw [Real.div_rpow hK' (by positivity)] at ha
    simpa only [reluDepthPower,div_mul_eq_mul_div,mul_div_assoc,mul_comm K] using ha
  have hAmp (w : W) (x : RealInput d) : |f w x| ≤ B := hOut w _ (unitInput_bound x)
  have hRad (m : ℕ) (hm : 0 < m) (x : Fin m → RealInput d) : absoluteRad f x ≤ κ*t/Real.sqrt m := by
    have h := deep_relu_energy_rademacher (r := r) hd hm hK0
      (fun i => unitInput (x i)) (fun i => unitInput_bound (x i))
    change absoluteRad f x ≤ _ at h
    convert h using 1
    unfold κ reluUnitCapacity reluUnitAmplitude t p
    rw [Real.div_rpow hK' (by positivity)]
    simp only [reluDepthPower]
    ring
  have hLoss (w : W) : ∀ᵐ z ∂D, (f w z.1-z.2)^2 ≤ b := by
    filter_upwards [hD] with z hz
    have h1 : |f w z.1-z.2| ≤ v*t+1 := (abs_sub _ _).trans (add_le_add (hAmp w z.1) hz.2)
    have h2 : |f w z.1-z.2| ≤ (1+v)*t := h1.trans (by nlinarith only [ht])
    unfold b
    simpa only [sq_abs] using pow_le_pow_left₀ (abs_nonneg _) h2 2
  have hF (S : Fin n → RealInput d × ℝ) : Continuous fun w : W => empiricalRisk S (f w) := by
    apply Continuous.div_const
    apply continuous_finsetSum
    intro i _
    suffices hc : Continuous (fun w : (Σ N : ℕ, Weights d N r) =>
        output BatchTwoActivation.relu w.2 (unitInput (S i).1)) from
      ((hc.comp continuous_subtype_val).sub continuous_const).pow 2
    exact continuous_sigma_iff.mpr fun N => continuous_output_weights hφ _
  have hR (w : W) : risk D (f w) = risk D (output BatchTwoActivation.relu w.1.2) := by
    apply integral_congr_ae
    filter_upwards [hD] with z hz
    simp only [f,unitInput_eq _ hz.1]
  have hRC : Continuous fun w : W => risk D (f w) := by
    rw [show (fun w : W => risk D (f w)) =
      (fun w : W => risk D (output BatchTwoActivation.relu w.1.2)) from funext hR]
    let C (N : ℕ) (w : Weights d N r) := if 0 < N then risk D (output BatchTwoActivation.relu w) else 0
    have hC : Continuous fun w : (Σ N : ℕ, Weights d N r) => C w.1 w.2 := by
      apply continuous_sigma_iff.mpr
      intro N
      by_cases hN : 0 < N
      · simpa only [C,if_pos hN] using relu_risk_continuous (r := r) hd hN D hD
      · simpa only [C,if_neg hN] using (continuous_const : Continuous (fun _ : Weights d N r => (0:ℝ)))
    have he : (fun w : W => risk D (output BatchTwoActivation.relu w.1.2)) =
      (fun w : W => C w.1.1 w.1.2) := funext fun w => (if_pos w.2.1).symm
    rw [he]
    exact hC.comp continuous_subtype_val
  have hBκ : B ≤ κ*t := mul_le_mul_of_nonneg_right relu_capacity_bound ht0.le
  have hBb : B ≤ Real.sqrt b := by
    unfold b
    rw [Real.sqrt_sq (by positivity)]
    unfold B
    nlinarith only [ht]
  obtain ⟨hu,huTail⟩ := relu_shellConfidence_tail (n := n) (J := J) hδ hδ1
  letI : SecondCountableTopology W := TopologicalSpace.Subtype.secondCountableTopology
    {w : (Σ N : ℕ, Weights d N r) | 0 < w.1 ∧ weightedSquaredNorm w.2 ≤ K}
  have hStat := iid_uniform_square_loss_deviation_separable D f
    (fun w => ((continuous_output_input hφ w.1.2).comp (continuous_unitInput d)).measurable)
    hn hB hBκ hb hBb hu hAmp (fun m hm _ x => hRad m hm x) hLoss hF hRC
  let E : Set (Fin n → RealInput d × ℝ) := {S | ∃ w : W,
    empiricalRisk S (f w)+c*Real.sqrt (empiricalRisk S (f w))+2*c^2 < risk D (f w)}
  change MeasurableSet E ∧ _ at hStat
  refine ⟨E,hStat.1,hStat.2.trans huTail,?_⟩
  intro S hS hx N hN w hw
  let a : W := ⟨⟨N,w⟩,hN,hw⟩
  let F := empiricalRisk S (output BatchTwoActivation.relu w)
  let R := risk D (output BatchTwoActivation.relu w)
  have hF' : empiricalRisk S (f a) = F := by
    simp only [empiricalRisk,f,unitInput_eq _ (hx _),a,F]
  have hRisk : R ≤ F+c*Real.sqrt F+2*c^2 := by
    by_contra! h
    apply hS
    exact ⟨a,by rwa [hR,hF']⟩
  have hc : 0 ≤ c := by
    unfold c squareLossDeviation squareLossComplexityRadius
    positivity [relu_capacity_pos (r := r) hd]
  have he : A*t = 2*c := by
    unfold A reluShellDeviation c b
    rw [relu_shellDeviation_scale ht0.le]
    unfold u κ v
    ring
  have hSq : A^2*K^(2*p) = (A*t)^2 := by
    unfold t
    rw [mul_pow,← Real.rpow_mul_natCast hK']
    congr 2
    norm_num
    ring
  change R ≤ F+Real.sqrt F*A*t+A^2*K^(2*p)
  rw [hSq,mul_assoc,he]
  nlinarith only [hRisk,mul_nonneg hc (Real.sqrt_nonneg F),sq_nonneg c]

theorem reluShellDeviation_nonneg {d r n J : ℕ} (hd : 0 < d) {δ : ℝ} : 0 ≤ reluShellDeviation d r n J δ := by
  unfold reluShellDeviation squareLossDeviation squareLossComplexityRadius
  positivity [relu_capacity_pos (r := r) hd]

/-- Every dyadic shell through J obeys the relative risk inequality on
one measurable event of probability at least one minus half of δ. -/
theorem relu_uniform_dyadic_shells {d r n J : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    {δ : ℝ} (hδ : 0 < δ) (hδ1 : δ ≤ 1) :
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ/2 ∧
      ∀ S ∉ E, (∀ i j, |(S i).1 j| ≤ 1) → ∀ (j : ℕ), j ≤ J →
        ∀ {N : ℕ} (_hN : 0 < N) (w : Weights d N r), weightedSquaredNorm w ≤ (2:ℝ)^j →
        let R := risk D (output BatchTwoActivation.relu w)
        let F := empiricalRisk S (output BatchTwoActivation.relu w)
        let A := reluShellDeviation d r n J δ
        let p := reluDepthPower r
        R ≤ F+Real.sqrt F*A*((2:ℝ)^j)^p + A^2*((2:ℝ)^j)^(2*p) := by
  classical
  have hK (j : Fin (J+1)) : 1 ≤ (2:ℝ)^(j:ℕ) := one_le_pow₀ (by norm_num)
  choose E hM hμ hShell using fun j : Fin (J+1) =>
    relu_uniform_energy_shell (r := r) (J := J) hd hn D hD hδ hδ1 (hK j)
  refine ⟨⋃ j, E j, MeasurableSet.iUnion hM, ?_, ?_⟩
  · calc
      _ ≤ ∑ j, (iid D n).real (E j) := measureReal_iUnion_fintype_le E
      _ ≤ ∑ _j : Fin (J+1), δ/(2*((J:ℝ)+1)) := Finset.sum_le_sum (fun j _ => hμ j)
      _ = _ := by
        simp only [Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul,Nat.cast_add,Nat.cast_one]
        have hJ : 0 < (J:ℝ)+1 := by positivity
        field_simp
  · intro S hS hx j hj N hN w hw
    let k : Fin (J+1) := ⟨j, by omega⟩
    exact hShell k S (fun h => hS (mem_iUnion.mpr ⟨k,h⟩)) hx hN w hw


end
end NeuralGeneralization.Agnostic
