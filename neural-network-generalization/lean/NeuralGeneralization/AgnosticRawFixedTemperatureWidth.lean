import NeuralGeneralization.AgnosticRawFixedTemperatureRealizable

/-! Coefficient-free fixed-temperature learning of the conditional mean
on Boolean, bounded-density, and slab-regular inputs. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set ConcreteModel BatchTwoContinuous
open scoped ProbabilityTheory

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 5200000

theorem shared_raw_boolean_fixed_temperature_width {ν a θ B : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hB : 1 ≤ B) :
    ∃ C c : ℝ, 0 < C ∧ 0 < c ∧ ∃ n₀ : ℕ, 2 ≤ n₀ ∧
    ∀ {d m r H N n : ℕ}, n₀ ≤ n → 32*(r+2) ≤ H+1 →
      rawBooleanOracleWidth d m (r+1) n ≤ N →
      ∀ (P : Measure (RawInputCube d)) [IsProbabilityMeasure P]
        (κ : Kernel (RawInputCube d) ℝ) [IsMarkovKernel κ],
      (∀ᵐ z ∂P, ∃ x : Cube d,z = booleanRawInput x) →
      ∀ {s T : ℝ}, 0 ≤ s → 8*s+1 ≤ T → (7*B)^2 ≤ T →
        RawConditionalSubGaussian P κ s → (∀ᵐ x ∂P, (∫ y : ℝ,y ∂κ x) = 0) →
        ∀ (g : AffineReluTeacher d m r) {f₀ : RawInputCube d → ℝ},
        Measurable f₀ → (∀ x, |f₀ x| ≤ B) → (f₀ =ᵐ[P] fun x => g.output x.val) →
        let W := rawBooleanOracleWidth d m (r+1) n
        let K := 1+c*rawSlabOracleResource d 0 W (r+1) (H+1) (rawBooleanOraclePrecision n)
          1 1 (rawWidthAccuracy n) B
        RawRealizableFixedTemperatureBound d N H n ν a θ T B K C P κ f₀ := by
  obtain ⟨C,hC,hOracle⟩ := shared_raw_realizable_from_comparison hθ hθ₁
  obtain ⟨c,hc,n₀,hn₀,hLaw⟩ := shared_raw_boolean_realizable_law hν ha hθ hθ₁ hB
  refine ⟨C,c,hC,hc,n₀,hn₀,?_⟩
  intro d m r H N n hn hH hW P _ κ _ hBool s T hs hT hTB hκ hCenter g f₀ hf₀ hF hEq W K
  let Q := P ⊗ₘ κ
  have hQ : Q.map Prod.fst = P := Measure.fst_compProd P κ
  have hB' : ∀ᵐ z ∂Q, ∃ x : Cube d,z.1 = booleanRawInput x := by
    rw [← hQ] at hBool
    exact ae_of_ae_map measurable_fst.aemeasurable hBool
  have hEq' : f₀ =ᵐ[Q.map Prod.fst] fun x => g.output x.val := hQ.symm ▸ hEq
  obtain ⟨hN,hK,hρ⟩ := hLaw hn hH hW Q hB' g hf₀ hF hEq'
  rw [hQ] at hρ
  exact hOracle hN ((by decide : (0:ℕ) < 2).trans_le (hn₀.trans hn))
    (zero_lt_one.trans hν) P κ hs hT hTB (zero_le_one.trans hB) hK hκ hCenter hf₀ hF hρ

theorem shared_raw_density_fixed_temperature_width {ν a θ B : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hB : 1 ≤ B) :
    ∃ C c : ℝ, 0 < C ∧ 0 < c ∧ ∃ n₀ : ℕ, 2 ≤ n₀ ∧
    ∀ {d m r H N n : ℕ}, 0 < d → n₀ ≤ n → ∀ {KX : ℝ},
      let ζ := rawWidthAccuracy n
      let J := rawDensityGridExponent d m (r+1) KX ζ
      let W := rawBooleanOracleWidth (d*J) m (r+1) n
      2*J+32*(r+2)+3 ≤ H+1 → W ≤ N →
      ∀ (P : Measure (RawInputCube d)) [IsProbabilityMeasure P]
        (κ : Kernel (RawInputCube d) ℝ) [IsMarkovKernel κ],
      RawDensityAtMost P KX →
      ∀ {s T : ℝ}, 0 ≤ s → 8*s+1 ≤ T → (7*B)^2 ≤ T →
        RawConditionalSubGaussian P κ s → (∀ᵐ x ∂P, (∫ y : ℝ,y ∂κ x) = 0) →
        ∀ (g : AffineReluTeacher d m r) {f₀ : RawInputCube d → ℝ},
        Measurable f₀ → (∀ x, |f₀ x| ≤ B) → (f₀ =ᵐ[P] fun x => g.output x.val) →
        let K := 1+c*rawSlabOracleResource d J W (r+1) (H+1) (rawBooleanOraclePrecision n) KX 1 ζ B
        RawRealizableFixedTemperatureBound d N H n ν a θ T B K C P κ f₀ := by
  obtain ⟨C,hC,hOracle⟩ := shared_raw_realizable_from_comparison hθ hθ₁
  obtain ⟨c,hc,n₀,hn₀,hLaw⟩ := shared_raw_grid_realizable_law hν ha hθ hθ₁ hB
  refine ⟨C,c,hC,hc,n₀,hn₀,?_⟩
  intro d m r H N n hd hn KX ζ J W hH hW P _ κ _ hDensity s T hs hT hTB hκ hCenter g f₀ hf₀ hF hEq K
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
  obtain ⟨hN,hK,hL⟩ := hLaw hn hd hJ hH hW Q hKX zero_lt_one hρ hBad g
    (hRound.trans (by linarith only [hζ])) hf₀ hF hEq'
  rw [hQ] at hL
  exact hOracle hN ((by decide : (0:ℕ) < 2).trans_le (hn₀.trans hn))
    (zero_lt_one.trans hν) P κ hs hT hTB (zero_le_one.trans hB) hK hκ hCenter hf₀ hF hL

theorem shared_raw_slab_fixed_temperature_width {ν a θ B : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hB : 1 ≤ B) :
    ∃ C c : ℝ, 0 < C ∧ 0 < c ∧ ∃ n₀ : ℕ, 2 ≤ n₀ ∧
    ∀ {d m r H N n : ℕ}, 0 < d → n₀ ≤ n → ∀ {KX α : ℝ}, 1 ≤ KX → 0 < α → α ≤ 1 →
      let ζ := rawWidthAccuracy n
      let J := rawSlabGridExponent d m (r+1) KX α ζ
      let W := rawBooleanOracleWidth (d*J) m (r+1) n
      2*J+32*(r+2)+3 ≤ H+1 → W ≤ N →
      ∀ (P : Measure (RawInputCube d)) [IsProbabilityMeasure P]
        (κ : Kernel (RawInputCube d) ℝ) [IsMarkovKernel κ],
      RawSlabRegular P KX α →
      ∀ {s T : ℝ}, 0 ≤ s → 8*s+1 ≤ T → (7*B)^2 ≤ T →
        RawConditionalSubGaussian P κ s → (∀ᵐ x ∂P, (∫ y : ℝ,y ∂κ x) = 0) →
        ∀ (g : AffineReluTeacher d m r) {f₀ : RawInputCube d → ℝ},
        Measurable f₀ → (∀ x, |f₀ x| ≤ B) → (f₀ =ᵐ[P] fun x => g.output x.val) →
        let K := 1+c*rawSlabOracleResource d J W (r+1) (H+1) (rawBooleanOraclePrecision n) KX α ζ B
        RawRealizableFixedTemperatureBound d N H n ν a θ T B K C P κ f₀ := by
  obtain ⟨C,hC,hOracle⟩ := shared_raw_realizable_from_comparison hθ hθ₁
  obtain ⟨c,hc,n₀,hn₀,hLaw⟩ := shared_raw_grid_realizable_law hν ha hθ hθ₁ hB
  refine ⟨C,c,hC,hc,n₀,hn₀,?_⟩
  intro d m r H N n hd hn KX α hKX hα hα₁ ζ J W hH hW P _ κ _ hSlab s T hs hT hTB hκ hCenter g f₀ hf₀ hF hEq K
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
  obtain ⟨hN,hK,hL⟩ := hLaw hn hd hJ hH hW Q hKX hα hρ hBad g hRound hf₀ hF hEq'
  rw [hQ] at hL
  exact hOracle hN ((by decide : (0:ℕ) < 2).trans_le (hn₀.trans hn))
    (zero_lt_one.trans hν) P κ hs hT hTB (zero_le_one.trans hB) hK hκ hCenter hf₀ hF hL

end
end NeuralGeneralization.Agnostic
