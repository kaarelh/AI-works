import NeuralGeneralization.AgnosticGaussianOracle
import NeuralGeneralization.GaussianLinear

/-! The fixed-physical-variance obstruction for the actual independent
Gaussian readout, including arbitrary independent hidden priors. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Filter Set
open scoped NNReal BigOperators

noncomputable section

def readoutLaw {ι : Type*} [Fintype ι] (v : ι → ℝ≥0) :
    Measure (ι → ℝ) := Measure.pi (fun i => gaussianReal 0 (v i))

theorem gaussian_linear_readout {ι : Type*} [Fintype ι] (v : ι → ℝ≥0) (c : ι → ℝ) :
    (readoutLaw v).map (fun a => ∑ i, c i * a i) =
      gaussianReal 0 (∑ i, ⟨(c i)^2, sq_nonneg _⟩ * v i) := by
  let A := fun a : ι → ℝ => ∑ i, c i*a i
  let μ := readoutLaw v
  let q : ℝ≥0 := ∑ i, ⟨(c i)^2, sq_nonneg _⟩ * v i
  letI : IsProbabilityMeasure μ := by dsimp [μ, readoutLaw]; infer_instance
  have hA : Measurable A := by dsimp [A]; fun_prop
  have hq : (q:ℝ) = ∑ i, c i^2*(v i:ℝ) := by
    simp only [q, NNReal.coe_sum, NNReal.coe_mul]
    rfl
  have hmgf : mgf (fun x : ℝ => x) (gaussianReal 0 q) = mgf A μ := by
    ext t
    change mgf (fun x : ℝ => x) (gaussianReal 0 q) t =
      mgf (fun a : ι → ℝ => ∑ i, c i*a i) (Measure.pi fun i => gaussianReal 0 (v i)) t
    rw [mgf_fun_id_gaussianReal, GaussianTail.mgf_gaussian_linear_form (v := v) (c := c)]
    simp only [hq, zero_mul, zero_add]
    rw [mul_comm (t^2)]
  have hcomplex := eqOn_complexMGF_of_mgf hmgf
  rw [integrableExpSet_fun_id_gaussianReal, interior_univ] at hcomplex
  have hceq : complexMGF (fun x : ℝ => x) (gaussianReal 0 q) = complexMGF A μ :=
    funext (fun z => hcomplex (Set.mem_univ z))
  have h := Measure.ext_of_complexMGF_eq measurable_id.aemeasurable hA.aemeasurable hceq
  simpa [μ, A, q, id_def] using h.symm

/-- Actual posterior at a repeated input with labels one. The hidden law
is arbitrary, the last hidden coordinates are bounded by one, and there is
no separate output bias. The scalar likelihood temperature is (2V/n). -/
theorem fixed_physical_variance_product_readout {Ω : Type*} [MeasurableSpace Ω]
    (hiddenPrior : Measure Ω) [IsProbabilityMeasure hiddenPrior] {N n : ℕ}
    (hN : 0 < N) (hn : 0 < n) (ν : ℝ≥0) {V : ℝ} (hV : 0 < V)
    (h : Ω → Fin N → ℝ) (hm : ∀ i, Measurable (fun a => h a i))
    (hb : ∀ a i, |h a i| ≤ 1) :
    let prior := hiddenPrior.prod (readoutLaw (fun _ : Fin N => ν/(N:ℝ≥0)^2))
    let f := fun w : Ω × (Fin N → ℝ) => ∑ i, h w.1 i*w.2 i
    let π := gibbs prior (fun w => repeatedLoss 1 (f w)) (2*V/n)
    let m := ∫ w, f w ∂π
    0 ≤ m ∧ m ≤ n*ν/(V*N+n*ν) ∧ (V*N/(V*N+n*ν))^2 ≤ (m-1)^2 := by
  intro prior f π m
  let v := fun _ : Fin N => ν/(N:ℝ≥0)^2
  let readout := readoutLaw v
  let t := 2*V/(n:ℝ)
  let L := fun w => repeatedLoss 1 (f w)
  let g := fun z => lossWeight (repeatedLoss 1) t z
  have hnR : 0 < (n:ℝ) := by exact_mod_cast hn
  have hNR : 0 < (N:ℝ) := by exact_mod_cast hN
  have ht : 0 < t := by dsimp [t]; positivity
  letI : IsProbabilityMeasure readout := by dsimp [readout, readoutLaw]; infer_instance
  letI : IsProbabilityMeasure prior := show IsProbabilityMeasure (hiddenPrior.prod readout) from inferInstance
  have hf : Measurable f := by
    dsimp [f]
    exact Finset.measurable_sum _ (fun i _ => ((hm i).comp measurable_fst).mul
      ((measurable_pi_apply i).comp measurable_snd))
  have hL : Measurable L := by dsimp [L, repeatedLoss]; fun_prop
  have hL0 (w) : 0 ≤ L w := sq_nonneg _
  have hg : Measurable g := by dsimp [g, lossWeight, repeatedLoss]; fun_prop
  have hW : Integrable (lossWeight L t) prior := lossWeight_integrable prior hL hL0 ht
  have hfI : Integrable f prior := by
    apply (integrable_finsetSum Finset.univ (f := fun i (w : Ω × (Fin N → ℝ)) =>
      |w.2 i|) ?_).mono' hf.aestronglyMeasurable
    · exact Eventually.of_forall fun w => by
        unfold f
        rw [Real.norm_eq_abs]
        apply (Finset.abs_sum_le_sum_abs _ _).trans
        apply Finset.sum_le_sum
        intro i _
        rw [abs_mul]
        simpa only [one_mul] using mul_le_mul_of_nonneg_right (hb w.1 i) (abs_nonneg (w.2 i))
    · intro i _
      let vi := gaussianReal 0 (v i)
      have hid : Integrable (fun x : ℝ => x) vi :=
        (memLp_id_gaussianReal (μ := 0) (v := v i) 1).integrable (by norm_num)
      have hcoord : Integrable (fun a : Fin N → ℝ => |a i|) readout := by
        have hmap := measurePreserving_eval (μ := fun j => gaussianReal 0 (v j)) i
        exact hmap.integrable_comp_of_integrable (by simpa [Real.norm_eq_abs] using hid.norm)
      exact measurePreserving_snd.integrable_comp_of_integrable hcoord
  have hWI : Integrable (fun w => lossWeight L t w * f w) prior := by
    apply hfI.norm.mono' ((Real.measurable_exp.comp (hL.neg.div_const t)).mul hf).aestronglyMeasurable
    exact Eventually.of_forall fun w => by
      change |Real.exp (-L w/t)*f w| ≤ |f w|
      rw [abs_mul, abs_of_pos (Real.exp_pos _)]
      exact mul_le_of_le_one_left (abs_nonneg _) (Real.exp_le_one_iff.mpr
        (div_nonpos_of_nonpos_of_nonneg (neg_nonpos.mpr (hL0 w)) ht.le))
  let q := fun a : Ω => ∑ i : Fin N, ⟨(h a i)^2, sq_nonneg _⟩ * v i
  have hq (a : Ω) : (q a:ℝ) ≤ (ν:ℝ)/N := by
    have heq : (q a:ℝ) = (ν:ℝ)/(N:ℝ)^2 * ∑ i, (h a i)^2 := by
      simp only [q, NNReal.coe_sum, NNReal.coe_mul, v,
        NNReal.coe_div, NNReal.coe_pow, NNReal.coe_natCast, Finset.mul_sum]
      exact Finset.sum_congr rfl fun _ _ => mul_comm _ _
    rw [heq]
    exact bounded_last_hidden_variance hN _ ν.coe_nonneg _ (hb a)
  let cap := (n:ℝ)*((ν:ℝ)/N)/(V+n*((ν:ℝ)/N))
  have hcap (a : Ω) : 0 ≤ 2*(q a:ℝ)/(t+2*q a) ∧
      2*(q a:ℝ)/(t+2*q a) ≤ cap := by
    refine ⟨by positivity, ?_⟩
    have hden : 0 < V+n*((ν:ℝ)/N) := by positivity
    have hden2 : 0 < t+2*(q a:ℝ) := by positivity
    apply (div_le_div_iff₀ hden2 hden).mpr
    have hcomp := mul_nonneg (mul_nonneg (by norm_num : (0:ℝ) ≤ 2) hV.le)
      (sub_nonneg.mpr (hq a))
    have htN : (n:ℝ)*t = 2*V := by dsimp [t]; field_simp
    have htN' : (n:ℝ)*((ν:ℝ)/N)*t = 2*V*((ν:ℝ)/N) := by
      linear_combination (((ν:ℝ)/N))*htN
    nlinarith only [hcomp, htN']
  have hinner (a : Ω) :
      0 ≤ (∫ w, g (f (a,w))*f (a,w) ∂readout) ∧
      (∫ w, g (f (a,w))*f (a,w) ∂readout) ≤ cap*(∫ w, g (f (a,w)) ∂readout) := by
    have hfmap : readout.map (fun w => f (a,w)) = gaussianReal 0 (q a) :=
      gaussian_linear_readout v (h a)
    have hm' : Measurable (fun w : Fin N → ℝ => f (a,w)) := by dsimp [f]; fun_prop
    have hprod : Measurable (fun z : ℝ => g z*z) := hg.mul measurable_id
    rw [← integral_map hm'.aemeasurable hprod.aestronglyMeasurable,
      ← integral_map hm'.aemeasurable hg.aestronglyMeasurable, hfmap]
    have hrep : Measurable (repeatedLoss 1) := by unfold repeatedLoss; fun_prop
    have hrep0 (z : ℝ) : 0 ≤ repeatedLoss 1 z := sq_nonneg _
    have hz := partition_pos (gaussianReal 0 (q a)) hrep hrep0 ht
    have hmz := gaussian_repeated_mean (q a) 1 ht
    rw [integral_gibbs _ hrep hrep0 ht,
      mul_one] at hmz
    have he := (div_eq_iff hz.ne').mp hmz
    change (∫ z, g z*z ∂gaussianReal 0 (q a)) =
      (2*(q a:ℝ)/(t+2*q a)) * (∫ z, g z ∂gaussianReal 0 (q a)) at he
    rw [he]
    exact ⟨mul_nonneg (hcap a).1 hz.le, mul_le_mul_of_nonneg_right (hcap a).2 hz.le⟩
  have hz := partition_pos prior hL hL0 ht
  have hexp : m = (∫ w, lossWeight L t w * f w ∂prior) / partition prior L t :=
    integral_gibbs prior hL hL0 ht f
  have hn0 : 0 ≤ ∫ w, lossWeight L t w*f w ∂prior := by
    rw [integral_prod _ hWI]
    exact integral_nonneg (fun a => (hinner a).1)
  have hn1 : (∫ w, lossWeight L t w*f w ∂prior) ≤ cap*partition prior L t := by
    unfold partition
    rw [integral_prod _ hWI, integral_prod _ hW, ← integral_const_mul]
    exact integral_mono hWI.integral_prod_left (hW.integral_prod_left.const_mul _)
      (fun a => (hinner a).2)
  have hm0 : 0 ≤ m := by rw [hexp]; exact div_nonneg hn0 hz.le
  have hm1 : m ≤ cap := by rwa [hexp, div_le_iff₀ hz]
  have heq : 1-cap = V*N/(V*N+n*ν) := by
    dsimp [cap]
    have hden : 0 < V + n*((ν:ℝ)/N) := by positivity
    have hden' : 0 < V*N + n*(ν:ℝ) := by positivity
    field_simp [hNR.ne', hden.ne', hden'.ne']
    ring
  have hcap_eq : cap = n*ν/(V*N+n*ν) := by
    dsimp [cap]
    have hden : 0 < V + n*((ν:ℝ)/N) := by positivity
    have hden' : 0 < V*N + n*(ν:ℝ) := by positivity
    field_simp [hNR.ne', hden.ne', hden'.ne']
  refine ⟨hm0, hcap_eq ▸ hm1, ?_⟩
  have hsq := pow_le_pow_left₀ (show 0 ≤ V*N/(V*N+n*ν) by positivity)
    (show V*N/(V*N+n*ν) ≤ 1-m by linarith) 2
  nlinarith

end
end NeuralGeneralization.Agnostic
