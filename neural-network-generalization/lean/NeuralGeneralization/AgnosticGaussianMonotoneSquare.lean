import NeuralGeneralization.AgnosticGaussianMonotoneCover
import NeuralGeneralization.AgnosticGaussianRelativeSquare

/-! A common relative squared-norm event for every signed monotone ridge
sum. The normalized hull needs only one empirical-cover event. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set Filter
open BatchTwoContinuous BatchTwoShallow
open scoped BigOperators Topology

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 3800000

def boundedRidgeSum {d k : ℕ} (φ : ℝ → ℝ) (b : Fin k → Fin (d+1) → ℝ)
    (c : Fin k → ℝ) (x : RealInput d) : ℝ :=
  ∑ j,c j*φ (BatchTwoShallow.dot (b j) (augmentedInput x))

theorem bounded_ridge_sum_abs {d k : ℕ} {φ : ℝ → ℝ} {K : ℝ} (hB : ∀ s, |φ s| ≤ K)
    (b : Fin k → Fin (d+1) → ℝ) (c : Fin k → ℝ) (x : RealInput d) :
    |boundedRidgeSum φ b c x| ≤ K*(∑ j,|c j|) := by
  unfold boundedRidgeSum
  rw [Finset.mul_sum]
  apply (Finset.abs_sum_le_sum_abs _ _).trans
  exact Finset.sum_le_sum fun i _ => by
    rw [abs_mul,mul_comm K]
    exact mul_le_mul_of_nonneg_left (hB _) (abs_nonneg _)

theorem continuous_bounded_ridge_sum_joint {d k : ℕ} {φ : ℝ → ℝ} (hφ : Continuous φ) :
    Continuous (fun p : ((Fin k → Fin (d+1) → ℝ) × (Fin k → ℝ)) × RealInput d =>
      boundedRidgeSum φ p.1.1 p.1.2 p.2) := by
  unfold boundedRidgeSum BatchTwoShallow.dot
  apply continuous_finsetSum
  intro j _
  apply ((continuous_apply j).comp (continuous_snd.comp continuous_fst)).mul
  apply hφ.comp
  apply continuous_finsetSum
  intro i _
  have hRow : Continuous (fun p : ((Fin k → Fin (d+1) → ℝ) × (Fin k → ℝ)) × RealInput d =>
      p.1.1 j) := (continuous_apply j).comp (continuous_fst.comp continuous_fst)
  exact ((continuous_apply i).comp hRow).mul ((continuous_augmentedInput i).comp continuous_snd)

def gaussianMonotoneSquareDeviation (d n : ℕ) (K δ : ℝ) : ℝ :=
  2*squareLossDeviation n (K*Real.sqrt ((d:ℝ)+1)) (K^2) (squareLossShellConfidence n 0 δ)

theorem gaussian_monotone_relative_square_event {d n : ℕ} (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    {φ : ℝ → ℝ} (hφ : Monotone φ) (hφC : Continuous φ) {K δ : ℝ}
    (hK : 0 < K) (hB : ∀ s, |φ s| ≤ K) (hδ : 0 < δ) (hδ₁ : δ ≤ 1) :
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ/2 ∧
      ∀ S ∉ E, ∀ {k : ℕ} (b : Fin k → Fin (d+1) → ℝ) (c : Fin k → ℝ),
        let f := boundedRidgeSum φ b c
        let P := ∑ j,|c j|
        let A := gaussianMonotoneSquareDeviation d n K δ
        gaussianPopulationSquare D f ≤ gaussianEmpiricalSquare S f+
          Real.sqrt (gaussianEmpiricalSquare S f)*P*A+(P*A)^2 := by
  let T : ℕ → Type := fun k => (Fin k → Fin (d+1) → ℝ) × (Fin k → ℝ)
  let W := {p : (Σ k, T k) // (∑ j, |p.2.2 j|) ≤ 1}
  let f (a : W) := boundedRidgeSum φ a.1.2.1 a.1.2.2
  let Q (z : RealInput d × ℝ) := (z.1,(0:ℝ))
  let D' := D.map Q
  have hQ : Measurable Q := measurable_fst.prodMk measurable_const
  letI : IsProbabilityMeasure D' := Measure.isProbabilityMeasure_map hQ.aemeasurable
  let κ := K*Real.sqrt ((d:ℝ)+1)
  let u := squareLossShellConfidence n 0 δ
  let a := squareLossDeviation n κ (K^2) u
  have hD₁ : 1 ≤ (d:ℝ)+1 := by linarith only [Nat.cast_nonneg (α := ℝ) d]
  have hκ : K ≤ κ := le_mul_of_one_le_right hK.le (Real.le_sqrt (by norm_num) (by positivity) |>.2
    (by simpa only [one_pow] using hD₁))
  have hAmp (a : W) (x : RealInput d) : |f a x| ≤ K :=
    (bounded_ridge_sum_abs hB _ _ x).trans (by simpa only [mul_one] using mul_le_mul_of_nonneg_left a.2 hK.le)
  have hF (x : RealInput d) : Continuous fun w : W => f w x := by
    suffices hh : Continuous (fun w : (Σ k, T k) => boundedRidgeSum φ w.2.1 w.2.2 x) from
      hh.comp continuous_subtype_val
    exact continuous_sigma_iff.mpr fun k =>
      (continuous_bounded_ridge_sum_joint (k := k) hφC).comp (continuous_id.prodMk continuous_const)
  have hf (a : W) : Measurable (f a) :=
    ((continuous_bounded_ridge_sum_joint hφC).comp (continuous_const.prodMk continuous_id)).measurable
  have hLoss (a : W) : ∀ᵐ z ∂D', (f a z.1-z.2)^2 ≤ K^2 := by
    apply (ae_map_iff hQ.aemeasurable (measurableSet_le
      (((hf a).comp measurable_fst).sub measurable_snd |>.pow_const 2) measurable_const)).2
    exact ae_of_all _ fun z => by
      change (f a z.1-0)^2 ≤ K^2
      simpa only [sub_zero,sq_abs] using pow_le_pow_left₀ (abs_nonneg _) (hAmp a z.1) 2
  have hEmp (S : Fin n → RealInput d × ℝ) : Continuous fun w : W => empiricalRisk S (f w) :=
    (continuous_finsetSum _ (fun i _ => ((hF (S i).1).sub continuous_const).pow 2)).div_const _
  have hPop (w : W) : risk D' (f w) = gaussianPopulationSquare D (f w) := by
    unfold risk D' gaussianPopulationSquare
    have hMeas : Measurable (fun z : RealInput d × ℝ => (f w z.1-z.2)^2) :=
      (((hf w).comp measurable_fst).sub measurable_snd).pow_const 2
    rw [integral_map hQ.aemeasurable hMeas.aestronglyMeasurable]
    simp [Q]
  letI : SecondCountableTopology W := TopologicalSpace.Subtype.secondCountableTopology _
  have hRisk : Continuous fun w : W => risk D' (f w) := by
    simp_rw [hPop]
    apply continuous_iff_continuousAt.mpr
    intro w
    unfold ContinuousAt gaussianPopulationSquare
    apply tendsto_integral_filter_of_dominated_convergence (bound := fun _ => K^2)
    · exact Eventually.of_forall fun a => (((hf a).comp measurable_fst).pow_const 2).aestronglyMeasurable
    · exact Eventually.of_forall fun a => ae_of_all _ fun z => by
        rw [Real.norm_of_nonneg (sq_nonneg _),← sq_abs]
        exact pow_le_pow_left₀ (abs_nonneg _) (hAmp a z.1) 2
    · exact integrable_const _
    · exact Eventually.of_forall fun z => ((hF z.1).pow 2).continuousAt
  have hCov : HasEmpiricalSquareLossCover f n K κ := by
    intro C _ index x k _
    obtain ⟨U,hU,hDist⟩ := sampled_halfspace_internal_cover x
      (fun c i => f (index c) (x i)) hK (fun c => by
        obtain ⟨v,hv,hRep⟩ := sampled_monotone_hull_pairing x hφ hK hB
          (index c).1.2.1 (index c).1.2.2
        exact ⟨v,hv.trans (by simpa only [mul_one] using mul_le_mul_of_nonneg_left (index c).2 hK.le),hRep⟩) k
    refine ⟨U,hU.trans ?_,hDist⟩
    have hSq : (κ/K)^2 = (d:ℝ)+1 := by
      unfold κ
      rw [mul_div_cancel_left₀ _ hK.ne',Real.sq_sqrt (by positivity)]
    rw [hSq]
    have h₀ : 0 ≤ ((d:ℝ)+1)*(4:ℝ)^k*((Nat.clog 2 (n+n):ℝ)+1)^2 := by positivity
    nlinarith only [h₀]
  obtain ⟨hu,hConf⟩ := square_loss_shell_confidence_tail (n := n) (J := 0) hδ hδ₁
  have hStat := iid_uniform_square_loss_deviation_separable_of_cover D' f hf hn hK hκ
    (sq_pos_of_pos hK) (by rw [Real.sqrt_sq hK.le]) hu hAmp hCov hLoss hEmp hRisk
  let E' : Set (Fin n → RealInput d × ℝ) := {S | ∃ w : W,
    empiricalRisk S (f w)+a*Real.sqrt (empiricalRisk S (f w))+2*a^2 < risk D' (f w)}
  change MeasurableSet E' ∧ _ at hStat
  let U (S : Fin n → RealInput d × ℝ) := fun i => Q (S i)
  have hPres : MeasurePreserving U (iid D n) (iid D' n) :=
    measurePreserving_pi (fun _ : Fin n => D) (fun _ => D') (fun _ => ⟨hQ,rfl⟩)
  refine ⟨U ⁻¹' E',hStat.1.preimage hPres.measurable,?_ ,?_⟩
  · rw [measureReal_def,← Measure.map_apply hPres.measurable hStat.1,hPres.map_eq,← measureReal_def]
    exact hStat.2.trans (by norm_num at hConf ⊢; exact hConf)
  intro S hS k b c g P A
  have hP₀ : 0 ≤ P := Finset.sum_nonneg fun _ _ => abs_nonneg _
  by_cases hp : P = 0
  · have hc (i : Fin k) : c i = 0 := abs_eq_zero.mp
      ((Finset.sum_eq_zero_iff_of_nonneg (fun j _ => abs_nonneg (c j))).mp hp i (Finset.mem_univ i))
    simp [g,boundedRidgeSum,hc,hp,gaussianPopulationSquare,gaussianEmpiricalSquare]
  have hP : 0 < P := lt_of_le_of_ne hP₀ (Ne.symm hp)
  let c' (i : Fin k) := c i/P
  have hNorm : (∑ i, |c' i|) = 1 := by
    simp only [c',abs_div,abs_of_pos hP,← Finset.sum_div,show (∑ i, |c i|) = P from rfl,div_self hp]
  let w : W := ⟨⟨k,b,c'⟩,hNorm.le⟩
  have hF' (x : RealInput d) : f w x = g x/P := by
    simp only [f,w,g,boundedRidgeSum,c',Finset.sum_div]
    exact Finset.sum_congr rfl fun i _ => by ring
  have hPop' : risk D' (f w) = gaussianPopulationSquare D g/P^2 := by
    rw [hPop]
    unfold gaussianPopulationSquare
    simp_rw [hF',div_pow,integral_div]
  have hEmp' : empiricalRisk (U S) (f w) = gaussianEmpiricalSquare S g/P^2 := by
    unfold empiricalRisk gaussianEmpiricalSquare
    simp only [U,Q,sub_zero,hF',div_pow,← Finset.sum_div]
    ring
  have hI : risk D' (f w) ≤ empiricalRisk (U S) (f w)+
      a*Real.sqrt (empiricalRisk (U S) (f w))+2*a^2 := by
    by_contra! h
    exact hS ⟨w,h⟩
  have he : 0 ≤ gaussianEmpiricalSquare S g :=
    div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) (Nat.cast_nonneg _)
  rw [hPop',hEmp',Real.sqrt_div he,Real.sqrt_sq hP.le] at hI
  have hR := (div_le_iff₀ (sq_pos_of_pos hP)).1 hI
  have hEq : (gaussianEmpiricalSquare S g/P^2+a*(Real.sqrt (gaussianEmpiricalSquare S g)/P)+2*a^2)*P^2 =
      gaussianEmpiricalSquare S g+Real.sqrt (gaussianEmpiricalSquare S g)*P*a+2*(P*a)^2 := by
    field_simp
  have ha₀ : 0 ≤ a := by unfold a squareLossDeviation squareLossComplexityRadius; positivity [hK.le.trans hκ]
  have hNonneg := mul_nonneg (Real.sqrt_nonneg (gaussianEmpiricalSquare S g)) (mul_nonneg hP₀ ha₀)
  change _ ≤ _+Real.sqrt (gaussianEmpiricalSquare S g)*P*(2*a)+(P*(2*a))^2
  rw [hEq] at hR
  nlinarith only [hR,hNonneg,sq_nonneg (P*a)]

end
end NeuralGeneralization.Agnostic
