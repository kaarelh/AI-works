import NeuralGeneralization.NeuralSpectrumMonotone

/-!
# Strict ordering of the full-cube arcsine spectrum

The difference between two Walsh coefficients separated by two coordinates
is the coefficient on the slice where those coordinates have opposite signs.
The two coordinates cancel there, leaving a sum over the other coordinates
with the original normalization. Its power of degree `S.card` has a strictly
positive coefficient at `S`, which persists through every arcsine iterate.
-/

noncomputable section
namespace NeuralGeneralization
open scoped BigOperators

variable {D d : ℕ}

/-- The full `D`-cube profile, before fixing a distinguished coordinate. -/
def fullArcsineProfile (D k : ℕ) (x : ClippingCube D) : ℝ :=
  iteratedArcsine k ((∑ i, cubeCoordinateSign (x i)) / (D : ℝ))

/-- Population eigenvalue, so the covariance matrix acts after division by
the cardinality of the cube. -/
def fullArcsineEigenvalue (k : ℕ) (S : Finset (Fin D)) : ℝ :=
  walshCoefficients (fullArcsineProfile D k) S

theorem fullArcsine_character_eigenvalue (k : ℕ) (S : Finset (Fin D)) (x : ClippingCube D) :
    uniformCubeMean (fun y =>
      iteratedArcsine k ((∑ i, cubeCoordinateSign (x i) * cubeCoordinateSign (y i)) / (D : ℝ))
        * walshCharacter S y) =
      fullArcsineEigenvalue k S * walshCharacter S x := by
  have he (y : ClippingCube D) :
      iteratedArcsine k ((∑ i, cubeCoordinateSign (x i) * cubeCoordinateSign (y i)) / (D : ℝ)) =
        walshKernel (walshCoefficients (fullArcsineProfile D k)) x y := by
    rw [← profile_product_walshKernel]
    simp only [fullArcsineProfile, cubeCoordinateSign_product]
  unfold uniformCubeMean fullArcsineEigenvalue
  simp_rw [he]
  rw [walshKernel_character_eigenvalue]
  have hM : (Fintype.card (ClippingCube D) : ℝ) ≠ 0 :=
    ne_of_gt (Nat.cast_pos.mpr Fintype.card_pos)
  field_simp

/-- Permuting the coordinates preserves the full-cube eigenvalue. -/
theorem fullArcsineEigenvalue_eq_of_card_eq (k : ℕ) (S T : Finset (Fin D))
    (hcard : S.card = T.card) :
    fullArcsineEigenvalue k S = fullArcsineEigenvalue k T := by
  classical
  let e : S ≃ T := Finset.equivOfCardEq hcard
  have hmap : S.map e.extendSubtype.toEmbedding = T := by
    apply Finset.eq_of_subset_of_card_le
    · intro x hx
      obtain ⟨y, hy, rfl⟩ := Finset.mem_map.mp hx
      exact e.extendSubtype_mem y hy
    · simpa only [Finset.card_map] using hcard.symm.le
  have he (x : ClippingCube D) :
      fullArcsineProfile D k (cubeReindex e.extendSubtype x) = fullArcsineProfile D k x := by
    unfold fullArcsineProfile
    rw [show (∑ i, cubeCoordinateSign (cubeReindex e.extendSubtype x i)) =
      ∑ i, cubeCoordinateSign (x i) from
        Equiv.sum_comp e.extendSubtype (fun i => cubeCoordinateSign (x i))]
  have h := (cubeReindex e.extendSubtype).sum_comp
    (fun x => fullArcsineProfile D k x * walshCharacter S x)
  simp_rw [he, walshCharacter_reindex, hmap] at h
  exact congrArg (fun t : ℝ => t / (Fintype.card (ClippingCube D) : ℝ)) h.symm

/-- All even modes vanish, including the constant mode. -/
theorem fullArcsineEigenvalue_even (k : ℕ) (S : Finset (Fin D)) (hS : Even S.card) :
    fullArcsineEigenvalue k S = 0 := by
  have he (x : ClippingCube D) :
      fullArcsineProfile D k (cubeNegate x) = -fullArcsineProfile D k x := by
    simp only [fullArcsineProfile, cubeNegate, Equiv.coe_fn_mk, cubeCoordinateSign_not,
      Finset.sum_neg_distrib, neg_div, iteratedArcsine_odd]
  have h := (cubeNegate (d := D)).sum_comp
    (fun x => fullArcsineProfile D k x * walshCharacter S x)
  simp_rw [he, walshCharacter_negate, hS.neg_one_pow, one_mul, neg_mul,
    Finset.sum_neg_distrib] at h
  have hz : (∑ x, fullArcsineProfile D k x * walshCharacter S x) = 0 := by linarith
  simp only [fullArcsineEigenvalue, walshCoefficients, uniformCubeMean, hz, zero_div]

namespace FullCubeSpectrum

/-- A partial sum of the coordinates with the full denominator. -/
def partialProfile (A : Finset (Fin D)) (x : ClippingCube D) : ℝ :=
  (∑ i ∈ A, cubeCoordinateSign (x i)) / (D : ℝ)

lemma partialProfile_abs_le_one (hD : 0 < D) (A : Finset (Fin D)) (x : ClippingCube D) :
    |partialProfile A x| ≤ 1 := by
  have hDp : (0 : ℝ) < D := Nat.cast_pos.mpr hD
  have hs (i : Fin D) : |cubeCoordinateSign (x i)| = 1 := by
    cases x i <;> norm_num [cubeCoordinateSign]
  rw [partialProfile, abs_div, abs_of_pos hDp, div_le_one hDp]
  calc
    _ ≤ ∑ i ∈ A, |cubeCoordinateSign (x i)| := Finset.abs_sum_le_sum_abs _ _
    _ = (A.card : ℝ) := by simp [hs]
    _ ≤ _ := Nat.cast_le.mpr ((Finset.card_le_univ A).trans_eq (Fintype.card_fin _))

lemma partialProfile_nonneg (A S : Finset (Fin D)) :
    0 ≤ walshCoefficients (partialProfile A) S := by
  have he : partialProfile A = fun x => ∑ i ∈ A,
      (1 / (D : ℝ)) * walshCharacter {i} x := by
    funext x
    simp only [partialProfile, walshCharacter, Finset.prod_singleton, Finset.sum_div,
      one_div_mul_eq_div]
  rw [he, walshCoefficients_finite_sum]
  apply Finset.sum_nonneg
  intro i _
  rw [walshCoefficients_character]
  positivity

lemma partialProfile_power_succ (A S : Finset (Fin D)) (m : ℕ) :
    walshCoefficients (fun x => partialProfile A x ^ (m + 1)) S =
      ∑ i ∈ A, (1 / (D : ℝ)) *
        walshCoefficients (fun x => partialProfile A x ^ m) (toggleCoordinate S i) := by
  have he : (fun x => partialProfile A x ^ (m + 1)) =
      fun x => ∑ i ∈ A, (1 / (D : ℝ)) *
        (partialProfile A x ^ m * cubeCoordinateSign (x i)) := by
    funext x
    rw [pow_succ, ← Finset.mul_sum, ← Finset.mul_sum]
    unfold partialProfile
    ring
  rw [he, walshCoefficients_finite_sum]
  apply Finset.sum_congr rfl
  intro i _
  simp only [walshCoefficients, uniformCubeMean, walshCharacter_toggle, mul_assoc]

/-- At the first possible power, one may select each prescribed coordinate
once. Inductively the last step toggles a chosen element of the set. -/
lemma partialProfile_card_power_pos (hD : 0 < D) (A S : Finset (Fin D)) (hSA : S ⊆ A) :
    0 < walshCoefficients (fun x => partialProfile A x ^ S.card) S := by
  induction S using Finset.induction_on with
  | empty =>
      simp only [Finset.card_empty, pow_zero]
      have he : (fun _ : ClippingCube D => (1 : ℝ)) = walshCharacter ∅ := by
        funext x
        simp [walshCharacter]
      rw [he, walshCoefficients_character, if_pos rfl]
      exact zero_lt_one
  | @insert i S hi ih =>
      rw [Finset.card_insert_of_notMem hi, partialProfile_power_succ]
      apply Finset.sum_pos'
      · exact fun j _ => mul_nonneg (by positivity)
          (profile_power_coefficient_nonneg _ (partialProfile_nonneg A) _ _)
      · refine ⟨i, hSA (Finset.mem_insert_self _ _), mul_pos (by positivity) ?_⟩
        rw [toggleCoordinate, if_pos (Finset.mem_insert_self _ _), Finset.erase_insert hi]
        exact ih ((Finset.subset_insert _ _).trans hSA)

lemma partialProfile_iterate_odd_pos (hD : 0 < D) (A S : Finset (Fin D)) (hSA : S ⊆ A)
    (hodd : Odd S.card) (k : ℕ) :
    0 < walshCoefficients (fun x => iteratedArcsine (k + 1) (partialProfile A x)) S := by
  let P := partialProfile A
  have hbound := partialProfile_abs_le_one hD A
  have hc := fun n => (arcsineLinkCoefficient_pos n).le
  induction k with
  | zero =>
      obtain ⟨n, hn⟩ := hodd
      have hp := partialProfile_card_power_pos hD A S hSA
      rw [hn] at hp
      exact (mul_pos (arcsineLinkCoefficient_pos n) hp).trans_le
        (profile_series_coefficient_term_lower P (fun x => iteratedArcsine 1 (P x))
          arcsineLinkCoefficient (fun j => 2 * j + 1) (partialProfile_nonneg A) hc
          (fun x => (hasSum_arcsineLink_closed (hbound x)).tendsto_sum_nat) n S)
  | succ k ih =>
      exact (mul_pos (arcsineLinkCoefficient_pos 0) ih).trans_le
        (profile_series_coefficient_lower (fun x => iteratedArcsine (k+1) (P x))
          (fun x => iteratedArcsine (k+1+1) (P x)) arcsineLinkCoefficient (fun j => 2*j+1)
          (iteratedArcsine_profile_coefficient_nonneg P hbound (partialProfile_nonneg A) (k+1))
          hc (by norm_num)
          (fun x => (hasSum_arcsineLink_closed
            (abs_iteratedArcsine_le_one (hbound x) (k+1))).tendsto_sum_nat) S)

/-- The difference of the characters is supported on opposite signs of
the two added coordinates. There one may replace `P` by `Q`. -/
lemma coefficient_gap (P Q : ClippingCube D → ℝ) (S : Finset (Fin D))
    (i j : Fin D) (hi : i ∉ S) (hj : j ∉ insert i S)
    (hopp : ∀ x : ClippingCube D, x i ≠ x j → P x = Q x)
    (hflip : ∀ x, Q (cubeFlip j x) = Q x) :
    walshCoefficients P S - walshCoefficients P (insert j (insert i S)) =
      walshCoefficients Q S := by
  let T := insert j (insert i S)
  have hjT : j ∈ T := Finset.mem_insert_self _ _
  have h := (cubeFlip j).sum_comp (fun x => Q x * walshCharacter T x)
  simp_rw [hflip, walshCharacter_flip, if_pos hjT, mul_neg, Finset.sum_neg_distrib] at h
  have hzero : (∑ x, Q x * walshCharacter T x) = 0 := by linarith
  have hpoint (x : ClippingCube D) :
      P x * walshCharacter S x - P x * walshCharacter T x =
      Q x * walshCharacter S x - Q x * walshCharacter T x := by
    by_cases he : x i = x j
    · have hχ : walshCharacter T x = walshCharacter S x := by
        simp only [T, walshCharacter, Finset.prod_insert hj, Finset.prod_insert hi, he,
          ← mul_assoc, ← pow_two, cubeCoordinateSign_sq, one_mul]
      simp only [hχ, sub_self]
    · rw [hopp x he]
  unfold walshCoefficients uniformCubeMean
  rw [← sub_div, ← Finset.sum_sub_distrib]
  change (∑ x, (P x * walshCharacter S x - P x * walshCharacter T x)) / _ = _
  simp_rw [hpoint]
  rw [Finset.sum_sub_distrib, hzero, sub_zero]

/-- The canceled pair leaves all variables of `S` available. -/
lemma two_coordinate_gap (k : ℕ) (S : Finset (Fin D))
    (i j : Fin D) (hi : i ∉ S) (hj : j ∉ insert i S) :
    fullArcsineEigenvalue k S - fullArcsineEigenvalue k (insert j (insert i S)) =
      walshCoefficients
        (fun x => iteratedArcsine k (partialProfile ((Finset.univ.erase i).erase j) x)) S := by
  have hji : j ≠ i := fun e => hj (Finset.mem_insert.mpr (Or.inl e))
  apply coefficient_gap _ _ _ i j hi hj
  · intro x hne
    have hz : cubeCoordinateSign (x i) + cubeCoordinateSign (x j) = 0 := by
      revert hne
      cases x i <;> cases x j <;> norm_num [cubeCoordinateSign]
    unfold fullArcsineProfile partialProfile
    rw [← Finset.add_sum_erase _ _ (Finset.mem_univ i),
      ← Finset.add_sum_erase _ _ (Finset.mem_erase.mpr ⟨hji, Finset.mem_univ j⟩),
      ← add_assoc, hz, zero_add]
  · intro x
    apply congrArg (iteratedArcsine k)
    unfold partialProfile
    congr 1
    apply Finset.sum_congr rfl
    intro l hl
    simp only [cubeFlip, Equiv.coe_fn_mk, Function.update_of_ne (Finset.mem_erase.mp hl).1]

end FullCubeSpectrum

open FullCubeSpectrum

theorem fullArcsineEigenvalue_odd_pos (k : ℕ) (S : Finset (Fin D)) (hS : Odd S.card) :
    0 < fullArcsineEigenvalue (k + 1) S := by
  have hD : 0 < D := by
    have hle := (Finset.card_le_univ S).trans_eq (Fintype.card_fin D)
    have := Nat.odd_iff.mp hS
    omega
  exact partialProfile_iterate_odd_pos hD Finset.univ S (Finset.subset_univ _) hS k

theorem fullArcsineEigenvalue_insert_two_lt (k : ℕ) (S : Finset (Fin D))
    (hS : Odd S.card) (i j : Fin D) (hi : i ∉ S) (hj : j ∉ insert i S) :
    fullArcsineEigenvalue (k + 1) (insert j (insert i S)) <
      fullArcsineEigenvalue (k + 1) S := by
  rw [← sub_pos, two_coordinate_gap (k + 1) S i j hi hj]
  refine partialProfile_iterate_odd_pos (Nat.zero_lt_of_lt i.isLt) _ S ?_ hS k
  rw [Finset.subset_erase, Finset.subset_erase]
  exact ⟨⟨Finset.subset_univ _, hi⟩, fun h => hj (Finset.mem_insert_of_mem h)⟩

/-- Strict decrease between any two odd levels of the full cube at every
positive iteration depth. No nesting of the two Walsh sets is needed. -/
theorem fullArcsineEigenvalue_strict_odd (k : ℕ) (S T : Finset (Fin D))
    (hS : Odd S.card) (hT : Odd T.card) (hlt : S.card < T.card) :
    fullArcsineEigenvalue (k + 1) T < fullArcsineEigenvalue (k + 1) S := by
  suffices h : ∀ n, ∀ U : Finset (Fin D), Odd U.card → U.card < T.card →
      T.card ≤ U.card + 2 * n →
      fullArcsineEigenvalue (k + 1) T < fullArcsineEigenvalue (k + 1) U from
    h T.card S hS hlt (by omega)
  intro n
  induction n with
  | zero =>
      intro U hU hlu hn
      omega
  | succ n ih =>
      intro U hU hlu hn
      have hgap : U.card + 2 ≤ T.card := by
        have := Nat.odd_iff.mp hU
        have := Nat.odd_iff.mp hT
        omega
      obtain ⟨i, _, hi⟩ := Finset.exists_mem_notMem_of_card_lt_card hlu
      obtain ⟨j, _, hj⟩ := Finset.exists_mem_notMem_of_card_lt_card
        (show (insert i U).card < T.card by rw [Finset.card_insert_of_notMem hi]; omega)
      have hstep := fullArcsineEigenvalue_insert_two_lt k U hU i j hi hj
      have hcard : (insert j (insert i U)).card = U.card + 2 := by
        rw [Finset.card_insert_of_notMem hj, Finset.card_insert_of_notMem hi]
      rcases (hcard.trans_le hgap).eq_or_lt with he | hl
      · rw [fullArcsineEigenvalue_eq_of_card_eq _ _ _ he] at hstep
        exact hstep
      · have ho : Odd (insert j (insert i U)).card := by
          rw [Nat.odd_iff, hcard]
          have := Nat.odd_iff.mp hU
          omega
        exact (ih _ ho hl (by omega)).trans hstep

/-- Fixing coordinate zero at the positive sign adds the two full-cube
coefficients with and without that coordinate. -/
theorem walshCoefficients_positive_slice (P : ClippingCube (d + 1) → ℝ) (S : Finset (Fin d)) :
    walshCoefficients (fun x : ClippingCube d => P (Fin.cons true x)) S =
      walshCoefficients P (S.map (Fin.succEmb d)) +
      walshCoefficients P (insert 0 (S.map (Fin.succEmb d))) := by
  let e : Bool × ClippingCube d ≃ ClippingCube (d + 1) :=
    Fin.consEquiv (fun _ : Fin (d + 1) => Bool)
  let U := S.map (Fin.succEmb d)
  have hzero : (0 : Fin (d+1)) ∉ U := by simp [U, Fin.succEmb]
  have hc : Fintype.card (ClippingCube (d+1)) = 2 * Fintype.card (ClippingCube d) := by
    rw [← Fintype.card_congr e, Fintype.card_prod, Fintype.card_bool]
  have hχ (b : Bool) (x : ClippingCube d) :
      walshCharacter U (e (b, x)) = walshCharacter S x := by
    simp [U, walshCharacter, Finset.prod_map, Fin.succEmb, e, Fin.consEquiv]
  have hχ' (b : Bool) (x : ClippingCube d) :
      walshCharacter (insert 0 U) (e (b, x)) = cubeCoordinateSign b * walshCharacter S x := by
    rw [walshCharacter, Finset.prod_insert hzero]
    have he : e (b, x) 0 = b := by simp [e]
    rw [he, ← hχ b x]
    rfl
  unfold walshCoefficients uniformCubeMean
  rw [← add_div, ← Finset.sum_add_distrib,
    ← e.sum_comp (fun y => P y * walshCharacter U y + P y * walshCharacter (insert 0 U) y),
    Fintype.sum_prod_type, Fintype.sum_bool, hc]
  simp only [hχ, hχ', cubeCoordinateSign, if_true, Bool.false_eq_true, if_false,
    one_mul, neg_one_mul, mul_neg, add_neg_cancel, Finset.sum_const_zero, add_zero,
    Finset.sum_add_distrib, Nat.cast_mul, Nat.cast_ofNat]
  have htrue (x : ClippingCube d) : e (true, x) = Fin.cons true x := rfl
  simp_rw [htrue]
  ring

/-- Exact comparison between a biased profile and the full cube with
one extra coordinate. -/
theorem arcsineProfile_coefficient_full_sum (k : ℕ) (S : Finset (Fin d)) :
    walshCoefficients (arcsineProfile d k) S =
      fullArcsineEigenvalue k (S.map (Fin.succEmb d)) +
      fullArcsineEigenvalue k (insert 0 (S.map (Fin.succEmb d))) := by
  have he : arcsineProfile d k = fun x : ClippingCube d =>
      fullArcsineProfile (d + 1) k (Fin.cons true x) := by
    funext x
    simp [fullArcsineProfile, arcsineProfile, biasedProfile, Fin.sum_univ_succ,
      cubeCoordinateSign]
  rw [he]
  exact walshCoefficients_positive_slice _ _

/-- The reduced even degree `2j` and odd degree `2j+1` both have exactly
the full odd eigenvalue `2j+1`. The formula also covers the last reduced
degree when it is even and hence unpaired. -/
theorem arcsineProfile_coefficient_full_odd (k : ℕ)
    (S : Finset (Fin d)) (T : Finset (Fin (d+1)))
    (hT : T.card = if Even S.card then S.card + 1 else S.card) :
    walshCoefficients (arcsineProfile d k) S = fullArcsineEigenvalue k T := by
  let U := S.map (Fin.succEmb d)
  have hzero : (0 : Fin (d+1)) ∉ U := by simp [U, Fin.succEmb]
  have hU : U.card = S.card := Finset.card_map _
  have hU' : (insert 0 U).card = S.card + 1 := by
    rw [Finset.card_insert_of_notMem hzero, hU]
  rw [arcsineProfile_coefficient_full_sum]
  by_cases hS : Even S.card
  · rw [if_pos hS] at hT
    rw [fullArcsineEigenvalue_even k U (by rw [hU]; exact hS), zero_add]
    exact fullArcsineEigenvalue_eq_of_card_eq k _ _ (hU'.trans hT.symm)
  · rw [if_neg hS] at hT
    have he : Even (insert 0 U).card := by
      rw [hU']
      exact (Nat.not_even_iff_odd.mp hS).add_odd (by decide : Odd 1)
    rw [fullArcsineEigenvalue_even k _ he, add_zero]
    exact fullArcsineEigenvalue_eq_of_card_eq k _ _ (hU.trans hT.symm)

/-- Spectral assertions for the iterated arcsine covariance. The full
dimension is `d+1` and the number of link applications is `k+1`. -/
theorem arcsine_full_spectrum_and_pairing (d k : ℕ) :
    (∀ S : Finset (Fin (d+1)), Even S.card → fullArcsineEigenvalue (k+1) S = 0) ∧
    (∀ S : Finset (Fin (d+1)), Odd S.card → 0 < fullArcsineEigenvalue (k+1) S) ∧
    (∀ S T : Finset (Fin (d+1)), Odd S.card → Odd T.card → S.card < T.card →
      fullArcsineEigenvalue (k+1) T < fullArcsineEigenvalue (k+1) S) ∧
    (∀ (S : Finset (Fin d)) (T : Finset (Fin (d+1))),
      T.card = (if Even S.card then S.card + 1 else S.card) →
      walshCoefficients (arcsineProfile d (k+1)) S = fullArcsineEigenvalue (k+1) T) ∧
    (∀ b : ClippingCube d → ℝ, (∃ x, b x ≠ 0) →
      0 < finiteQuadratic (arcsineCovariance d (k+1)) b) :=
  ⟨fullArcsineEigenvalue_even _, fullArcsineEigenvalue_odd_pos k,
    fullArcsineEigenvalue_strict_odd k, arcsineProfile_coefficient_full_odd _,
    arcsineCovariance_positiveDefinite d k⟩

#print axioms fullArcsine_character_eigenvalue
#print axioms arcsine_full_spectrum_and_pairing

end NeuralGeneralization
