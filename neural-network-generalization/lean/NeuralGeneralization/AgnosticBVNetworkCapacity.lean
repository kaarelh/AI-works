import NeuralGeneralization.AgnosticBVFeatureCapacity
import NeuralGeneralization.AgnosticBVNetworkBudgets
import NeuralGeneralization.AgnosticAdaptiveLipschitzCapacity

/-! The centered-hinge capacity for the union of all Gaussian network
widths at bounded weighted energy. -/

namespace NeuralGeneralization.Agnostic
open BatchTwoContinuous ConcreteModel MeasureTheory Set SquaredSampling BatchTwoActivation
open scoped NNReal ENNReal

noncomputable section
set_option maxHeartbeats 3900000

private theorem sample_feature_budget_bv {d n : ℕ} (x : Fin n → RealInput d)
    (hx : ∀ j k, |x j k| ≤ 1) (h : ℕ)
    {φ g : ℝ → ℝ} {K : ℝ≥0} (hφ : LipschitzWith K φ) (hae : ∀ᵐ t : ℝ ∂volume, deriv φ t = g t)
    {V M : ℝ} (hV₀ : 0 ≤ V) (hV : eVariationOn g univ ≤ ENNReal.ofReal V)
    (hM : 0 < M) (hKM : (K:ℝ)+V ≤ M)
    (f : Fin n → ℝ) {p : ℝ} (hp : 0 ≤ p)
    (hf : SampleFeatureBudget (sampleHingeHull x h) f p) :
    SampleFeatureBudget (sampleHingeHull x (h+1)) (fun i => φ (f i)) (|φ 0|+M*p) := by
  obtain ⟨v,hv,hEq⟩ := hf
  let C := sampleHingeHull x (h+1)
  let u (i : Fin n) := if 0 < p then normalizedBVProfile φ p M (v i) else 0
  have hu : u ∈ C := by
    by_cases hP : 0 < p
    · have hProfile := bv_profile_in_closed_hinge_hull hφ hae hV₀ hV hP hM hKM v
        (sample_hinge_hull_eval_le x hx h v hv)
      have hSub : hingeSampleVectors v ⊆ centeredHingeAtoms (sampleHingeHull x h) := by
        rintro _ ⟨t,rfl⟩
        exact mem_insert_of_mem _ ⟨(⟨v,hv⟩,t),rfl⟩
      have hC : closedAbsConvexHull ℝ (hingeSampleVectors v) ⊆ C :=
        (closedAbsConvexHull ℝ).monotone hSub
      simpa only [u,if_pos hP] using hC hProfile
    · simpa only [u,if_neg hP,Pi.zero_def,C] using sample_hinge_hull_zero x (h+1)
  have hOne : (fun _ => 1) ∈ C := sample_hinge_hull_one x (h+1)
  have hMul : 0 ≤ M*p := mul_nonneg hM.le hp
  have he (i : Fin n) : φ (f i) = φ 0+M*p*u i := by
    rw [hEq,Pi.smul_apply,smul_eq_mul]
    by_cases hpos : 0 < p
    · unfold u normalizedBVProfile
      rw [if_pos hpos,mul_div_cancel₀ _ (mul_ne_zero hM.ne' hpos.ne')]
      ring
    · have hP : p = 0 := le_antisymm (le_of_not_gt hpos) hp
      simp [hP]
  let c : Bool → ℝ := fun j => if j then φ 0 else M*p
  let a : Bool → (Fin n → ℝ) := fun j => if j then (fun _ => 1) else u
  have hMem (j : Bool) : SampleFeatureBudget C (a j) 1 := by
    cases j <;> simp [a,SampleFeatureBudget,hu,hOne]
  have hSum := sample_feature_budget_sum (sample_hinge_hull_convex x (h+1)) (sample_hinge_hull_zero x (h+1))
    c a (fun _ => 1) (fun _ => zero_le_one) hMem
  have hS : (fun i => ∑ j,c j*a j i) = fun i => φ (f i) := by
    ext i
    rw [he]
    simp [c,a]
  rw [hS] at hSum
  simpa [c,Fintype.sum_bool,abs_of_nonneg hMul,add_comm] using hSum

def bvDerivativeBudget (K V : ℝ) : ℝ := max 1 (K+V)

def bvActivationBudget (φ : ℝ → ℝ) (K V : ℝ) : ℝ := 2+|φ 0|+2*bvDerivativeBudget K V

theorem bv_network_sample_feature_budget {d N r n : ℕ} (hd : 0 < d) (hN : 0 < N)
    {φ g : ℝ → ℝ} {K : ℝ≥0} (hφ : LipschitzWith K φ) (hae : ∀ᵐ t : ℝ ∂volume, deriv φ t = g t)
    {V : ℝ} (hV₀ : 0 ≤ V) (hV : eVariationOn g univ ≤ ENNReal.ofReal V)
    (w : Weights d N r) {q : ℝ} (hQ : weightedSquaredNorm w ≤ q)
    (x : Fin n → RealInput d) (hx : ∀ i j, |x i j| ≤ 1) :
    SampleFeatureBudget (sampleHingeHull x (r+1)) (fun i => output φ w (x i))
      ((bvActivationBudget φ K V)^(r+1)*(1+q)^((r+2:ℝ)/2)) := by
  have hq : 0 ≤ q := (weightedSquaredNorm_nonneg _).trans hQ
  let M := bvDerivativeBudget K V
  let T := bvActivationBudget φ K V
  let β := |φ 0|
  have hM₁ : 1 ≤ M := le_max_left _ _
  have hM : 0 < M := zero_lt_one.trans_le hM₁
  have hKM : (K:ℝ)+V ≤ M := le_max_right _ _
  have hT : β+2*M ≤ T := by unfold β T bvActivationBudget M; linarith
  have hT₁ : 4 ≤ T := by change 4 ≤ 2+β+2*M; linarith only [hM₁,abs_nonneg (φ 0)]
  have hT₀ : 0 ≤ T := by linarith only [hT₁]
  let b₀ (i : Fin N) := linkRowBudget M β (fun j : Fin (d+1) => w (.inl (i,j))) (fun _ => 1)
  let f₀ (i : Fin N) (k : Fin n) := BatchTwoContinuous.firstHidden φ w (x k) i
  have hb₀ (i : Fin N) : 0 ≤ b₀ i := link_row_budget_nonneg hM.le (abs_nonneg _) _ _
    (fun _ => zero_le_one)
  have hf₀ (i : Fin N) : SampleFeatureBudget (sampleHingeHull x 1) (f₀ i) (b₀ i) := by
    let e (j : Fin (d+1)) (k : Fin n) := augmentedInput (x k) j
    have he (j : Fin (d+1)) : SampleFeatureBudget (sampleHingeHull x 0) (e j) 1 :=
      ⟨e j,subset_closedAbsConvexHull ⟨j,rfl⟩,(one_smul _ _).symm⟩
    let c (j : Fin (d+1)) := w (.inl (i,j))
    have h := sample_feature_budget_sum (sample_hinge_hull_convex x 0) (sample_hinge_hull_zero x 0)
      c e (fun _ => 1) (fun _ => zero_le_one) he
    exact sample_feature_budget_bv x hx 0 hφ hae hV₀ hV hM hKM _
      (Finset.sum_nonneg fun _ _ => mul_nonneg (abs_nonneg _) zero_le_one) h
  have hB₀ : (∑ i,(b₀ i)^2) ≤ (N:ℝ)*T^(2*1)*(1+q)^1 := by
    simpa only [pow_one,mul_one] using bv_first_layer_budget hd hN w hM.le (abs_nonneg _) hT hQ
  have hFold (l : List (Fin r)) (h : ℕ) (f : Fin N → Fin n → ℝ) (b : Fin N → ℝ)
      (hb : ∀ i, 0 ≤ b i) (hf : ∀ i, SampleFeatureBudget (sampleHingeHull x h) (f i) (b i))
      (hB : (∑ i,(b i)^2) ≤ (N:ℝ)*T^(2*h)*(1+q)^h) :
      ∃ B : Fin N → ℝ, (∀ i, 0 ≤ B i) ∧
        (∀ i, SampleFeatureBudget (sampleHingeHull x (h+l.length))
          (fun j => l.foldl (ConcreteModel.hiddenStep φ w) (fun k => f k j) i) (B i)) ∧
        (∑ i,(B i)^2) ≤ (N:ℝ)*T^(2*(h+l.length))*(1+q)^(h+l.length) := by
    induction l generalizing h f b with
    | nil =>
      exact ⟨b,hb,by simpa only [List.length_nil,Nat.add_zero,List.foldl_nil] using hf,
        by simpa only [List.length_nil,Nat.add_zero] using hB⟩
    | cons j l ih =>
      let c (i k : Fin N) := w (.inr (.inl (j,i,k)))
      let b' (i : Fin N) := linkRowBudget M β (c i) b
      let f' (i : Fin N) (s : Fin n) := φ (∑ k,c i k*f k s)
      have hb' (i : Fin N) : 0 ≤ b' i := link_row_budget_nonneg hM.le (abs_nonneg _) _ _ hb
      have hf' (i : Fin N) : SampleFeatureBudget (sampleHingeHull x (h+1)) (f' i) (b' i) :=
        sample_feature_budget_bv x hx h hφ hae hV₀ hV hM hKM _
          (Finset.sum_nonneg fun k _ => mul_nonneg (abs_nonneg _) (hb k))
          (sample_feature_budget_sum (sample_hinge_hull_convex x h) (sample_hinge_hull_zero x h) (c i) f b hb hf)
      have hB' := bv_internal_layer_budget w j hM.le (abs_nonneg (φ 0))
        (show β+M ≤ T by linarith only [hT,hM.le]) (show 1 ≤ T by linarith only [hT₁]) hQ b hB
      have hResult := ih (h+1) f' b' hb' hf' hB'
      rw [List.length_cons,show h+(l.length+1) = (h+1)+l.length by omega]
      exact hResult
  obtain ⟨b,hb,hf,hB⟩ := hFold (List.finRange r) 1 f₀ b₀ hb₀ hf₀ hB₀
  rw [List.length_finRange,Nat.add_comm 1 r] at hf hB
  let c (i : Fin N) := w (.inr (.inr i))
  let P := ∑ i,|c i| *b i
  have hRead : SampleFeatureBudget (sampleHingeHull x (r+1)) (fun i => output φ w (x i)) P :=
    sample_feature_budget_sum (sample_hinge_hull_convex x (r+1)) (sample_hinge_hull_zero x (r+1))
      c (fun k j => finalHidden φ w (x j) k) b hb hf
  have hP := lipschitz_readout_budget (A := T/4) hN w (by linarith only [hT₁]) hQ b hb
  rw [show 4*(T/4) = T by ring] at hP
  exact sample_feature_budget_enlarge (sample_hinge_hull_convex x (r+1))
    (Finset.sum_nonneg fun j _ => mul_nonneg (abs_nonneg _) (hb j)) (hP hB)
    (by positivity : 0 < T^(r+1)*(1+q)^((r+2:ℝ)/2)) hRead

theorem adaptive_bv_score_amplitude {d r : ℕ} (hd : 0 < d)
    {φ g : ℝ → ℝ} {K : ℝ≥0} (hφ : LipschitzWith K φ) (hae : ∀ᵐ t : ℝ ∂volume, deriv φ t = g t)
    {V : ℝ} (hV₀ : 0 ≤ V) (hV : eVariationOn g univ ≤ ENNReal.ofReal V)
    (w : AdaptiveReluWeights d r) (x : RealInput d) :
    |adaptiveLipschitzScore φ w x| ≤
      (bvActivationBudget φ K V)^(r+1)*(1+adaptiveReluEnergy w)^((r+2:ℝ)/2) := by
  let y (_ : Fin 1) := reluUnitInput x
  obtain ⟨v,hv,he⟩ := bv_network_sample_feature_budget hd w.1.2 hφ hae hV₀ hV w.2
    (le_refl (adaptiveReluEnergy w)) y (fun _ => reluUnitInput_bound x)
  have hx := sample_hinge_hull_eval_le y (fun _ => reluUnitInput_bound x) (r+1) v hv 0
  have h := congrFun he 0
  change adaptiveLipschitzScore φ w x =
    ((bvActivationBudget φ K V)^(r+1)*(1+adaptiveReluEnergy w)^((r+2:ℝ)/2))*v 0 at h
  have hQ : 0 ≤ adaptiveReluEnergy w := adaptiveReluEnergy_nonneg w
  have hB : 0 ≤ (bvActivationBudget φ K V)^(r+1)*(1+adaptiveReluEnergy w)^((r+2:ℝ)/2) := by
    unfold bvActivationBudget
    positivity [show 0 ≤ bvDerivativeBudget K V from zero_le_one.trans (le_max_left _ _)]
  rw [h,abs_mul,abs_of_nonneg hB]
  exact mul_le_of_le_one_right hB hx

def adaptiveBVCapacity (d r : ℕ) (φ : ℝ → ℝ) (K V : ℝ) : ℝ :=
  (2*bvActivationBudget φ K V)^(r+1)*(Real.sqrt (2*Real.log (2*((d:ℝ)+1)))+4)

/-- The paper's energy-ball Rademacher bound with its stated constants
and without width or sample-size logarithms in the capacity. -/
theorem adaptive_bv_class_rademacher {d r m : ℕ} (hd : 0 < d) (hm : 0 < m)
    {φ g : ℝ → ℝ} {K : ℝ≥0} (hφ : LipschitzWith K φ) (hae : ∀ᵐ t : ℝ ∂volume, deriv φ t = g t)
    {V : ℝ} (hV₀ : 0 ≤ V) (hV : eVariationOn g univ ≤ ENNReal.ofReal V)
    {q : ℝ} (hq : 0 ≤ q) (x : Fin m → RealInput d) :
    absoluteRad (fun w : {w : AdaptiveReluWeights d r // adaptiveReluEnergy w ≤ q} =>
      adaptiveLipschitzScore φ w.val) x ≤ adaptiveBVCapacity d r φ K V*(1+q)^((r+2:ℝ)/2)/Real.sqrt m := by
  let U := {w : AdaptiveReluWeights d r // adaptiveReluEnergy w ≤ q}
  let y (i : Fin m) := reluUnitInput (x i)
  let H := sampleHingeHull y (r+1)
  letI : Nonempty U := ⟨⟨⟨⟨1,by decide⟩,0⟩,by simpa [adaptiveReluEnergy,weightedSquaredNorm] using hq⟩⟩
  letI : Nonempty H := ⟨⟨0,sample_hinge_hull_zero y (r+1)⟩⟩
  let B := (bvActivationBudget φ K V)^(r+1)*(1+q)^((r+2:ℝ)/2)
  have hB : 0 ≤ B := by
    unfold B bvActivationBudget
    positivity [show 0 ≤ bvDerivativeBudget K V from zero_le_one.trans (le_max_left _ _)]
  have hmR : 0 < (m:ℝ) := Nat.cast_pos.mpr hm
  have hVal (v : H) (i : Fin m) : |v.val i| ≤ 1 :=
    sample_hinge_hull_eval_le y (fun j => reluUnitInput_bound (x j)) (r+1) v.val v.property i
  have hFirst : absoluteRad (fun w : U => adaptiveLipschitzScore φ w.val) x ≤
      (B/(m:ℝ))*rawSignRadius (fun v : H => v.val) := by
    unfold absoluteRad rawSignRadius
    rw [← finiteMean_mul]
    apply finiteMean_mono
    intro ε
    apply envelope_le
    intro w
    obtain ⟨v,hv,he⟩ := bv_network_sample_feature_budget hd w.val.1.2 hφ hae hV₀ hV w.val.2
      w.property y (fun j => reluUnitInput_bound (x j))
    have hOut (i : Fin m) : adaptiveLipschitzScore φ w.val (x i) = B*v i := congrFun he i
    simp_rw [hOut]
    rw [show (∑ i,cubeCoordinateSign (ε i)*(B*v i)) = B*signedScalarTotal v ε by
      unfold signedScalarTotal
      rw [Finset.mul_sum]
      exact Finset.sum_congr rfl fun i _ => by ring]
    rw [show B*signedScalarTotal v ε/(m:ℝ) = (B/(m:ℝ))*signedScalarTotal v ε by ring,
      abs_mul,abs_of_nonneg (div_nonneg hB hmR.le)]
    exact mul_le_mul_of_nonneg_left (le_envelope (fun z : H => signedScalarTotal z.val ε)
      (fun z => signed_sum_abs_le _ (hVal z) ε) ⟨v,hv⟩) (div_nonneg hB hmR.le)
  have hR := sample_hinge_hull_rademacher_sum hm y (fun i => reluUnitInput_bound (x i)) (r+1)
  apply hFirst.trans
  apply (mul_le_mul_of_nonneg_left hR (div_nonneg hB hmR.le)).trans_eq
  have hS : Real.sqrt (m:ℝ)^2 = (m:ℝ) := Real.sq_sqrt hmR.le
  have hE : Real.sqrt (m:ℝ)/(m:ℝ) = 1/Real.sqrt (m:ℝ) := by
    field_simp [ne_of_gt (Real.sqrt_pos.mpr hmR)]
    exact hS
  unfold adaptiveBVCapacity B
  rw [mul_pow]
  let X := (1+q)^((r+2:ℝ)/2)
  let C := Real.sqrt (2*Real.log (2*((d:ℝ)+1)))+4
  let T := bvActivationBudget φ K V
  change T^(r+1)*X/(m:ℝ)*(2^(r+1)*C*Real.sqrt m) = 2^(r+1)*T^(r+1)*C*X/Real.sqrt m
  calc
    _ = (2^(r+1)*T^(r+1)*C*X)*(Real.sqrt m/(m:ℝ)) := by ring
    _ = _ := by rw [hE]; ring

end
end NeuralGeneralization.Agnostic
