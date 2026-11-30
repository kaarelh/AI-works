import NeuralGeneralization.AgnosticGaussianMidpointSchedule
import NeuralGeneralization.AgnosticAffineReluTeacher

/-! Exact shallow ReLU comparisons for the Gaussian hardtanh learner. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous MeasureTheory Set
open scoped NNReal

noncomputable section
set_option maxHeartbeats 4600000
set_option backward.isDefEq.respectTransparency false

theorem hardtanh_monotone : Monotone (clip 1) :=
  fun _ _ h => max_le_max le_rfl (min_le_min le_rfl h)

theorem hardtanh_lipschitz : LipschitzWith 1 (clip 1) :=
  (LipschitzWith.id.const_min 1).const_max (-1)

theorem hardtanh_abs_le (x : ℝ) : |clip 1 x| ≤ 1 :=
  abs_le.mpr ⟨le_max_left _ _,max_le (by norm_num) (min_le_left _ _)⟩

theorem relu_eq_rescaled_hardtanh {t M : ℝ} (hM : 0 < M) (ht : |t| ≤ M) :
    BatchTwoActivation.relu t = (M/2)*(clip 1 (2*t/M-1)+1) := by
  have hq : 2*t/M ≤ 2 := (div_le_iff₀ hM).2 (by linarith only [(abs_le.mp ht).2])
  have hUp : 2*t/M-1 ≤ 1 := by linarith only [hq]
  unfold clip BatchTwoActivation.relu
  rw [min_eq_right hUp]
  by_cases ht' : 0 ≤ t
  · have hLo : -1 ≤ 2*t/M-1 := by linarith only [div_nonneg (mul_nonneg two_pos.le ht') hM.le]
    rw [max_eq_right ht',max_eq_right hLo]
    field_simp
    ring
  · have hLo : 2*t/M-1 ≤ -1 := by
      linarith only [div_nonpos_of_nonpos_of_nonneg (mul_nonpos_of_nonneg_of_nonpos two_pos.le (le_of_not_ge ht')) hM.le]
    rw [max_eq_left (le_of_not_ge ht'),max_eq_left hLo]
    ring

theorem gaussian_variation_incoming_le_of_rows {d k : ℕ} (w : Weights d k 0)
    {J : ℝ} (hJ : 0 ≤ J) (h : ∀ i : Fin k, (∑ j, (w (.inl (i,j)))^2) ≤ J) :
    gaussianVariationTeacherIncoming w ≤ (d:ℝ)*J := by
  have hV := shallow_readout_variation_nonneg w
  unfold gaussianVariationTeacherIncoming
  apply mul_le_mul_of_nonneg_left _ (Nat.cast_nonneg _)
  calc
    _ ≤ ∑ i : Fin k, (|w (.inr (.inr i))|/shallowReadoutVariation w)*J :=
      Finset.sum_le_sum fun i _ => mul_le_mul_of_nonneg_left (h i) (div_nonneg (abs_nonneg _) hV)
    _ = (shallowReadoutVariation w/shallowReadoutVariation w)*J := by
      rw [← Finset.sum_mul,← Finset.sum_div,shallowReadoutVariation]
    _ ≤ J := mul_le_of_le_one_left hJ (div_self_le_one _)

theorem gaussian_midpoint_coefficient_resource {d k n : ℕ} (hn : 0 < n)
    (w : Weights d k 0) {B : ℝ} (hw : boundedWeights B w) :
    shallowReadoutVariation w ≤ (k:ℝ)*B ∧
      gaussianVariationTeacherIncoming w ≤ (d:ℝ)*((d:ℝ)+1)*B^2 ∧
      gaussianMidpointResource n w ≤
        1+((k:ℝ)*B)^2+(d:ℝ)*((d:ℝ)+1)*B^2+
          ((d:ℝ)+1)*Real.log (Real.exp 1*(n:ℝ)*((k:ℝ)*B+1)) := by
  have hV : shallowReadoutVariation w ≤ (k:ℝ)*B := by
    unfold shallowReadoutVariation
    exact (Finset.sum_le_sum (fun i _ => hw (.inr (.inr i)))).trans_eq (by simp [nsmul_eq_mul])
  have hJ := gaussian_variation_incoming_le_of_rows w (J := ((d:ℝ)+1)*B^2) (by positivity) (fun i => by
    calc
      _ ≤ ∑ _j : Fin (d+1), B^2 := Finset.sum_le_sum (fun j _ => by
        simpa only [sq_abs] using pow_le_pow_left₀ (abs_nonneg _) (hw (.inl (i,j))) 2)
      _ = _ := by simp [nsmul_eq_mul])
  rw [← mul_assoc] at hJ
  have hV₀ := shallow_readout_variation_nonneg w
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hL := Real.log_le_log (show 0 < Real.exp 1*(n:ℝ)*(shallowReadoutVariation w+1) by positivity)
    (mul_le_mul_of_nonneg_left (add_le_add_left hV 1) (by positivity))
  refine ⟨hV,hJ,?_⟩
  unfold gaussianMidpointResource
  exact add_le_add (add_le_add (add_le_add_right (pow_le_pow_left₀ hV₀ hV 2) 1) hJ)
    (mul_le_mul_of_nonneg_left hL (by positivity))

def AffineReluTeacher.hardtanhComparison {d m : ℕ} (g : AffineReluTeacher d m 0) (M : ℝ) :
    Weights d (m+1) 0
  | .inl (i,j) => Fin.cases (Fin.cases 1 (fun _ => 0) j)
      (fun k => (2/M)*g.weights (.inl (k,j))-Fin.cases 1 (fun _ => 0) j) i
  | .inr (.inl (s,_,_)) => Fin.elim0 s
  | .inr (.inr i) => Fin.cases (g.readoutBias+∑ k, (M/2)*g.weights (.inr (.inr k)))
      (fun k => (M/2)*g.weights (.inr (.inr k))) i

/-- The shallow hardtanh compiler uses precisely the paper's normalization,
with a constant neuron for the readout offset. -/
theorem AffineReluTeacher.hardtanh_comparison {d m : ℕ} (g : AffineReluTeacher d m 0)
    {B : ℝ} (hB : 1 ≤ B) (hW : boundedWeights B g.weights) (hb : |g.readoutBias| ≤ B) :
    let M := ((d:ℝ)+1)*B
    let w := g.hardtanhComparison M
    (∀ x : RealInput d, inCube x → BatchTwoContinuous.output (clip 1) w x = g.output x) ∧
      shallowReadoutVariation w ≤ ((d:ℝ)+1)*(m:ℝ)*B^2+B ∧ gaussianVariationTeacherIncoming w ≤ 9*(d:ℝ) := by
  intro M w
  have hd₁ : 1 ≤ (d:ℝ)+1 := by linarith only [Nat.cast_nonneg (α := ℝ) d]
  have hB₀ : 0 < B := zero_lt_one.trans_le hB
  have hM : 0 < M := by unfold M; positivity
  let v (i : Fin m) := (M/2)*g.weights (.inr (.inr i))
  let X (i : Fin m) (x : RealInput d) := ∑ j, g.weights (.inl (i,j))*augmentedInput x j
  have hConst x : BatchTwoContinuous.firstHidden (clip 1) w x 0 = 1 := by
    unfold BatchTwoContinuous.firstHidden
    rw [Fin.sum_univ_succ]
    simp [w,hardtanhComparison,augmentedInput,clip]
  have hIn (i : Fin m) (x : RealInput d) :
      BatchTwoContinuous.firstHidden (clip 1) w x i.succ = clip 1 (2*(X i x)/M-1) := by
    unfold BatchTwoContinuous.firstHidden
    congr 1
    simp only [w,hardtanhComparison,Fin.cases_succ,sub_mul,Finset.sum_sub_distrib,mul_assoc,← Finset.mul_sum]
    have hD : (∑ j : Fin (d+1), Fin.cases (1:ℝ) (fun _ => 0) j*augmentedInput x j) = 1 := by
      rw [Fin.sum_univ_succ]
      simp [augmentedInput]
    rw [hD]
    unfold X
    ring
  have hX (x : RealInput d) (hx : inCube x) (i : Fin m) : |X i x| ≤ M := by
    unfold X
    have hA (j : Fin (d+1)) : |augmentedInput x j| ≤ 1 := by
      refine Fin.cases ?_ hx j
      simp [augmentedInput]
    calc
      _ ≤ ∑ j, |g.weights (.inl (i,j))*augmentedInput x j| := Finset.abs_sum_le_sum_abs _ _
      _ ≤ ∑ _j : Fin (d+1), B := Finset.sum_le_sum fun j _ => by
        rw [abs_mul]
        exact (mul_le_mul (hW (.inl (i,j))) (hA j) (abs_nonneg _) hB₀.le).trans_eq (mul_one _)
      _ = _ := by simp [M,nsmul_eq_mul]
  refine ⟨?_,?_,?_⟩
  · intro x hx
    unfold BatchTwoContinuous.output BatchTwoContinuous.finalHidden AffineReluTeacher.output
    simp only [List.finRange_zero,List.foldl_nil]
    rw [Fin.sum_univ_succ,hConst]
    simp only [hIn]
    simp only [w,hardtanhComparison,Fin.cases_zero,Fin.cases_succ,mul_one,BatchTwoContinuous.firstHidden]
    change g.readoutBias+(∑ i, v i)+(∑ i, v i*clip 1 (2*X i x/M-1)) =
      g.readoutBias+∑ i, g.weights (.inr (.inr i))*BatchTwoActivation.relu (X i x)
    have hReLU (i : Fin m) : g.weights (.inr (.inr i))*BatchTwoActivation.relu (X i x) =
        v i*clip 1 (2*X i x/M-1)+v i := by
      rw [relu_eq_rescaled_hardtanh hM (hX x hx i)]
      unfold v
      ring
    simp_rw [hReLU,Finset.sum_add_distrib]
    ring
  · unfold shallowReadoutVariation
    rw [Fin.sum_univ_succ]
    change |g.readoutBias+∑ i,v i|+(∑ i,|v i|) ≤ _
    have hV : (∑ i,|v i|) ≤ (M/2)*((m:ℝ)*B) := by
      simp only [v,abs_mul,abs_of_nonneg (by positivity : 0 ≤ M/2),← Finset.mul_sum]
      apply mul_le_mul_of_nonneg_left _ (by positivity)
      exact (Finset.sum_le_sum (fun i _ => hW (.inr (.inr i)))).trans_eq (by simp [nsmul_eq_mul])
    have h₀ := abs_add_le g.readoutBias (∑ i,v i)
    have h₁ := Finset.abs_sum_le_sum_abs v Finset.univ
    unfold M at hV
    nlinarith only [h₀,h₁,hV,hb]
  · apply (gaussian_variation_incoming_le_of_rows w (J := 9) (by norm_num) ?_).trans_eq (by ring)
    intro i
    refine Fin.cases ?_ (fun k => ?_) i
    · rw [Fin.sum_univ_succ]
      simp [w,hardtanhComparison]
    · let P := 2/((d:ℝ)+1)
      have hP : (2/M)*B = P := by unfold M P; field_simp
      have hE (j : Fin (d+1)) : |(2/M)*g.weights (.inl (k,j))| ≤ P := by
        rw [abs_mul,abs_of_nonneg (by positivity : 0 ≤ 2/M),← hP]
        exact mul_le_mul_of_nonneg_left (hW (.inl (k,j))) (by positivity)
      have hE₀ : |(2/M)*g.weights (.inl (k,0))-1| ≤ P+1 :=
        (abs_sub _ _).trans (by simpa only [abs_one] using add_le_add_left (hE 0) 1)
      rw [Fin.sum_univ_succ]
      simp only [w,hardtanhComparison,Fin.cases_succ,Fin.cases_zero,sub_zero]
      have hS : (∑ j : Fin d, ((2/M)*g.weights (.inl (k,j.succ)))^2) ≤ (d:ℝ)*P^2 := by
        calc
          _ ≤ ∑ _ : Fin d, P^2 := Finset.sum_le_sum fun j _ => by
            simpa only [sq_abs] using pow_le_pow_left₀ (abs_nonneg _) (hE j.succ) 2
          _ = _ := by simp [nsmul_eq_mul]
      have hS₀ : ((2/M)*g.weights (.inl (k,0))-1)^2 ≤ (P+1)^2 := by
        simpa only [sq_abs] using pow_le_pow_left₀ (abs_nonneg _) hE₀ 2
      apply (add_le_add hS₀ hS).trans
      have hP₂ : P ≤ 2 := (div_le_iff₀ (zero_lt_one.trans_le hd₁)).2 (by linarith only [hd₁])
      have hEq : (P+1)^2+(d:ℝ)*P^2 = 1+4*P := by
        unfold P
        field_simp
        ring
      rw [hEq]
      linarith only [hP₂]

end
end NeuralGeneralization.Agnostic
