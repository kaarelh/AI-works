import NeuralGeneralization.AgnosticTanhTeacher
import NeuralGeneralization.CylinderGeometry
import NeuralGeneralization.CloneSubspace

/-! Balanced clone groups fill every learner neuron. The hidden-state
subspace has dimension at most the original teacher width even when
the activation has a nonzero value at the origin. -/

namespace NeuralGeneralization.Agnostic
open Set ConcreteModel BatchTwoContinuous
open scoped BigOperators Matrix

noncomputable section
set_option maxHeartbeats 3300000

def balancedCloneSize (m N : ℕ) (j : Fin m) : ℕ :=
  N/m+if j.val < N%m then 1 else 0

theorem balancedCloneSize_pos {m N : ℕ} (hm : 0 < m) (hmN : m ≤ N) (j : Fin m) :
    0 < balancedCloneSize m N j :=
  (Nat.div_pos hmN hm).trans_le (Nat.le_add_right _ _)

theorem balancedCloneSize_ratio_le_two {m N : ℕ} (hm : 0 < m) (hmN : m ≤ N) (i j : Fin m) :
    (balancedCloneSize m N i:ℝ)/(balancedCloneSize m N j:ℝ) ≤ 2 := by
  have hs : 0 < (balancedCloneSize m N j:ℝ) := Nat.cast_pos.mpr (balancedCloneSize_pos hm hmN j)
  apply (div_le_iff₀ hs).mpr
  have h : 0 < N/m := Nat.div_pos hmN hm
  have hN : balancedCloneSize m N i ≤ 2*balancedCloneSize m N j := by
    unfold balancedCloneSize
    split_ifs <;> omega
  exact_mod_cast hN

theorem balancedCloneSize_parent_le_two {m N : ℕ} (hm : 0 < m) (hmN : m ≤ N) (j : Fin m) :
    (N:ℝ)/(balancedCloneSize m N j:ℝ) ≤ 2*(m:ℝ) := by
  have hs : 0 < (balancedCloneSize m N j:ℝ) := Nat.cast_pos.mpr (balancedCloneSize_pos hm hmN j)
  apply (div_le_iff₀ hs).mpr
  have hQ : 0 < N/m := Nat.div_pos hmN hm
  have hr := Nat.mod_lt N hm
  have hSum := Nat.mod_add_div N m
  have hA : N ≤ 2*m*(N/m) := by nlinarith
  have hB : N ≤ 2*m*balancedCloneSize m N j :=
    hA.trans (Nat.mul_le_mul_left _ (Nat.le_add_right _ _))
  exact_mod_cast hB

theorem balancedCloneSize_sum {m N : ℕ} (hm : 0 < m) :
    (∑ j : Fin m, balancedCloneSize m N j) = N := by
  classical
  let p := N%m
  have hp : p ≤ m := (Nat.mod_lt N hm).le
  let A : Finset (Fin m) := Finset.univ.filter fun j => j.val < p
  have hA : A.card = p := by
    let e : {j : Fin m // j ∈ A} ≃ Fin p :=
      { toFun := fun j => ⟨j.val.val,(Finset.mem_filter.mp j.prop).2⟩
        invFun := fun j => ⟨⟨j.val,j.prop.trans_le hp⟩,Finset.mem_filter.mpr ⟨Finset.mem_univ _,j.prop⟩⟩
        left_inv := fun _ => rfl
        right_inv := fun _ => rfl }
    have h := Fintype.card_congr e
    simpa only [Fintype.card_coe,Fintype.card_fin] using h
  unfold balancedCloneSize
  rw [Finset.sum_add_distrib,Finset.sum_ite,Finset.sum_const_zero,add_zero,Finset.sum_const,
    Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul,nsmul_eq_mul,mul_one]
  change m*(N/m)+A.card = N
  rw [hA,add_comm]
  exact Nat.mod_add_div _ _

def balancedCloneEquiv {m N : ℕ} (hm : 0 < m) :
    (Σ j : Fin m, Fin (balancedCloneSize m N j)) ≃ Fin N :=
  Fintype.equivOfCardEq (by rw [Fintype.card_sigma,Fintype.card_fin]; simpa only [Fintype.card_fin] using balancedCloneSize_sum (N := N) hm)

section Groups
variable {d m N r : ℕ} {s : Fin m → ℕ}
variable (e : (Σ j : Fin m, Fin (s j)) ≃ Fin N)

def groupedNeuron (i : Fin N) : Fin m := (e.symm i).1

def groupedWeights (w : Weights d m r) : Weights d N r
  | .inl (i,j) => w (.inl (groupedNeuron e i,j))
  | .inr (.inl (l,i,j)) => w (.inr (.inl (l,groupedNeuron e i,groupedNeuron e j)))/(s (groupedNeuron e j):ℝ)
  | .inr (.inr j) => w (.inr (.inr (groupedNeuron e j)))/(s (groupedNeuron e j):ℝ)

def groupedHidden (u : Fin m → ℝ) : Fin N → ℝ := u ∘ groupedNeuron e

theorem sum_grouped (f : Fin m → ℝ) :
    (∑ i : Fin N, f (groupedNeuron e i)) = ∑ j : Fin m, (s j:ℝ)*f j := by
  unfold groupedNeuron
  rw [Equiv.sum_comp e.symm (fun p : Σ j : Fin m, Fin (s j) => f p.1),Fintype.sum_sigma]
  simp only [Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul]

theorem sum_grouped_divide (hs : ∀ j, 0 < s j) (f : Fin m → ℝ) :
    (∑ i : Fin N, f (groupedNeuron e i)/(s (groupedNeuron e i):ℝ)) = ∑ j : Fin m, f j := by
  rw [sum_grouped e (fun j => f j/(s j:ℝ))]
  exact Finset.sum_congr rfl (fun j _ => mul_div_cancel₀ (f j) (Nat.cast_pos.mpr (hs j)).ne')

theorem firstHidden_grouped (φ : ℝ → ℝ) (w : Weights d m r) (x : RealInput d) :
    BatchTwoContinuous.firstHidden φ (groupedWeights e w) x =
      groupedHidden e (BatchTwoContinuous.firstHidden φ w x) := rfl

theorem hiddenStep_grouped (hs : ∀ j, 0 < s j)
    (φ : ℝ → ℝ) (w : Weights d m r) (u : Fin m → ℝ) (l : Fin r) :
    hiddenStep φ (groupedWeights e w) (groupedHidden e u) l =
      groupedHidden e (hiddenStep φ w u l) := by
  funext i
  simp only [hiddenStep,groupedWeights,groupedHidden,Function.comp_apply,div_mul_eq_mul_div]
  rw [sum_grouped_divide e hs (fun j => w (Sum.inr (Sum.inl (l,groupedNeuron e i,j)))*u j)]

theorem hiddenFold_grouped (hs : ∀ j, 0 < s j)
    (φ : ℝ → ℝ) (w : Weights d m r) (u : Fin m → ℝ) (ss : List (Fin r)) :
    ss.foldl (hiddenStep φ (groupedWeights e w)) (groupedHidden e u) =
      groupedHidden e (ss.foldl (hiddenStep φ w) u) := by
  induction ss generalizing u with
  | nil => rfl
  | cons l ss ih =>
    simp only [List.foldl_cons,hiddenStep_grouped e hs]
    exact ih _

theorem output_grouped (hs : ∀ j, 0 < s j)
    (φ : ℝ → ℝ) (w : Weights d m r) (x : RealInput d) :
    output φ (groupedWeights e w) x = output φ w x := by
  unfold output BatchTwoContinuous.finalHidden
  rw [firstHidden_grouped,hiddenFold_grouped e hs]
  simp only [groupedWeights,groupedHidden,Function.comp_apply,div_mul_eq_mul_div]
  exact sum_grouped_divide e hs (fun j => w (Sum.inr (Sum.inr j))*
    (List.finRange r).foldl (hiddenStep φ w) (BatchTwoContinuous.firstHidden φ w x) j)

def groupedSubspace : Submodule ℝ (Fin N → ℝ) :=
  Submodule.span ℝ (range (fun j : Fin m => fun i : Fin N =>
    if groupedNeuron e i = j then (1:ℝ) else 0))

theorem groupedHidden_mem (u : Fin m → ℝ) : groupedHidden e u ∈ groupedSubspace e := by
  classical
  have he : groupedHidden e u =
      ∑ j : Fin m, u j • (fun i => if groupedNeuron e i = j then (1:ℝ) else 0) := by
    funext i
    simp [groupedHidden]
  rw [he]
  exact Submodule.sum_mem _ (fun _ _ => Submodule.smul_mem _ _ (Submodule.subset_span ⟨_,rfl⟩))

theorem groupedSubspace_finrank_le : Module.finrank ℝ (groupedSubspace e) ≤ m := by
  classical
  let f (j : Fin m) (i : Fin N) := if groupedNeuron e i = j then (1:ℝ) else 0
  letI : Fintype (range f) := (finite_range f).fintype
  have h := finrank_span_le_card (R := ℝ) (range f)
  have h' := Fintype.card_range_le f
  simp only [toFinset_card,Fintype.card_fin] at h h'
  exact h.trans h'

theorem groupedWeights_square_energy {b : ℝ}
    (hs : ∀ j, 0 < s j) (hRatio : ∀ i j, (s i:ℝ)/(s j:ℝ) ≤ 2)
    (hRead : ∀ j, (N:ℝ)/(s j:ℝ) ≤ 2*(m:ℝ))
    (w : Weights d m r) (hw : boundedWeights b w) :
    let v := groupedWeights e w
    ((d:ℝ)/N*(∑ i, ∑ j, v (.inl (i,j))^2)) ≤ (d:ℝ)*((d:ℝ)+1)*b^2 ∧
    (∀ k : Fin r, (∑ i, ∑ j, v (.inr (.inl (k,i,j)))^2) ≤ 2*(m:ℝ)^2*b^2) ∧
    ((N:ℝ)*(∑ j, v (.inr (.inr j))^2)) ≤ 2*(m:ℝ)^2*b^2 := by
  intro v
  have hb2 (i : WeightIndex d m r) : (w i)^2 ≤ b^2 := by
    simpa only [sq_abs] using pow_le_pow_left₀ (abs_nonneg _) (hw i) 2
  constructor
  · have h : (∑ i : Fin N, ∑ j : Fin (d+1), v (.inl (i,j))^2) ≤ (N:ℝ)*(((d:ℝ)+1)*b^2) := by
      calc
        _ ≤ ∑ _i : Fin N, ∑ _j : Fin (d+1), b^2 :=
          Finset.sum_le_sum fun i _ => Finset.sum_le_sum fun j _ => hb2 _
        _ = _ := by simp only [Finset.sum_const,Finset.card_univ,Fintype.card_fin,
          nsmul_eq_mul,Nat.cast_add,Nat.cast_one]
    have h' := mul_le_mul_of_nonneg_left h (show 0 ≤ (d:ℝ)/N by positivity)
    by_cases hN : N = 0
    · simp [hN]
      positivity
    apply h'.trans_eq
    have hn : (N:ℝ) ≠ 0 := Nat.cast_ne_zero.mpr hN
    field_simp
  constructor
  · intro k
    have h : (∑ i : Fin N, ∑ j : Fin N, v (.inr (.inl (k,i,j)))^2) =
        ∑ a : Fin m, ∑ z : Fin m, (s a:ℝ)/(s z:ℝ)*(w (.inr (.inl (k,a,z))))^2 := by
      have hRow (i : Fin N) :
          (∑ j : Fin N, v (.inr (.inl (k,i,j)))^2) =
            ∑ z : Fin m, (s z:ℝ)*(w (.inr (.inl (k,groupedNeuron e i,z)))/(s z:ℝ))^2 :=
        sum_grouped e (fun z => (w (.inr (.inl (k,groupedNeuron e i,z)))/(s z:ℝ))^2)
      simp_rw [hRow]
      rw [sum_grouped e (fun a => ∑ z : Fin m, (s z:ℝ)*(w (.inr (.inl (k,a,z)))/(s z:ℝ))^2)]
      simp only [Finset.mul_sum]
      apply Finset.sum_congr rfl
      intro a _
      apply Finset.sum_congr rfl
      intro z _
      have hz : (s z:ℝ) ≠ 0 := (Nat.cast_pos.mpr (hs z)).ne'
      field_simp
    rw [h]
    calc
      _ ≤ ∑ _a : Fin m, ∑ _z : Fin m, 2*b^2 := Finset.sum_le_sum fun a _ =>
        Finset.sum_le_sum fun z _ => mul_le_mul (hRatio a z) (hb2 _) (sq_nonneg _) (by norm_num)
      _ = _ := by simp [nsmul_eq_mul]; ring
  · simp only [v,groupedWeights]
    rw [sum_grouped e (fun j => (w (.inr (.inr j))/(s j:ℝ))^2),Finset.mul_sum]
    calc
      _ = ∑ j : Fin m, (N:ℝ)/(s j:ℝ)*(w (.inr (.inr j)))^2 := by
        apply Finset.sum_congr rfl
        intro j _
        have hj : (s j:ℝ) ≠ 0 := (Nat.cast_pos.mpr (hs j)).ne'
        field_simp
      _ ≤ ∑ _j : Fin m, (2*(m:ℝ))*b^2 := Finset.sum_le_sum fun j _ =>
        mul_le_mul (hRead j) (hb2 _) (sq_nonneg _) (by positivity)
      _ = _ := by simp [nsmul_eq_mul]; ring

theorem groupedWeights_energy_le {b : ℝ}
    (hs : ∀ j, 0 < s j) (hRatio : ∀ i j, (s i:ℝ)/(s j:ℝ) ≤ 2)
    (hRead : ∀ j, (N:ℝ)/(s j:ℝ) ≤ 2*(m:ℝ))
    (w : Weights d m r) (hw : boundedWeights b w) :
    weightedSquaredNorm (groupedWeights e w) ≤ tanhTeacherEnergy d m r b := by
  obtain ⟨hFirst,hLayers,hReadout⟩ := groupedWeights_square_energy e hs hRatio hRead w hw
  let v := groupedWeights e w
  have hHidden : (∑ k : Fin r, ∑ i : Fin N, ∑ j : Fin N, v (.inr (.inl (k,i,j)))^2) ≤
      (r:ℝ)*(2*(m:ℝ)^2*b^2) := by
    calc
      _ ≤ ∑ _k : Fin r, 2*(m:ℝ)^2*b^2 := Finset.sum_le_sum fun k _ => hLayers k
      _ = _ := by simp [nsmul_eq_mul]
  unfold weightedSquaredNorm tanhTeacherEnergy
  nlinarith only [hFirst,hHidden,hReadout]

theorem exists_adapted_grouped_clone (hs : ∀ j, 0 < s j) (φ : ℝ → ℝ)
    (w : Weights d m r) :
    ∃ (b : OrthonormalBasis (Fin N) ℝ (EuclideanSpace ℝ (Fin N))) (J : Finset (Fin N)),
      J.card ≤ m ∧
      (∀ k i j, j ∉ J → basisCoordinates b
        (fun a => groupedWeights e w (.inr (.inl (k,i,a)))) j = 0) ∧
      (∀ (x : RealInput d) (ss : List (Fin r)) j, j ∉ J → basisCoordinates b
        (ss.foldl (hiddenStep φ (groupedWeights e w))
          (BatchTwoContinuous.firstHidden φ (groupedWeights e w) x)) j = 0) := by
  classical
  let S := groupedSubspace e
  let u : (Fin N → ℝ) ≃ₗ[ℝ] EuclideanSpace ℝ (Fin N) :=
    (WithLp.linearEquiv 2 ℝ (Fin N → ℝ)).symm
  let T := S.map u.toLinearMap
  obtain ⟨b,J,hJ,hSpan⟩ := AdaptedBasis.exists_adapted_orthonormalBasis N T
  have hCard : J.card ≤ m := by
    rw [hJ]
    change Module.finrank ℝ (S.map u.toLinearMap) ≤ m
    rw [LinearEquiv.finrank_map_eq]
    exact groupedSubspace_finrank_le e
  have hSupport (z : Fin N → ℝ) (hz : z ∈ S) : ∀ j, j ∉ J → basisCoordinates b z j = 0 := by
    apply basisCoordinates_zero_of_mem_span b J z
    rw [← hSpan]
    exact Submodule.mem_map.mpr ⟨z,hz,rfl⟩
  refine ⟨b,J,hCard,?_,?_⟩
  · intro k i
    exact hSupport _ (groupedHidden_mem e (fun j => w (.inr (.inl (k,groupedNeuron e i,j)))/(s j:ℝ)))
  · intro x ss
    apply hSupport
    rw [firstHidden_grouped,hiddenFold_grouped e hs]
    exact groupedHidden_mem e _

end Groups
end
end NeuralGeneralization.Agnostic
