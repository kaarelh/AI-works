import NeuralGeneralization.AgnosticGaussianBoxGrid
import NeuralGeneralization.AgnosticGaussianBoxNetwork
import NeuralGeneralization.AgnosticRawTeacherRisk

/-! Population approximation for the literal tanh box compiler.
The grid rounding and strip costs can be bounded by either input law. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set ConcreteModel BatchTwoContinuous
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 7100000

def gaussianDyadicBoxCount (d J : ℕ) : ℕ := (2^J)^d

def gaussianDyadicCompilerWidth (d J : ℕ) : ℕ := (2*d+1)*gaussianDyadicBoxCount d J+1

def gaussianDyadicCompilerFirstGain (d : ℕ) (w : ℝ) : ℝ := Real.log (32*(d:ℝ))/(2*w)

def gaussianDyadicCompilerCopyGain (d J : ℕ) (ζ : ℝ) : ℝ :=
  Real.log (32*(gaussianDyadicBoxCount d J:ℝ)/ζ)

def gaussianDyadicCompilerCap (d J : ℕ) (w ζ : ℝ) : ℝ :=
  2+2*gaussianDyadicCompilerFirstGain d w+
    4*((d:ℝ)+1)*gaussianDyadicCompilerCopyGain d J ζ+(gaussianDyadicBoxCount d J:ℝ)

theorem gaussian_dyadic_box_count (d J : ℕ) :
    Fintype.card (GaussianDyadicBox d J) = gaussianDyadicBoxCount d J := by
  simp [GaussianDyadicBox,gaussianDyadicBoxCount]

theorem gaussian_dyadic_compiler_gains {d J : ℕ} (hd : 0 < d) {w ζ : ℝ}
    (hw : 0 < w) (hζ : 0 < ζ) (hζ₁ : ζ ≤ 1) :
    let k := gaussianDyadicCompilerFirstGain d w
    let g := gaussianDyadicCompilerCopyGain d J ζ
    let M := (gaussianDyadicBoxCount d J:ℝ)
    let ε := ζ/(16*M)
    0 ≤ k ∧ 0 ≤ g ∧ 0 ≤ ε ∧ ε ≤ 1/8 ∧
      2*Real.exp (-2*(k*w)) ≤ 1/(16*(d:ℝ)) ∧
      2*Real.exp (-(7/4)*g) ≤ ε ∧ M*ε/2 = ζ/32 := by
  intro k g M ε
  have hd₀ : 0 < (d:ℝ) := Nat.cast_pos.mpr hd
  have hd₁ : (1:ℝ) ≤ d := by exact_mod_cast hd
  have hM : 1 ≤ M := by
    change (1:ℝ) ≤ (gaussianDyadicBoxCount d J:ℝ)
    exact_mod_cast (show 0 < gaussianDyadicBoxCount d J by unfold gaussianDyadicBoxCount; positivity)
  have hM₀ : 0 < M := zero_lt_one.trans_le hM
  have hε : 0 < ε := div_pos hζ (by positivity)
  have hε₁ : ε ≤ 1/8 := (div_le_iff₀ (by positivity : 0 < 16*M)).2 (by nlinarith only [hM,hζ₁])
  have hk : 0 ≤ k := div_nonneg (Real.log_nonneg (by linarith only [hd₁])) (by positivity)
  have he : g = Real.log (2/ε) := by
    unfold g gaussianDyadicCompilerCopyGain ε
    congr 1
    field_simp; ring
  have hg : 0 ≤ g := by
    rw [he]
    exact Real.log_nonneg ((le_div_iff₀ hε).2 (by linarith only [hε₁]))
  refine ⟨hk,hg,hε.le,hε₁,?_,?_,?_⟩
  · have h := show -2*(k*w) = -Real.log (32*(d:ℝ)) by
      unfold k gaussianDyadicCompilerFirstGain
      field_simp
    rw [h,Real.exp_neg,Real.exp_log (by positivity)]
    field_simp; norm_num
  · have h := Real.exp_le_exp.mpr (show -(7/4)*g ≤ -g by linarith only [hg])
    apply (mul_le_mul_of_nonneg_left h (by norm_num)).trans
    rw [he,Real.exp_neg,Real.exp_log (by positivity),inv_div]
    field_simp
    norm_num
  · unfold ε
    field_simp; ring

theorem gaussian_dyadic_box_compiler {d m r H J : ℕ} (hd : 0 < d) (hH : 0 < H)
    (g : AffineReluTeacher d m r) (D : Measure (RawInputCube d)) [IsProbabilityMeasure D]
    {w ζ η b : ℝ} (hw : 0 < w) (hwJ : w ≤ 1/(2:ℝ)^J) (hζ : 0 < ζ) (hζ₁ : ζ ≤ 1)
    (hStrip : D.real (rawQuantizerGoodSet J (0 : RealInput d) (w/4))ᶜ ≤ b)
    (hRound : (∫ x,|clip 1 (g.output x.val)-clip 1 (g.output (rawDyadicRounding J 0 x.val))| ∂D) ≤ η) :
    ∃ v : Weights d (gaussianDyadicCompilerWidth d J) H,
      boundedWeights (gaussianDyadicCompilerCap d J w ζ) v ∧
      (∀ x : RealInput d, |output Real.tanh v x| ≤ (2:ℝ)^d+1) ∧
      (∫ x,|output Real.tanh v x.val-clip 1 (g.output x.val)| ∂D) ≤ η+ζ/32+((2:ℝ)^d+2)*b := by
  classical
  let I := GaussianDyadicBox d J
  let lo : I → RealInput d := gaussianDyadicBoxLo
  let hi : I → RealInput d := gaussianDyadicBoxHi
  let p (i : I) := clip 1 (g.output (lo i))
  let k := gaussianDyadicCompilerFirstGain d w
  let l := gaussianDyadicCompilerCopyGain d J ζ
  let M := (gaussianDyadicBoxCount d J:ℝ)
  let ε := ζ/(16*M)
  let U := (2:ℝ)^d+1
  have hCard : (Fintype.card I:ℝ) = M := congrArg (fun n : ℕ => (n:ℝ)) (gaussian_dyadic_box_count d J)
  have hWidth : gaussianBoxNetworkWidth d I = gaussianDyadicCompilerWidth d J := by
    rw [gaussian_box_network_width]
    unfold gaussianDyadicCompilerWidth I
    rw [gaussian_dyadic_box_count,mul_comm]
  let v := gaussianBoxNetworkWeights (r := H) k l lo hi p
  let q := output Real.tanh v
  have hClip (y : ℝ) : |clip 1 y| ≤ 1 :=
    abs_le.mpr ⟨le_max_left _ _,max_le (by norm_num) (min_le_left _ _)⟩
  have hp (i : I) : |p i| ≤ 1 := hClip _
  obtain ⟨hk,hl,hε,hε₁,hKExp,hLExp,hSmall⟩ := gaussian_dyadic_compiler_gains (J := J) hd hw hζ hζ₁
  have hCap := gaussian_box_network_cap (r := H) hk hl lo hi
    (fun i j => (gaussian_dyadic_box_endpoint_bounds i j).1)
    (fun i j => (gaussian_dyadic_box_endpoint_bounds i j).2) p hp
  have hC : gaussianBoxCoefficientCap d I k l = gaussianDyadicCompilerCap d J w ζ := by
    unfold gaussianBoxCoefficientCap gaussianDyadicCompilerCap
    rw [hCard]
  rw [hC] at hCap
  have hAmp (x : RealInput d) : |q x| ≤ U := by
    unfold q v
    rw [gaussian_box_network_output hH]
    have h := gaussian_box_readout_envelope hd hk hl hε₁ hε hKExp hLExp lo hi p hp (H-1) x (2^d)
      (gaussian_dyadic_box_overlap hwJ x)
    change _ ≤ (↑(2^d:ℕ):ℝ)+(Fintype.card I:ℝ)*ε/2 at h
    rw [hCard,hSmall] at h
    push_cast at h
    exact h.trans (by unfold U; linarith only [hζ₁])
  let E := rawQuantizerGoodSet J (0 : RealInput d) (w/4)
  have hE : MeasurableSet E := rawQuantizerGoodSet_measurable _ _ _
  let F (x : RawInputCube d) := clip 1 (g.output x.val)
  let P (x : RawInputCube d) := clip 1 (g.output (rawDyadicRounding J 0 x.val))
  have hQ : Measurable (fun x : RawInputCube d => q x.val) :=
    (continuous_output_input tanh_lipschitzWith.continuous v).measurable.comp measurable_subtype_coe
  have hCMe : Measurable (clip 1) := measurable_const.max (measurable_const.min measurable_id)
  have hF : Measurable F := (hCMe.comp g.continuous_output.measurable).comp measurable_subtype_coe
  have hP : Measurable P := ((hCMe.comp g.continuous_output.measurable).comp
    (rawDyadicRounding_measurable J 0)).comp measurable_subtype_coe
  have hErr (x : RawInputCube d) (hx : x ∈ E) : |q x.val-P x| ≤ ζ/32 := by
    have h := gaussian_dyadic_good_set_margins x hx
    let i := gaussianDyadicHomeBox J x
    have he : p i = P x := congrArg (fun y => clip 1 (g.output y)) (gaussian_dyadic_home_box_rounding J x)
    unfold q v
    rw [gaussian_box_network_output hH,← he]
    exact (gaussian_box_readout_error hd hk hl hε₁ hKExp hLExp lo hi p hp (H-1) x.val i
      h.1 h.2).trans_eq (by rw [hCard,hSmall])
  let T (x : RawInputCube d) := |q x.val-P x|
  have hT : Measurable T := (hQ.sub hP).abs
  have hT₀ (x : RawInputCube d) : 0 ≤ T x := abs_nonneg _
  have hTcap (x : RawInputCube d) : T x ≤ U+1 :=
    (abs_sub _ _).trans (add_le_add (hAmp x.val) (hClip _))
  have hTI : Integrable T D := (integrable_const (U+1)).mono' hT.aestronglyMeasurable
    (ae_of_all _ (fun x => (Real.norm_of_nonneg (hT₀ x)).trans_le (hTcap x)))
  let B := Eᶜ.indicator (fun _ : RawInputCube d => U+1)
  have hBI : Integrable B D := (integrable_const _).indicator hE.compl
  have hTb : (∫ x,T x ∂D) ≤ ζ/32+(U+1)*b := by
    have hBound (x : RawInputCube d) : T x ≤ ζ/32+B x := by
      by_cases hx : x ∈ E
      · have hn : x ∉ Eᶜ := not_not_intro hx
        unfold B
        rw [indicator_of_notMem hn,add_zero]
        exact hErr x hx
      · unfold B
        rw [indicator_of_mem (show x ∈ Eᶜ from hx)]
        exact (hTcap x).trans (le_add_of_nonneg_left (by positivity))
    have h := integral_mono hTI ((integrable_const _).add hBI) hBound
    change _ ≤ ∫ x,ζ/32+B x ∂D at h
    rw [integral_add (f := fun _ => ζ/32) (g := B) (integrable_const _) hBI,
      integral_const,probReal_univ,one_smul] at h
    unfold B at h
    rw [integral_indicator hE.compl,setIntegral_const,smul_eq_mul,mul_comm (D.real Eᶜ)] at h
    exact h.trans (add_le_add_right (mul_le_mul_of_nonneg_left hStrip (by unfold U; positivity)) _)
  have hAF (x : RawInputCube d) : |P x-F x| ≤ (2:ℝ) :=
    (abs_sub _ _).trans ((add_le_add (hClip _) (hClip _)).trans_eq (by norm_num))
  have hV : Integrable (fun x => |P x-F x|) D := (integrable_const (2:ℝ)).mono'
    (hP.sub hF).abs.aestronglyMeasurable (ae_of_all _ (fun x => (Real.norm_of_nonneg (abs_nonneg _)).trans_le (hAF x)))
  have hQI : Integrable (fun x => |q x.val-F x|) D := (hTI.add hV).mono'
    (hQ.sub hF).abs.aestronglyMeasurable (ae_of_all _ fun x => by
      rw [Real.norm_of_nonneg (abs_nonneg _)]
      exact abs_sub_le _ _ _)
  have h := integral_mono hQI (hTI.add hV) (fun x => abs_sub_le (q x.val) (P x) (F x))
  change _ ≤ ∫ x,T x+|P x-F x| ∂D at h
  rw [integral_add hTI hV] at h
  have hR : (∫ x,|P x-F x| ∂D) ≤ η := by simpa only [abs_sub_comm] using hRound
  have hh : (∫ x,|q x.val-F x| ∂D) ≤ η+ζ/32+((2:ℝ)^d+2)*b := by
    unfold U at hTb
    linarith only [h,hTb,hR]
  have hResult : ∃ v' : Weights d (gaussianBoxNetworkWidth d I) H,
      boundedWeights (gaussianDyadicCompilerCap d J w ζ) v' ∧
      (∀ x : RealInput d, |output Real.tanh v' x| ≤ U) ∧
      (∫ x,|output Real.tanh v' x.val-clip 1 (g.output x.val)| ∂D) ≤ η+ζ/32+((2:ℝ)^d+2)*b :=
    ⟨v,hCap,hAmp,hh⟩
  rwa [hWidth] at hResult

end
end NeuralGeneralization.Agnostic
