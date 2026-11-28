import NeuralGeneralization.AgnosticGaussianProgramMoments

/-! Separate stability estimates for the averaged vector and the scalar
variance. Only the exact averaged vector is required to have bounded norm. -/

namespace NeuralGeneralization.Agnostic
open InnerProductSpace
open scoped BigOperators NNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 4000000

variable {I J : Type*} [Fintype I] [Fintype J]

def gaussianProgramVariance (b : J → EuclideanSpace ℝ I) (h q : I → ℝ) : ℝ :=
  (∑ i, q i)/(Fintype.card I:ℝ)-squareEnergy (gaussianProgramFactor b h)

omit [Fintype J] in
theorem gaussian_program_variance_eq_complement [DecidableEq I] (hI : 0 < Fintype.card I)
    (b : OrthonormalBasis I ℝ (EuclideanSpace ℝ I)) (p : Finset I) (h : I → ℝ) :
    gaussianProgramVariance (fun k : p => b k.val) h (fun i => (h i)^2) =
      squareEnergy (fun k : {i // i ∉ p} =>
        gaussianFeatureCoordinates b (fun _ : Unit => fun i => h i/Real.sqrt (Fintype.card I)) () k.val) := by
  let A (_ : Unit) (i : I) := h i/Real.sqrt (Fintype.card I)
  let C := gaussianFeatureCoordinates b A ()
  have hE : squareEnergy (A ()) = (∑ i, (h i)^2)/(Fintype.card I:ℝ) := by
    unfold squareEnergy A
    simp only [div_pow,Real.sq_sqrt (Nat.cast_nonneg (α := ℝ) (Fintype.card I))]
    rw [Finset.sum_div]
  have hf (j : p) : gaussianProgramFactor (fun k : p => b k.val) h j = C j.val :=
    gaussian_program_factor_eq_coordinates hI b p h j
  have hPart : squareEnergy C = squareEnergy (fun k : p => C k.val)+
      squareEnergy (fun k : {i // i ∉ p} => C k.val) := by
    unfold squareEnergy
    rw [← Fintype.sum_subtype_add_sum_subtype (fun j => j ∈ p) (fun i => (C i)^2)]
    congr 1
    apply gaussian_sum_fintype_eq
  unfold gaussianProgramVariance
  have he : gaussianProgramFactor (fun k : p => b k.val) h = (fun k : p => C k.val) := funext hf
  rw [he,← hE,← gaussian_feature_coordinates_energy b A (),hPart,add_sub_cancel_left]

theorem gaussian_program_variance_range (hI : 0 < Fintype.card I)
    (b : J → EuclideanSpace ℝ I) (hb : Orthonormal ℝ b) (h q : I → ℝ)
    (hq : ∀ i, (h i)^2 ≤ q i) (hq₁ : ∀ i, q i ≤ 1) :
    0 ≤ gaussianProgramVariance b h q ∧ gaussianProgramVariance b h q ≤ 1 := by
  unfold gaussianProgramVariance
  have hF := gaussian_program_factor_energy hI b hb h
  have hCard : (0:ℝ) < Fintype.card I := by exact_mod_cast hI
  have hL : (∑ i, (h i)^2)/(Fintype.card I:ℝ) ≤ (∑ i, q i)/(Fintype.card I:ℝ) :=
    div_le_div_of_nonneg_right (Finset.sum_le_sum (fun i _ => hq i)) hCard.le
  have hQ : (∑ i, q i)/(Fintype.card I:ℝ) ≤ 1 := by
    apply (div_le_one hCard).mpr
    exact (Finset.sum_le_sum (fun i _ => hq₁ i)).trans_eq (by simp)
  exact ⟨sub_nonneg.mpr (hF.trans hL),
    (sub_le_self _ (squareEnergy_nonneg _)).trans hQ⟩

omit [Fintype J] in
theorem gaussian_program_factor_sub (b : J → EuclideanSpace ℝ I) (h k : I → ℝ) :
    (fun j => gaussianProgramFactor b h j-gaussianProgramFactor b k j) =
      gaussianProgramFactor b (fun i => h i-k i) := by
  funext j
  unfold gaussianProgramFactor
  rw [← sub_div]
  simp_rw [mul_sub,Finset.sum_sub_distrib]

theorem gaussian_program_factor_energy_change_relative (hI : 0 < Fintype.card I)
    (b : J → EuclideanSpace ℝ I) (hb : Orthonormal ℝ b) (h k : I → ℝ)
    (hB : ∀ i, |h i| ≤ 1) (hkB : ∀ i, |k i| ≤ 1) :
    (squareEnergy (gaussianProgramFactor b h)-squareEnergy (gaussianProgramFactor b k))^2 ≤
      4*squareEnergy (fun j => gaussianProgramFactor b h j-gaussianProgramFactor b k j) := by
  let a : EuclideanSpace ℝ J := WithLp.toLp 2 (gaussianProgramFactor b h)
  let c : EuclideanSpace ℝ J := WithLp.toLp 2 (gaussianProgramFactor b k)
  have hCard : (0:ℝ) < Fintype.card I := by exact_mod_cast hI
  have hU (f : I → ℝ) (hf : ∀ i, |f i| ≤ 1) :
      ‖(WithLp.toLp 2 (gaussianProgramFactor b f) : EuclideanSpace ℝ J)‖ ≤ 1 := by
    apply (sq_le_sq₀ (norm_nonneg _) zero_le_one).mp
    rw [EuclideanSpace.real_norm_sq_eq,one_pow]
    change squareEnergy (gaussianProgramFactor b f) ≤ 1
    apply (gaussian_program_factor_energy hI b hb f).trans
    apply (div_le_one hCard).mpr
    exact (Finset.sum_le_sum (fun i _ => (sq_le_one_iff_abs_le_one _).2 (hf i))).trans_eq (by simp)
  have ha : ‖a‖ ≤ 1 := hU h hB
  have hc : ‖c‖ ≤ 1 := hU k hkB
  have hSum : |‖a‖+‖c‖| ≤ 2 := by
    rw [abs_of_nonneg (add_nonneg (norm_nonneg _) (norm_nonneg _))]
    linarith only [ha,hc]
  have hD : ‖a-c‖^2 =
      squareEnergy (fun j => gaussianProgramFactor b h j-gaussianProgramFactor b k j) := by
    rw [EuclideanSpace.real_norm_sq_eq]
    rfl
  have hL : |‖a‖^2-‖c‖^2| ≤ 2*‖a-c‖ := by
    rw [sq_sub_sq,abs_mul]
    exact mul_le_mul hSum (abs_norm_sub_norm_le a c) (abs_nonneg _) zero_le_two
  have h2 := pow_le_pow_left₀ (abs_nonneg _) hL 2
  rw [sq_abs,mul_pow,hD] at h2
  rw [EuclideanSpace.real_norm_sq_eq a,EuclideanSpace.real_norm_sq_eq c] at h2
  norm_num only [show (2:ℝ)^2 = 4 by norm_num] at h2
  exact h2

theorem gaussian_program_factor_energy_change (hI : 0 < Fintype.card I)
    (b : J → EuclideanSpace ℝ I) (hb : Orthonormal ℝ b) (h k : I → ℝ)
    (hB : ∀ i, |h i| ≤ 1) (hkB : ∀ i, |k i| ≤ 1) :
    (squareEnergy (gaussianProgramFactor b h)-squareEnergy (gaussianProgramFactor b k))^2 ≤
      4*((∑ i, (h i-k i)^2)/(Fintype.card I:ℝ)) := by
  have hDiff := gaussian_program_factor_energy_change_relative hI b hb h k hB hkB
  rw [gaussian_program_factor_sub] at hDiff
  exact hDiff.trans (mul_le_mul_of_nonneg_left (gaussian_program_factor_energy hI b hb _) (by norm_num))

theorem gaussian_program_variance_change (hI : 0 < Fintype.card I)
    (b : J → EuclideanSpace ℝ I) (hb : Orthonormal ℝ b)
    (h k q r : I → ℝ) (hB : ∀ i, |h i| ≤ 1) (hkB : ∀ i, |k i| ≤ 1) :
    (gaussianProgramVariance b h q-gaussianProgramVariance b k r)^2 ≤
      2*((∑ i, (q i-r i)^2)/(Fintype.card I:ℝ))+
      8*((∑ i, (h i-k i)^2)/(Fintype.card I:ℝ)) := by
  let D := (∑ i, (q i-r i))/(Fintype.card I:ℝ)
  let F := squareEnergy (gaussianProgramFactor b h)-squareEnergy (gaussianProgramFactor b k)
  have hD : D^2 ≤ (∑ i, (q i-r i)^2)/(Fintype.card I:ℝ) := by
    have hn : (0:ℝ) < Fintype.card I := by exact_mod_cast hI
    have h := Finset.sum_mul_sq_le_sq_mul_sq Finset.univ (fun i => q i-r i) (fun _ => (1:ℝ))
    simp only [mul_one,one_pow,Finset.sum_const,Finset.card_univ,nsmul_eq_mul] at h
    unfold D
    rw [div_pow]
    apply (div_le_iff₀ (sq_pos_of_pos hn)).mpr
    exact h.trans_eq (by field_simp [hn.ne'])
  have hF := gaussian_program_factor_energy_change hI b hb h k hB hkB
  have hEq : gaussianProgramVariance b h q-gaussianProgramVariance b k r = D-F := by
    unfold gaussianProgramVariance D F
    rw [Finset.sum_sub_distrib,sub_div]
    ring
  rw [hEq]
  nlinarith only [sq_nonneg (D+F),hD,hF]

theorem gaussian_program_tanh_propagation (hI : 0 < Fintype.card I)
    (b : J → EuclideanSpace ℝ I) (hb : Orthonormal ℝ b)
    (m m' : I → ℝ) (v v' : ℝ≥0) :
    let h i := gaussianSmoothedFeature Real.tanh (m i) v
    let k i := gaussianSmoothedFeature Real.tanh (m' i) v'
    let q i := gaussianSmoothedFeature (fun x => (Real.tanh x)^2) (m i) v
    let r i := gaussianSmoothedFeature (fun x => (Real.tanh x)^2) (m' i) v'
    let D := (∑ i, (m i-m' i)^2)/(Fintype.card I:ℝ)+((v:ℝ)-(v':ℝ))^2
    squareEnergy (fun j => gaussianProgramFactor b h j-gaussianProgramFactor b k j) ≤ 2*D ∧
      (gaussianProgramVariance b h q-gaussianProgramVariance b k r)^2 ≤ 32*D := by
  intro h k q r D
  have hCard : (0:ℝ) < Fintype.card I := by exact_mod_cast hI
  have hAvg (f : I → ℝ) (C : ℝ)
      (hf : ∀ i, (f i)^2 ≤ C*((m i-m' i)^2+((v:ℝ)-(v':ℝ))^2)) :
      (∑ i, (f i)^2)/(Fintype.card I:ℝ) ≤ C*D := by
    apply (div_le_div_of_nonneg_right (Finset.sum_le_sum (fun i _ => hf i)) hCard.le).trans_eq
    simp only [← Finset.mul_sum,Finset.sum_add_distrib,Finset.sum_const,Finset.card_univ,nsmul_eq_mul,D]
    field_simp
  have hM : (∑ i, (h i-k i)^2)/(Fintype.card I:ℝ) ≤ 2*D := by
    apply hAvg
    intro i
    have hLip := gaussian_tanh_mean_lipschitz (m i) (m' i) v v'
    change |h i-k i| ≤ |m i-m' i|+|(v:ℝ)-(v':ℝ)|/2 at hLip
    have h2 := pow_le_pow_left₀ (abs_nonneg _) hLip 2
    rw [sq_abs] at h2
    have hA := sq_nonneg (|m i-m' i|-|(v:ℝ)-(v':ℝ)|/2)
    rw [← sq_abs (m i-m' i),← sq_abs ((v:ℝ)-(v':ℝ))]
    nlinarith only [h2,hA,sq_nonneg (|(v:ℝ)-(v':ℝ)|)]
  have hQ : (∑ i, (q i-r i)^2)/(Fintype.card I:ℝ) ≤ 8*D := by
    apply hAvg
    intro i
    have hLip := gaussian_tanh_square_lipschitz (m i) (m' i) v v'
    change |q i-r i| ≤ 2*|m i-m' i|+2*|(v:ℝ)-(v':ℝ)| at hLip
    have h2 := pow_le_pow_left₀ (abs_nonneg _) hLip 2
    rw [sq_abs] at h2
    rw [← sq_abs (m i-m' i),← sq_abs ((v:ℝ)-(v':ℝ))]
    nlinarith only [h2,sq_nonneg (|m i-m' i|-|(v:ℝ)-(v':ℝ)|)]
  constructor
  · rw [gaussian_program_factor_sub]
    exact (gaussian_program_factor_energy hI b hb _).trans hM
  · have hV := gaussian_program_variance_change hI b hb h k q r
      (fun i => (gaussian_tanh_smoothed_ranges (m i) v).1)
      (fun i => (gaussian_tanh_smoothed_ranges (m' i) v').1)
    linarith only [hV,hM,hQ]

end
end NeuralGeneralization.Agnostic
