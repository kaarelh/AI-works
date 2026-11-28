import NeuralGeneralization.AgnosticShallowRelu
import NeuralGeneralization.AgnosticReluFiniteComparison

/-! The normalized shallow ReLU path representation, including exact
realization in the Gaussian prior coordinates at every eligible width. -/

namespace NeuralGeneralization.Agnostic
open BatchTwoContinuous ConcreteModel
open BatchTwoActivation (weightedLayerEnergy)
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 2600000

def shallowRowRadius {d N : ℕ} (w : Weights d N 0) (i : Fin N) : ℝ :=
  Real.sqrt (∑ j, w (.inl (i,j))^2)

def shallowPathMass {d N : ℕ} (w : Weights d N 0) : ℝ :=
  ∑ i, Real.sqrt d*shallowRowRadius w i*|w (.inr (.inr i))|

theorem shallowPathMass_nonneg {d N : ℕ} (w : Weights d N 0) : 0 ≤ shallowPathMass w :=
  Finset.sum_nonneg fun i _ => mul_nonneg
    (mul_nonneg (Real.sqrt_nonneg _) (show 0 ≤ shallowRowRadius w i from Real.sqrt_nonneg _)) (abs_nonneg _)

theorem shallowPathMass_le_energy {d N : ℕ} (hd : 0 < d) (hN : 0 < N) (w : Weights d N 0) :
    2*shallowPathMass w ≤ weightedSquaredNorm w := by
  have h := path_le_half_energy (shallowRowRadius w) (fun i => w (.inr (.inr i)))
    (Nat.cast_pos.mpr hd : (0:ℝ) < d) (Nat.cast_pos.mpr hN : (0:ℝ) < N)
  simpa only [shallowPathMass,shallowRowRadius,abs_of_nonneg (Real.sqrt_nonneg _),
    Real.sq_sqrt (Finset.sum_nonneg fun _ _ => sq_nonneg _),Finset.sum_add_distrib,
    ← Finset.mul_sum,weightedSquaredNorm,Finset.univ_eq_empty,Finset.sum_empty,add_zero] using h

def shallowReluRidge {d : ℕ} (θ : Fin (d+1) → ℝ) (x : RealInput d) : ℝ :=
  relu (∑ j, θ j*augmentedInput x j)/Real.sqrt d

theorem shallowReluRidge_continuous {d : ℕ} (θ : Fin (d+1) → ℝ) :
    Continuous (shallowReluRidge θ) := by
  unfold shallowReluRidge relu
  exact (continuous_const.max (continuous_finsetSum _ (fun j _ =>
    (continuous_augmentedInput j).const_mul (θ j)))).div_const _

theorem shallowReluRidge_abs_le_two {d : ℕ} (hd : 0 < d) (θ : Fin (d+1) → ℝ)
    (hθ : (∑ j, (θ j)^2) = 1) (x : RealInput d) (hx : ∀ j, |x j| ≤ 1) :
    |shallowReluRidge θ x| ≤ 2 := by
  have hd₁ : (1:ℝ) ≤ d := by exact_mod_cast hd
  have hx' (j : Fin (d+1)) : |augmentedInput x j| ≤ 1 := by
    refine Fin.cases ?_ hx j
    simp [augmentedInput]
  have hSum : (∑ j : Fin (d+1), (augmentedInput x j)^2) ≤ (d:ℝ)+1 := by
    calc
      _ ≤ ∑ _j : Fin (d+1), (1:ℝ) := Finset.sum_le_sum fun j _ => by
        simpa only [one_pow,sq_abs] using pow_le_pow_left₀ (abs_nonneg _) (hx' j) 2
      _ = _ := by simp
  let t := ∑ j, θ j*augmentedInput x j
  have hC := Finset.sum_mul_sq_le_sq_mul_sq Finset.univ θ (augmentedInput x)
  change t^2 ≤ _ at hC
  rw [hθ,one_mul] at hC
  have htR : relu t ≤ |t| := max_le (abs_nonneg t) (le_abs_self t)
  have ht : |t| ≤ 2*Real.sqrt d := by
    apply (sq_le_sq₀ (abs_nonneg _) (by positivity)).mp
    rw [sq_abs,mul_pow,Real.sq_sqrt (Nat.cast_nonneg d)]
    nlinarith only [hC,hSum,hd₁]
  unfold shallowReluRidge
  change |relu t/Real.sqrt d| ≤ _
  rw [abs_of_nonneg (div_nonneg (relu_nonneg _) (Real.sqrt_nonneg _))]
  exact (div_le_iff₀ (Real.sqrt_pos.2 (Nat.cast_pos.mpr hd))).2 (htR.trans ht)

theorem shallow_relu_ridge_sum_abs_le {d k : ℕ} (hd : 0 < d)
    (θ : Fin k → Fin (d+1) → ℝ) (hθ : ∀ i, (∑ j, (θ i j)^2) = 1) (c : Fin k → ℝ)
    (x : RealInput d) (hx : ∀ j, |x j| ≤ 1) :
    |∑ i, c i*shallowReluRidge (θ i) x| ≤ 2*(∑ i, |c i|) := by
  rw [Finset.mul_sum]
  refine (Finset.abs_sum_le_sum_abs _ _).trans (Finset.sum_le_sum fun i _ => ?_)
  rw [abs_mul,mul_comm (2:ℝ)]
  exact mul_le_mul_of_nonneg_left (shallowReluRidge_abs_le_two hd _ (hθ i) x hx) (abs_nonneg _)

private def unitBiasDirection (d : ℕ) : Fin (d+1) → ℝ := Pi.single 0 1

private theorem unitBiasDirection_sq_sum (d : ℕ) :
    (∑ j, (unitBiasDirection d j)^2) = 1 := by
  rw [Finset.sum_eq_single_of_mem 0 (Finset.mem_univ _) (fun j _ hj => by
    simp [unitBiasDirection,Pi.single_eq_of_ne hj])]
  simp [unitBiasDirection]

theorem shallow_relu_path_representation {d N : ℕ} (hd : 0 < d) (w : Weights d N 0) :
    ∃ (θ : Fin N → Fin (d+1) → ℝ) (c : Fin N → ℝ),
      (∀ i, (∑ j, (θ i j)^2) = 1) ∧
      (∑ i, |c i|) = shallowPathMass w ∧
      ∀ x, output BatchTwoActivation.relu w x = ∑ i, c i*shallowReluRidge (θ i) x := by
  let a := shallowRowRadius w
  let θ (i : Fin N) : Fin (d+1) → ℝ :=
    if a i = 0 then unitBiasDirection d else fun j => w (.inl (i,j))/a i
  let c (i : Fin N) : ℝ := Real.sqrt d*a i*w (.inr (.inr i))
  have ha₀ (i : Fin N) : 0 ≤ a i := Real.sqrt_nonneg _
  have ha₂ (i : Fin N) : (a i)^2 = ∑ j, w (.inl (i,j))^2 :=
    Real.sq_sqrt (Finset.sum_nonneg fun _ _ => sq_nonneg _)
  have hθ (i : Fin N) : (∑ j, (θ i j)^2) = 1 := by
    by_cases hi : a i = 0
    · simpa only [θ,hi,if_true] using unitBiasDirection_sq_sum d
    · simp only [θ,if_neg hi,div_pow,← Finset.sum_div,← ha₂ i,div_self (pow_ne_zero _ hi)]
  have hRow (i : Fin N) (j : Fin (d+1)) : w (.inl (i,j)) = a i*θ i j := by
    by_cases hi : a i = 0
    · have hz : (∑ j, w (.inl (i,j))^2) = 0 := by rw [← ha₂ i,hi]; norm_num
      have hs := (Finset.sum_eq_zero_iff_of_nonneg (fun _ _ => sq_nonneg _) |>.mp hz) j
        (Finset.mem_univ _)
      rw [hi,zero_mul]
      nlinarith only [hs]
    · simp only [θ,if_neg hi]
      field_simp
  refine ⟨θ,c,hθ,?_,?_⟩
  · unfold shallowPathMass
    apply Finset.sum_congr rfl
    intro i _
    exact (abs_mul _ _).trans (congrArg (fun p : ℝ => p*|w (.inr (.inr i))|)
      (abs_of_nonneg (mul_nonneg (Real.sqrt_nonneg _) (ha₀ i))))
  · intro x
    unfold output BatchTwoContinuous.finalHidden BatchTwoContinuous.firstHidden
    simp only [List.finRange_zero,List.foldl_nil]
    apply Finset.sum_congr rfl
    intro i _
    have hdot : (∑ j, w (.inl (i,j))*augmentedInput x j) =
        a i*(∑ j, θ i j*augmentedInput x j) := by
      simp_rw [hRow,Finset.mul_sum,mul_assoc]
    rw [hdot,show BatchTwoActivation.relu = relu by rfl,relu_mul_of_nonneg (ha₀ i)]
    unfold shallowReluRidge c
    field_simp [ne_of_gt (Real.sqrt_pos.2 (Nat.cast_pos.mpr hd : (0:ℝ) < d))]

theorem shallow_relu_abs_le_path {d N : ℕ} (hd : 0 < d) (w : Weights d N 0)
    (x : RealInput d) (hx : ∀ j, |x j| ≤ 1) :
    |output BatchTwoActivation.relu w x| ≤ 2*shallowPathMass w := by
  obtain ⟨θ,c,hθ,hc,hOutput⟩ := shallow_relu_path_representation hd w
  rw [hOutput,← hc]
  exact shallow_relu_ridge_sum_abs_le hd θ hθ c x hx

theorem shallow_relu_exact_path_balance {d k N : ℕ} (hd : 0 < d) (hN : 0 < N)
    (hkN : k ≤ N) (θ : Fin k → Fin (d+1) → ℝ) (hθ : ∀ i, (∑ j, (θ i j)^2) = 1)
    (c : Fin k → ℝ) :
    ∃ w : Weights d N 0,
      (∀ x, output BatchTwoActivation.relu w x = ∑ i, c i*shallowReluRidge (θ i) x) ∧
      (∀ b, weightedLayerEnergy w (.inr b) = ∑ i, |c i|) ∧
      weightedSquaredNorm w = 2*(∑ i, |c i|) := by
  obtain ⟨p,rfl⟩ := Nat.exists_eq_add_of_le hkN
  let u : Fin (k+p) → ℝ := Fin.addCases c (fun _ => 0)
  let η : Fin (k+p) → Fin (d+1) → ℝ := Fin.addCases θ (fun _ => unitBiasDirection d)
  have hη (i : Fin (k+p)) : (∑ j, (η i j)^2) = 1 := by
    refine Fin.addCases (motive := fun i => (∑ j, (η i j)^2) = 1) (fun i => ?_) (fun i => ?_) i
    · simpa only [η,Fin.addCases_left] using hθ i
    · simpa only [η,Fin.addCases_right] using unitBiasDirection_sq_sum d
  let D := (d:ℝ)
  let M := ((k+p:ℕ):ℝ)
  have hD : 0 < D := Nat.cast_pos.mpr hd
  have hM : 0 < M := Nat.cast_pos.mpr hN
  let a (i : Fin (k+p)) := Real.sqrt (M*|u i|/D)
  let b (i : Fin (k+p)) := sign (u i)*Real.sqrt (|u i|/M)
  let w : Weights d (k+p) 0
    | .inl (i,j) => a i*η i j
    | .inr (.inl t) => Fin.elim0 t.1
    | .inr (.inr i) => b i
  have hP : (∑ i, |u i|) = ∑ i, |c i| := by
    rw [Fin.sum_univ_add]
    simp [u,Fin.addCases_left,Fin.addCases_right]
  have hA (i : Fin (k+p)) : D/M*(a i)^2 = |u i| := by
    unfold a
    rw [Real.sq_sqrt (by positivity)]
    field_simp
  have hB (i : Fin (k+p)) : M*(b i)^2 = |u i| := by
    unfold b
    have hs : (sign (u i))^2 = 1 := by unfold sign; split <;> norm_num
    rw [mul_pow,hs,one_mul,Real.sq_sqrt (by positivity)]
    field_simp
  have hFirst : weightedLayerEnergy w (.inr true) = ∑ i, |c i| := by
    change D/M*(∑ i, ∑ j, (a i*η i j)^2) = _
    have h (i : Fin (k+p)) : (∑ j, (a i*η i j)^2) = (a i)^2 := by
      simp only [mul_pow,← Finset.mul_sum,hη,mul_one]
    simp only [h,Finset.mul_sum,hA,hP]
  have hLast : weightedLayerEnergy w (.inr false) = ∑ i, |c i| := by
    change M*(∑ i, (b i)^2) = _
    simp only [Finset.mul_sum,hB,hP]
  refine ⟨w,?_,fun z => Bool.casesOn z hLast hFirst,?_⟩
  · intro x
    have hAtom (i : Fin (k+p)) :
        b i*relu (∑ j, (a i*η i j)*augmentedInput x j) = u i*shallowReluRidge (η i) x := by
      simp_rw [mul_assoc (a i),← Finset.mul_sum]
      unfold shallowReluRidge
      have h := (shallow_relu_balanced_atom hD hM (u i) (∑ j, η i j*augmentedInput x j)).1
      exact h.trans (by unfold D; ring)
    change (∑ i, b i*relu (∑ j, (a i*η i j)*augmentedInput x j)) = _
    simp_rw [hAtom]
    rw [Fin.sum_univ_add (fun i => u i*shallowReluRidge (η i) x)]
    simp only [u,η,Fin.addCases_left,Fin.addCases_right,zero_mul,Finset.sum_const_zero,add_zero]
  · rw [← BatchTwoActivation.weightedLayerEnergy_sum]
    simp only [Fintype.sum_sum_type,Finset.univ_eq_empty,Finset.sum_empty,zero_add,Fintype.sum_bool,
      hFirst,hLast]
    ring

end
end NeuralGeneralization.Agnostic
