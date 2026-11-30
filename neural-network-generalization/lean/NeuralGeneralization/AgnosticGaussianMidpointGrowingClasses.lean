import NeuralGeneralization.AgnosticGaussianMidpointGrowth

/-! Literal growing width and coefficient classes in the Gaussian
arbitrary-input-law comparator corollary. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set Filter BatchTwoContinuous ConcreteModel
open scoped NNReal

noncomputable section
set_option maxHeartbeats 5500000
set_option backward.isDefEq.respectTransparency false

def gaussianMidpointCoefficientClass (d n : ℕ) (u v : ℝ) : Set (GaussianShallowComparator d) :=
  {g | ((g.1+1:ℕ):ℝ) ≤ (n:ℝ)^u ∧ boundedWeights ((n:ℝ)^v) g.2}

def gaussianMidpointGrowthResourceConstant (d : ℕ) (η P J : ℝ) : ℝ :=
  1+P^2+J+((d:ℝ)+1)*(2+η+Real.log (P+1))

def gaussianMidpointGrowingTemperature (d n : ℕ) (K s δ η : ℝ) : ℝ :=
  256*gaussianMidpointLogConstant d K s*(Real.log (Real.exp 1*(n:ℝ)/δ))^5*(n:ℝ)^(-(1/2+η))

def gaussianMidpointGrowingError (d n : ℕ) (a : ℝ≥0) (K s δ η C : ℝ) : ℝ :=
  (256*gaussianMidpointLogConstant d K s*C*gaussianMidpointFirstConstant a K*
      (Real.log (Real.exp 1*(n:ℝ)/δ))^6+gaussianMidpointSecondConstant s/256)*
    (n:ℝ)^(η-1/2)+gaussianMidpointTailConstant a K s/(n:ℝ)^10

private theorem gaussian_midpoint_growth_resource_constant_pos (d : ℕ) {η P J : ℝ}
    (hη : 0 ≤ η) (hP : 0 ≤ P) (hJ : 0 ≤ J) :
    0 < gaussianMidpointGrowthResourceConstant d η P J := by
  unfold gaussianMidpointGrowthResourceConstant
  have hLog := Real.log_nonneg (show 1 ≤ P+1 by linarith only [hP])
  positivity

/-- Width at most (n^u) and coefficient cap (n^v) compete at the
paper's rate with exponent (u+v-1/2). -/
theorem shallow_gaussian_midpoint_growing_coefficients {d : ℕ} (hd : 0 < d)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1)
    {φ : ℝ → ℝ} (hφm : Monotone φ) {a : ℝ≥0} (hφ : LipschitzWith a φ) {K : ℝ}
    (hK : 0 < K) (hB : ∀ s, |φ s| ≤ K) {δ s : ℝ} (hδ : 0 < δ) (hδ₁ : δ < 1/2) (hs : 0 < s)
    (hTail : ∀ t ≥ 0, D.real {z | t < |z.2|} ≤ 2*Real.exp (-t^2/(2*s^2)))
    {u v : ℝ} (hu : 0 ≤ u) (hv : 0 ≤ v) (huv : u+v < 1/2) :
    let C := gaussianMidpointGrowthResourceConstant d (u+v) 1 ((d:ℝ)*((d:ℝ)+1))
    ∀ᶠ n : ℕ in atTop, GaussianMidpointClassOracle D φ (gaussianMidpointCoefficientClass d n u v) n δ
      (gaussianMidpointGrowingTemperature d n K s δ (u+v)) (gaussianMidpointGrowingError d n a K s δ (u+v) C) := by
  intro C
  let J := (d:ℝ)*((d:ℝ)+1)
  have hη := add_nonneg hu hv
  have hC : 0 < C := gaussian_midpoint_growth_resource_constant_pos d hη zero_le_one (by positivity)
  have hCore := shallow_gaussian_midpoint_growing_resources hd D hD hφm hφ hK hB hδ hδ₁ hs hTail hη huv hC
  filter_upwards [eventually_ge_atTop (1:ℕ),hCore] with n hn h
  have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn
  have hnR : 0 < (n:ℝ) := zero_lt_one.trans_le hn₁
  let G := gaussianMidpointCoefficientClass d n u v
  have hZero : ((0+1:ℕ):ℝ) ≤ (n:ℝ)^u := by simpa only [zero_add,Nat.cast_one] using Real.one_le_rpow hn₁ hu
  have hG : G.Nonempty := ⟨⟨0,0⟩,⟨hZero,fun _ => by
    change |(0:ℝ)| ≤ (n:ℝ)^v
    simpa only [abs_zero] using Real.rpow_nonneg hnR.le v⟩⟩
  apply h G hG
  intro w hw
  obtain ⟨hm,hw⟩ := hw
  obtain ⟨hV,hJ,_⟩ := gaussian_midpoint_coefficient_resource (show 0 < n from hn) w.2 hw
  apply gaussian_midpoint_resource_growth_bound (show 0 < n from hn) hδ
    (by linarith only [hδ₁]) hη zero_le_one (show 0 ≤ J by positivity) w.2
  · apply hV.trans
    rw [one_mul,Real.rpow_add hnR]
    exact mul_le_mul_of_nonneg_right hm (by positivity)
  · apply hJ.trans
    rw [← Real.rpow_mul_natCast hnR.le]
    push_cast
    exact mul_le_mul_of_nonneg_left (Real.rpow_le_rpow_of_exponent_le hn₁ (by linarith only [hu])) (by positivity)

abbrev GaussianAffineReluComparator (d : ℕ) := Σ k : ℕ, AffineReluTeacher d (k+1) 0

def gaussianMidpointReluCoefficientClass (d n : ℕ) (u v : ℝ) : Set (GaussianAffineReluComparator d) :=
  {g | ((g.1+1:ℕ):ℝ) ≤ (n:ℝ)^u ∧
    boundedWeights ((n:ℝ)^v) g.2.weights ∧ |g.2.readoutBias| ≤ (n:ℝ)^v}

def gaussianMidpointHardtanhTeacher {d : ℕ} (B : ℝ) (g : GaussianAffineReluComparator d) :
    GaussianShallowComparator d :=
  ⟨g.1+1,g.2.hardtanhComparison (((d:ℝ)+1)*B)⟩

/-- The same event competes with the literal shallow affine ReLU class,
at rate exponent (u+2v-1/2), using the Gaussian hardtanh learner. -/
theorem shallow_gaussian_hardtanh_growing_relu {d : ℕ} (hd : 0 < d)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, inCube z.1)
    {δ s : ℝ} (hδ : 0 < δ) (hδ₁ : δ < 1/2) (hs : 0 < s)
    (hTail : ∀ t ≥ 0, D.real {z | t < |z.2|} ≤ 2*Real.exp (-t^2/(2*s^2)))
    {u v : ℝ} (hu : 0 ≤ u) (hv : 0 ≤ v) (huv : u+2*v < 1/2) :
    let η := u+2*v
    let C := gaussianMidpointGrowthResourceConstant d η ((d:ℝ)+2) (9*(d:ℝ))
    ∀ᶠ n : ℕ in atTop,
      let l := gaussianMidpointGrowingTemperature d n 1 s δ η
      let e := gaussianMidpointGrowingError d n 1 1 s δ η C
      let G := gaussianMidpointReluCoefficientClass d n u v
      let R := sInf ((fun g : GaussianAffineReluComparator d => risk D g.2.output) '' G)
      ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
        ∀ S ∉ E, ∀ {N : ℕ}, n ≤ N → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
          let f := output (d := d) (N := N) (r := 0) (clip 1)
          let π := gibbs (smallPrior d N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*l*ν/N)
          risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
            (∫ w,risk D (f w) ∂π) ≤ R+e := by
  intro η C
  let P := (d:ℝ)+2
  let J := 9*(d:ℝ)
  have hη : 0 ≤ η := by unfold η; positivity
  have hP : 0 ≤ P := by unfold P; positivity
  have hJ : 0 ≤ J := by unfold J; positivity
  have hC : 0 < C := gaussian_midpoint_growth_resource_constant_pos d hη hP hJ
  have hCore := shallow_gaussian_midpoint_growing_resources hd D hD hardtanh_monotone hardtanh_lipschitz
    (by norm_num : (0:ℝ)<1) hardtanh_abs_le hδ hδ₁ hs hTail hη huv hC
  filter_upwards [eventually_ge_atTop (1:ℕ),hCore] with n hn h
  intro l e G R
  let B := (n:ℝ)^v
  let comp : GaussianAffineReluComparator d → GaussianShallowComparator d := gaussianMidpointHardtanhTeacher B
  let T := comp '' G
  have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn
  have hnR : 0 < (n:ℝ) := zero_lt_one.trans_le hn₁
  have hB : 1 ≤ B := Real.one_le_rpow hn₁ hv
  have hG : G.Nonempty := ⟨⟨0,⟨0,0,0⟩⟩,by
    have hz : ((0+1:ℕ):ℝ) ≤ (n:ℝ)^u := by simpa only [zero_add,Nat.cast_one] using Real.one_le_rpow hn₁ hu
    refine ⟨hz,fun _ => ?_,?_⟩
    · exact (by norm_num : |(0:ℝ)| ≤ 1).trans hB
    · exact (by norm_num : |(0:ℝ)| ≤ 1).trans hB⟩
  have hResource : ∀ w ∈ T, gaussianMidpointResource n w.2 ≤
      C*(n:ℝ)^(2*η)*Real.log (Real.exp 1*(n:ℝ)/δ) := by
    rintro w ⟨g,⟨hm,hW,hb⟩,rfl⟩
    obtain ⟨_,hV,hIn⟩ := g.2.hardtanh_comparison hB hW hb
    have hM : (((g.1+1:ℕ):ℝ)*B^2) ≤ (n:ℝ)^η := by
      have hl : B^2 = (n:ℝ)^(2*v) := by
        unfold B
        rw [← Real.rpow_mul_natCast hnR.le]
        push_cast
        rw [mul_comm]
      rw [hl,show η = u+2*v from rfl,Real.rpow_add hnR]
      exact mul_le_mul_of_nonneg_right hm (by positivity)
    have hB' : B ≤ (n:ℝ)^η := Real.rpow_le_rpow_of_exponent_le hn₁ (by unfold η; linarith only [hu,hv])
    apply gaussian_midpoint_resource_growth_bound (show 0 < n from hn) hδ (by linarith only [hδ₁]) hη hP hJ
    · apply hV.trans
      change (((d:ℝ)+1)*((g.1+1:ℕ):ℝ)*B^2+B) ≤ P*(n:ℝ)^η
      rw [mul_assoc]
      apply (add_le_add (mul_le_mul_of_nonneg_left hM (by positivity)) hB').trans_eq
      unfold P
      ring
    · exact hIn.trans (le_mul_of_one_le_right hJ (Real.one_le_rpow hn₁ (by positivity)))
  obtain ⟨E,hE,hPr,hGood⟩ := h T (hG.image comp) hResource
  refine ⟨E,hE,hPr,?_⟩
  intro S hS N hnN ν hν hν₁ f π
  obtain ⟨hMean,hRisk⟩ := hGood S hS hnN hν hν₁
  have hEq (g : GaussianAffineReluComparator d) (hg : g ∈ G) :
      risk D (output (clip 1) (comp g).2) = risk D g.2.output := by
    have hImpl := (g.2.hardtanh_comparison hB hg.2.1 hg.2.2).1
    unfold risk
    apply integral_congr_ae
    filter_upwards [hD] with z hz
    simp only [comp,gaussianMidpointHardtanhTeacher,hImpl z.1 hz]
  have hImage : ((fun w : GaussianShallowComparator d => risk D (output (clip 1) w.2)) '' T) =
      ((fun g : GaussianAffineReluComparator d => risk D g.2.output) '' G) := by
    ext x
    constructor
    · rintro ⟨w,⟨g,hg,rfl⟩,rfl⟩
      exact ⟨g,hg,(hEq g hg).symm⟩
    · rintro ⟨g,hg,rfl⟩
      exact ⟨comp g,⟨g,hg,rfl⟩,hEq g hg⟩
  refine ⟨hMean,?_⟩
  change (∫ w,risk D (f w) ∂π) ≤ sInf ((fun w : GaussianShallowComparator d =>
    risk D (output (clip 1) w.2)) '' T)+e at hRisk
  rw [hImage] at hRisk
  exact hRisk

end
end NeuralGeneralization.Agnostic
