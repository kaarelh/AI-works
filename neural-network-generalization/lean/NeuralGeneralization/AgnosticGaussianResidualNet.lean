import NeuralGeneralization.AgnosticGaussianResidualNorm
import NeuralGeneralization.EuclideanNet

/-! A sphere-net upgrade of the conditional Gaussian residual estimate.
The coefficients may be selected from the realized residual matrix. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set GaussianTail
open BatchTwoContinuousDepthCritical (rowLinear)
open scoped BigOperators ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 3000000

private theorem seminorm_quarter_net_le {V : Type*} [NormedAddCommGroup V] [NormedSpace ℝ V]
    (q : V → ℝ) (hqAdd : ∀ x y, q (x+y) ≤ q x+q y) (hqScale : ∀ x, q ((4:ℝ) • x) = 4*q x)
    (s : Finset V) (hNet : ∀ x : V, ‖x‖ ≤ 1 → ∃ y ∈ s, dist x y ≤ (1/4:ℝ))
    {K U : ℝ} (hBound : ∀ x, ‖x‖ ≤ 1 → q x ≤ K) (hU : 0 ≤ U)
    (hOn : ∀ y ∈ s, q y ≤ U) (x : V) (hx : ‖x‖ ≤ 1) : q x ≤ 2*U := by
  let H := q '' {x | ‖x‖ ≤ 1}
  let M := sSup H
  have hNonempty : H.Nonempty := ⟨q 0,0,by simp,rfl⟩
  have hBdd : BddAbove H := ⟨K,by rintro _ ⟨y,hy,rfl⟩; exact hBound y hy⟩
  have hM (y : V) (hy : ‖y‖ ≤ 1) : q y ≤ M := le_csSup hBdd ⟨y,hy,rfl⟩
  have hMle : M ≤ U+M/4 := by
    apply csSup_le hNonempty
    rintro _ ⟨z,hz,rfl⟩
    obtain ⟨y,hy,hzy⟩ := hNet z hz
    have hE : ‖(4:ℝ) • (z-y)‖ ≤ 1 := by
      rw [norm_smul,Real.norm_of_nonneg (by norm_num)]
      rw [dist_eq_norm] at hzy
      linarith only [hzy]
    have hD := hM _ hE
    rw [hqScale] at hD
    have hz' := hqAdd y (z-y)
    rw [add_sub_cancel] at hz'
    linarith only [hz',hOn y hy,hD]
  exact (hM x hx).trans (by linarith only [hMle,hU])

theorem gaussian_residual_norm_uniform_tail_at_net {I J X : Type*}
    [Fintype I] [Fintype J] [MeasurableSpace X]
    (ξ : Measure X) [IsProbabilityMeasure ξ] (hN : 0 < Fintype.card I)
    (φ : ℝ → ℝ) (hφ : LipschitzWith 1 φ) (hBound : ∀ v, |φ v| ≤ 1)
    (A : X → J → ℝ) (hA : ∀ j, Measurable (fun x => A x j))
    (b : I → X → ℝ) (hb : ∀ i, Measurable (b i))
    {τ a : ℝ} (hτ : 0 ≤ τ) (ha : 0 < a)
    (hQ : ∀ x, squareEnergy (A x) ≤ τ^2)
    (hV : ∀ v : J → ℝ, (∫ x, (rowLinear (A x) v)^2 ∂ξ) ≤ a^2*squareEnergy v)
    (s : Finset (EuclideanSpace ℝ I)) (hCard : s.card ≤ 9^Fintype.card I)
    (hUnit : ∀ c ∈ s, ‖c‖ ≤ 1)
    (hNet : ∀ c : EuclideanSpace ℝ I, ‖c‖ ≤ 1 → ∃ v ∈ s, dist c v ≤ (1/4:ℝ))
    {t : ℝ} (ht : 0 ≤ t) :
    let B : Set (I × J → ℝ) := ⋃ c : s,
      {g | 2*τ/Real.sqrt (Fintype.card I)+t < gaussianResidualNorm ξ φ A b g c.val.ofLp}
    MeasurableSet B ∧
      (isotropic 1).real B ≤ 2*9^(Fintype.card I)*Real.exp (-((Fintype.card I:ℝ)*t^2)/(4*a^2)) ∧
      ∀ g ∉ B, ∀ c : I → ℝ, squareEnergy c ≤ 1 →
        gaussianResidualNorm ξ φ A b g c ≤ 2*(2*τ/Real.sqrt (Fintype.card I)+t) := by
  classical
  intro B
  let V := EuclideanSpace ℝ I
  let N := (Fintype.card I:ℝ)
  let E := Real.exp (-(N*t^2)/(4*a^2))
  let U := 2*τ/Real.sqrt N+t
  have hN₀ : 0 < N := Nat.cast_pos.mpr hN
  have hU : 0 ≤ U := by unfold U; positivity
  let F (c : V) : Set (I × J → ℝ) := {g | U < gaussianResidualNorm ξ φ A b g c.ofLp}
  have hF (c : V) : MeasurableSet (F c) := measurableSet_lt measurable_const
    (gaussianResidualNorm_measurable ξ φ hφ.continuous.measurable A hA b hb c.ofLp)
  have hNrm (c : V) : squareEnergy c.ofLp = ‖c‖^2 := (EuclideanSpace.real_norm_sq_eq c).symm
  have hTail (c : V) (hc : c ∈ s) : (isotropic 1).real (F c) ≤ 2*E := by
    have h := pow_le_pow_left₀ (norm_nonneg c) (hUnit c hc) 2
    rw [one_pow,← hNrm] at h
    exact gaussian_residual_norm_fixed_tail ξ hN φ hφ hBound A hA b hb hτ ha hQ hV _ h ht
  refine ⟨MeasurableSet.iUnion (fun c : s => hF c),?_,?_⟩
  · calc
      _ ≤ ∑ c : s, (isotropic 1).real (F c) := measureReal_iUnion_fintype_le _
      _ ≤ ∑ _c : s, 2*E := Finset.sum_le_sum (fun c _ => hTail c c.prop)
      _ = (s.card:ℝ)*(2*E) := by simp
      _ ≤ (9:ℝ)^(Fintype.card I)*(2*E) :=
        mul_le_mul_of_nonneg_right (by exact_mod_cast hCard) (by unfold E; positivity)
      _ = _ := by unfold E N; ring
  intro g hg c hc
  let q (v : V) := gaussianResidualNorm ξ φ A b g v.ofLp
  let r (v : V) := gaussianResidualSum φ A b g v.ofLp
  have hr (v : V) : MemLp (r v) 2 ξ :=
    gaussianResidualSum_memLp ξ φ hφ.continuous.measurable hBound A hA b hb g v.ofLp
  have hAdd (v w : V) : q (v+w) ≤ q v+q w := by
    have he (x : X) : r (v+w) x = r v x+r w x := by
      change gaussianResidualSum φ A b g (fun i => v i+w i) x = _
      unfold r gaussianResidualSum
      simp only [add_mul,Finset.sum_add_distrib,add_div]
    change Real.sqrt (∫ x, (r (v+w) x)^2 ∂ξ) ≤ _
    simp only [he]
    exact sqrt_integral_sq_triangle ξ (r v) (r w) (hr v) (hr w)
  have hScale (v : V) : q ((4:ℝ) • v) = 4*q v := by
    have he (x : X) : r ((4:ℝ) • v) x = 4*r v x := by
      change gaussianResidualSum φ A b g (fun i => 4*v i) x = _
      unfold r gaussianResidualSum
      rw [← mul_div_assoc,Finset.mul_sum]
      simp only [mul_assoc]
    change Real.sqrt (∫ x, (r ((4:ℝ) • v) x)^2 ∂ξ) = _
    simp only [he,mul_pow,integral_const_mul]
    rw [Real.sqrt_mul (by norm_num : (0:ℝ) ≤ 4^2),Real.sqrt_sq (by norm_num : (0:ℝ) ≤ 4)]
    rfl
  have hBd (v : V) (hv : ‖v‖ ≤ 1) : q v ≤ 2*N/Real.sqrt N := by
    let K := 2*N/Real.sqrt N
    have hK : 0 ≤ K := by unfold K; positivity
    have hP : squareEnergy v.ofLp ≤ 1 := by
      rw [hNrm]
      simpa only [one_pow] using pow_le_pow_left₀ (norm_nonneg _) hv 2
    have hEach (i : I) : |v i| ≤ 1 := by
      apply (sq_le_sq₀ (abs_nonneg _) zero_le_one).mp
      rw [sq_abs,one_pow]
      exact (Finset.single_le_sum (fun j _ => sq_nonneg (v j)) (Finset.mem_univ i)).trans hP
    have hm : (∑ i, |v i|) ≤ N := by
      calc
        _ ≤ ∑ _i : I, (1:ℝ) := Finset.sum_le_sum (fun i _ => hEach i)
        _ = _ := by simp [N]
    have hpt (x : X) : |r v x| ≤ K :=
      (gaussianResidualSum_abs_le φ hBound A b g v.ofLp x).trans
        (div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_left hm (by norm_num)) (Real.sqrt_nonneg _))
    have h := integral_mono (hr v).integrable_sq (integrable_const (K^2)) (fun x => by
      simpa only [sq_abs] using pow_le_pow_left₀ (abs_nonneg _) (hpt x) 2)
    have hEq : (∫ _x : X, K^2 ∂ξ) = K^2 := by simp
    rw [hEq] at h
    exact (Real.sqrt_le_iff).2 ⟨hK,h⟩
  have hOn (v : V) (hv : v ∈ s) : q v ≤ U := by
    apply le_of_not_gt
    intro he
    exact hg (mem_iUnion.2 ⟨⟨v,hv⟩,he⟩)
  let v : V := WithLp.toLp 2 c
  have hv : ‖v‖ ≤ 1 := by
    apply (sq_le_sq₀ (norm_nonneg _) zero_le_one).mp
    rw [one_pow,← hNrm]
    exact hc
  exact seminorm_quarter_net_le q hAdd hScale s hNet hBd hU hOn v hv

theorem gaussian_residual_norm_uniform_tail {I J X : Type*} [Fintype I] [Fintype J] [MeasurableSpace X]
    (ξ : Measure X) [IsProbabilityMeasure ξ] (hN : 0 < Fintype.card I)
    (φ : ℝ → ℝ) (hφ : LipschitzWith 1 φ) (hBound : ∀ v, |φ v| ≤ 1)
    (A : X → J → ℝ) (hA : ∀ j, Measurable (fun x => A x j))
    (b : I → X → ℝ) (hb : ∀ i, Measurable (b i))
    {τ a : ℝ} (hτ : 0 ≤ τ) (ha : 0 < a)
    (hQ : ∀ x, squareEnergy (A x) ≤ τ^2)
    (hV : ∀ v : J → ℝ, (∫ x, (rowLinear (A x) v)^2 ∂ξ) ≤ a^2*squareEnergy v)
    {t : ℝ} (ht : 0 ≤ t) :
    ∃ B : Set (I × J → ℝ), MeasurableSet B ∧
      (isotropic 1).real B ≤ 2*9^(Fintype.card I)*Real.exp (-((Fintype.card I:ℝ)*t^2)/(4*a^2)) ∧
      ∀ g ∉ B, ∀ c : I → ℝ, squareEnergy c ≤ 1 →
        gaussianResidualNorm ξ φ A b g c ≤ 2*(2*τ/Real.sqrt (Fintype.card I)+t) := by
  obtain ⟨s,hCard,hUnit,hNet⟩ := exists_quarter_net (EuclideanSpace.basisFun I ℝ).toBasis.addHaar
  simp only [finrank_euclideanSpace] at hCard
  exact ⟨_,gaussian_residual_norm_uniform_tail_at_net ξ hN φ hφ hBound A hA b hb
    hτ ha hQ hV s hCard hUnit hNet ht⟩

end
end NeuralGeneralization.Agnostic
