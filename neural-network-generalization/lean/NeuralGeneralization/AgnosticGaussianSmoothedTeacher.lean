import NeuralGeneralization.AgnosticGaussianNeuronComparison
import NeuralGeneralization.AgnosticUnivariateGaussianSmoothing
import NeuralGeneralization.AgnosticFiniteLawMixture

/-! A uniform teacher-index mixture whose mean is the smoothed network. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory BatchTwoContinuous ConcreteModel SquaredSampling
open scoped BigOperators ENNReal NNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 10000000

/-- Smoothing only the incoming weights of the deterministic teacher. -/
def smoothedUnivariateTeacher {k : ℕ} (φ : ℝ → ℝ) (ε : ℝ) (v : Weights 1 k 0)
    (x : RealInput 1) : ℝ :=
  ∑ i, v (.inr (.inr i))*smoothedUnivariateRidge φ (fun j => v (.inl (i,j))) ε x

theorem smoothed_univariate_teacher_error {k : ℕ} {B ε : ℝ} (hε : 0 ≤ ε)
    (v : Weights 1 k 0) (hv : ∀ j, |v j| ≤ B) {φ : ℝ → ℝ}
    (hφ : LipschitzWith 1 φ) (hB : ∀ z, |φ z| ≤ 1) (x : RealInput 1) (hx : |x 0| ≤ 1) :
    |smoothedUnivariateTeacher φ ε v x-output φ v x| ≤ 2*(k:ℝ)*B*ε := by
  simp only [smoothedUnivariateTeacher,output,BatchTwoContinuous.finalHidden,
    BatchTwoContinuous.firstHidden,List.finRange_zero,List.foldl_nil,← Finset.sum_sub_distrib,← mul_sub]
  refine (Finset.abs_sum_le_sum_abs _ _).trans ?_
  calc
    _ ≤ ∑ i : Fin k, B*(2*ε) := by
      apply Finset.sum_le_sum
      intro i _
      rw [abs_mul]
      exact mul_le_mul (hv _) (smoothed_univariate_ridge_error hφ hB (fun j => v (.inl (i,j))) hε x hx)
        (abs_nonneg _) ((abs_nonneg _).trans (hv (.inr (.inr i))))
    _ = _ := by simp [nsmul_eq_mul]; ring

theorem gaussian_smoothed_teacher_comparison_pack {N k : ℕ} (hN : 0 < N) (hk : 0 < k)
    {σ ε : ℝ} (hσ : 0 < σ) (hε : 0 < ε) (hε₁ : ε ≤ 1)
    (hScale : (N:ℝ)*σ^2 ≤ 1)
    (v : Weights 1 k 0) {B : ℝ} (hB₀ : 0 ≤ B) (hv : ∀ j, |v j| ≤ B)
    {φ : ℝ → ℝ} (hφ : Continuous φ) (hB : ∀ z, |φ z| ≤ 1) :
    let μ := univariateNeuronPrior N σ
    let g := smoothedUnivariateTeacher φ ε v
    let A := (3/2)*((k:ℝ)*B)^2+1+2*Real.log (1/ε)
    ∃ q : Measure UnivariateNeuron, IsProbabilityMeasure q ∧ klDiv q μ ≠ ∞ ∧
      ((N:ℝ)*σ^2)*(klDiv q μ).toReal ≤ A ∧
      MemLp (fun w : UnivariateNeuron => w none) 2 q ∧
      (N:ℝ)^2*(∫ w : UnivariateNeuron,(w none)^2 ∂q) ≤ ((k:ℝ)*B)^2+1 ∧
      ∀ x, (∫ w,univariateNeuronScore φ N x w ∂q) = g x := by
  intro μ g A
  letI : Nonempty (Fin k) := ⟨⟨0,hk⟩⟩
  let a (i : Fin k) (j : Fin 2) := v (.inl (i,j))
  let c (i : Fin k) := (k:ℝ)*v (.inr (.inr i))
  let Q (i : Fin k) := univariateComparisonNeuron N σ ε (a i) (c i)
  letI (i : Fin k) : IsProbabilityMeasure (Q i) := univariateComparisonNeuron_probability _ _ _ _ _
  let q := finiteLawMixture Q
  have hκ : 0 < (k:ℝ) := Nat.cast_pos.mpr hk
  have hκ₁ : 1 ≤ (k:ℝ) := by exact_mod_cast hk
  have hN' : 0 < (N:ℝ) := Nat.cast_pos.mpr hN
  let V := (N:ℝ)*σ^2
  have hV : 0 < V := by unfold V; positivity
  have hC' (i : Fin k) : (c i)^2 ≤ ((k:ℝ)*B)^2 := by
    have h := mul_le_mul_of_nonneg_left (hv (.inr (.inr i))) hκ.le
    have hp := pow_le_pow_left₀ (by positivity : 0 ≤ (k:ℝ)*|v (.inr (.inr i))|) h 2
    simpa only [c,mul_pow,sq_abs] using hp
  have hA' (i : Fin k) : (∑ j : Fin 2,(a i j)^2) ≤ 2*((k:ℝ)*B)^2 := by
    have hb := le_mul_of_one_le_left hB₀ hκ₁
    have h (j : Fin 2) := pow_le_pow_left₀ (abs_nonneg _) ((hv (.inl (i,j))).trans hb) 2
    have hh := Finset.sum_le_sum (s := (Finset.univ : Finset (Fin 2))) (fun j _ => h j)
    simpa [a,sq_abs,nsmul_eq_mul] using hh
  have hComp (i : Fin k) : klDiv (Q i) μ ≤ ENNReal.ofReal (A/V) := by
    obtain ⟨hFin,hKL⟩ := univariate_comparison_neuron_entropy hN hσ hε hε₁ hScale (a i) (c i)
    rw [← ENNReal.ofReal_toReal hFin]
    apply ENNReal.ofReal_le_ofReal
    apply (le_div_iff₀ hV).2
    have h' : V*(klDiv (Q i) μ).toReal ≤ ((∑ j,(a i j)^2)+(c i)^2)/2+1+2*Real.log (1/ε) := hKL
    unfold A
    linarith only [h',hA' i,hC' i]
  have hK := finite_law_mixture_entropy Q μ hComp
  have hFin : klDiv q μ ≠ ∞ := ne_top_of_le_ne_top ENNReal.ofReal_ne_top hK
  have hA₀ : 0 ≤ A := by
    unfold A
    have hLog := Real.log_nonneg ((le_div_iff₀ hε).2 (by simpa only [one_mul] using hε₁))
    positivity
  have hKL : V*(klDiv q μ).toReal ≤ A := by
    have h := ENNReal.toReal_mono ENNReal.ofReal_ne_top hK
    rw [ENNReal.toReal_ofReal (div_nonneg hA₀ hV.le)] at h
    exact (mul_le_mul_of_nonneg_left h hV.le).trans_eq (by field_simp [hV.ne'])
  have hRead (i : Fin k) :
      MemLp (fun w : UnivariateNeuron => w none) 2 (Q i) ∧
      (∫ w : UnivariateNeuron,(w none)^2 ∂Q i) = (c i/N)^2+(σ^2/N).toNNReal := by
    let m (j : Option (Fin 2)) := match j with
      | none => gaussianReal (c i/N) (σ^2/N).toNNReal
      | some j => gaussianReal (a i j) (ε^2).toNNReal
    letI (j : Option (Fin 2)) : IsProbabilityMeasure (m j) := by cases j <;> infer_instance
    exact univariate_product_readout_memLp m (c i/N) (σ^2/N).toNNReal rfl
  have hm : Measurable (fun w : UnivariateNeuron => w none) := measurable_pi_apply none
  obtain ⟨hRead₂,hEq⟩ := finite_law_mixture_integral Q (hm.pow_const 2)
    (fun i => (hRead i).1.integrable_sq)
  change (∫ w : UnivariateNeuron,(w none)^2 ∂q) = _ at hEq
  have hq := (memLp_two_iff_integrable_sq hm.aestronglyMeasurable).2 hRead₂
  refine ⟨q,inferInstance,hFin,hKL,hq,?_,?_⟩
  · rw [hEq,← finiteMean_mul]
    have h (i : Fin k) : (N:ℝ)^2*(∫ w : UnivariateNeuron,(w none)^2 ∂Q i) ≤ ((k:ℝ)*B)^2+1 := by
      rw [(hRead i).2,Real.coe_toNNReal _ (by positivity : 0 ≤ σ^2/(N:ℝ))]
      have he : (N:ℝ)^2*((c i/N)^2+σ^2/N) = (c i)^2+(N:ℝ)*σ^2 := by field_simp
      exact he.trans_le (add_le_add (hC' i) hScale)
    exact (finiteMean_mono h).trans_eq (finiteMean_const _)
  · intro x
    let f := univariateNeuronScore φ N x
    have hMom (i : Fin k) : MemLp f 2 (Q i) ∧
        (∫ w,f w ∂Q i) = c i*smoothedUnivariateRidge φ (a i) ε x := by
      have h := univariate_neuron_component_moments hN σ ε (a i) (c i) hφ hB x
      exact ⟨h.1,h.2.1⟩
    have hF := (finite_law_mixture_integral Q (continuous_univariateNeuronScore hφ N x).measurable
        (fun i => (hMom i).1.integrable (by norm_num))).2
    change (∫ w,f w ∂q) = _
    rw [hF]
    change finiteMean (fun i : Fin k => ∫ w,f w ∂Q i) = _
    have hI (i : Fin k) : (∫ w,f w ∂Q i) = c i*smoothedUnivariateRidge φ (a i) ε x :=
      (hMom i).2
    simp_rw [hI]
    unfold finiteMean g smoothedUnivariateTeacher
    simp only [c,a,mul_assoc,← Finset.mul_sum,Fintype.card_fin]
    rw [mul_div_cancel_left₀ _ hκ.ne']

end
end NeuralGeneralization.Agnostic
