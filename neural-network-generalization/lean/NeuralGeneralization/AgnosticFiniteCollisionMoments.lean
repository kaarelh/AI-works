import NeuralGeneralization.AgnosticFiniteCollisionLaw

/-! Second moment of the number of ordered noisy collisions. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open CompressionSampling (iidSamples)
open scoped BigOperators

noncomputable section

set_option maxHeartbeats 2400000

variable {X : Type*} [Fintype X] [MeasurableSpace X] [MeasurableSingletonClass X]

private def collisionEntry {n : ℕ} (U : Finset X) (a : Fin n × Fin n) (w : Fin n → X) : ℝ := by
  classical
  exact if a.1 = a.2 then 0 else (selectedCollision U a.1 a.2).indicator (fun _ => 1) w

/-- Number of ordered pairs of distinct indices with the same selected atom. -/
def orderedCollisionCount {n : ℕ} (U : Finset X) (w : Fin n → X) : ℝ :=
  ∑ a : Fin n × Fin n, collisionEntry U a w

omit [Fintype X] [MeasurableSpace X] [MeasurableSingletonClass X] in
private theorem collisionEntry_offdiag {n : ℕ} (U : Finset X) (i j : Fin n) (h : i ≠ j) :
    collisionEntry U (i,j) = (selectedCollision U i j).indicator (fun _ => 1) := by
  funext w
  exact if_neg h

omit [Fintype X] [MeasurableSpace X] [MeasurableSingletonClass X] in
private theorem collisionEntry_diag {n : ℕ} (U : Finset X) (i : Fin n) :
    collisionEntry U (i,i) = 0 := by
  funext w
  exact if_pos rfl

private theorem collisionEntry_mean {n : ℕ} (μ : Measure X) [IsProbabilityMeasure μ]
    (U : Finset X) (i j : Fin n) (h : i ≠ j) :
    (∫ w, collisionEntry U (i,j) w ∂iidSamples μ n) =
      (iidSamples μ n).real (selectedCollision U i j) := by
  rw [collisionEntry_offdiag U i j h, integral_indicator
    (Set.toFinite (selectedCollision U i j)).measurableSet, setIntegral_const, smul_eq_mul, mul_one]

private def collisionCov {n : ℕ} (μ : Measure X) (U : Finset X)
    (a b : Fin n × Fin n) : ℝ :=
  let ν := iidSamples μ n
  let f := collisionEntry U a
  let g := collisionEntry U b
  ∫ w, (f w-(∫ x, f x ∂ν))*(g w-(∫ x, g x ∂ν)) ∂ν

private theorem collisionCov_eq {n : ℕ} (μ : Measure X) [IsProbabilityMeasure μ]
    (U : Finset X) (i j k l : Fin n) (hij : i ≠ j) (hkl : k ≠ l) :
    collisionCov μ U (i,j) (k,l) =
      (iidSamples μ n).real (selectedCollision U i j ∩ selectedCollision U k l) -
        (iidSamples μ n).real (selectedCollision U i j)*
          (iidSamples μ n).real (selectedCollision U k l) := by
  classical
  let ν := iidSamples μ n
  let A := selectedCollision U i j
  let B := selectedCollision U k l
  let f := collisionEntry U (i,j)
  let g := collisionEntry U (k,l)
  let a := ν.real A
  let b := ν.real B
  have hF : (∫ w, f w ∂ν) = a := collisionEntry_mean μ U i j hij
  have hG : (∫ w, g w ∂ν) = b := collisionEntry_mean μ U k l hkl
  have hFG : (∫ w, f w*g w ∂ν) = ν.real (A ∩ B) := by
    have he (w : Fin n → X) : f w*g w = (A ∩ B).indicator (fun _ => (1:ℝ)) w := by
      change collisionEntry U (i,j) w*collisionEntry U (k,l) w = _
      rw [collisionEntry_offdiag U i j hij, collisionEntry_offdiag U k l hkl]
      by_cases ha : w ∈ A <;> by_cases hb : w ∈ B <;> simp [A, B, ha, hb]
    simp only [he]
    rw [integral_indicator (Set.toFinite (A ∩ B)).measurableSet, setIntegral_const, smul_eq_mul, mul_one]
  change (∫ w, (f w-(∫ x, f x ∂ν))*(g w-(∫ x, g x ∂ν)) ∂ν) = ν.real (A ∩ B)-a*b
  rw [hF,hG]
  have he (w : Fin n → X) : (f w-a)*(g w-b) = f w*g w-a*g w-b*f w+a*b := by ring
  simp only [he]
  have h₁ : (∫ w, f w*g w-a*g w-b*f w+a*b ∂ν) =
      (∫ w, f w*g w-a*g w-b*f w ∂ν)+(∫ _w, a*b ∂ν) :=
    integral_add Integrable.of_finite Integrable.of_finite
  have h₂ : (∫ w, f w*g w-a*g w-b*f w ∂ν) =
      (∫ w, f w*g w-a*g w ∂ν)-(∫ w, b*f w ∂ν) :=
    integral_sub Integrable.of_finite Integrable.of_finite
  have h₃ : (∫ w, f w*g w-a*g w ∂ν) =
      (∫ w, f w*g w ∂ν)-(∫ w, a*g w ∂ν) :=
    integral_sub Integrable.of_finite Integrable.of_finite
  rw [h₁,h₂,h₃,hFG,integral_const_mul,integral_const_mul,hF,hG,integral_const,probReal_univ,one_smul]
  ring

private def collisionCapEntry {n : ℕ} (A B : ℝ) (a b : Fin n × Fin n) : Fin 6 → ℝ :=
  ![if a = b then A else 0, if (a.2,a.1) = b then A else 0,
    if a.1 = b.1 then B else 0, if a.1 = b.2 then B else 0,
    if a.2 = b.1 then B else 0, if a.2 = b.2 then B else 0]

private def collisionCap {n : ℕ} (A B : ℝ) (a b : Fin n × Fin n) : ℝ :=
  ∑ k, collisionCapEntry A B a b k

private theorem collisionCapEntry_nonneg {n : ℕ} {A B : ℝ} (ha : 0 ≤ A) (hb : 0 ≤ B)
    (a b : Fin n × Fin n) (k : Fin 6) : 0 ≤ collisionCapEntry A B a b k := by
  fin_cases k <;> simp [collisionCapEntry] <;> positivity

private theorem collisionCapEntry_le {n : ℕ} {A B : ℝ} (ha : 0 ≤ A) (hb : 0 ≤ B)
    (a b : Fin n × Fin n) (k : Fin 6) : collisionCapEntry A B a b k ≤ collisionCap A B a b :=
  Finset.single_le_sum (fun j _ => collisionCapEntry_nonneg ha hb a b j) (Finset.mem_univ k)

private theorem collisionCov_le_cap {n : ℕ} (μ : Measure X) [IsProbabilityMeasure μ]
    (U : Finset X) {q : ℝ} (hq : 0 ≤ q) (hU : ∀ u ∈ U, μ.real {u} = q)
    (hTotal : (U.card:ℝ)*q ≤ 1) (a b : Fin n × Fin n) :
    let A := (U.card:ℝ)*q^2
    let B := (U.card:ℝ)*q^3*(1-(U.card:ℝ)*q)
    collisionCov μ U a b ≤ collisionCap A B a b := by
  classical
  intro A B
  have hA0 : 0 ≤ A := by unfold A; positivity
  have hB0 : 0 ≤ B := by unfold B; positivity [sub_nonneg.mpr hTotal]
  have hc : 0 ≤ collisionCap A B a b := Finset.sum_nonneg (fun k _ => collisionCapEntry_nonneg hA0 hB0 a b k)
  rcases a with ⟨i,j⟩
  rcases b with ⟨k,l⟩
  by_cases hij : i = j
  · subst j
    have hz : collisionCov μ U (i,i) (k,l) = 0 := by
      simp [collisionCov, collisionEntry_diag]
    rw [hz]
    exact hc
  by_cases hkl : k = l
  · subst l
    have hz : collisionCov μ U (i,j) (k,k) = 0 := by
      simp [collisionCov, collisionEntry_diag]
    rw [hz]
    exact hc
  rw [collisionCov_eq μ U i j k l hij hkl, iid_selectedCollision_probability μ U hU i j hij,
    iid_selectedCollision_probability μ U hU k l hkl]
  change _ - A*A ≤ _
  have hB : (U.card:ℝ)*q^3-A*A = B := by unfold A B; ring
  have hSame (h : selectedCollision U i j = selectedCollision U k l) :
      (iidSamples μ n).real (selectedCollision U i j ∩ selectedCollision U k l)-A*A ≤ A := by
    rw [← h, Set.inter_self, iid_selectedCollision_probability μ U hU i j hij]
    exact sub_le_self _ (mul_nonneg hA0 hA0)
  have hTouch : ∀ u v w : Fin n, u ≠ v → u ≠ w → v ≠ w →
      (iidSamples μ n).real (selectedCollision U u v ∩ selectedCollision U u w)-A*A = B := by
    intro u v w huv huw hvw
    rw [iid_touchingCollisions_probability μ U hU u v w huv huw hvw]
    exact hB
  by_cases hik : i = k
  · subst k
    by_cases hjl : j = l
    · subst l
      exact (hSame rfl).trans (by
        have h := collisionCapEntry_le hA0 hB0 (i,j) (i,j) 0
        simpa [collisionCapEntry] using h)
    · rw [hTouch i j l hij hkl hjl]
      have h := collisionCapEntry_le hA0 hB0 (i,j) (i,l) 2
      simpa [collisionCapEntry] using h
  by_cases hil : i = l
  · subst l
    by_cases hjk : j = k
    · subst k
      exact (hSame (selectedCollision_comm U i j)).trans (by
        have h := collisionCapEntry_le hA0 hB0 (i,j) (j,i) 1
        simpa [collisionCapEntry] using h)
    · rw [selectedCollision_comm U k i, hTouch i j k hij hik hjk]
      have h := collisionCapEntry_le hA0 hB0 (i,j) (k,i) 3
      simpa [collisionCapEntry] using h
  by_cases hjk : j = k
  · subst k
    rw [selectedCollision_comm U i j, hTouch j i l (Ne.symm hij) hkl hil]
    have h := collisionCapEntry_le hA0 hB0 (i,j) (j,l) 4
    simpa [collisionCapEntry] using h
  by_cases hjl : j = l
  · subst l
    rw [selectedCollision_comm U i j, selectedCollision_comm U k j, hTouch j i k (Ne.symm hij) (Ne.symm hkl) hik]
    have h := collisionCapEntry_le hA0 hB0 (i,j) (k,j) 5
    simpa [collisionCapEntry] using h
  rw [iid_disjointCollisions_probability μ U hU i j k l hij hkl hik hil hjk hjl]
  change A^2-A*A ≤ _
  rw [sq, sub_self]
  exact hc

private theorem collisionCap_sum {n : ℕ} (A B : ℝ) (a : Fin n × Fin n) :
    (∑ b : Fin n × Fin n, collisionCap A B a b) = 2*A+4*(n:ℝ)*B := by
  classical
  have hOne (a : Fin n × Fin n) : (∑ b, if a = b then A else 0) = A := by
    rw [Finset.sum_eq_single a]
    · simp
    · intro b _ hb
      simp only [if_neg (Ne.symm hb)]
    · simp
  have hLeft (i : Fin n) : (∑ b : Fin n × Fin n, if i = b.1 then B else 0) = (n:ℝ)*B := by
    rw [Fintype.sum_prod_type]
    rw [Finset.sum_eq_single i]
    · simp
    · intro j _ hj
      simp [Ne.symm hj]
    · simp
  have hRight (i : Fin n) : (∑ b : Fin n × Fin n, if i = b.2 then B else 0) = (n:ℝ)*B := by
    rw [Fintype.sum_prod_type]
    have he : (∑ j : Fin n, if i = j then B else 0) = B := by
      rw [Finset.sum_eq_single i]
      · simp
      · intro j _ hj
        simp only [if_neg (Ne.symm hj)]
      · simp
    simp only [he, Finset.sum_const, Finset.card_univ, Fintype.card_fin, nsmul_eq_mul]
  simp [collisionCap, collisionCapEntry, Fin.sum_univ_succ, Finset.sum_add_distrib, hOne, hLeft, hRight]
  ring

/-- Mean and variance bounds for the actual ordered collision count. -/
theorem iid_ordered_collision_moments {n : ℕ} (μ : Measure X) [IsProbabilityMeasure μ]
    (U : Finset X) {q : ℝ} (hq : 0 ≤ q) (hU : ∀ u ∈ U, μ.real {u} = q)
    (hTotal : (U.card:ℝ)*q ≤ 1) :
    let ν := iidSamples μ n
    let F := orderedCollisionCount (n := n) U
    let A := (U.card:ℝ)*q^2
    let B := (U.card:ℝ)*q^3*(1-(U.card:ℝ)*q)
    (∫ w, F w ∂ν) ≤ (n:ℝ)^2*A ∧
    (∫ w, (F w-(∫ x, F x ∂ν))^2 ∂ν) ≤ (n:ℝ)^2*(2*A+4*(n:ℝ)*B) := by
  classical
  intro ν F A B
  let c := collisionEntry (n := n) U
  have he : (∫ w, F w ∂ν) = ∑ a, ∫ w, c a w ∂ν :=
    integral_finsetSum _ (fun _ _ => Integrable.of_finite)
  have hb (a : Fin n × Fin n) : (∫ w, c a w ∂ν) ≤ A := by
    rcases a with ⟨i,j⟩
    by_cases hij : i=j
    · subst j
      change (∫ w, collisionEntry U (i,i) w ∂ν) ≤ A
      rw [collisionEntry_diag]
      simp only [Pi.zero_apply,integral_zero]
      unfold A
      positivity
    · exact ((collisionEntry_mean μ U i j hij).trans
        (iid_selectedCollision_probability μ U hU i j hij)).le
  have hMean : (∫ w, F w ∂ν) ≤ (n:ℝ)^2*A := by
    rw [he]
    calc
      _ ≤ ∑ _a : Fin n × Fin n, A := Finset.sum_le_sum (fun a _ => hb a)
      _ = _ := by simp [Fintype.card_prod,nsmul_eq_mul,pow_two]
  refine ⟨hMean,?_⟩
  let g := fun a w => c a w-(∫ x, c a x ∂ν)
  have hC (w : Fin n → X) : F w-(∫ x, F x ∂ν) = ∑ a, g a w := by
    rw [he]
    change (∑ a, c a w) - (∑ a, ∫ x, c a x ∂ν) = _
    rw [← Finset.sum_sub_distrib]
  have hSq (w : Fin n → X) : (F w-(∫ x, F x ∂ν))^2 = ∑ a, ∑ b, g a w*g b w := by
    rw [hC, pow_two, Finset.sum_mul]
    simp_rw [Finset.mul_sum]
  have hInt : (∫ w, ∑ a, ∑ b, g a w*g b w ∂ν) = ∑ a, ∑ b, collisionCov (n := n) μ U a b := by
    rw [integral_finsetSum _ (fun _ _ => Integrable.of_finite)]
    apply Finset.sum_congr rfl
    intro a _
    rw [integral_finsetSum _ (fun _ _ => Integrable.of_finite)]
    rfl
  simp only [hSq]
  rw [hInt]
  calc
    _ ≤ ∑ a, ∑ b, collisionCap A B a b := Finset.sum_le_sum (fun a _ => Finset.sum_le_sum (fun b _ =>
      collisionCov_le_cap μ U hq hU hTotal a b))
    _ = _ := by simp [collisionCap_sum, Fintype.card_prod, nsmul_eq_mul, pow_two, mul_add]

section Counts

variable [DecidableEq X]

omit [Fintype X] [MeasurableSpace X] [MeasurableSingletonClass X] in
private theorem atomCount_indicator_sum {n : ℕ} (w : Fin n → X) (a : X) :
    (atomCount w a:ℝ) = ∑ i, (if w i = a then 1 else 0 : ℝ) := by
  unfold atomCount sampleCell
  rw [Finset.card_eq_sum_ones, Nat.cast_sum]
  simp only [Nat.cast_one, Finset.sum_filter]

omit [Fintype X] [MeasurableSpace X] [MeasurableSingletonClass X] in
/-- The sum of squared cell counts includes ordered collisions and
at most one diagonal contribution per observation. -/
theorem occupancy_square_le_orderedCollisions {n : ℕ} (U : Finset X) (w : Fin n → X) :
    (∑ a ∈ U, (atomCount w a:ℝ)^2) ≤ (n:ℝ)+orderedCollisionCount U w := by
  classical
  have hprod (a : X) : (atomCount w a:ℝ)^2 =
      ∑ i : Fin n, ∑ j : Fin n, (if w i=a ∧ w j=a then 1 else 0 : ℝ) := by
    rw [atomCount_indicator_sum, pow_two, Finset.sum_mul]
    simp_rw [Finset.mul_sum]
    apply Finset.sum_congr rfl
    intro i _
    apply Finset.sum_congr rfl
    intro j _
    by_cases hi : w i=a <;> by_cases hj : w j=a <;> simp [hi,hj]
  have hcell (i j : Fin n) : (∑ a ∈ U, (if w i=a ∧ w j=a then 1 else 0 : ℝ)) =
      (selectedCollision U i j).indicator (fun _ => (1:ℝ)) w := by
    by_cases h : w i=w j
    · have he : (∑ a ∈ U, (if w i=a ∧ w j=a then 1 else 0 : ℝ)) =
          ∑ a ∈ U, (if w i=a then 1 else 0 : ℝ) := by
        apply Finset.sum_congr rfl
        intro a _
        simp [← h]
      rw [he]
      simp [selectedCollision, Set.indicator_apply, h]
    · have hn (a : X) : ¬(w i=a ∧ w j=a) := fun hh => h (hh.1.trans hh.2.symm)
      simp [hn,selectedCollision,h]
  simp only [hprod]
  rw [Finset.sum_comm]
  have hh : (∑ i : Fin n, ∑ a ∈ U, ∑ j : Fin n, (if w i=a ∧ w j=a then 1 else 0 : ℝ)) =
      ∑ i : Fin n, ∑ j : Fin n, (selectedCollision U i j).indicator (fun _ => (1:ℝ)) w := by
    apply Finset.sum_congr rfl
    intro i _
    rw [Finset.sum_comm]
    exact Finset.sum_congr rfl (fun j _ => hcell i j)
  rw [hh]
  rw [← Fintype.sum_prod_type (fun a : Fin n × Fin n =>
    (selectedCollision U a.1 a.2).indicator (fun _ => (1:ℝ)) w)]
  have hRow (a : Fin n × Fin n) :
      (selectedCollision U a.1 a.2).indicator (fun _ => (1:ℝ)) w ≤
        (if a.1=a.2 then 1 else 0)+collisionEntry U a w := by
    by_cases he : a.1=a.2
    · simp only [collisionEntry, if_pos he, add_zero]
      exact Set.indicator_le_self' (fun _ _ => (by norm_num : 0 ≤ (1:ℝ))) _
    · simp only [collisionEntry, if_neg he, zero_add]
      exact le_rfl
  calc
    _ ≤ ∑ a : Fin n × Fin n, ((if a.1=a.2 then 1 else 0)+collisionEntry U a w) :=
      Finset.sum_le_sum (fun a _ => hRow a)
    _ = _ := by
      rw [Finset.sum_add_distrib]
      change (∑ a : Fin n × Fin n, (if a.1=a.2 then 1 else 0 : ℝ))+orderedCollisionCount U w = _
      congr 1
      rw [Fintype.sum_prod_type]
      have h (i : Fin n) : (∑ j : Fin n, (if i=j then 1 else 0 : ℝ)) = 1 := by simp
      simp only [h, Finset.sum_const, Finset.card_univ, Fintype.card_fin, nsmul_eq_mul, mul_one]

/-- When the noisy atoms are uniform and at least as numerous as the
observations, the squared occupancy count exceeds four times the
sample size with probability at most the reciprocal sample size. -/
theorem iid_occupancy_square_failure {n : ℕ} (hn : 0 < n) (μ : Measure X) [IsProbabilityMeasure μ]
    (U : Finset X) (hM : n ≤ U.card) {p : ℝ} (hp : 0 ≤ p) (hp₁ : p ≤ 1)
    (hMass : ∀ a ∈ U, μ.real {a} = p/(U.card:ℝ)) :
    (iidSamples μ n).real {w | 4*(n:ℝ) < ∑ a ∈ U, (atomCount w a:ℝ)^2} ≤ 1/(n:ℝ) := by
  let ν := iidSamples μ n
  let F := orderedCollisionCount (n := n) U
  let M : ℝ := U.card
  let q := p/M
  let A := M*q^2
  let B := M*q^3*(1-M*q)
  let E := ∫ w, F w ∂ν
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hMn : (n:ℝ) ≤ M := Nat.cast_le.mpr hM
  have hMpos : 0 < M := hnR.trans_le hMn
  have hq : 0 ≤ q := div_nonneg hp hMpos.le
  have hT : M*q = p := by unfold q; field_simp
  have hT' : M*q ≤ 1 := hT.trans_le hp₁
  have hAeq : A = p^2/M := by unfold A q; field_simp
  have hBeq : B = p^3*(1-p)/M^2 := by unfold B; rw [hT]; unfold q; field_simp
  have hp2 : p^2 ≤ 1 := by simpa only [one_pow] using pow_le_pow_left₀ hp hp₁ 2
  have hp3 : p^3 ≤ p := by
    rw [pow_succ]
    simpa only [one_mul] using mul_le_mul_of_nonneg_right hp2 hp
  have hpB : p^3*(1-p) ≤ 1/4 := (mul_le_mul_of_nonneg_right hp3 (sub_nonneg.mpr hp₁)).trans
    (by nlinarith only [sq_nonneg (p-1/2)])
  have hA : A ≤ 1/(n:ℝ) := by
    rw [hAeq]
    exact (div_le_div_of_nonneg_right hp2 hMpos.le).trans (one_div_le_one_div_of_le hnR hMn)
  have hB : B ≤ (1/4)/((n:ℝ)^2) := by
    rw [hBeq]
    exact (div_le_div_of_nonneg_right hpB (sq_nonneg M)).trans
      (div_le_div_of_nonneg_left (by norm_num) (sq_pos_of_pos hnR) (pow_le_pow_left₀ hnR.le hMn 2))
  obtain ⟨hMean,hVar⟩ := iid_ordered_collision_moments (n := n) μ U hq hMass hT'
  change E ≤ (n:ℝ)^2*A at hMean
  have hE : E ≤ (n:ℝ) := by
    apply hMean.trans
    apply (mul_le_mul_of_nonneg_left hA (sq_nonneg (n:ℝ))).trans_eq
    field_simp
  have hV : (∫ w, (F w-E)^2 ∂ν) ≤ 3*(n:ℝ) := by
    change (∫ w, (F w-E)^2 ∂ν) ≤ (n:ℝ)^2*(2*A+4*(n:ℝ)*B) at hVar
    apply hVar.trans
    apply (mul_le_mul_of_nonneg_left (add_le_add
      (mul_le_mul_of_nonneg_left hA (by norm_num)) (mul_le_mul_of_nonneg_left hB (by positivity)))
      (sq_nonneg (n:ℝ))).trans_eq
    field_simp
    ring
  have hs : {w : Fin n → X | 4*(n:ℝ) < ∑ a ∈ U, (atomCount w a:ℝ)^2} ⊆
      {w | (2*(n:ℝ))^2 ≤ (F w-E)^2} := by
    intro w hw
    change 4*(n:ℝ) < ∑ a ∈ U, (atomCount w a:ℝ)^2 at hw
    change (2*(n:ℝ))^2 ≤ (F w-E)^2
    have h := occupancy_square_le_orderedCollisions U w
    change _ ≤ (n:ℝ)+F w at h
    have h2 : 2*(n:ℝ) ≤ F w-E := by linarith only [h,hw,hE]
    exact pow_le_pow_left₀ (by positivity) h2 2
  have hMarkov := mul_meas_ge_le_integral_of_nonneg (μ := ν)
    (f := fun w => (F w-E)^2) (ae_of_all _ (fun _ => sq_nonneg _))
    Integrable.of_finite ((2*(n:ℝ))^2)
  have h := (mul_le_mul_of_nonneg_left (measureReal_mono (μ := ν) hs) (sq_nonneg _)).trans (hMarkov.trans hV)
  have hthreshold : 0 < (2*(n:ℝ))^2 := by positivity
  apply (le_div_iff₀ hnR).mpr
  have h1 : ν.real {w | 4*(n:ℝ) < ∑ a ∈ U, (atomCount w a:ℝ)^2} ≤
      (3*(n:ℝ))/(2*(n:ℝ))^2 := (le_div_iff₀ hthreshold).mpr (by rw [mul_comm]; exact h)
  calc
    _ ≤ (3*(n:ℝ)/(2*(n:ℝ))^2)*(n:ℝ) := mul_le_mul_of_nonneg_right h1 hnR.le
    _ ≤ _ := by field_simp; norm_num

end Counts

end
end NeuralGeneralization.Agnostic
