import NeuralGeneralization.AgnosticGaussianProgramSampling
import NeuralGeneralization.AgnosticGaussianProgramParameters

/-! Sampling the averaged vector and the scalar terms of its variance
representation, with separate budgets for the chosen row costs. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory RobustCompressionSampling
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 5000000

variable {N M : ℕ} {X J : Type*} [MeasurableSpace X] [Fintype J] [NeZero N]

private theorem gaussian_program_scalar_sampling (hM : 0 < M)
    (ξ : Measure X) [IsProbabilityMeasure ξ] (g : X → Fin N → ℝ)
    (hg : ∀ i, Measurable (fun x => g x i))
    {B V C : ℝ} (hV : 0 < V) (hC : 0 < C) (hB : ∀ x i, |g x i| ≤ B)
    (hV' : ∀ x, populationMean (fun i => (g x i)^2) ≤ V)
    (cost : Fin N → ℝ) (hCost : ∀ i, 0 ≤ cost i) (hAvg : populationMean cost ≤ C) :
    ∃ s : Fin M → Fin N,
      (∫ x, (empiricalMean (g x) s-populationMean (g x))^2 ∂ξ) ≤ 2*V/(M:ℝ) ∧
        empiricalMean cost s ≤ 2*C := by
  have hE (a : ℝ) : squareEnergy (fun _ : Unit => a) = a^2 := by simp [squareEnergy]
  obtain ⟨s,hs,hc⟩ := gaussian_program_sampling_with_energy hM ξ
    (fun x i (_ : Unit) => g x i) (fun i _ => hg i) hV hC (fun x i _ => hB x i)
    (fun x => by simpa only [hE] using hV' x) cost hCost hAvg
  exact ⟨s,by simpa only [hE] using hs,hc⟩

theorem gaussian_program_factor_sampling (hM : 0 < M)
    (ξ : Measure X) [IsProbabilityMeasure ξ]
    (b : J → EuclideanSpace ℝ (Fin N)) (hb : Orthonormal ℝ b)
    (h : X → Fin N → ℝ) (hm : ∀ i, Measurable (fun x => h x i)) (hB : ∀ x i, |h x i| ≤ 1)
    (cost : Fin N → ℝ) (hCost : ∀ i, 0 ≤ cost i) {C : ℝ} (hC : 0 < C)
    (hAvg : populationMean cost ≤ C) :
    ∃ s : Fin M → Fin N,
      (∫ x, squareEnergy (fun j =>
        empiricalMean (fun i => gaussianProgramRow b i j*h x i) s-gaussianProgramFactor b (h x) j)
        ∂ξ) ≤ 2*((Fintype.card J:ℝ)+1)/(M:ℝ) ∧
      empiricalMean cost s ≤ 2*C := by
  let f (x : X) (i : Fin N) (j : J) := gaussianProgramRow b i j*h x i
  let B := ∑ i : Fin N, ∑ j : J, |gaussianProgramRow b i j|
  have hBound (x : X) (i : Fin N) (j : J) : |f x i j| ≤ B := by
    unfold f B
    rw [abs_mul]
    exact (mul_le_of_le_one_right (abs_nonneg _) (hB x i)).trans
      ((Finset.single_le_sum (fun k _ => abs_nonneg (gaussianProgramRow b i k)) (Finset.mem_univ j)).trans
        (Finset.single_le_sum (fun k _ => Finset.sum_nonneg (fun l _ => abs_nonneg
          (gaussianProgramRow b k l))) (Finset.mem_univ i)))
  have hE (x : X) (i : Fin N) : squareEnergy (f x i) ≤ squareEnergy (gaussianProgramRow b i) := by
    unfold squareEnergy
    apply Finset.sum_le_sum
    intro j _
    change (gaussianProgramRow b i j*h x i)^2 ≤ _
    rw [mul_pow]
    exact mul_le_of_le_one_right (sq_nonneg _) ((sq_le_one_iff_abs_le_one _).2 (hB x i))
  have hMoment (x : X) : populationMean (fun i => squareEnergy (f x i)) ≤ (Fintype.card J:ℝ)+1 := by
    have hI : 0 < Fintype.card (Fin N) := by simpa only [Fintype.card_fin] using NeZero.pos N
    have he := gaussian_program_row_second_moment hI b hb
    rw [Fintype.card_fin] at he
    apply (div_le_div_of_nonneg_right (Finset.sum_le_sum (fun i _ => hE x i)) (Nat.cast_nonneg N)).trans
    rw [he]
    exact le_add_of_nonneg_right zero_le_one
  have hm' (i : Fin N) (j : J) : Measurable (fun x => f x i j) := (hm i).const_mul _
  obtain ⟨s,hs,hc⟩ := gaussian_program_sampling_with_energy hM ξ f hm'
    (show 0 < (Fintype.card J:ℝ)+1 by positivity) hC hBound hMoment cost hCost hAvg
  refine ⟨s,?_,hc⟩
  simpa only [f,gaussianProgramFactor,populationMean,Fintype.card_fin] using hs

theorem gaussian_program_pair_sampling (hM : 0 < M)
    (ξ : Measure X) [IsProbabilityMeasure ξ]
    (b : J → EuclideanSpace ℝ (Fin N)) (hb : Orthonormal ℝ b)
    (h : X → Fin N → ℝ) (hm : ∀ i, Measurable (fun x => h x i)) (hB : ∀ x i, |h x i| ≤ 1)
    (cost : Fin N → Fin N → ℝ) (hCost : ∀ i k, 0 ≤ cost i k) {C : ℝ} (hC : 0 < C)
    (hAvg : (∑ i, ∑ k, cost i k)/(N:ℝ)^2 ≤ C) :
    ∃ s t : Fin M → Fin N,
      (∫ x, (((∑ k, gaussianProgramPair b (s k) (t k)*h x (s k)*h x (t k))/(M:ℝ))-
        squareEnergy (gaussianProgramFactor b (h x)))^2 ∂ξ) ≤ 2*((Fintype.card J:ℝ)+1)/(M:ℝ) ∧
      (∑ k, cost (s k) (t k))/(M:ℝ) ≤ 2*C := by
  classical
  let e := finProdFinEquiv (m := N) (n := N)
  haveI : NeZero (N*N) := ⟨Nat.mul_ne_zero (NeZero.ne N) (NeZero.ne N)⟩
  let F (x : X) (i k : Fin N) := gaussianProgramPair b i k*h x i*h x k
  let g (x : X) (j : Fin (N*N)) := F x (e.symm j).1 (e.symm j).2
  let c (j : Fin (N*N)) := cost (e.symm j).1 (e.symm j).2
  let B := ∑ i, ∑ k, |gaussianProgramPair b i k|
  have hProd (r : Fin N → Fin N → ℝ) :
      populationMean (fun j => r (e.symm j).1 (e.symm j).2) = (∑ i, ∑ k, r i k)/(N:ℝ)^2 := by
    unfold populationMean
    have hd : ((N*N:ℕ):ℝ) = (N:ℝ)^2 := by rw [Nat.cast_mul,pow_two]
    have hs : (∑ j, r (e.symm j).1 (e.symm j).2) = ∑ i, ∑ k, r i k := by
      let f (k : Fin N × Fin N) := r k.1 k.2
      exact (e.symm.sum_comp f).trans (Fintype.sum_prod_type f)
    exact congrArg₂ (fun a b : ℝ => a/b) hs hd
  have hBound (x : X) (j : Fin (N*N)) : |g x j| ≤ B := by
    let i := (e.symm j).1
    let k := (e.symm j).2
    change |gaussianProgramPair b i k*h x i*h x k| ≤ _
    simp only [abs_mul]
    exact ((mul_le_of_le_one_right (mul_nonneg (abs_nonneg _) (abs_nonneg _)) (hB x k)).trans
        (mul_le_of_le_one_right (abs_nonneg _) (hB x i))).trans
      ((Finset.single_le_sum (fun l _ => abs_nonneg (gaussianProgramPair b i l)) (Finset.mem_univ k)).trans
        (Finset.single_le_sum (fun l _ => Finset.sum_nonneg (fun t _ => abs_nonneg
          (gaussianProgramPair b l t))) (Finset.mem_univ i)))
  have hV (x : X) : populationMean (fun j => (g x j)^2) ≤ (Fintype.card J:ℝ)+1 := by
    change populationMean (fun j => (F x (e.symm j).1 (e.symm j).2)^2) ≤ _
    rw [hProd (fun i k => (F x i k)^2)]
    have hI : 0 < Fintype.card (Fin N) := by simpa only [Fintype.card_fin] using NeZero.pos N
    have he := gaussian_program_pair_second_moment hI b hb
    rw [Fintype.card_fin] at he
    have hL : (∑ i, ∑ k, (F x i k)^2) ≤ ∑ i, ∑ k, (gaussianProgramPair b i k)^2 := by
      apply Finset.sum_le_sum
      intro i _
      apply Finset.sum_le_sum
      intro k _
      unfold F
      simp only [mul_pow]
      exact (mul_le_of_le_one_right (mul_nonneg (sq_nonneg _) (sq_nonneg _))
        ((sq_le_one_iff_abs_le_one _).2 (hB x k))).trans
          (mul_le_of_le_one_right (sq_nonneg _) ((sq_le_one_iff_abs_le_one _).2 (hB x i)))
    exact ((div_le_div_of_nonneg_right hL (sq_nonneg (N:ℝ))).trans_eq he).trans
      (le_add_of_nonneg_right zero_le_one)
  have hg (j : Fin (N*N)) : Measurable (fun x => g x j) :=
    ((hm _).const_mul _).mul (hm _)
  obtain ⟨z,hz,hc⟩ := gaussian_program_scalar_sampling hM ξ g hg
    (show 0 < (Fintype.card J:ℝ)+1 by positivity) hC hBound hV c (fun j => hCost _ _) ((hProd cost).trans_le hAvg)
  have hId (x : X) : populationMean (g x) = squareEnergy (gaussianProgramFactor b (h x)) := by
    change populationMean (fun j => F x (e.symm j).1 (e.symm j).2) = _
    rw [hProd,gaussian_program_factor_pair_identity,Fintype.card_fin]
  refine ⟨fun k => (e.symm (z k)).1,fun k => (e.symm (z k)).2,?_,hc⟩
  simp_rw [hId] at hz
  exact hz

theorem gaussian_program_variance_sampling (hM : 0 < M)
    (ξ : Measure X) [IsProbabilityMeasure ξ]
    (b : J → EuclideanSpace ℝ (Fin N)) (hb : Orthonormal ℝ b)
    (h q : X → Fin N → ℝ) (hm : ∀ i, Measurable (fun x => h x i))
    (hq : ∀ i, Measurable (fun x => q x i))
    (hqq : ∀ x i, (h x i)^2 ≤ q x i) (hq₁ : ∀ x i, q x i ≤ 1)
    (cost : Fin N → ℝ) (hCost : ∀ i, 0 ≤ cost i)
    (pairCost : Fin N → Fin N → ℝ) (hPairCost : ∀ i k, 0 ≤ pairCost i k)
    {C P : ℝ} (hC : 0 < C) (hP : 0 < P)
    (hAvg : populationMean cost ≤ C) (hPairAvg : (∑ i, ∑ k, pairCost i k)/(N:ℝ)^2 ≤ P) :
    ∃ s t u : Fin M → Fin N,
      (∫ x, (gaussianProgramClip 0 1 (empiricalMean (q x) s-
          (∑ k, gaussianProgramPair b (t k) (u k)*h x (t k)*h x (u k))/(M:ℝ))-
          gaussianProgramVariance b (h x) (q x))^2 ∂ξ) ≤ 8*((Fintype.card J:ℝ)+1)/(M:ℝ) ∧
      empiricalMean cost s ≤ 2*C ∧
      (∑ k, pairCost (t k) (u k))/(M:ℝ) ≤ 2*P := by
  have hI : 0 < Fintype.card (Fin N) := by simpa only [Fintype.card_fin] using NeZero.pos N
  have hQB (x : X) (i : Fin N) : |q x i| ≤ 1 := by
    rw [abs_of_nonneg ((sq_nonneg _).trans (hqq x i))]
    exact hq₁ x i
  have hHB (x : X) (i : Fin N) : |h x i| ≤ 1 :=
    (sq_le_one_iff_abs_le_one _).1 ((hqq x i).trans (hq₁ x i))
  have hQV (x : X) : populationMean (fun i => (q x i)^2) ≤ 1 := by
    apply (div_le_one (Nat.cast_pos.mpr (NeZero.pos N))).mpr
    exact (Finset.sum_le_sum (fun i _ => (sq_le_one_iff_abs_le_one _).2 (hQB x i))).trans_eq (by simp)
  obtain ⟨s,hs,hsc⟩ := gaussian_program_scalar_sampling hM ξ q hq zero_lt_one hC hQB hQV cost hCost hAvg
  obtain ⟨t,u,ht,htc⟩ := gaussian_program_pair_sampling hM ξ b hb h hm hHB pairCost hPairCost hP hPairAvg
  let d (x : X) := empiricalMean (q x) s-populationMean (q x)
  let e (x : X) := (∑ k, gaussianProgramPair b (t k) (u k)*h x (t k)*h x (u k))/(M:ℝ)-
    squareEnergy (gaussianProgramFactor b (h x))
  have hqL (i : Fin N) : MemLp (fun x => q x i) 2 ξ := by
    apply (memLp_const (1:ℝ)).mono' (hq i).aestronglyMeasurable
    exact ae_of_all _ (fun x => by rw [Real.norm_eq_abs]; exact hQB x i)
  have hhL (i : Fin N) : MemLp (fun x => h x i) 2 ξ := by
    apply (memLp_const (1:ℝ)).mono' (hm i).aestronglyMeasurable
    exact ae_of_all _ (fun x => by rw [Real.norm_eq_abs]; exact hHB x i)
  have hL (i j : Fin N) : MemLp (fun x => h x i*h x j) 2 ξ := by
    apply (hhL i).norm.mono' (((hm i).mul (hm j)).aestronglyMeasurable)
    exact ae_of_all _ (fun x => by
      change ‖h x i*h x j‖ ≤ ‖h x i‖
      rw [Real.norm_eq_abs,Real.norm_eq_abs,abs_mul]
      exact mul_le_of_le_one_right (abs_nonneg _) (hHB x j))
  have hd : MemLp d 2 ξ := by
    unfold d empiricalMean populationMean
    simp only [div_eq_mul_inv]
    exact ((memLp_finsetSum _ (fun i _ => hqL (s i))).mul_const _).sub
      ((memLp_finsetSum _ (fun i _ => hqL i)).mul_const _)
  have he : MemLp e 2 ξ := by
    have hId (x : X) := gaussian_program_factor_pair_identity b (h x)
    simp only [Fintype.card_fin] at hId
    unfold e
    simp_rw [hId,mul_assoc,div_eq_mul_inv]
    exact ((memLp_finsetSum _ (fun k _ => (hL (t k) (u k)).const_mul _)).mul_const _).sub
      ((memLp_finsetSum _ (fun i _ => memLp_finsetSum _ (fun j _ => (hL i j).const_mul _))).mul_const _)
  refine ⟨s,t,u,?_,hsc,htc⟩
  have hPt (x : X) :
      (gaussianProgramClip 0 1 (empiricalMean (q x) s-
          (∑ k, gaussianProgramPair b (t k) (u k)*h x (t k)*h x (u k))/(M:ℝ))-
        gaussianProgramVariance b (h x) (q x))^2 ≤ 2*(d x)^2+2*(e x)^2 := by
    have hV := gaussian_program_variance_range hI b hb (h x) (q x) (hqq x) (hq₁ x)
    apply (gaussian_program_clip_sq_error hV).trans
    have hD : empiricalMean (q x) s-(∑ k, gaussianProgramPair b (t k) (u k)*
        h x (t k)*h x (u k))/(M:ℝ)-gaussianProgramVariance b (h x) (q x) = d x-e x := by
      unfold d e gaussianProgramVariance populationMean
      rw [Fintype.card_fin]
      ring
    rw [hD]
    nlinarith only [sq_nonneg (d x+e x)]
  have hInt := integral_mono_of_nonneg (ae_of_all _ (fun x => sq_nonneg
    (gaussianProgramClip 0 1 (empiricalMean (q x) s-
      (∑ k, gaussianProgramPair b (t k) (u k)*h x (t k)*h x (u k))/(M:ℝ))-
      gaussianProgramVariance b (h x) (q x))))
    ((hd.integrable_sq.const_mul 2).add (he.integrable_sq.const_mul 2)) (ae_of_all _ hPt)
  have hEq := integral_add (hd.integrable_sq.const_mul 2) (he.integrable_sq.const_mul 2)
  change (∫ x, 2*(d x)^2+2*(e x)^2 ∂ξ) =
    (∫ x, 2*(d x)^2 ∂ξ)+(∫ x, 2*(e x)^2 ∂ξ) at hEq
  change _ ≤ (∫ x, 2*(d x)^2+2*(e x)^2 ∂ξ) at hInt
  rw [hEq] at hInt
  rw [integral_const_mul,integral_const_mul] at hInt
  have hR : (0:ℝ) < M := Nat.cast_pos.mpr hM
  have hW := add_le_add (mul_le_mul_of_nonneg_left hs (show (0:ℝ) ≤ 2 by norm_num))
    (mul_le_mul_of_nonneg_left ht (show (0:ℝ) ≤ 2 by norm_num))
  apply hInt.trans (hW.trans ?_)
  apply (le_div_iff₀ hR).mpr
  field_simp [hR.ne']
  linarith only [Nat.cast_nonneg (α := ℝ) (Fintype.card J)]

end
end NeuralGeneralization.Agnostic
