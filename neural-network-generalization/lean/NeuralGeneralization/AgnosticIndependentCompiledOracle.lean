import NeuralGeneralization.AgnosticIndependentCompilerCost
import NeuralGeneralization.AgnosticIndependentQuantizedOracle

/-! A uniform finite-sample oracle for arbitrary compiled programs. The
bound uses their active parameter count and logarithmic learner width. -/
namespace NeuralGeneralization.Agnostic
open ConcreteModel CountingGate BatchTwoContinuous MeasureTheory ProbabilityTheory Set
open scoped BigOperators
noncomputable section
set_option backward.isDefEq.respectTransparency false

theorem independent_compiled_expected_risk {c p θ K : ℝ} (hc : 0 < c) (hp : 2 < p) (hθ : 0 < θ) (hK : 0 < K) :
    ∃ A m₀ C : ℝ, 1 ≤ A ∧ 0 < m₀ ∧ 0 < C ∧ ∀ {d J r S N n : ℕ}, 0 < d → 0 < n →
      ∀ (P : RawCountingTrace (d*J) r) (sh : Fin d → ℝ), (∀ i, |sh i| ≤ 1/2) →
      d*(J+1) ≤ S+1 → (∀ j, 0 < P.width j ∧ P.width j ≤ S+1) → S+1 ≤ N →
      (∀ i, (P.first i).fanIn ≤ S ∧ (P.first i).threshold ≤ S+1) →
      (∀ s i, (P.internal s i).fanIn ≤ S ∧ (P.internal s i).threshold ≤ S+1) →
      ∀ (v : Fin (P.width (Fin.last r)) → ℝ) (b : ℝ) {ρ ζ M : ℝ},
      0 < ρ → ρ ≤ 1/4 → 0 < ζ → ζ ≤ 1 → 1 ≤ M → |b|+readoutVariation v ≤ 3*M →
      let H := rawQuantizedDepth J r
      let τ := rawQuantizerScale J ρ
      let T := rawQuantizedMarkerTeacher P sh τ (rawQuantizerGain ρ (rawQuantizedBitTolerance J S ρ ζ)) (rawCountingGain S ζ) v b
      let z := fun (w : IndependentDenseLatents d N H) (x : RawInputCube d) => independentDenseOutput w x.val
      let μ := independentNetworkPrior (independentFanIn d N H) N c p θ
      let s := (n:ℝ)^(1/3:ℝ)
      let temp := 256*(m₀*s)^2
      let cost := A*(sharedRawMarkerCount T:ℝ)*(1+Real.log (rawQuantizedResourceArgument d S J ζ M ρ)+Real.log ((N:ℝ)+2))+6*M
      6*M ≤ m₀*s → ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
      Integrable (fun y => Real.exp (y.2^2/K^2)) D → (∫ y,Real.exp (y.2^2/K^2) ∂D) ≤ 2 →
      ∀ (g : RawInputCube d → ℝ), Measurable g → (∀ x, |g x| ≤ M) →
      ∀ (E : Set (RawInputCube d)) (u ξ : ℝ), MeasurableSet E → 0 ≤ u →
      E ⊆ rawQuantizerGoodSet J sh ρ → D.real (Prod.fst ⁻¹' E)ᶜ ≤ ξ →
      (∀ x ∈ E, |P.idealReadout v b (rawQuantizedCube J sh x.val)-g x| ≤ u) →
      (∫ S₀, risk D (rawMean (gibbs μ (rawSampleLoss z S₀) temp) z) ∂iid D n) ≤
        (Real.sqrt (risk D g)+Real.sqrt ((M*ζ/4+u)^2+49*M^2*ξ))^2+(256*m₀^2*cost+C)/s := by
  obtain ⟨k,g,q,m₀,C,_,_,_,hm,hC,hOracle⟩ := independent_quantized_expected_risk hc hp hθ hK
  obtain ⟨A,hA,hCost⟩ := independent_compiler_entropy_bound (k := k) (g := g) (q := q) hc.le (by linarith only [hp] : 0 ≤ p) hθ.le
  refine ⟨A,m₀,C,hA,hm,hC,?_⟩
  intro d J r S N n hd hn P sh hSh hs hW hN hF₀ hF v b ρ ζ M hρ hρ₁ hζ hζ₁ hM hV H τ T z μ s temp cost hcap D _ hY hY₂ target ht hT E u ξ hE hu hGood hMass hApprox
  let δ := rawBitTolerance S ζ
  let G := rawCountingGain S ζ
  obtain ⟨hδ,hδ₁,hG,hExp,hFan⟩ := rawCountingGain_properties S hζ hζ₁
  obtain ⟨ha,haδ,ha₁⟩ := rawQuantizedBitTolerance_properties J S hρ hζ
  have hw j : T.width j ≤ S+1 := (rawQuantizedWidths_bounds P hd hs hW j).2
  let e (j) : Fin (T.width j) ↪ Fin N := Fin.castLEEmb ((hw j).trans hN)
  have hfan {i : ℕ} (hi : i ≤ S) : (i:ℝ)*δ ≤ 1/8 :=
    (mul_le_mul_of_nonneg_right (Nat.cast_le.mpr hi) hδ.le).trans hFan
  have hV' := (le_add_of_nonneg_left (abs_nonneg b)).trans hV
  have hM₀ : 0 ≤ M := zero_le_one.trans hM
  have hStat := hOracle (Nat.succ_pos S |>.trans_le hN) P sh hSh hρ hρ₁ ha ha₁ haδ (hδ₁.trans (by linarith))
    (zero_lt_one.trans_le hG) hExp (fun i => hfan (hF₀ i).1) (fun s i => hfan (hF s i).1) hM v b
    (by linarith only [hM,hV]) hw e D hY hY₂ target ht hT E hE (by simpa [Measure.real,Measure.map_apply measurable_fst hE.compl] using hMass)
    hGood hApprox hn hcap
  have hCost' := hCost P sh hSh hρ hρ₁ hζ hζ₁ hM hF₀ hF v b hV e
  have herr : δ+readoutVariation v*δ ≤ M*ζ/4 := by
    have h := mul_le_mul hV' hδ₁ hδ.le (show 0 ≤ 3*M by positivity)
    change readoutVariation v*δ ≤ 3*M*(ζ/16) at h
    change δ ≤ ζ/16 at hδ₁
    nlinarith only [h,hδ₁,mul_le_mul_of_nonneg_right hM hζ.le]
  have hApprox' := pow_le_pow_left₀ (show 0 ≤ δ+readoutVariation v*δ+u by positivity [readoutVariation_nonneg v])
    (add_le_add herr (le_refl u)) 2
  have hξ : 0 ≤ ξ := measureReal_nonneg.trans hMass
  have he := add_le_add hApprox' (le_refl ((7*M)^2*ξ))
  rw [show (7*M)^2 = 49*M^2 by ring] at he
  have hsqrt := pow_le_pow_left₀ (add_nonneg (Real.sqrt_nonneg (risk D target)) (Real.sqrt_nonneg _))
    (add_le_add (le_refl (Real.sqrt (risk D target))) (Real.sqrt_le_sqrt he)) 2
  dsimp only at hStat
  rw [show (7*M)^2 = 49*M^2 by ring] at hStat
  exact hStat.trans (add_le_add hsqrt (div_le_div_of_nonneg_right (add_le_add
    (mul_le_mul_of_nonneg_left hCost' (by positivity : 0 ≤ 256*m₀^2)) (le_refl C)) (Real.rpow_nonneg (Nat.cast_nonneg n) _)))

end
end NeuralGeneralization.Agnostic
