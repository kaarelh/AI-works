import NeuralGeneralization.AgnosticRawMatchedNative

/-! The width-only matched Gaussian likelihood on Boolean, bounded-density,
and slab-regular inputs with a realizable regression function. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set ConcreteModel BatchTwoContinuous
open scoped NNReal ProbabilityTheory

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 5200000

theorem RawRealizableComparisonLaw.mono {d N H n : ℕ} {ν a θ B K K' : ℝ}
    {P : Measure (RawInputCube d)} {f₀ : RawInputCube d → ℝ}
    (h : RawRealizableComparisonLaw d N H n ν a θ B K P f₀) (hK : K ≤ K') :
    RawRealizableComparisonLaw d N H n ν a θ B K' P f₀ := by
  obtain ⟨ρ,hρ,hKL,hBudget,hE,hApp⟩ := h
  exact ⟨ρ,hρ,hKL,hBudget.trans hK,hE,hApp⟩

theorem shared_raw_boolean_matched_temperature_width {ν a θ B : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hB : 1 ≤ B)
    {σ₂ : ℝ≥0} (hσ : 0 < (σ₂:ℝ)) :
    ∃ A C C₀ c : ℝ, 0 < A ∧ 0 < C ∧ 0 < C₀ ∧ 0 < c ∧ ∃ n₀ : ℕ, 2 ≤ n₀ ∧
    ∀ {d m r H N n : ℕ}, n₀ ≤ n → 32*(r+2) ≤ H+1 →
      rawBooleanOracleWidth d m (r+1) n ≤ N →
      ∀ (P : Measure (RawInputCube d)) [IsProbabilityMeasure P],
      (∀ᵐ z ∂P, ∃ x : Cube d,z = booleanRawInput x) →
      ∀ (g : AffineReluTeacher d m r) {f₀ : RawInputCube d → ℝ},
        Measurable f₀ → (∀ x, |f₀ x| ≤ B) → (f₀ =ᵐ[P] fun x => g.output x.val) →
        let W := rawBooleanOracleWidth d m (r+1) n
        let K := 1+c*rawSlabOracleResource d 0 W (r+1) (H+1) (rawBooleanOraclePrecision n)
          1 1 (rawWidthAccuracy n) B
        RawRealizableMatchedBound d N H n ν a θ A C C₀ σ₂ B (max K (1+B^2)) P f₀ := by
  obtain ⟨A,C,C₀,hA,hC,hC₀,hOracle⟩ := shared_raw_matched_from_comparison (a := a) hν hθ hθ₁ hσ
  obtain ⟨c,hc,n₀,hn₀,hLaw⟩ := shared_raw_boolean_realizable_law hν ha hθ hθ₁ hB
  refine ⟨A,C,C₀,c,hA,hC,hC₀,hc,n₀,hn₀,?_⟩
  intro d m r H N n hn hH hW P _ hBool g f₀ hf₀ hF hEq W K
  let κ := rawGaussianNoise (RawInputCube d) σ₂
  let Q := P ⊗ₘ κ
  have hQ : Q.map Prod.fst = P := Measure.fst_compProd P κ
  have hB' : ∀ᵐ z ∂Q, ∃ x : Cube d,z.1 = booleanRawInput x := by
    rw [← hQ] at hBool
    exact ae_of_ae_map measurable_fst.aemeasurable hBool
  have hEq' : f₀ =ᵐ[Q.map Prod.fst] fun x => g.output x.val := hQ.symm ▸ hEq
  obtain ⟨hN,_,hρ⟩ := hLaw hn hH hW Q hB' g hf₀ hF hEq'
  rw [hQ] at hρ
  exact hOracle hN ((by decide : (0:ℕ) < 2).trans_le (hn₀.trans hn)) P
    hf₀ hF (le_max_right _ _) (hρ.mono (le_max_left _ _))

theorem shared_raw_density_matched_temperature_width {ν a θ B : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hB : 1 ≤ B)
    {σ₂ : ℝ≥0} (hσ : 0 < (σ₂:ℝ)) :
    ∃ A C C₀ c : ℝ, 0 < A ∧ 0 < C ∧ 0 < C₀ ∧ 0 < c ∧ ∃ n₀ : ℕ, 2 ≤ n₀ ∧
    ∀ {d m r H N n : ℕ}, 0 < d → n₀ ≤ n → ∀ {KX : ℝ},
      let ζ := rawWidthAccuracy n
      let J := rawDensityGridExponent d m (r+1) KX ζ
      let W := rawBooleanOracleWidth (d*J) m (r+1) n
      2*J+32*(r+2)+3 ≤ H+1 → W ≤ N →
      ∀ (P : Measure (RawInputCube d)) [IsProbabilityMeasure P],
      RawDensityAtMost P KX →
      ∀ (g : AffineReluTeacher d m r) {f₀ : RawInputCube d → ℝ},
      Measurable f₀ → (∀ x, |f₀ x| ≤ B) → (f₀ =ᵐ[P] fun x => g.output x.val) →
        let K := 1+c*rawSlabOracleResource d J W (r+1) (H+1) (rawBooleanOraclePrecision n) KX 1 ζ B
        RawRealizableMatchedBound d N H n ν a θ A C C₀ σ₂ B (max K (1+B^2)) P f₀ := by
  obtain ⟨A,C,C₀,hA,hC,hC₀,hOracle⟩ := shared_raw_matched_from_comparison (a := a) hν hθ hθ₁ hσ
  obtain ⟨c,hc,n₀,hn₀,hLaw⟩ := shared_raw_grid_realizable_law hν ha hθ hθ₁ hB
  refine ⟨A,C,C₀,c,hA,hC,hC₀,hc,n₀,hn₀,?_⟩
  intro d m r H N n hd hn KX ζ J W hH hW P _ hDensity g f₀ hf₀ hF hEq K
  let κ := rawGaussianNoise (RawInputCube d) σ₂
  let Q := P ⊗ₘ κ
  have hQ : Q.map Prod.fst = P := Measure.fst_compProd P κ
  letI : IsProbabilityMeasure (Q.map Prod.fst) := Measure.isProbabilityMeasure_map measurable_fst.aemeasurable
  have hKX : 1 ≤ KX := hDensity.one_le
  have hDen : RawDensityAtMost (Q.map Prod.fst) KX := hQ.symm ▸ hDensity
  obtain ⟨hζ,hζ₁⟩ := rawWidthAccuracy_properties n
  obtain ⟨hJ,hBQ⟩ := rawDensityGridExponent_bounds m (r+1) hd hKX hζ hζ₁
  obtain ⟨_,hρ,_,_⟩ := rawSlabGridStripRadius_bounds (J := J) hd hKX zero_lt_one le_rfl hζ hζ₁
  have hBad := raw_grid_bad_preimage_mass (J := J) Q hd hKX zero_lt_one le_rfl hζ hζ₁
    (fun i y u hu => by simpa only [Real.rpow_one] using hDen.coordinate i y u hu)
  let g₀ := g.scaleReadout B⁻¹
  have hRound := (g₀.density_rounding_l2 J (0 : RealInput d) (Q.map Prod.fst) hDen).trans hBQ
  have hEq' : f₀ =ᵐ[Q.map Prod.fst] fun x => g.output x.val := hQ.symm ▸ hEq
  obtain ⟨hN,_,hL⟩ := hLaw hn hd hJ hH hW Q hKX zero_lt_one hρ hBad g
    (hRound.trans (by linarith only [hζ])) hf₀ hF hEq'
  rw [hQ] at hL
  exact hOracle hN ((by decide : (0:ℕ) < 2).trans_le (hn₀.trans hn)) P
    hf₀ hF (le_max_right _ _) (hL.mono (le_max_left _ _))

theorem shared_raw_slab_matched_temperature_width {ν a θ B : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hB : 1 ≤ B)
    {σ₂ : ℝ≥0} (hσ : 0 < (σ₂:ℝ)) :
    ∃ A C C₀ c : ℝ, 0 < A ∧ 0 < C ∧ 0 < C₀ ∧ 0 < c ∧ ∃ n₀ : ℕ, 2 ≤ n₀ ∧
    ∀ {d m r H N n : ℕ}, 0 < d → n₀ ≤ n → ∀ {KX α : ℝ}, 1 ≤ KX → 0 < α → α ≤ 1 →
      let ζ := rawWidthAccuracy n
      let J := rawSlabGridExponent d m (r+1) KX α ζ
      let W := rawBooleanOracleWidth (d*J) m (r+1) n
      2*J+32*(r+2)+3 ≤ H+1 → W ≤ N →
      ∀ (P : Measure (RawInputCube d)) [IsProbabilityMeasure P],
      RawSlabRegular P KX α →
      ∀ (g : AffineReluTeacher d m r) {f₀ : RawInputCube d → ℝ},
      Measurable f₀ → (∀ x, |f₀ x| ≤ B) → (f₀ =ᵐ[P] fun x => g.output x.val) →
        let K := 1+c*rawSlabOracleResource d J W (r+1) (H+1) (rawBooleanOraclePrecision n) KX α ζ B
        RawRealizableMatchedBound d N H n ν a θ A C C₀ σ₂ B (max K (1+B^2)) P f₀ := by
  obtain ⟨A,C,C₀,hA,hC,hC₀,hOracle⟩ := shared_raw_matched_from_comparison (a := a) hν hθ hθ₁ hσ
  obtain ⟨c,hc,n₀,hn₀,hLaw⟩ := shared_raw_grid_realizable_law hν ha hθ hθ₁ hB
  refine ⟨A,C,C₀,c,hA,hC,hC₀,hc,n₀,hn₀,?_⟩
  intro d m r H N n hd hn KX α hKX hα hα₁ ζ J W hH hW P _ hSlab g f₀ hf₀ hF hEq K
  let κ := rawGaussianNoise (RawInputCube d) σ₂
  let Q := P ⊗ₘ κ
  have hQ : Q.map Prod.fst = P := Measure.fst_compProd P κ
  letI : IsProbabilityMeasure (Q.map Prod.fst) := Measure.isProbabilityMeasure_map measurable_fst.aemeasurable
  have hS : RawSlabRegular (Q.map Prod.fst) KX α := hQ.symm ▸ hSlab
  obtain ⟨hζ,hζ₁⟩ := rawWidthAccuracy_properties n
  have hJ : 0 < J := raw_slab_grid_positive (zero_lt_one.trans_le hKX) hα hζ
  obtain ⟨_,hρ,_,_⟩ := rawSlabGridStripRadius_bounds (J := J) hd hKX hα hα₁ hζ hζ₁
  have hBad := raw_grid_bad_preimage_mass (J := J) Q hd hKX hα hα₁ hζ hζ₁ hS.coordinate
  let g₀ := g.scaleReadout B⁻¹
  have hRound := raw_slab_rounding_l2_for_compiler hd g₀ (Q.map Prod.fst) hKX hα hζ hζ₁ hS
  have hEq' : f₀ =ᵐ[Q.map Prod.fst] fun x => g.output x.val := hQ.symm ▸ hEq
  obtain ⟨hN,_,hL⟩ := hLaw hn hd hJ hH hW Q hKX hα hρ hBad g hRound hf₀ hF hEq'
  rw [hQ] at hL
  exact hOracle hN ((by decide : (0:ℕ) < 2).trans_le (hn₀.trans hn)) P
    hf₀ hF (le_max_right _ _) (hL.mono (le_max_left _ _))

end
end NeuralGeneralization.Agnostic
