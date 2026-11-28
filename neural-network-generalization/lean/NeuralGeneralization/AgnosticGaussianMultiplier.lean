import Mathlib.MeasureTheory.Function.L2Space
import NeuralGeneralization.AgnosticGaussianMultiplierRad
import NeuralGeneralization.AgnosticIntegrableSymmetrization
import NeuralGeneralization.AgnosticReluUniformShells
import NeuralGeneralization.AgnosticGaussianFiniteVarianceLoss
import NeuralGeneralization.SquaredSamplingIntegral

/-! One multiplier event for all shallow ReLU widths under a finite
second moment, with no label envelope. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set SquaredSampling Filter
open ConcreteModel BatchTwoContinuous
open BatchTwoContinuousDepthPaper (normalizedInput)
open scoped BigOperators RealInnerProductSpace ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 2800000

theorem iid_empirical_label_second_moment {X : Type*} [MeasurableSpace X] {n : ℕ} (hn : 0 < n)
    (D : Measure (X × ℝ)) [IsProbabilityMeasure D] (h₂ : Integrable (fun z => z.2^2) D) :
    Integrable (fun S => empiricalRisk S (fun _ => 0)) (iid D n) ∧
      (∫ S, empiricalRisk S (fun _ => 0) ∂iid D n) = ∫ z, z.2^2 ∂D := by
  let f (z : X × ℝ) := z.2^2
  have hT (i : Fin n) : MeasurePreserving (fun S : Fin n → X × ℝ => S i) (iid D n) D :=
    measurePreserving_eval (fun _ : Fin n => D) i
  have hI (i : Fin n) : Integrable (fun S => f (S i)) (iid D n) := by
    have hi : Integrable f ((iid D n).map (fun S => S i)) := by rw [(hT i).map_eq]; exact h₂
    exact hi.comp_aemeasurable (hT i).aemeasurable
  have hE (i : Fin n) :
      (∫ S, f (S i) ∂iid D n) = ∫ z, f z ∂D := by
    have hfm : AEStronglyMeasurable f ((iid D n).map (fun S => S i)) := by
      rw [(hT i).map_eq]
      exact h₂.aestronglyMeasurable
    have h := integral_map (hT i).aemeasurable hfm
    rw [(hT i).map_eq] at h
    exact h.symm
  have he (S : Fin n → X × ℝ) : empiricalRisk S (fun _ => 0) = (∑ i, f (S i))/(n:ℝ) := by
    simp [f,empiricalRisk]
  simp_rw [he]
  refine ⟨(integrable_finsetSum _ (fun i _ => hI i)).div_const _,?_⟩
  rw [integral_div,integral_finsetSum _ (fun i _ => hI i)]
  simp_rw [hE]
  simp only [Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul]
  exact mul_div_cancel_left₀ _ (Nat.cast_ne_zero.mpr hn.ne')

def gaussianMultiplierInput {d : ℕ} (x : RealInput d) : ProcessVector (d+1) :=
  normalizedInput (reluUnitInput x)

theorem gaussianMultiplierInput_sq_le {d : ℕ} (hd : 0 < d) (x : RealInput d) :
    ‖gaussianMultiplierInput x‖^2 ≤ 2 := by
  have h := normalized_input_cube_bound hd (reluUnitInput x) (reluUnitInput_bound x)
  have hb : ((d:ℝ)+1)/d ≤ 2 := (div_le_iff₀ (Nat.cast_pos.mpr hd)).2 (by
    have hd₁ : (1:ℝ) ≤ d := by exact_mod_cast hd
    linarith only [hd₁])
  have he := pow_le_pow_left₀ (norm_nonneg _) (h.trans (Real.sqrt_le_sqrt hb)) 2
  rwa [Real.sq_sqrt (by norm_num : 0 ≤ (2:ℝ))] at he

def gaussianMultiplierFeature {d : ℕ} (z : RealInput d × ℝ) : C(ProcessUnitBall (d+1),ℝ) :=
  z.2 • reluBallFeature (gaussianMultiplierInput z.1)

theorem gaussianMultiplierFeature_continuous {d : ℕ} :
    Continuous (gaussianMultiplierFeature (d := d)) := by
  unfold gaussianMultiplierFeature
  apply continuous_snd.smul
  apply reluBallFeature_continuous.comp
  have h : Continuous (gaussianMultiplierInput (d := d)) := by
    unfold gaussianMultiplierInput normalizedInput
    apply (PiLp.continuous_toLp 2 _).comp
    exact continuous_pi fun j => ((continuous_augmentedInput j).comp (continuous_reluUnitInput d)).div_const _
  exact h.comp continuous_fst

private theorem reluBall_eq_ridge {d : ℕ} (dpos : 0 < d) (u : ProcessUnitBall (d+1))
    (x : RealInput d) (hx : ∀ j, |x j| ≤ 1) :
    reluBallFeature (gaussianMultiplierInput x) u = shallowReluRidge u.val x := by
  unfold gaussianMultiplierInput
  rw [reluUnitInput_eq _ hx]
  change relu ⟪u.val,normalizedInput x⟫ = _
  have he : ⟪u.val,normalizedInput x⟫ = (Real.sqrt d)⁻¹*(∑ j, u.val j*augmentedInput x j) := by
    simp only [PiLp.inner_apply,RCLike.inner_apply,conj_trivial,normalizedInput]
    rw [Finset.mul_sum]
    apply Finset.sum_congr rfl
    intro j _
    ring
  rw [he,relu_mul_of_nonneg (by positivity)]
  unfold shallowReluRidge
  ring

theorem gaussianMultiplierFeature_memLp {d : ℕ} (hd : 0 < d)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (h₂ : Integrable (fun z => z.2^2) D) :
    MemLp gaussianMultiplierFeature 2 D := by
  have hM := (memLp_two_iff_integrable_sq (f := fun z : RealInput d × ℝ => z.2)
    measurable_snd.aestronglyMeasurable).2 h₂
  apply (hM.norm.const_smul (2:ℝ)).mono' gaussianMultiplierFeature_continuous.aestronglyMeasurable
  refine ae_of_all _ (fun z => ?_)
  have hX : ‖gaussianMultiplierInput z.1‖ ≤ 2 := by
    apply (sq_le_sq₀ (norm_nonneg _) (by norm_num)).mp
    exact (gaussianMultiplierInput_sq_le hd _).trans (by norm_num)
  rw [gaussianMultiplierFeature,norm_smul]
  exact (mul_le_mul_of_nonneg_left ((reluBallFeature_norm_le _).trans hX) (norm_nonneg _)).trans_eq (by
    simp only [Pi.smul_apply,smul_eq_mul]
    ring)

theorem gaussianMultiplier_signed_square_bound {d n : ℕ} (hd : 0 < d)
    (S : Fin n → RealInput d × ℝ) :
    finiteMean (fun ε : Fin n → Bool => ‖signedSum gaussianMultiplierFeature ε S‖^2) ≤
      4*∑ i,(S i).2^2 := by
  let F := gaussianMultiplierFeature (d := d)
  have hRad := relu_ball_feature_weighted_rad (fun i => gaussianMultiplierInput (S i).1)
    (fun i => (S i).2)
  have hnEq (ε : Fin n → Bool) : signedSum F ε S =
      ∑ i, (cubeCoordinateSign (ε i)*(S i).2) • reluBallFeature (gaussianMultiplierInput (S i).1) := by
    simp only [signedSum,F,gaussianMultiplierFeature,smul_smul]
  change finiteMean (fun ε : Fin n → Bool => ‖signedSum F ε S‖^2) ≤ _
  simp only [hnEq]
  apply hRad.trans
  have hP : (∑ i, ‖(S i).2 • gaussianMultiplierInput (S i).1‖^2) ≤ ∑ i, (S i).2^2*2 :=
    Finset.sum_le_sum (fun i _ => by
    rw [norm_smul,mul_pow,Real.norm_eq_abs,sq_abs]
    exact mul_le_mul_of_nonneg_left (gaussianMultiplierInput_sq_le hd (S i).1) (sq_nonneg (S i).2))
  exact (mul_le_mul_of_nonneg_left hP (by norm_num)).trans_eq (by rw [← Finset.sum_mul]; ring)

private theorem gaussianMultiplier_integrated_square {d n : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (h₂ : Integrable (fun z => z.2^2) D) :
    let dev := empiricalDeviation D n gaussianMultiplierFeature
    Integrable (fun S => (dev S)^2) (iid D n) ∧
      (∫ S, (dev S)^2 ∂iid D n) ≤ 16*(∫ z, z.2^2 ∂D)/(n:ℝ) := by
  intro dev
  let F := gaussianMultiplierFeature (d := d)
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hF : MemLp F 2 D := gaussianMultiplierFeature_memLp hd D h₂
  have hA := memLp_sampleSum D hF n
  have hDevMem : MemLp (fun S => (n:ℝ)⁻¹ • sampleSum F S-∫ z,F z ∂D) 2 (iid D n) :=
    (hA.const_smul ((n:ℝ)⁻¹)).sub (memLp_const _)
  refine ⟨integrable_norm_square_of_memLp hDevMem,?_⟩
  have he (S : Fin n → RealInput d × ℝ) : (dev S)^2 =
      ‖sampleSum F S-(n:ℝ) • ∫ z,F z ∂D‖^2/(n:ℝ)^2 := by
    rw [show dev S = empiricalDeviation D n F S from rfl,empiricalDeviation_eq_div D hn,div_pow]
  let H (S : Fin n → RealInput d × ℝ) := finiteMean (fun ε : Fin n → Bool => ‖signedSum F ε S‖^2)
  have hH : Integrable H (iid D n) := by
    unfold H finiteMean
    apply Integrable.div_const
    apply integrable_finsetSum
    intro ε _
    exact integrable_norm_square_of_memLp (memLp_signedSum D hF ε)
  obtain ⟨hI,hAvg⟩ := iid_empirical_label_second_moment (n := n) hn D h₂
  have hPt (S : Fin n → RealInput d × ℝ) : H S ≤ 4*(n:ℝ)*empiricalRisk S (fun _ => 0) := by
    apply (gaussianMultiplier_signed_square_bound hd S).trans_eq
    simp only [empiricalRisk,zero_sub,neg_sq]
    field_simp
  have hInt := integral_mono hH (hI.const_mul (4*(n:ℝ))) hPt
  rw [integral_const_mul,hAvg] at hInt
  have hSym := square_rademacher_symmetrization D hF n
  change (∫ S, ‖sampleSum F S-(n:ℝ) • ∫ z,F z ∂D‖^2 ∂iid D n) ≤
    4*(∫ S,H S ∂iid D n) at hSym
  simp_rw [he]
  rw [integral_div]
  exact (div_le_div_of_nonneg_right (hSym.trans (mul_le_mul_of_nonneg_left hInt (by norm_num)))
    (sq_nonneg _)).trans_eq (by field_simp; ring)

theorem shallow_relu_multiplier_of_norm_deviation {d n k : ℕ} (hd : 0 < d)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) (h₂ : Integrable (fun z => z.2^2) D)
    (S : Fin n → RealInput d × ℝ) (hx : ∀ i j, |(S i).1 j| ≤ 1)
    (θ : Fin k → Fin (d+1) → ℝ) (hθ : ∀ i, (∑ j, (θ i j)^2) = 1) (c : Fin k → ℝ)
    {B : ℝ} (hs : empiricalDeviation D n gaussianMultiplierFeature S ≤ B) :
    let f := fun x => ∑ i,c i*shallowReluRidge (θ i) x
    |gaussianEmpiricalMultiplier S f-gaussianPopulationMultiplier D f| ≤ (∑ i,|c i|)*B := by
  intro f
  let F := gaussianMultiplierFeature (d := d)
  let u (i : Fin k) : ProcessUnitBall (d+1) := ⟨WithLp.toLp 2 (θ i),by
    rw [Metric.mem_closedBall,dist_zero_right,← sq_le_sq₀ (norm_nonneg _) zero_le_one,
      EuclideanSpace.real_norm_sq_eq]
    simpa only [PiLp.toLp_apply,one_pow] using (hθ i).le⟩
  let g (i : Fin k) := shallowReluRidge (θ i)
  have hF (z : RealInput d × ℝ) (hz : ∀ j, |z.1 j| ≤ 1) (i : Fin k) :
      F z (u i) = z.2*g i z.1 := by
    change z.2*reluBallFeature (gaussianMultiplierInput z.1) (u i) = _
    rw [reluBall_eq_ridge hd _ z.1 hz]
  have hFI : Integrable F D := (gaussianMultiplierFeature_memLp hd D h₂).integrable (by norm_num)
  have hEq (i : Fin k) :
      ((n:ℝ)⁻¹ • sampleSum F S-∫ z,F z ∂D) (u i) =
        gaussianEmpiricalMultiplier S (g i)-gaussianPopulationMultiplier D (g i) := by
    simp only [ContinuousMap.sub_apply,ContinuousMap.smul_apply,smul_eq_mul,
      ContinuousMap.integral_apply hFI,sampleSum,ContinuousMap.sum_apply,gaussianEmpiricalMultiplier,
      gaussianPopulationMultiplier,hF _ (hx _)]
    have he : (∫ z, F z (u i) ∂D) = ∫ z, z.2*g i z.1 ∂D :=
      integral_congr_ae (hD.mono (fun z hz => hF z hz i))
    rw [he]
    ring
  have hEach (i : Fin k) :
      |gaussianEmpiricalMultiplier S (g i)-gaussianPopulationMultiplier D (g i)| ≤ B := by
    rw [← hEq i,← Real.norm_eq_abs]
    exact (ContinuousMap.norm_coe_le_norm _ _).trans hs
  have hG (i : Fin k) : Integrable (fun z => z.2*g i z.1) D := by
    have hEval : Integrable (fun z => F z (u i)) D :=
      (ContinuousMap.evalCLM ℝ (u i)).integrable_comp hFI
    exact hEval.congr (hD.mono (fun z hz => hF z hz i))
  have hPop : gaussianPopulationMultiplier D f = ∑ i, c i*gaussianPopulationMultiplier D (g i) := by
    have he (z : RealInput d × ℝ) : z.2*f z.1 = ∑ i, c i*(z.2*g i z.1) := by
      unfold f
      rw [Finset.mul_sum]
      exact Finset.sum_congr rfl (fun _ _ => by unfold g; ring)
    unfold gaussianPopulationMultiplier
    simp_rw [he,integral_finsetSum _ (fun i _ => (hG i).const_mul _),integral_const_mul]
  have hEmp : gaussianEmpiricalMultiplier S f = ∑ i, c i*gaussianEmpiricalMultiplier S (g i) := by
    have he : (∑ i, (S i).2*f (S i).1) = ∑ j, c j*∑ i, (S i).2*g j (S i).1 := by
      calc
        _ = ∑ i, ∑ j, c j*((S i).2*g j (S i).1) := Finset.sum_congr rfl (fun i _ => by
          unfold f
          rw [Finset.mul_sum]
          exact Finset.sum_congr rfl (fun j _ => by unfold g; ring))
        _ = _ := by rw [Finset.sum_comm]; simp_rw [Finset.mul_sum]
    unfold gaussianEmpiricalMultiplier
    rw [he,Finset.sum_div]
    simp only [mul_div_assoc]
  rw [hPop,hEmp,← Finset.sum_sub_distrib,Finset.sum_mul]
  apply (Finset.abs_sum_le_sum_abs _ _).trans
  apply Finset.sum_le_sum
  intro i _
  rw [← mul_sub,abs_mul]
  exact mul_le_mul_of_nonneg_left (hEach i) (abs_nonneg _)

theorem shallow_relu_finite_variance_multiplier {d n : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) (h₂ : Integrable (fun z => z.2^2) D)
    {M δ : ℝ} (hM : 0 ≤ M) (hMom : (∫ z, z.2^2 ∂D) ≤ M) (hδ : 0 < δ) :
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, (∀ i j, |(S i).1 j| ≤ 1) →
        ∀ {k : ℕ} (θ : Fin k → Fin (d+1) → ℝ) (_ : ∀ i, (∑ j, (θ i j)^2) = 1)
          (c : Fin k → ℝ),
          let f := fun x => ∑ i, c i*shallowReluRidge (θ i) x
          |gaussianEmpiricalMultiplier S f-gaussianPopulationMultiplier D f| ≤
            (∑ i, |c i|)*(4*Real.sqrt (M/((n:ℝ)*δ))) := by
  let F := gaussianMultiplierFeature (d := d)
  let dev := empiricalDeviation D n F
  let B := 4*Real.sqrt (M/((n:ℝ)*δ))
  let E := {S | B < dev S}
  have hB : 0 ≤ B := by unfold B; positivity
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hSum : Continuous (sampleSum F (n := n)) := by
    unfold sampleSum
    exact continuous_finsetSum _ (fun i _ => gaussianMultiplierFeature_continuous.comp (continuous_apply i))
  have hDev : Continuous dev := ((hSum.const_smul ((n:ℝ)⁻¹)).sub continuous_const).norm
  have hE : MeasurableSet E := measurableSet_lt measurable_const hDev.measurable
  obtain ⟨hI,hEst⟩ := gaussianMultiplier_integrated_square hd hn D h₂
  have hEst' := hEst.trans (div_le_div_of_nonneg_right
    (mul_le_mul_of_nonneg_left hMom (by norm_num : 0 ≤ (16:ℝ))) hnR.le)
  refine ⟨E,hE,?_,?_⟩
  · by_cases hM₀ : M = 0
    · rw [hM₀,mul_zero,zero_div] at hEst'
      have hZero : (fun S => (dev S)^2) =ᵐ[iid D n] 0 :=
        (integral_eq_zero_iff_of_nonneg_ae (ae_of_all _ (fun S => sq_nonneg (dev S))) hI).1
          (le_antisymm hEst' (integral_nonneg fun _ => sq_nonneg _))
      have hEmpty : E =ᵐ[iid D n] (∅ : Set (Fin n → RealInput d × ℝ)) := by
        filter_upwards [hZero] with S hS
        have hz : dev S = 0 := by change (dev S)^2 = 0 at hS; nlinarith only [hS]
        apply propext
        change (B < dev S) ↔ False
        rw [hz]
        exact iff_false_intro (not_lt.mpr hB)
      rw [measureReal_congr hEmpty,measureReal_empty]
      exact hδ.le
    · have hM' : 0 < M := lt_of_le_of_ne hM (Ne.symm hM₀)
      have hb : 0 < B := by unfold B; positivity
      have hC := markov_real_event (iid D n) hI (ae_of_all _ (fun _ => sq_nonneg _)) hE
        (sq_pos_of_pos hb) (fun S hS => pow_le_pow_left₀ hB (le_of_lt (show B < dev S from hS)) 2)
      apply hC.trans
      apply (div_le_iff₀ (sq_pos_of_pos hb)).2
      apply hEst'.trans_eq
      unfold B
      rw [mul_pow,Real.sq_sqrt (by positivity)]
      field_simp
      ring
  intro S hS hx k θ hθ c
  exact shallow_relu_multiplier_of_norm_deviation hd D hD h₂ S hx θ hθ c (le_of_not_gt hS)

end
end NeuralGeneralization.Agnostic
