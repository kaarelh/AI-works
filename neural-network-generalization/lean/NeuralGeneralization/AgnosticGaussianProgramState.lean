import NeuralGeneralization.AgnosticGaussianProgramStability

/-! Population propagation of the factor and variance errors at one layer.
The factor vector may be an unprojected linear combination of sampled rows. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory
open BatchTwoContinuousDepthCritical (rowLinear)
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 5000000

variable {I J R X : Type*} [Fintype I] [Fintype J] [Fintype R] [MeasurableSpace X]

def gaussianProgramSmoothedBank (φ : ℝ → ℝ) (a : I → R → ℝ) (s : R → ℝ) (τ v : ℝ) (i : I) : ℝ :=
  gaussianSmoothedFeature φ (rowLinear (a i) s) (τ^2*v).toNNReal

omit [Fintype I] [Fintype J] [MeasurableSpace X] in
theorem gaussian_program_smoothed_bank_continuous [TopologicalSpace X]
    (φ : ℝ → ℝ)
    (hφ : Continuous (fun p : ℝ × NNReal => gaussianSmoothedFeature φ p.1 p.2))
    (a : I → R → ℝ) (s : X → R → ℝ) (τ : ℝ) (v : X → ℝ)
    (hs : ∀ j, Continuous (fun x => s x j)) (hv : Continuous v) (i : I) :
    Continuous (fun x => gaussianProgramSmoothedBank φ a (s x) τ (v x) i) :=
  hφ.comp ((continuous_finsetSum _ (fun j _ => (hs j).const_mul _)).prodMk
    (Real.lipschitzWith_toNNReal.continuous.comp (hv.const_mul _)))

theorem gaussian_program_latent_row_energy (a : I → R → ℝ) (K : ℝ)
    (hGram : ∀ c : R → ℝ,
      squareEnergy (fun i => rowLinear (a i) c)/(Fintype.card I:ℝ) ≤ K*squareEnergy c) :
    (∑ i, squareEnergy (a i))/(Fintype.card I:ℝ) ≤ K*(Fintype.card R:ℝ) := by
  classical
  have h (j : R) : (∑ i, (a i j)^2)/(Fintype.card I:ℝ) ≤ K := by
    let e (k : R) : ℝ := if k = j then 1 else 0
    have he : squareEnergy e = 1 := by
      unfold squareEnergy e
      simp
    have hz (i : I) : rowLinear (a i) e = a i j := by
      unfold rowLinear e
      simp [mul_ite]
    have hs := hGram e
    rw [he,mul_one] at hs
    simpa only [hz,squareEnergy] using hs
  unfold squareEnergy
  rw [Finset.sum_comm,Finset.sum_div]
  exact (Finset.sum_le_sum (fun j _ => h j)).trans_eq (by simp [mul_comm])

theorem gaussian_program_state_propagation
    (ξ : Measure X) [IsProbabilityMeasure ξ] (hI : 0 < Fintype.card I)
    (b : J → EuclideanSpace ℝ I) (hb : Orthonormal ℝ b)
    (a : I → R → ℝ) (F G : X → R → ℝ) (v w : X → ℝ)
    (hV : ∀ x, 0 ≤ v x) (hW : ∀ x, 0 ≤ w x)
    (hF : ∀ j, MemLp (fun x => F x j-G x j) 2 ξ) (hD : MemLp (fun x => v x-w x) 2 ξ)
    {τ K : ℝ} (hτ : 0 ≤ τ) (hτ₁ : τ ≤ 1)
    (hGram : ∀ c : R → ℝ,
      squareEnergy (fun i => rowLinear (a i) c)/(Fintype.card I:ℝ) ≤ K*squareEnergy c) :
    let ψ (x : X) := gaussianProgramSmoothedBank Real.tanh a (F x) τ (v x)
    let ψ' (x : X) := gaussianProgramSmoothedBank Real.tanh a (G x) τ (w x)
    let χ (x : X) := gaussianProgramSmoothedBank (fun z => (Real.tanh z)^2) a (F x) τ (v x)
    let χ' (x : X) := gaussianProgramSmoothedBank (fun z => (Real.tanh z)^2) a (G x) τ (w x)
    let D := K*(∫ x, squareEnergy (fun j => F x j-G x j) ∂ξ)+(∫ x, (v x-w x)^2 ∂ξ)
    (∫ x, squareEnergy (fun j => gaussianProgramFactor b (ψ x) j-gaussianProgramFactor b (ψ' x) j) ∂ξ) ≤ 2*D ∧
    (∫ x, (gaussianProgramVariance b (ψ x) (χ x)-gaussianProgramVariance b (ψ' x) (χ' x))^2 ∂ξ) ≤ 32*D := by
  intro ψ ψ' χ χ' D
  let E (x : X) := K*squareEnergy (fun j => F x j-G x j)+(v x-w x)^2
  have hAt (x : X) :
      squareEnergy (fun j => gaussianProgramFactor b (ψ x) j-gaussianProgramFactor b (ψ' x) j) ≤ 2*E x ∧
      (gaussianProgramVariance b (ψ x) (χ x)-gaussianProgramVariance b (ψ' x) (χ' x))^2 ≤ 32*E x := by
    let m (i : I) := rowLinear (a i) (F x)
    let n (i : I) := rowLinear (a i) (G x)
    let s := (τ^2*v x).toNNReal
    let t := (τ^2*w x).toNNReal
    have h := gaussian_program_tanh_propagation hI b hb m n s t
    have hRow (i : I) : m i-n i = rowLinear (a i) (fun j => F x j-G x j) := by
      unfold m n rowLinear
      simp only [mul_sub,Finset.sum_sub_distrib]
    have hM : (∑ i, (m i-n i)^2)/(Fintype.card I:ℝ) ≤ K*squareEnergy (fun j => F x j-G x j) := by
      simp_rw [hRow]
      exact hGram _
    have hτ₂ : τ^2 ≤ 1 := (pow_le_pow_left₀ hτ hτ₁ 2).trans_eq (by norm_num)
    have hZ : ((s:ℝ)-(t:ℝ))^2 ≤ (v x-w x)^2 := by
      unfold s t
      rw [Real.coe_toNNReal _ (mul_nonneg (sq_nonneg _) (hV x)),
        Real.coe_toNNReal _ (mul_nonneg (sq_nonneg _) (hW x)),← mul_sub,mul_pow]
      exact mul_le_of_le_one_left (sq_nonneg _) ((pow_le_pow_left₀ (sq_nonneg _) hτ₂ 2).trans_eq (by norm_num))
    have hTot : (∑ i, (m i-n i)^2)/(Fintype.card I:ℝ)+((s:ℝ)-(t:ℝ))^2 ≤ E x :=
      add_le_add hM hZ
    exact ⟨h.1.trans (mul_le_mul_of_nonneg_left hTot (by norm_num)),
      h.2.trans (mul_le_mul_of_nonneg_left hTot (by norm_num))⟩
  have hSq : Integrable (fun x => squareEnergy (fun j => F x j-G x j)) ξ :=
    integrable_finsetSum _ (fun j _ => (hF j).integrable_sq)
  have hInt : Integrable E ξ := (hSq.const_mul K).add hD.integrable_sq
  have hEq : (∫ x,E x ∂ξ) = D := by
    unfold E D
    have h := integral_add (hSq.const_mul K) hD.integrable_sq
    change _ = (∫ x, K*squareEnergy (fun j => F x j-G x j) ∂ξ)+(∫ x,(v x-w x)^2 ∂ξ) at h
    rw [integral_const_mul] at h
    exact h
  constructor
  · have h := integral_mono_of_nonneg (ae_of_all _ (fun _ => squareEnergy_nonneg _))
      (hInt.const_mul 2) (ae_of_all _ (fun x => (hAt x).1))
    change _ ≤ ∫ x,2*E x ∂ξ at h
    rwa [integral_const_mul,hEq] at h
  · have h := integral_mono_of_nonneg (ae_of_all _ (fun _ => sq_nonneg _))
      (hInt.const_mul 32) (ae_of_all _ (fun x => (hAt x).2))
    change _ ≤ ∫ x,32*E x ∂ξ at h
    rwa [integral_const_mul,hEq] at h

omit [MeasurableSpace X] [Fintype J] in
theorem gaussian_program_terminal_perturbation
    (hI : 0 < Fintype.card I) (a : I → R → ℝ)
    (F G : R → ℝ) (v w c : ℝ) (u : I → ℝ) (hv : 0 ≤ v) (hw : 0 ≤ w)
    {τ K : ℝ} (hτ : 0 ≤ τ) (hτ₁ : τ ≤ 1)
    (hGram : ∀ t : R → ℝ,
      squareEnergy (fun i => rowLinear (a i) t)/(Fintype.card I:ℝ) ≤ K*squareEnergy t)
    (hu : squareEnergy u/(Fintype.card I:ℝ) ≤ c) :
    (((∑ i, u i*(gaussianProgramSmoothedBank Real.tanh a F τ v i-
      gaussianProgramSmoothedBank Real.tanh a G τ w i))/(Fintype.card I:ℝ)))^2 ≤
      2*c*(K*squareEnergy (fun j => F j-G j)+(v-w)^2) := by
  let m (i : I) := rowLinear (a i) F
  let n (i : I) := rowLinear (a i) G
  let s := (τ^2*v).toNNReal
  let t := (τ^2*w).toNNReal
  let d (i : I) := gaussianProgramSmoothedBank Real.tanh a F τ v i-
    gaussianProgramSmoothedBank Real.tanh a G τ w i
  let N := (Fintype.card I:ℝ)
  have hN : 0 < N := Nat.cast_pos.mpr hI
  have hτ₂ : τ^2 ≤ 1 := (pow_le_pow_left₀ hτ hτ₁ 2).trans_eq (by norm_num)
  have hZ : ((s:ℝ)-(t:ℝ))^2 ≤ (v-w)^2 := by
    unfold s t
    rw [Real.coe_toNNReal _ (mul_nonneg (sq_nonneg _) hv),
      Real.coe_toNNReal _ (mul_nonneg (sq_nonneg _) hw),← mul_sub,mul_pow]
    exact mul_le_of_le_one_left (sq_nonneg _) ((pow_le_pow_left₀ (sq_nonneg _) hτ₂ 2).trans_eq (by norm_num))
  have hM (i : I) : m i-n i = rowLinear (a i) (fun j => F j-G j) := by
    unfold m n rowLinear
    simp only [mul_sub,Finset.sum_sub_distrib]
  have hD (i : I) : (d i)^2 ≤ 2*((m i-n i)^2+(v-w)^2) := by
    have h := gaussian_tanh_mean_lipschitz (m i) (n i) s t
    change |d i| ≤ _ at h
    have he := pow_le_pow_left₀ (abs_nonneg _) h 2
    rw [sq_abs] at he
    have hQ : (d i)^2 ≤ 2*((m i-n i)^2+((s:ℝ)-(t:ℝ))^2) := by
      rw [← sq_abs (m i-n i),← sq_abs ((s:ℝ)-(t:ℝ))]
      nlinarith only [he,sq_nonneg (|m i-n i|-|(s:ℝ)-(t:ℝ)|/2),sq_nonneg (|(s:ℝ)-(t:ℝ)|)]
    linarith only [hQ,hZ]
  have hSum : squareEnergy d/N ≤ 2*(K*squareEnergy (fun j => F j-G j)+(v-w)^2) := by
    unfold squareEnergy at ⊢
    apply (div_le_div_of_nonneg_right (Finset.sum_le_sum (fun i _ => hD i)) hN.le).trans
    have hEx : (∑ i, 2*((m i-n i)^2+(v-w)^2))/N =
        2*((∑ i, (m i-n i)^2)/N+(v-w)^2) := by
      simp only [← Finset.mul_sum,Finset.sum_add_distrib,Finset.sum_const,Finset.card_univ,nsmul_eq_mul,N]
      field_simp
    rw [hEx]
    simp_rw [hM]
    have h := hGram (fun j => F j-G j)
    unfold squareEnergy at h
    linarith only [h]
  have hC := Finset.sum_mul_sq_le_sq_mul_sq Finset.univ u d
  change (∑ i,u i*d i)^2 ≤ squareEnergy u*squareEnergy d at hC
  have hP := div_le_div_of_nonneg_right hC (sq_nonneg N)
  change ((∑ i,u i*d i)/N)^2 ≤ _
  rw [div_pow]
  apply hP.trans
  have h₀ : 0 ≤ c := (div_nonneg (squareEnergy_nonneg _) hN.le).trans hu
  have h' := mul_le_mul hu hSum (div_nonneg (squareEnergy_nonneg _) hN.le) h₀
  change squareEnergy u/N*(squareEnergy d/N) ≤ _ at h'
  rw [div_mul_div_comm,← pow_two] at h'
  exact h'.trans_eq (by ring)

end
end NeuralGeneralization.Agnostic
