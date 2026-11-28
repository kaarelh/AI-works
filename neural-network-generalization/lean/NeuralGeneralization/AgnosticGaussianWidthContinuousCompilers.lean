import NeuralGeneralization.AgnosticGaussianBoxCompiler
import NeuralGeneralization.AgnosticRawDensityGrid
import NeuralGeneralization.AgnosticRawSlabGrid

/-! Bounded-density and slab-regular input laws for the same two-layer
box realization and its signed-copy extension to arbitrary depth. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set ConcreteModel BatchTwoContinuous

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 7100000

def gaussianDensityCompilerStrip (d J : ℕ) (κ ζ : ℝ) : ℝ :=
  ζ/(16*κ*(d:ℝ)*((2:ℝ)^J+1))

theorem gaussian_density_compiler_strip {d J : ℕ} (hd : 0 < d) {κ ζ : ℝ}
    (hκ : 1 ≤ κ) (hζ : 0 < ζ) (hζ₁ : ζ ≤ 1) :
    let w := gaussianDensityCompilerStrip d J κ ζ
    0 < w ∧ w ≤ 1/(2:ℝ)^J ∧ (d:ℝ)*((2:ℝ)^J+1)*κ*w = ζ/16 := by
  intro w
  have hd₀ : (0:ℝ) < d := Nat.cast_pos.mpr hd
  have hd₁ : (1:ℝ) ≤ d := by exact_mod_cast hd
  have hκ₀ : 0 < κ := zero_lt_one.trans_le hκ
  let Q := (2:ℝ)^J
  have hQ : 0 < Q := by unfold Q; positivity
  let A := 16*κ*(d:ℝ)*(Q+1)
  have hA : 0 < A := by unfold A; positivity
  have hAQ : Q ≤ A := by
    have h := one_le_mul_of_one_le_of_one_le
      (one_le_mul_of_one_le_of_one_le (by norm_num : (1:ℝ) ≤ 16) hκ) hd₁
    exact (le_add_of_nonneg_right zero_le_one).trans (le_mul_of_one_le_left (by positivity) h)
  change 0 < ζ/A ∧ ζ/A ≤ 1/Q ∧ (d:ℝ)*(Q+1)*κ*(ζ/A) = ζ/16
  refine ⟨div_pos hζ hA,(div_le_div_of_nonneg_right hζ₁ hA.le).trans
    (div_le_div_of_nonneg_left zero_le_one hQ hAQ),?_⟩
  unfold A
  field_simp [show Q+1 ≠ 0 by positivity]

theorem affine_relu_teacher_slab_rounding_l1 {d m r : ℕ} (hd : 0 < d)
    (g : AffineReluTeacher d m r) (D : Measure (RawInputCube d)) [IsProbabilityMeasure D]
    {κ α ζ : ℝ} (hκ : 1 ≤ κ) (hα : 0 < α) (hζ : 0 < ζ)
    (hD : RawSlabRegular D κ α) :
    let J := rawSlabGridExponent d m (r+1) κ α ζ
    (∫ x,|clip 1 (g.output x.val)-clip 1 (g.output (rawDyadicRounding J 0 x.val))| ∂D) ≤ ζ/2 := by
  intro J
  let L := rawSlabLevelCount ζ
  have hL : 0 < L := by unfold L rawSlabLevelCount; exact Nat.ceil_pos.mpr (by positivity)
  let T (x : RawInputCube d) :=
    |clip 1 (g.output x.val)-clip 1 (g.output (rawDyadicRounding J 0 x.val))|
  have hC : Measurable (clip 1) := measurable_const.max (measurable_const.min measurable_id)
  have hT : Measurable T := (((hC.comp g.continuous_output.measurable).comp measurable_subtype_coe).sub
    (((hC.comp g.continuous_output.measurable).comp (rawDyadicRounding_measurable J 0)).comp measurable_subtype_coe)).abs
  have hAmp (y : ℝ) : |clip 1 y| ≤ 1 :=
    abs_le.mpr ⟨le_max_left _ _,max_le (by norm_num) (min_le_left _ _)⟩
  have hTcap (x : RawInputCube d) : T x ≤ 2 :=
    (abs_sub _ _).trans ((add_le_add (hAmp _) (hAmp _)).trans_eq (by norm_num))
  have hTI : Integrable T D := (integrable_const (2:ℝ)).mono' hT.aestronglyMeasurable
    (ae_of_all _ fun x => (Real.norm_of_nonneg (abs_nonneg _)).trans_le (hTcap x))
  obtain ⟨E,hE,hPr,hErr⟩ := g.slab_rounding (J := J) hd hL D (zero_le_one.trans hκ) hD 0
  have hMass : D.real Eᶜ ≤ ζ/8 :=
    hPr.trans (rawSlabGridExponent_bounds d m (r+1) (zero_lt_one.trans_le hκ) hα hζ).2
  have hStep : 2/(L:ℝ) ≤ ζ/4 := by
    have h := Nat.le_ceil (8/ζ)
    change 8/ζ ≤ (L:ℝ) at h
    apply (div_le_iff₀ (Nat.cast_pos.mpr hL)).2
    have h' := (div_le_iff₀ hζ).1 h
    nlinarith only [h']
  let B := Eᶜ.indicator (fun _ : RawInputCube d => (2:ℝ))
  have hBI : Integrable B D := (integrable_const _).indicator hE.compl
  have hPoint (x : RawInputCube d) : T x ≤ ζ/4+B x := by
    by_cases hx : x ∈ E
    · rw [show B x = 0 by exact indicator_of_notMem (not_not_intro hx) _,add_zero]
      exact (hErr x hx).trans hStep
    · rw [show B x = 2 by exact indicator_of_mem (show x ∈ Eᶜ from hx) _]
      exact (hTcap x).trans (le_add_of_nonneg_left (by positivity))
  have h := integral_mono hTI ((integrable_const _).add hBI) hPoint
  change (∫ x,T x ∂D) ≤ ∫ x,ζ/4+B x ∂D at h
  rw [integral_add (f := fun _ => ζ/4) (g := B) (integrable_const _) hBI,
    integral_const,probReal_univ,one_smul] at h
  unfold B at h
  rw [integral_indicator hE.compl,setIntegral_const,smul_eq_mul] at h
  change (∫ x,T x ∂D) ≤ _
  linarith only [h,hMass]

theorem gaussian_density_tanh_compiler {d m r H : ℕ} (hd : 0 < d) (hH : 0 < H)
    (g : AffineReluTeacher d m r) (D : Measure (RawInputCube d)) [IsProbabilityMeasure D]
    {κ ζ : ℝ} (hζ : 0 < ζ) (hζ₁ : ζ ≤ 1) (hD : RawDensityAtMost D κ) :
    let J := rawDensityGridExponent d m (r+1) κ ζ
    let w := gaussianDensityCompilerStrip d J κ ζ
    ∃ v : Weights d (gaussianDyadicCompilerWidth d J) H,
      boundedWeights (gaussianDyadicCompilerCap d J w ζ) v ∧
      (∀ x, |output Real.tanh v x| ≤ (2:ℝ)^d+1) ∧
      (∫ x,|output Real.tanh v x.val-clip 1 (g.output x.val)| ∂D) ≤ ((2:ℝ)^d+1)*ζ := by
  intro J w
  let U := (2:ℝ)^d+1
  have hκ := hD.one_le
  obtain ⟨hw,hwJ,hProd⟩ := gaussian_density_compiler_strip (J := J) hd hκ hζ hζ₁
  have hStrip : D.real (rawQuantizerGoodSet J (0 : RealInput d) (w/4))ᶜ ≤ ζ/16 := by
    have h := rawQuantizer_badSet_mass (t := J) D (0 : RealInput d) (fun _ => by norm_num)
      (ρ := w/4) (κ := κ) (α := 1) (by positivity : 0 < w/4) (by
        apply le_trans _ hwJ
        linarith only [hw]) (fun i t R hR => by simpa only [Real.rpow_one] using hD.coordinate i t R hR)
    rw [show 4*(w/4) = w by ring,Real.rpow_one,hProd] at h
    exact h
  have hRound : (∫ x,|clip 1 (g.output x.val)-clip 1 (g.output (rawDyadicRounding J 0 x.val))| ∂D) ≤ ζ/8 := by
    have h := g.density_rounding_l1 J 0 D hD
    have h' := (rawDensityGridExponent_bounds m (r+1) hd hκ hζ hζ₁).2
    change 4*κ*((d:ℝ)*((m+1:ℕ):ℝ)^(r+1)*(4/(2:ℝ)^J)) ≤ ζ/8 at h'
    have h₀ : 0 ≤ κ*((d:ℝ)*((m+1:ℕ):ℝ)^(r+1)*(4/(2:ℝ)^J)) := by positivity
    exact h.trans (by linarith only [h',h₀])
  obtain ⟨v,hc,hA,hE⟩ := gaussian_dyadic_box_compiler hd hH g D hw hwJ hζ hζ₁ hStrip hRound
  refine ⟨v,hc,hA,hE.trans ?_⟩
  have hd₀ : 1 ≤ (2:ℝ)^d := one_le_pow₀ (by norm_num)
  nlinarith only [hζ,mul_nonneg (sub_nonneg.mpr hd₀) hζ.le]

theorem gaussian_slab_tanh_compiler {d m r H : ℕ} (hd : 0 < d) (hH : 0 < H)
    (g : AffineReluTeacher d m r) (D : Measure (RawInputCube d)) [IsProbabilityMeasure D]
    {κ α ζ : ℝ} (hκ : 1 ≤ κ) (hα : 0 < α) (hα₁ : α ≤ 1) (hζ : 0 < ζ) (hζ₁ : ζ ≤ 1)
    (hD : RawSlabRegular D κ α) :
    let J := rawSlabGridExponent d m (r+1) κ α ζ
    let w := rawSlabGridStripRadius d J κ α ζ
    ∃ v : Weights d (gaussianDyadicCompilerWidth d J) H,
      boundedWeights (gaussianDyadicCompilerCap d J w ζ) v ∧
      (∀ x, |output Real.tanh v x| ≤ (2:ℝ)^d+1) ∧
      (∫ x,|output Real.tanh v x.val-clip 1 (g.output x.val)| ∂D) ≤ ((2:ℝ)^d+1)*ζ := by
  intro J w
  obtain ⟨hw,_,hwJ,hProd⟩ := rawSlabGridStripRadius_bounds (J := J) hd hκ hα hα₁ hζ hζ₁
  have hStrip : D.real (rawQuantizerGoodSet J (0 : RealInput d) (w/4))ᶜ ≤ ζ/16 := by
    have h := rawQuantizer_badSet_mass (t := J) D (0 : RealInput d) (fun _ => by norm_num)
      (ρ := w/4) (κ := κ) (α := α) (by positivity : 0 < w/4) (by
        apply le_trans _ hwJ
        linarith only [hw]) (fun i t R hR => hD.coordinate i t R hR)
    rw [show 4*(w/4) = w by ring] at h
    exact h.trans ((mul_le_mul_of_nonneg_left
      (Real.rpow_le_rpow hw.le (by linarith only [hw]) hα.le)
      (by positivity : 0 ≤ (d:ℝ)*((2:ℝ)^J+1)*κ)).trans_eq hProd)
  obtain ⟨v,hc,hA,hE⟩ := gaussian_dyadic_box_compiler hd hH g D hw hwJ hζ hζ₁ hStrip
    (affine_relu_teacher_slab_rounding_l1 hd g D hκ hα hζ hD)
  refine ⟨v,hc,hA,hE.trans ?_⟩
  have hd₀ : 1 ≤ (2:ℝ)^d := one_le_pow₀ (by norm_num)
  nlinarith only [hζ,mul_nonneg (sub_nonneg.mpr hd₀) hζ.le]

end
end NeuralGeneralization.Agnostic
