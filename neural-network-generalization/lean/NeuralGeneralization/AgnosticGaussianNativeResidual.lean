import NeuralGeneralization.AgnosticGaussianNativeLayer
import NeuralGeneralization.AgnosticGaussianProgramResidual
import NeuralGeneralization.AgnosticGaussianLatentGram

/-! Conditional residual control for the next hidden layer of the actual
network, with the physical prior scale `σ = τ / √N`. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set ConcreteModel BatchTwoContinuous InnerProductSpace
open BatchTwoContinuousDepthCritical (rowLinear)
open scoped BigOperators NNReal ENNReal RealInnerProductSpace

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 5600000

def gaussianNativeNormalizedPrefix {d N r : ℕ} (w : Weights d N r)
    (t : ℕ) (x : RealInput d) (i : Fin N) : ℝ :=
  gaussianNativeHiddenPrefix Real.tanh w x t i/Real.sqrt N

theorem gaussian_native_normalized_prefix_energy {d N r : ℕ} (hN : 0 < N)
    (w : Weights d N r) (s : ℕ) (x : RealInput d) :
    squareEnergy (gaussianNativeNormalizedPrefix w s x) ≤ 1 := by
  have hR : (0:ℝ) < N := Nat.cast_pos.mpr hN
  unfold squareEnergy gaussianNativeNormalizedPrefix
  simp only [div_pow,Real.sq_sqrt hR.le,← Finset.sum_div]
  apply (div_le_one hR).mpr
  have h := Finset.sum_le_sum (s := Finset.univ) (fun (i : Fin N) _ =>
    (sq_le_one_iff_abs_le_one _).2 (gaussian_native_hidden_prefix_bound Real.tanh
      (fun z => (Real.abs_tanh_lt_one z).le) w x s i))
  exact h.trans_eq (by simp)

theorem gaussian_native_normalized_prefix_joint_continuous {d N r : ℕ} (s : Fin r) (i : Fin N) :
    Continuous (fun z : GaussianOtherWeights d N r s × RealInput d =>
      gaussianNativeNormalizedPrefix (gaussianNativeZeroExtend s z.1) s.val z.2 i) :=
  ((gaussian_native_hidden_prefix_continuous tanh_lipschitzWith.continuous s.val i).comp
    (((gaussian_native_zero_extend_continuous s).comp continuous_fst).prodMk continuous_snd)).div_const _

theorem gaussian_native_hidden_residual {d N r : ℕ} (hN : 0 < N) (s : Fin r)
    (ξ : Measure (RealInput d)) [IsProbabilityMeasure ξ]
    {τ η K : ℝ} (hτ : 0 < τ) (hτ₁ : τ ≤ 1) (hη : 0 < η) (hK : 1 ≤ K) :
    let σ := τ/Real.sqrt N
    ∃ (m : ℕ) (b : Fin m → OrthonormalBasis (Fin N) ℝ (EuclideanSpace ℝ (Fin N)))
      (p : Fin m → Finset (Fin N)) (f : Weights d N r → Fin m),
      (∀ k, ((p k).card:ℝ) ≤ 4/η) ∧ (∀ k, MeasurableSet {w | f w = k}) ∧
      ∃ e : ∀ k : Fin m, (Fin N × Fin N → ℝ) ≃ᵐ
          (Fin N × {j // j ∈ p k} → ℝ) × (Fin N × {j // j ∉ p k} → ℝ),
        (∀ k (g : Fin N × Fin N → ℝ) i (j : p k),
          (e k g).1 (i,j) = ⟪b k j.val,WithLp.toLp 2 (fun j => g (i,j))⟫) ∧
        ∃ B : Set (Weights d N r), MeasurableSet B ∧
          (smallPrior d N r σ).real B ≤ 2*Real.exp (-(N:ℝ)*K/τ^2) ∧
          ∀ w, let A := gaussianNativeNormalizedPrefix w s.val
            let y := e (f w) (gaussianNativeLayerSplit s σ w).2
            let F := gaussianFeatureResidualCoordinates τ (b (f w)) (p (f w)) A
            let M := gaussianFeatureLatentShift τ (b (f w)) (p (f w)) A y.1
            (∀ i x, gaussianNativeHiddenPrefix Real.tanh w x (s.val+1) i =
              gaussianShiftedFeature Real.tanh F (M i) (fun j => y.2 (i,j)) x) ∧
            (w ∉ B →
              (∀ c : Fin N → ℝ, squareEnergy c ≤ 1 →
                gaussianResidualNorm ξ Real.tanh F M y.2 c ≤
                  20*(τ/Real.sqrt N+Real.sqrt (η*(K+1)))) ∧
              Real.sqrt (∫ x,(gaussianResidualDiagonal Real.tanh F M y.2 x)^2 ∂ξ) ≤
                20*(τ/Real.sqrt N+Real.sqrt (η*K))) := by
  intro σ
  let W := GaussianOtherWeights d N r s
  let A (w : W) := gaussianNativeNormalizedPrefix (gaussianNativeZeroExtend s w) s.val
  have hN' : 0 < Fintype.card (Fin N) := by simpa only [Fintype.card_fin] using hN
  have hs : 0 < Real.sqrt N := Real.sqrt_pos.2 (Nat.cast_pos.mpr hN)
  have hσ : 0 < σ := div_pos hτ hs
  have hA (j : Fin N) : Measurable (fun p : W × RealInput d => A p.1 p.2 j) :=
    (gaussian_native_normalized_prefix_joint_continuous s j).measurable
  have hQ (w : W) (x : RealInput d) : squareEnergy (A w x) ≤ 1 :=
    gaussian_native_normalized_prefix_energy hN _ _ _
  have hL (w : W) (j : Fin N) : MemLp (fun x => A w x j) 2 ξ := by
    apply (memLp_const (1:ℝ)).mono' ((hA j).comp (measurable_const.prodMk measurable_id)).aestronglyMeasurable
    apply ae_of_all
    intro x
    rw [Real.norm_eq_abs]
    apply (sq_le_one_iff_abs_le_one _).1
    exact (Finset.single_le_sum (fun i _ => sq_nonneg (A w x i)) (Finset.mem_univ j)).trans (hQ w x)
  obtain ⟨m,b,p,f,hCard,hf,e,_,hCoord,hId,B,hB,hProb,hGood⟩ :=
    gaussian_conditional_projected_layer ξ (gaussianOtherWeightsLaw d N r s σ) hN'
      Real.tanh tanh_lipschitzWith (fun x => (Real.abs_tanh_lt_one x).le) A hA hL hQ hτ hτ₁ hη hK
  let S := gaussianNativeLayerSplit (d := d) (N := N) s σ
  have hS : MeasurePreserving S (smallPrior d N r σ) ((gaussianOtherWeightsLaw d N r s σ).prod (isotropic 1)) :=
    gaussian_native_layer_split_law s hσ
  refine ⟨m,b,p,fun w => f (S w).1,hCard,fun k => (hf k).preimage
    (measurable_fst.comp hS.measurable),e,hCoord,S ⁻¹' B,hB.preimage hS.measurable,?_,?_⟩
  · have hEq : (smallPrior d N r σ).real (S ⁻¹' B) =
        ((gaussianOtherWeightsLaw d N r s σ).prod (isotropic 1)).real B := by
      rw [measureReal_def,← Measure.map_apply hS.measurable hB,hS.map_eq,← measureReal_def]
    simpa only [hEq,Fintype.card_fin] using hProb
  · intro w
    let A₀ := gaussianNativeNormalizedPrefix w s.val
    have hEq : A (S w).1 = A₀ := by
      funext x i
      unfold A A₀ gaussianNativeNormalizedPrefix
      rw [show (S w).1 = fun i => w i.val from rfl,
        gaussian_native_hidden_prefix_remove_layer Real.tanh w x s le_rfl]
    have hScale : τ*(σ⁻¹)/Real.sqrt N = 1 := by
      change τ*(τ/Real.sqrt N)⁻¹/Real.sqrt N = 1
      field_simp [hτ.ne',hs.ne']
    constructor
    · intro i x
      rw [gaussian_native_hidden_prefix_succ]
      unfold gaussianShiftedFeature
      have h := hId (S w).1 (S w).2 i x
      rw [hEq] at h
      apply congrArg Real.tanh
      rw [← h]
      unfold rowLinear A₀ gaussianNativeNormalizedPrefix
      rw [Finset.mul_sum]
      apply Finset.sum_congr rfl
      intro j _
      change w (.inr (.inl (s,i,j))) * gaussianNativeHiddenPrefix Real.tanh w x s.val j =
        τ*(gaussianNativeHiddenPrefix Real.tanh w x s.val j/Real.sqrt N*
          (σ⁻¹*w (.inr (.inl (s,i,j)))))
      calc
        _ = (τ*(σ⁻¹)/Real.sqrt N)*(w (.inr (.inl (s,i,j)))*
            gaussianNativeHiddenPrefix Real.tanh w x s.val j) := by rw [hScale,one_mul]
        _ = _ := by ring
    · intro hw
      have h := hGood (S w).1 (S w).2 hw
      rw [hEq] at h
      simpa only [Fintype.card_fin] using h

end
end NeuralGeneralization.Agnostic
