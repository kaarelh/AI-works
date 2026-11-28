import NeuralGeneralization.AgnosticStudentVarianceOracle
import NeuralGeneralization.AgnosticRawComparisonPopulation
import NeuralGeneralization.AgnosticRawBooleanWidthOracle

/-! The finite-variance learner compares to coefficient-free compiler
laws. The range used to construct the comparator costs only one
second-moment label tail. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set ConcreteModel BatchTwoContinuous
open scoped ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 9500000

def rawFiniteVarianceLabelRange (n : ℕ) : ℝ := (n:ℝ)^(1/24:ℝ)

theorem raw_finite_variance_range_le {n : ℕ} (hn : 0 < n) :
    1 ≤ rawFiniteVarianceLabelRange n ∧ rawFiniteVarianceLabelRange n ≤ (n:ℝ) := by
  have h : (1:ℝ) ≤ n := by exact_mod_cast hn
  refine ⟨Real.one_le_rpow h (by norm_num),?_⟩
  unfold rawFiniteVarianceLabelRange
  exact (Real.rpow_le_rpow_of_exponent_le h (by norm_num : (1/24:ℝ) ≤ 1)).trans_eq (Real.rpow_one _)

theorem raw_finite_variance_compiler_precision {n : ℕ} (hn : 0 < n) :
    Real.sqrt (8*(rawFiniteVarianceLabelRange n)^2*rawWidthAccuracy n) ≤ 3*rawStudentSieveTolerance n := by
  let M := rawFiniteVarianceLabelRange n
  let A := (n:ℝ)+2
  let B := (n:ℝ)+1
  have hM := raw_finite_variance_range_le hn
  have hM₀ : 0 ≤ M := zero_le_one.trans hM.1
  have hA : 0 < A := by unfold A; positivity
  have hB : 0 < B := by unfold B; positivity
  have hA₁ : 1 ≤ A := by unfold A; linarith only [Nat.cast_nonneg (α := ℝ) n]
  have hBA : B ≤ A := by unfold A B; linarith
  have hP : M*B^2 ≤ A^4 := by
    have hN : M ≤ A := hM.2.trans (le_add_of_nonneg_right (by norm_num))
    have h := mul_le_mul hN (pow_le_pow_left₀ hB.le hBA 2) (sq_nonneg B) hA.le
    apply h.trans
    rw [← pow_succ']
    exact pow_le_pow_right₀ hA₁ (by decide)
  have hR : M/A^4 ≤ 1/B^2 := by
    apply (div_le_div_iff₀ (pow_pos hA _) (sq_pos_of_pos hB)).mpr
    simpa only [one_mul] using hP
  have hζ : rawWidthAccuracy n = 1/A^8 := by
    unfold rawWidthAccuracy A
    rfl
  have hE : Real.sqrt (8*M^2*rawWidthAccuracy n) = Real.sqrt 8*(M/A^4) := by
    rw [hζ,show 8*M^2*(1/A^8) = 8*(M/A^4)^2 by field_simp]
    rw [Real.sqrt_mul (by norm_num : (0:ℝ) ≤ 8),Real.sqrt_sq (by positivity)]
  rw [hE]
  have h : Real.sqrt 8 ≤ 3 := (Real.sqrt_le_sqrt (by norm_num : (8:ℝ) ≤ 3^2)).trans_eq
    (Real.sqrt_sq (by norm_num))
  exact mul_le_mul h hR (by positivity) (by norm_num)

theorem shared_raw_compiler_variance_transfer {ν a θ : ℝ} (hν : 1 < ν) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) :
    ∃ B > (0:ℝ), ∀ {d m r H N n : ℕ}, 0 < N → 0 < n →
      let μ := sharedRawPrior d N H ν a θ
      let f (w : SharedRawLatents d N H) (x : RawInputCube d) := sharedRawOutput w x.val
      let M := rawFiniteVarianceLabelRange n
      let ζ := rawWidthAccuracy n
      ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
        Integrable (fun z => z.2^2) D → ∀ K ≥ (0:ℝ),
      (∀ g : AffineReluTeacher d m r, ∃ ρ : Measure (SharedRawLatents d N H), IsProbabilityMeasure ρ ∧
        klDiv ρ μ ≤ ENNReal.ofReal K ∧ (∀ᵐ w ∂ρ, ∀ x, |f w x| ≤ 4*M) ∧
        ∀ᵐ w ∂ρ, Integrable (fun p => (f w p.1-clip M (g.output p.1.val))^2) D ∧
          (∫ p,(f w p.1-clip M (g.output p.1.val))^2 ∂D) ≤ 8*M^2*ζ) →
      let y := ∫ z,z.2^2 ∂D
      let π (S : Fin n → RawInputCube d × ℝ) :=
        gibbs μ (rawSampleLoss f S) ((n:ℝ)^(5/6:ℝ)*(1+empiricalRisk S (fun _ => 0)))
      let R := ∫ S,∫ w,risk D (f w) ∂π S ∂iid D n
      let J := rawStudentSieveRate d H n
      (∫ S,risk D (rawMean (π S) f) ∂iid D n) ≤ R ∧
        R ≤ sInf (range (fun g : AffineReluTeacher d m r => risk D (fun x => g.output x.val)))+
          rawLabelSecondTail D M+(1+y)*(K/rawStudentSamplePower n+B*(J+J^2+rawStudentSieveTolerance n)) := by
  obtain ⟨C,hC,hOracle⟩ := shared_raw_student_finite_variance_oracle (a := a) hν hθ hθ₁
  let B := C+15
  refine ⟨B,by unfold B; positivity,?_⟩
  intro d m r H N n hN hn μ f M ζ D _ h₂ K hK hLaw y π R J
  let Rg (g : AffineReluTeacher d m r) := risk D (fun x => g.output x.val)
  let Y := rawLabelSecondTail D M
  let ε := rawStudentSieveTolerance n
  let h := rawStudentSamplePower n
  have h₀ : 0 ≤ y := integral_nonneg (fun _ => sq_nonneg _)
  have hM : 0 ≤ M := zero_le_one.trans (raw_finite_variance_range_le hn).1
  have hζ : 0 < ζ := (rawWidthAccuracy_properties n).1
  have hε : 0 ≤ ε := by unfold ε rawStudentSieveTolerance; positivity
  have hε₁ : ε ≤ 1 := (raw_student_sample_dictionary_budget hn d H).2.2.1
  have hh : 0 < h := zero_lt_one.trans_le (raw_student_sample_power hn).1
  have hJ : 0 ≤ J := by unfold J rawStudentSieveRate; positivity
  have hY : 0 ≤ Y ∧ Y ≤ y := (raw_label_second_tail_integrable D h₂ M).2
  have hPrec : Real.sqrt (8*M^2*ζ) ≤ 3*ε := raw_finite_variance_compiler_precision hn
  let g₀ : AffineReluTeacher d m r := ⟨fun _ => 0,fun _ _ => 0,0⟩
  letI : Nonempty (AffineReluTeacher d m r) := ⟨g₀⟩
  have hZero : Rg g₀ = y := by
    have he (x : RawInputCube d) : g₀.output x.val = 0 := by simp [g₀,AffineReluTeacher.output]
    simp [Rg,risk,he,y]
  have hTeacher (g : AffineReluTeacher d m r) :
      (∫ S,risk D (rawMean (π S) f) ∂iid D n) ≤ R ∧
        R ≤ (Real.sqrt (Rg g+Y)+Real.sqrt (8*M^2*ζ))^2+(1+y)*K/h+
          C*(1+y)*(J+J^2+ε) := by
    obtain ⟨ρ,hρ,hKL,hCap,hApprox⟩ := hLaw g
    letI : IsProbabilityMeasure ρ := hρ
    let G (x : RawInputCube d) := g.output x.val
    have hG : Measurable G := g.continuous_output.measurable.comp measurable_subtype_coe
    obtain ⟨hClip,_,hIG,hClipRisk⟩ := raw_clipped_population_risk D h₂ G hG
      (g.output_square_loss_integrable D h₂) hM
    obtain ⟨hPopI,hPop⟩ := raw_comparison_law_population ρ D h₂ f sharedRawCubeOutput_measurable
      (clip M ∘ G) hClip hIG (show 0 ≤ 4*M by positivity) hCap hApprox
    obtain ⟨hMean,hBound⟩ := hOracle hN hn D h₂ ρ hPopI (ne_top_of_le_ne_top ENNReal.ofReal_ne_top hKL)
    refine ⟨hMean,hBound.trans ?_⟩
    have hKL' := ENNReal.toReal_mono ENNReal.ofReal_ne_top hKL
    rw [ENNReal.toReal_ofReal hK] at hKL'
    have hPay := mul_le_mul_of_nonneg_left hKL' (show 0 ≤ (1+y)/h by positivity)
    have hClip' : Real.sqrt (risk D (clip M ∘ G)) ≤ Real.sqrt (Rg g+Y) :=
      Real.sqrt_le_sqrt hClipRisk
    have hPop' := hPop.trans (pow_le_pow_left₀
      (add_nonneg (Real.sqrt_nonneg _) (Real.sqrt_nonneg _)) (add_le_add_left hClip' _) 2)
    change (∫ w,risk D (f w) ∂ρ)+(1+y)/h*(klDiv ρ μ).toReal+C*(1+y)*(J+J^2+ε) ≤ _
    have hPay' : (1+y)/h*(klDiv ρ μ).toReal ≤ (1+y)*K/h := hPay.trans_eq (by ring)
    linarith only [hPop',hPay']
  refine ⟨(hTeacher g₀).1,?_⟩
  let pen := Y+(1+y)*(K/h+B*(J+J^2+ε))
  have hSmall (g : AffineReluTeacher d m r) (hg : Rg g ≤ y+1) : R ≤ Rg g+pen := by
    let u := Real.sqrt (Rg g+Y)
    let v := Real.sqrt (8*M^2*ζ)
    have hu : 0 ≤ u := Real.sqrt_nonneg _
    have hv : 0 ≤ v := Real.sqrt_nonneg _
    have hR₀ : 0 ≤ Rg g := integral_nonneg (fun _ => sq_nonneg _)
    have hU : u^2 = Rg g+Y := Real.sq_sqrt (add_nonneg hR₀ hY.1)
    have hu' : u ≤ 1+y := by
      apply (sq_le_sq₀ hu (by positivity)).mp
      rw [hU]
      nlinarith only [hg,hY.2,sq_nonneg y]
    have hv' : v ≤ 3*ε := hPrec
    have hCross : 2*u*v ≤ 6*(1+y)*ε := by
      have h := mul_le_mul hu' hv' hv (by positivity : 0 ≤ 1+y)
      linarith only [mul_le_mul_of_nonneg_left h (show 0 ≤ (2:ℝ) by norm_num)]
    have hV : v^2 ≤ 9*(1+y)*ε := by
      apply (pow_le_pow_left₀ hv hv' 2).trans
      have h := mul_le_mul_of_nonneg_left hε₁ hε
      have h1 := mul_le_mul_of_nonneg_right (le_add_of_nonneg_right h₀ : 1 ≤ 1+y) hε
      nlinarith only [h,h1]
    have hCost := (hTeacher g).2
    change R ≤ (u+v)^2+(1+y)*K/h+C*(1+y)*(J+J^2+ε) at hCost
    have hJ' := mul_le_mul_of_nonneg_left (le_add_of_nonneg_left (add_nonneg hJ (sq_nonneg J)) :
      ε ≤ J+J^2+ε) (show 0 ≤ (15:ℝ)*(1+y) by positivity)
    unfold pen B
    simp only [div_eq_mul_inv] at hCost ⊢
    nlinarith only [hCost,hU,hCross,hV,hJ']
  have hAll (g : AffineReluTeacher d m r) : R ≤ Rg g+pen := by
    by_cases hg : Rg g ≤ y+1
    · exact hSmall g hg
    · have hh := hSmall g₀ (by rw [hZero]; linarith)
      rw [hZero] at hh
      linarith only [hh,lt_of_not_ge hg]
  apply (le_comparator_inf Rg hAll).trans_eq
  unfold pen
  ring

end
end NeuralGeneralization.Agnostic
