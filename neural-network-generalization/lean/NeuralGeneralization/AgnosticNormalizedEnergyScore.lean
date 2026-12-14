import NeuralGeneralization.AgnosticAdaptiveReluCapacity

/-! Geometry of output normalization. The map on weights below is used
only to compare function classes and prove continuity. Statistical priors
are always taken on the original weights. -/
namespace NeuralGeneralization.Agnostic
open MeasureTheory ConcreteModel BatchTwoContinuous SquaredSampling
open scoped BigOperators
noncomputable section

def contractReadout {d N r : ℕ} (a : ℝ) (w : Weights d N r) : Weights d N r
  | Sum.inl j => w (Sum.inl j)
  | Sum.inr (Sum.inl j) => w (Sum.inr (Sum.inl j))
  | Sum.inr (Sum.inr j) => a*w (Sum.inr (Sum.inr j))

theorem contract_readout_output {d N r : ℕ} (a : ℝ) (φ : ℝ → ℝ)
    (w : Weights d N r) (x : RealInput d) :
    output φ (contractReadout a w) x = a*output φ w x := by
  unfold output
  rw [Finset.mul_sum]
  exact Finset.sum_congr rfl fun i _ => mul_assoc _ _ _

theorem contract_readout_continuous {d N r : ℕ} (a : ℝ) :
    Continuous (contractReadout (d := d) (N := N) (r := r) a) := by
  apply continuous_pi
  rintro (j | (j | j))
  · exact continuous_apply _
  · exact continuous_apply _
  · exact (continuous_apply _).const_mul _

theorem contract_readout_energy {d N r : ℕ} {a : ℝ} (ha : |a| ≤ 1) (w : Weights d N r) :
    weightedSquaredNorm (contractReadout a w) ≤ weightedSquaredNorm w := by
  unfold weightedSquaredNorm
  apply add_le_add (le_refl _)
  apply mul_le_mul_of_nonneg_left _ (Nat.cast_nonneg _)
  apply Finset.sum_le_sum
  intro j _
  change (a*w (Sum.inr (Sum.inr j)))^2 ≤ _
  rw [mul_pow]
  exact mul_le_of_le_one_left (sq_nonneg _) ((sq_le_one_iff_abs_le_one _).2 ha)

def contractAdaptiveReadout {d r : ℕ} (a : ℝ) (w : AdaptiveReluWeights d r) : AdaptiveReluWeights d r :=
  ⟨w.1,contractReadout a w.2⟩

theorem contract_adaptive_readout_continuous {d r : ℕ} (a : ℝ) :
    Continuous (contractAdaptiveReadout (d := d) (r := r) a) :=
  continuous_sigma_iff.mpr fun _ => continuous_sigmaMk.comp (contract_readout_continuous a)

/-- Both the clipped-input and ordinary-input full-energy classes are
closed under contraction of the last affine map at every hidden depth. -/
theorem normalized_network_rademacher {d r m : ℕ} (φ : ℝ → ℝ) (X : RealInput d → RealInput d)
    {a q : ℝ} (ha : |a| ≤ 1) (hq : 0 ≤ q) (x : Fin m → RealInput d) {B : ℝ}
    (hB : ∀ w : {w : AdaptiveReluWeights d r // adaptiveReluEnergy w ≤ q},
      ∀ j, |output φ w.val.2 (X (x j))| ≤ B) :
    absoluteRad (fun w : {w : AdaptiveReluWeights d r // adaptiveReluEnergy w ≤ q} =>
        fun z => a*output φ w.val.2 (X z)) x ≤
      absoluteRad (fun w : {w : AdaptiveReluWeights d r // adaptiveReluEnergy w ≤ q} =>
        fun z => output φ w.val.2 (X z)) x := by
  let W := {w : AdaptiveReluWeights d r // adaptiveReluEnergy w ≤ q}
  letI : Nonempty W := ⟨⟨⟨⟨1,Nat.zero_lt_one⟩,0⟩,by simpa [adaptiveReluEnergy,weightedSquaredNorm] using hq⟩⟩
  let I (w : W) : W := ⟨contractAdaptiveReadout a w.val,(contract_readout_energy ha w.val.2).trans w.prop⟩
  simpa only [I,contractAdaptiveReadout,contract_readout_output] using
    absoluteRad_subclass_le (fun w : W => fun z => output φ w.val.2 (X z)) I x hB

end
end NeuralGeneralization.Agnostic
