import NeuralGeneralization.AgnosticGaussianMonotoneSignMoment
import NeuralGeneralization.AgnosticGaussianMonotoneSquare
import NeuralGeneralization.AgnosticGaussianMultiplier

/-! Weighted finite-variance concentration for all monotone ridges.
The multiplier can depend on both the input and the observed label. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set Filter SquaredSampling
open BatchTwoContinuous BatchTwoShallow TopologicalSpace
open scoped BigOperators ENNReal Topology

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 4900000

private theorem monotone_ridge_continuous_parameter {d : ℕ} {φ : ℝ → ℝ}
    (hφ : Continuous φ) (x : RealInput d) :
    Continuous (fun b : Fin (d+1) → ℝ => φ (BatchTwoShallow.dot b (augmentedInput x))) := by
  apply hφ.comp
  exact continuous_finsetSum _ fun j _ => (continuous_apply j).mul_const _

private theorem monotone_ridge_continuous_input {d : ℕ} {φ : ℝ → ℝ}
    (hφ : Continuous φ) (b : Fin (d+1) → ℝ) :
    Continuous (fun x : RealInput d => φ (BatchTwoShallow.dot b (augmentedInput x))) := by
  apply hφ.comp
  exact continuous_finsetSum _ fun j _ => (continuous_augmentedInput j).const_mul _

private theorem monotone_signed_square_bound {d n J : ℕ} (x : Fin n → RealInput d) (m : Fin n → ℝ)
    {φ : ℝ → ℝ} (hφ : Monotone φ) {K : ℝ} (hK : 0 < K) (hB : ∀ s, |φ s| ≤ K)
    (b : Fin J → Fin (d+1) → ℝ) :
    finiteMean (fun ε : Fin n → Bool => ‖fun j : Fin J =>
        ∑ i,cubeCoordinateSign (ε i)*m i*φ (BatchTwoShallow.dot (b j) (augmentedInput (x i)))‖^2) ≤
      48*K^2*((d:ℝ)+1)*Real.log ((n:ℝ)+2)*(∑ i,(m i)^2) := by
  let I := sampledHalfspace x
  letI : Nonempty I := ⟨sampledMonotoneRidgePattern x hφ 0 K 0⟩
  let V := ∑ i,(m i)^2
  let w (p : I) (i : Fin n) := m i*sampledHalfspaceValue p i
  let Z (ε : Fin n → Bool) := envelope (fun p => ∑ i,cubeCoordinateSign (ε i)*w p i)
  have hZ (ε : Fin n → Bool) : 0 ≤ Z ε :=
    (abs_nonneg _).trans (le_envelope_finite _ (Classical.choice ‹Nonempty I›))
  have hSigned (ε : Fin n → Bool) :
      ‖fun j : Fin J => ∑ i,cubeCoordinateSign (ε i)*m i*φ (BatchTwoShallow.dot (b j) (augmentedInput (x i)))‖ ≤
        K*Z ε := by
    apply (pi_norm_le_iff_of_nonneg (mul_nonneg hK.le (hZ ε))).2
    intro j
    rw [Real.norm_eq_abs]
    have h := sampled_monotone_weighted_sign_bound x hφ hK hB (b j)
      (fun i => cubeCoordinateSign (ε i)*m i)
    simpa only [Z,w,mul_assoc] using h
  have hW (p : I) : (∑ i,(w p i)^2) ≤ V := by
    simp only [w,mul_pow,← sq_abs (sampledHalfspaceValue p _),
      sampledHalfspaceValue_abs,one_pow,mul_one,V,le_refl]
  have hMom := finite_rademacher_max_square n w (Finset.sum_nonneg fun _ _ => sq_nonneg _) hW
  have hLog : Real.log (2*Fintype.card I) ≤ 2*((d:ℝ)+1)*Real.log ((n:ℝ)+2) := by
    have hn : 1 ≤ (n:ℝ)+1 := by linarith only [Nat.cast_nonneg (α := ℝ) n]
    have hn₂ : (2:ℝ) ≤ (n:ℝ)+2 := by linarith only [Nat.cast_nonneg (α := ℝ) n]
    have hC : 0 < (Fintype.card I:ℝ) := Nat.cast_pos.mpr Fintype.card_pos
    have hD : 1 ≤ (d:ℝ)+1 := by linarith only [Nat.cast_nonneg (α := ℝ) d]
    have hCard : (Fintype.card I:ℝ) ≤ ((n:ℝ)+1)^(d+1) := by exact_mod_cast sampled_halfspace_card x
    have hL := Real.log_le_log hC hCard
    rw [Real.log_pow,Nat.cast_add,Nat.cast_one] at hL
    have hN := Real.log_le_log (zero_lt_one.trans_le hn)
      (show (n:ℝ)+1 ≤ (n:ℝ)+2 by linarith)
    have h₂ := Real.log_le_log (by norm_num : (0:ℝ) < 2) hn₂
    have h₀ := Real.log_nonneg (show 1 ≤ (n:ℝ)+2 by linarith only [hn₂])
    rw [Real.log_mul (by norm_num) hC.ne']
    nlinarith only [hL,h₂,mul_le_mul_of_nonneg_left hN (zero_le_one.trans hD),
      le_mul_of_one_le_left h₀ hD]
  have h := finiteMean_mono fun ε => pow_le_pow_left₀ (norm_nonneg _) (hSigned ε) 2
  simp_rw [mul_pow] at h
  rw [finiteMean_mul] at h
  apply h.trans
  apply (mul_le_mul_of_nonneg_left hMom (sq_nonneg K)).trans
  change K^2*(24*V*Real.log (2*Fintype.card I)) ≤ _
  calc
    _ = (K^2*(24*V))*Real.log (2*Fintype.card I) := by ring
    _ ≤ (K^2*(24*V))*(2*((d:ℝ)+1)*Real.log ((n:ℝ)+2)) :=
      mul_le_mul_of_nonneg_left hLog (by unfold V; positivity)
    _ = _ := by unfold V; ring

def gaussianMonotoneMultiplierRadius (d n : ℕ) (K M δ : ℝ) : ℝ :=
  Real.sqrt (192*K^2*((d:ℝ)+1)*Real.log ((n:ℝ)+2)*(M+1)/((n:ℝ)*δ))

private theorem monotone_multiplier_finite_family {d n J : ℕ} (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    {m : RealInput d × ℝ → ℝ} (hm : Measurable m) (hI : Integrable (fun z => (m z)^2) D)
    {φ : ℝ → ℝ} (hφ : Monotone φ) (hφC : Continuous φ)
    {K M δ : ℝ} (hK : 0 < K) (hB : ∀ s, |φ s| ≤ K)
    (hM : 0 ≤ M) (hMom : (∫ z,(m z)^2 ∂D) ≤ M) (hδ : 0 < δ)
    (b : Fin J → Fin (d+1) → ℝ) :
    let Z := gaussianMonotoneMultiplierRadius d n K M δ
    let F (j : Fin J) (z : RealInput d × ℝ) := m z*φ (BatchTwoShallow.dot (b j) (augmentedInput z.1))
    (iid D n).real {S | ∃ j, Z <
      |(∑ i,F j (S i))/(n:ℝ)-(∫ z,F j z ∂D)|} ≤ δ := by
  intro Z F
  let A (z : RealInput d × ℝ) : Fin J → ℝ := fun j => F j z
  let dev := empiricalDeviation D n A
  let U := iid D n
  have hM₂ : MemLp m 2 D := (memLp_two_iff_integrable_sq hm.aestronglyMeasurable).2 hI
  have hAmeas : Measurable A := measurable_pi_lambda _ fun j =>
    hm.mul ((monotone_ridge_continuous_input hφC (b j)).measurable.comp measurable_fst)
  have hA : MemLp A 2 D := by
    apply (hM₂.norm.const_smul K).mono' hAmeas.aestronglyMeasurable
    exact ae_of_all _ fun z => by
      have hK' : 0 ≤ K*|m z| := by positivity
      change ‖A z‖ ≤ K*‖m z‖
      rw [Real.norm_eq_abs]
      apply (pi_norm_le_iff_of_nonneg hK').2
      intro j
      change ‖F j z‖ ≤ _
      rw [Real.norm_eq_abs,show F j z = m z*φ (BatchTwoShallow.dot (b j) (augmentedInput z.1)) from rfl,
        abs_mul,mul_comm K]
      exact mul_le_mul_of_nonneg_left (hB _) (abs_nonneg _)
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hLog : 0 < Real.log ((n:ℝ)+2) := Real.log_pos (by linarith only [hnR])
  have hZ : 0 < Z := by unfold Z gaussianMonotoneMultiplierRadius; positivity
  have hDevMem : MemLp (fun S => (n:ℝ)⁻¹ • sampleSum A S-∫ z,A z ∂D) 2 U :=
    ((memLp_sampleSum D hA n).const_smul ((n:ℝ)⁻¹)).sub (memLp_const _)
  have hDevInt : Integrable (fun S => (dev S)^2) U := integrable_norm_square_of_memLp hDevMem
  let H (S : Fin n → RealInput d × ℝ) := finiteMean (fun ε : Fin n → Bool => ‖signedSum A ε S‖^2)
  have hH : Integrable H U := by
    unfold H finiteMean
    exact (integrable_finsetSum _ (fun ε _ =>
      integrable_norm_square_of_memLp (memLp_signedSum D hA ε))).div_const _
  let a := 48*K^2*((d:ℝ)+1)*Real.log ((n:ℝ)+2)
  let P (S : Fin n → RealInput d × ℝ) := ∑ i,(m (S i))^2
  have hEvalInt (i : Fin n) : Integrable (fun S : Fin n → RealInput d × ℝ => (m (S i))^2) U := by
    have hp := measurePreserving_eval (fun _ : Fin n => D) i
    exact hp.integrable_comp_of_integrable hI
  have hPInt : Integrable P U := integrable_finsetSum _ fun i _ => hEvalInt i
  have hPt (S : Fin n → RealInput d × ℝ) : H S ≤ a*P S := by
    have h := monotone_signed_square_bound (fun i => (S i).1) (fun i => m (S i)) hφ hK hB b
    have he (ε : Fin n → Bool) : signedSum A ε S = fun j =>
        ∑ i,cubeCoordinateSign (ε i)*m (S i)*φ (BatchTwoShallow.dot (b j) (augmentedInput (S i).1)) := by
      funext j
      simp only [signedSum,A,F,Finset.sum_apply,Pi.smul_apply,smul_eq_mul,mul_assoc]
    simpa only [H,he,a,P] using h
  have hInt := integral_mono hH (hPInt.const_mul a) hPt
  have hP : (∫ S,P S ∂U) = (n:ℝ)*(∫ z,(m z)^2 ∂D) := by
    unfold P
    rw [integral_finsetSum _ (fun i _ => hEvalInt i)]
    have he (i : Fin n) : (∫ S : Fin n → RealInput d × ℝ, (m (S i))^2 ∂U) = ∫ z,(m z)^2 ∂D := by
      have hp : MeasurePreserving (fun S : Fin n → RealInput d × ℝ => S i) U D :=
        measurePreserving_eval (fun _ : Fin n => D) i
      have hA : AEStronglyMeasurable (fun z => (m z)^2) (U.map (fun S => S i)) := by
        rw [hp.map_eq]
        exact hI.aestronglyMeasurable
      have h := integral_map hp.aemeasurable hA
      rw [hp.map_eq] at h
      exact h.symm
    simp only [he,Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul]
  rw [integral_const_mul,hP] at hInt
  have hSym := square_rademacher_symmetrization D hA n
  have hDevEq (S : Fin n → RealInput d × ℝ) : (dev S)^2 =
      ‖sampleSum A S-(n:ℝ) • ∫ z,A z ∂D‖^2/(n:ℝ)^2 := by
    rw [show dev S = empiricalDeviation D n A S from rfl,empiricalDeviation_eq_div D hn,div_pow]
  have hDev : (∫ S,(dev S)^2 ∂U) ≤ Z^2*δ := by
    simp_rw [hDevEq]
    rw [integral_div,show Z^2 = 192*K^2*((d:ℝ)+1)*Real.log ((n:ℝ)+2)*(M+1)/((n:ℝ)*δ) by
      unfold Z gaussianMonotoneMultiplierRadius
      exact Real.sq_sqrt (by positivity)]
    apply (div_le_div_of_nonneg_right (hSym.trans (mul_le_mul_of_nonneg_left hInt (by norm_num)))
      (sq_nonneg _)).trans
    have hA₀ : 0 ≤ a := by unfold a; positivity
    calc
      _ = (4*(a*(n:ℝ)))*(∫ z,(m z)^2 ∂D)/(n:ℝ)^2 := by ring
      _ ≤ (4*(a*(n:ℝ)))*(M+1)/(n:ℝ)^2 :=
        div_le_div_of_nonneg_right
          (mul_le_mul_of_nonneg_left (hMom.trans (by linarith : M ≤ M+1)) (by positivity)) (sq_nonneg _)
      _ = _ := by unfold a; field_simp; ring
  let E := {S | Z < dev S}
  have hSum : Measurable (sampleSum A (n := n)) := by
    unfold sampleSum
    exact Finset.measurable_sum _ fun i _ => hAmeas.comp (measurable_pi_apply i)
  have hE : MeasurableSet E := measurableSet_lt measurable_const
    ((hSum.const_smul ((n:ℝ)⁻¹)).sub measurable_const).norm
  apply (measureReal_mono (s₂ := E) ?_).trans
  · have h := markov_real_event U hDevInt (ae_of_all _ (fun _ => sq_nonneg _)) hE
      (sq_pos_of_pos hZ) (fun S hS => pow_le_pow_left₀ hZ.le (le_of_lt (show Z < dev S from hS)) 2)
    exact h.trans ((div_le_iff₀ (sq_pos_of_pos hZ)).2 (hDev.trans_eq (by ring)))
  rintro S ⟨j,hj⟩
  have hEval : |(∑ i,F j (S i))/(n:ℝ)-(∫ z,F j z ∂D)| ≤ dev S := by
    have h := norm_le_pi_norm (fun j : Fin J => (((n:ℝ)⁻¹ • sampleSum A S)-(∫ z,A z ∂D)) j) j
    have hInt := ((ContinuousLinearMap.proj (R := ℝ) (φ := fun _ : Fin J => ℝ) j).integral_comp_comm
      (hA.integrable (by norm_num))).symm
    change (∫ z,A z ∂D) j = (∫ z,A z j ∂D) at hInt
    change ‖(((n:ℝ)⁻¹ • sampleSum A S)-(∫ z,A z ∂D)) j‖ ≤ dev S at h
    simpa only [Real.norm_eq_abs,sampleSum,Pi.sub_apply,Pi.smul_apply,
      smul_eq_mul,Finset.sum_apply,hInt,A,div_eq_inv_mul] using h
  exact hj.trans_le hEval

theorem monotone_multiplier_event_of_finite_families {d n : ℕ}
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    {m : RealInput d × ℝ → ℝ} (hm : Measurable m) (hI : Integrable (fun z => (m z)^2) D)
    {φ : ℝ → ℝ} (hφC : Continuous φ) {K Z δ : ℝ} (hB : ∀ s, |φ s| ≤ K) (hδ : 0 < δ)
    (hFinite : ∀ {J : ℕ} (b : Fin J → Fin (d+1) → ℝ),
      let F (j : Fin J) (z : RealInput d × ℝ) := m z*φ (BatchTwoShallow.dot (b j) (augmentedInput z.1))
      (iid D n).real {S | ∃ j, Z < |(∑ i,F j (S i))/(n:ℝ)-(∫ z,F j z ∂D)|} ≤ δ) :
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, ∀ {k : ℕ} (b : Fin k → Fin (d+1) → ℝ) (c : Fin k → ℝ),
        let f := boundedRidgeSum φ b c
        |(∑ i,m (S i)*f (S i).1)/(n:ℝ)-(∫ z,m z*f z.1 ∂D)| ≤
          (∑ j,|c j|)*Z := by
  let W := Fin (d+1) → ℝ
  let F (b : W) (z : RealInput d × ℝ) := m z*φ (BatchTwoShallow.dot b (augmentedInput z.1))
  let B (b : W) (S : Fin n → RealInput d × ℝ) :=
    (∑ i,F b (S i))/(n:ℝ)-(∫ z,F b z ∂D)
  let b₀ : ℕ → W := denseSeq W
  let E (k : ℕ) : Set (Fin n → RealInput d × ℝ) := {S | ∃ j : Fin k, Z < |B (b₀ j) S|}
  have hMF (b : W) : Measurable (F b) :=
    hm.mul ((monotone_ridge_continuous_input hφC b).measurable.comp measurable_fst)
  have hMI := ((memLp_two_iff_integrable_sq hm.aestronglyMeasurable).2 hI).integrable (by norm_num)
  have hFI (b : W) : Integrable (F b) D := by
    apply (hMI.norm.const_mul K).mono' (hMF b).aestronglyMeasurable
    exact ae_of_all _ fun z => by
      unfold F
      rw [Real.norm_eq_abs,Real.norm_eq_abs,abs_mul,mul_comm K]
      exact mul_le_mul_of_nonneg_left (hB _) (abs_nonneg _)
  have hE (k : ℕ) : MeasurableSet (E k) := by
    have he : E k = ⋃ j : Fin k, {S | Z < |B (b₀ j) S|} := by ext S; simp [E]
    rw [he]
    apply MeasurableSet.iUnion
    intro j
    have hMB : Measurable (B (b₀ j)) := by
      unfold B
      exact ((Finset.measurable_sum _ (fun i _ => (hMF _).comp (measurable_pi_apply i))).div_const _).sub_const _
    exact measurableSet_lt measurable_const hMB.abs
  have hMon : Monotone E := by
    intro j k h S
    rintro ⟨i,hi⟩
    exact ⟨Fin.castLE h i,hi⟩
  have hProb (k : ℕ) : (iid D n).real (E k) ≤ δ :=
    hFinite (fun j => b₀ j)
  have hU : (iid D n).real (⋃ k,E k) ≤ δ := by
    have hNN (k : ℕ) : iid D n (E k) ≤ ENNReal.ofReal δ := by
      rw [← ENNReal.ofReal_toReal (measure_ne_top (iid D n) _)]
      exact ENNReal.ofReal_le_ofReal (hProb k)
    have h := iSup_le hNN
    rw [← hMon.measure_iUnion] at h
    exact (ENNReal.toReal_mono ENNReal.ofReal_ne_top h).trans_eq (ENNReal.toReal_ofReal hδ.le)
  refine ⟨⋃ k,E k,MeasurableSet.iUnion hE,hU,?_⟩
  intro S hS k b c f
  have hCont : Continuous (fun b : W => B b S) := by
    unfold B
    apply Continuous.sub
    · exact (continuous_finsetSum _ (fun i _ =>
        (monotone_ridge_continuous_parameter hφC (S i).1).const_mul (m (S i)))).div_const _
    apply continuous_iff_continuousAt.mpr
    intro b
    unfold ContinuousAt
    apply tendsto_integral_filter_of_dominated_convergence (bound := fun z => K*|m z|)
    · exact Eventually.of_forall fun b => (hMF b).aestronglyMeasurable
    · exact Eventually.of_forall fun b => ae_of_all _ fun z => by
        unfold F
        rw [Real.norm_eq_abs,abs_mul,mul_comm K]
        exact mul_le_mul_of_nonneg_left (hB _) (abs_nonneg _)
    · simpa only [Real.norm_eq_abs] using hMI.norm.const_mul K
    · exact Eventually.of_forall fun z =>
        ((monotone_ridge_continuous_parameter hφC z.1).const_mul (m z)).continuousAt
  have hB' (b : W) : |B b S| ≤ Z := by
    by_contra! h
    obtain ⟨j,hj⟩ := (denseRange_denseSeq W).exists_mem_open
      (isOpen_lt continuous_const hCont.abs) ⟨b,h⟩
    exact hS (mem_iUnion.mpr ⟨j+1,⟨⟨j,Nat.lt_succ_self _⟩,hj⟩⟩)
  have hEmp : (∑ i,m (S i)*f (S i).1)/(n:ℝ) =
      ∑ j,c j*((∑ i,F (b j) (S i))/(n:ℝ)) := by
    have he (i : Fin n) : m (S i)*f (S i).1 = ∑ j,c j*F (b j) (S i) := by
      unfold f boundedRidgeSum F
      rw [Finset.mul_sum]
      exact Finset.sum_congr rfl fun j _ => by ring
    simp_rw [he]
    rw [Finset.sum_comm,Finset.sum_div]
    simp only [← Finset.mul_sum,mul_div_assoc]
  have hPop : (∫ z,m z*f z.1 ∂D) = ∑ j,c j*(∫ z,F (b j) z ∂D) := by
    have he (z : RealInput d × ℝ) : m z*f z.1 = ∑ j,c j*F (b j) z := by
      unfold f boundedRidgeSum F
      rw [Finset.mul_sum]
      exact Finset.sum_congr rfl fun i _ => by ring
    simp_rw [he,integral_finsetSum _ (fun i _ => (hFI (b i)).const_mul _),integral_const_mul]
  rw [hEmp,hPop,← Finset.sum_sub_distrib,Finset.sum_mul]
  apply (Finset.abs_sum_le_sum_abs _ _).trans
  apply Finset.sum_le_sum
  intro j _
  rw [← mul_sub,abs_mul]
  exact mul_le_mul_of_nonneg_left (hB' (b j)) (abs_nonneg _)

theorem gaussian_monotone_multiplier_event {d n : ℕ} (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    {m : RealInput d × ℝ → ℝ} (hm : Measurable m) (hI : Integrable (fun z => (m z)^2) D)
    {φ : ℝ → ℝ} (hφ : Monotone φ) (hφC : Continuous φ)
    {K M δ : ℝ} (hK : 0 < K) (hB : ∀ s, |φ s| ≤ K)
    (hM : 0 ≤ M) (hMom : (∫ z,(m z)^2 ∂D) ≤ M) (hδ : 0 < δ) :
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, ∀ {k : ℕ} (b : Fin k → Fin (d+1) → ℝ) (c : Fin k → ℝ),
        let f := boundedRidgeSum φ b c
        |(∑ i,m (S i)*f (S i).1)/(n:ℝ)-(∫ z,m z*f z.1 ∂D)| ≤
          (∑ j,|c j|)*gaussianMonotoneMultiplierRadius d n K M δ := by
  exact monotone_multiplier_event_of_finite_families D hm hI hφC hB hδ
    (fun b => monotone_multiplier_finite_family hn D hm hI hφ hφC hK hB hM hMom hδ b)

end
end NeuralGeneralization.Agnostic
