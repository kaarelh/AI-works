import NeuralGeneralization.AgnosticSampleFeatureBudget
import NeuralGeneralization.AgnosticLipschitzRowEnergy
import NeuralGeneralization.AgnosticAdaptiveReluCapacity

/-! The complete energy-ball capacity bound over arbitrary finite widths. -/
namespace NeuralGeneralization.Agnostic
open BatchTwoContinuous ConcreteModel MeasureTheory Set SquaredSampling BatchTwoActivation
open scoped NNReal

noncomputable section

def adaptiveLipschitzEnvelope (r : ℕ) (A : ℝ) : ℝ :=
  (4*A)^(r+1)

theorem lipschitz_network_sample_feature_budget {d N r n : ℕ} (hd : 0 < d) (hN : 0 < N)
    {φ : ℝ → ℝ} {A : ℝ≥0} (hA : 1 ≤ (A:ℝ)) (hφ : LipschitzWith A φ)
    (hZero : |φ 0| ≤ (A:ℝ)) (w : Weights d N r) {q : ℝ} (hQ : weightedSquaredNorm w ≤ q)
    (x : Fin n → RealInput d) :
    SampleFeatureBudget (sampleLinkHull x (r+1)) (fun i => output φ w (x i))
      (adaptiveLipschitzEnvelope r A*(1+q)^((r+2:ℝ)/2)) := by
  have hq : 0 ≤ q := (weightedSquaredNorm_nonneg _).trans hQ
  have hp : 0 < (A:ℝ) := zero_lt_one.trans_le hA
  let β := |φ 0|
  let b₀ (i : Fin N) := linkRowBudget A β (fun j : Fin (d+1) => w (.inl (i,j))) (fun _ => 1)
  let f₀ (i : Fin N) (k : Fin n) := BatchTwoContinuous.firstHidden φ w (x k) i
  have hb₀ (i : Fin N) : 0 ≤ b₀ i := link_row_budget_nonneg hp.le (abs_nonneg _) _ _
    (fun _ => zero_le_one)
  have hf₀ (i : Fin N) : SampleFeatureBudget (sampleLinkHull x 1) (f₀ i) (b₀ i) := by
    let e (j : Fin (d+1)) (k : Fin n) := augmentedInput (x k) j
    have he (j : Fin (d+1)) : SampleFeatureBudget (sampleLinkHull x 0) (e j) 1 :=
      ⟨e j,subset_absConvexHull ⟨j,rfl⟩,(one_smul _ _).symm⟩
    let c (j : Fin (d+1)) := w (.inl (i,j))
    have h := sample_feature_budget_sum (sampleLinkHull_absConvex x 0) (sampleLinkHull_zero x 0)
      c e (fun _ => 1) (fun _ => zero_le_one) he
    exact sample_feature_budget_link x 0 hp hφ _ (Finset.sum_nonneg fun _ _ => mul_nonneg (abs_nonneg _) zero_le_one) h
  have hB₀ : (∑ i,(b₀ i)^2) ≤ (N:ℝ)*(4*(A:ℝ))^(2*1)*(1+q)^1 := by
    simpa only [pow_one] using lipschitz_first_budget_square hd hN w hA (abs_nonneg _) hZero hQ
  have hFold (l : List (Fin r)) (h : ℕ) (f : Fin N → Fin n → ℝ) (b : Fin N → ℝ)
      (hb : ∀ i, 0 ≤ b i) (hf : ∀ i, SampleFeatureBudget (sampleLinkHull x h) (f i) (b i))
      (hB : (∑ i,(b i)^2) ≤ (N:ℝ)*(4*(A:ℝ))^(2*h)*(1+q)^h) :
      ∃ B : Fin N → ℝ, (∀ i, 0 ≤ B i) ∧
        (∀ i, SampleFeatureBudget (sampleLinkHull x (h+l.length))
          (fun j => l.foldl (ConcreteModel.hiddenStep φ w) (fun k => f k j) i) (B i)) ∧
        (∑ i,(B i)^2) ≤ (N:ℝ)*(4*(A:ℝ))^(2*(h+l.length))*(1+q)^(h+l.length) := by
    induction l generalizing h f b with
    | nil =>
      exact ⟨b,hb,by simpa only [List.length_nil,Nat.add_zero,List.foldl_nil] using hf,
        by simpa only [List.length_nil,Nat.add_zero] using hB⟩
    | cons j l ih =>
      let c (i k : Fin N) := w (.inr (.inl (j,i,k)))
      let b' (i : Fin N) := linkRowBudget A β (c i) b
      let f' (i : Fin N) (s : Fin n) := φ (∑ k,c i k*f k s)
      have hb' (i : Fin N) : 0 ≤ b' i := link_row_budget_nonneg hp.le (abs_nonneg _) _ _ hb
      have hf' (i : Fin N) : SampleFeatureBudget (sampleLinkHull x (h+1)) (f' i) (b' i) :=
        sample_feature_budget_link x h hp hφ _ (Finset.sum_nonneg fun k _ => mul_nonneg (abs_nonneg _) (hb k))
          (sample_feature_budget_sum (sampleLinkHull_absConvex x h) (sampleLinkHull_zero x h) (c i) f b hb hf)
      have hB' := lipschitz_internal_budget_square w j hA (abs_nonneg _) hZero hQ b hB
      have hResult := ih (h+1) f' b' hb' hf' hB'
      rw [List.length_cons,show h+(l.length+1) = (h+1)+l.length by omega]
      exact hResult
  obtain ⟨b,hb,hf,hB⟩ := hFold (List.finRange r) 1 f₀ b₀ hb₀ hf₀ hB₀
  rw [List.length_finRange,Nat.add_comm 1 r] at hf hB
  let c (i : Fin N) := w (.inr (.inr i))
  let P := ∑ i,|c i| *b i
  have hRead : SampleFeatureBudget (sampleLinkHull x (r+1)) (fun i => output φ w (x i)) P :=
    sample_feature_budget_sum (sampleLinkHull_absConvex x (r+1)) (sampleLinkHull_zero x (r+1))
      c (fun k j => finalHidden φ w (x j) k) b hb hf
  have hP := lipschitz_readout_budget hN w hA hQ b hb hB
  exact sample_feature_budget_enlarge (sampleLinkHull_absConvex x (r+1))
    (Finset.sum_nonneg fun j _ => mul_nonneg (abs_nonneg _) (hb j)) hP
    (by unfold adaptiveLipschitzEnvelope; positivity) hRead

def adaptiveLipschitzScore {d r : ℕ} (φ : ℝ → ℝ) (w : AdaptiveReluWeights d r) (x : RealInput d) : ℝ :=
  output φ w.2 (reluUnitInput x)

theorem adaptive_lipschitz_score_amplitude {d r : ℕ} (hd : 0 < d) {φ : ℝ → ℝ}
    {A : ℝ≥0} (hA : 1 ≤ (A:ℝ)) (hφ : LipschitzWith A φ) (hZero : |φ 0| ≤ (A:ℝ))
    (w : AdaptiveReluWeights d r) (x : RealInput d) :
    |adaptiveLipschitzScore φ w x| ≤ adaptiveLipschitzEnvelope r A*(1+adaptiveReluEnergy w)^((r+2:ℝ)/2) := by
  let y (_ : Fin 1) := reluUnitInput x
  obtain ⟨v,hv,he⟩ := lipschitz_network_sample_feature_budget hd w.1.2 hA hφ hZero w.2
    (le_refl (adaptiveReluEnergy w)) y
  have hx := sampleLinkHull_eval_le y (fun _ => reluUnitInput_bound x) (r+1) v hv 0
  have h := congrFun he 0
  change adaptiveLipschitzScore φ w x = (adaptiveLipschitzEnvelope r A*
    (1+adaptiveReluEnergy w)^((r+2:ℝ)/2))*v 0 at h
  have hQ : 0 ≤ adaptiveReluEnergy w := adaptiveReluEnergy_nonneg w
  have hV : 0 ≤ adaptiveLipschitzEnvelope r A*(1+adaptiveReluEnergy w)^((r+2:ℝ)/2) := by
    unfold adaptiveLipschitzEnvelope
    positivity
  rw [h,abs_mul,abs_of_nonneg hV]
  exact mul_le_of_le_one_right hV hx

def adaptiveLipschitzCapacity (d r n : ℕ) (A : ℝ) : ℝ :=
  adaptiveLipschitzEnvelope r A*
    ((100:ℝ)*((Nat.clog 2 (2*n):ℝ)+1))^(r+1)*(3*((d:ℝ)+1))

theorem adaptive_lipschitz_class_rademacher {d r n m : ℕ} (hd : 0 < d) (hm : 0 < m) (hmn : m ≤ 2*n)
    {φ : ℝ → ℝ} {A : ℝ≥0} (hA : 1 ≤ (A:ℝ)) (hφ : LipschitzWith A φ) (hZero : |φ 0| ≤ (A:ℝ))
    {q : ℝ} (hq : 1 ≤ q) (x : Fin m → RealInput d) :
    absoluteRad (fun w : {w : AdaptiveReluWeights d r // adaptiveReluEnergy w ≤ q} => adaptiveLipschitzScore φ w.val) x ≤
      adaptiveLipschitzCapacity d r n A*(1+q)^((r+2:ℝ)/2)/Real.sqrt m := by
  let U := {w : AdaptiveReluWeights d r // adaptiveReluEnergy w ≤ q}
  let y (i : Fin m) := reluUnitInput (x i)
  let H := sampleLinkHull y (r+1)
  letI : Nonempty U := ⟨⟨⟨⟨1,by decide⟩,0⟩,by
    simpa [adaptiveReluEnergy,weightedSquaredNorm] using zero_le_one.trans hq⟩⟩
  letI : Nonempty H := ⟨⟨0,sampleLinkHull_zero y (r+1)⟩⟩
  let B := adaptiveLipschitzEnvelope r A*(1+q)^((r+2:ℝ)/2)
  have hB : 0 ≤ B := by unfold B adaptiveLipschitzEnvelope; positivity
  have hmR : 0 < (m:ℝ) := Nat.cast_pos.mpr hm
  have hVal (v : H) (i : Fin m) : |v.val i| ≤ 1 :=
    sampleLinkHull_eval_le y (fun j => reluUnitInput_bound (x j)) (r+1) v.val v.property i
  have hFirst : absoluteRad (fun w : U => adaptiveLipschitzScore φ w.val) x ≤
      (B/(m:ℝ))*rawSignRadius (fun v : H => v.val) := by
    unfold absoluteRad rawSignRadius
    rw [← finiteMean_mul]
    apply finiteMean_mono
    intro ε
    apply envelope_le
    intro w
    obtain ⟨v,hv,he⟩ := lipschitz_network_sample_feature_budget hd w.val.1.2 hA hφ hZero w.val.2 w.property y
    have hOut (i : Fin m) : adaptiveLipschitzScore φ w.val (x i) = B*v i := congrFun he i
    simp_rw [hOut]
    rw [show (∑ i,cubeCoordinateSign (ε i)*(B*v i)) = B*signedScalarTotal v ε by
      unfold signedScalarTotal
      rw [Finset.mul_sum]
      apply Finset.sum_congr rfl
      intro i _
      ring]
    rw [show B*signedScalarTotal v ε/(m:ℝ) = (B/(m:ℝ))*signedScalarTotal v ε by ring,
      abs_mul,abs_of_nonneg (div_nonneg hB hmR.le)]
    exact mul_le_mul_of_nonneg_left (le_envelope (fun z : H => signedScalarTotal z.val ε)
      (fun z => signed_sum_abs_le _ (hVal z) ε) ⟨v,hv⟩) (div_nonneg hB hmR.le)
  have hR := sampleLinkHull_rademacher_sum hm y (fun i => reluUnitInput_bound (x i)) (r+1)
  have hK : (Nat.clog 2 m:ℝ) ≤ (Nat.clog 2 (2*n):ℝ) := by exact_mod_cast Nat.clog_mono_right 2 hmn
  have hCoef := pow_le_pow_left₀ (show 0 ≤ (100:ℝ)*((Nat.clog 2 m:ℝ)+1) by positivity)
    (show (100:ℝ)*((Nat.clog 2 m:ℝ)+1) ≤ 100*((Nat.clog 2 (2*n):ℝ)+1) by linarith only [hK]) (r+1)
  have hCap := hR.trans (mul_le_mul_of_nonneg_right (mul_le_mul_of_nonneg_right hCoef (by positivity)) (Real.sqrt_nonneg _))
  apply hFirst.trans
  apply (mul_le_mul_of_nonneg_left hCap (div_nonneg hB hmR.le)).trans_eq
  have hS : Real.sqrt (m:ℝ)^2 = (m:ℝ) := Real.sq_sqrt hmR.le
  have hE : Real.sqrt (m:ℝ)/(m:ℝ) = 1/Real.sqrt (m:ℝ) := by
    field_simp [ne_of_gt (Real.sqrt_pos.mpr hmR)]
    exact hS
  let C := ((100:ℝ)*((Nat.clog 2 (2*n):ℝ)+1))^(r+1)*(3*((d:ℝ)+1))
  calc
    _ = (B*C)*(Real.sqrt (m:ℝ)/(m:ℝ)) := by unfold C; ring
    _ = _ := by rw [hE]; unfold B C adaptiveLipschitzCapacity; ring

end
end NeuralGeneralization.Agnostic
