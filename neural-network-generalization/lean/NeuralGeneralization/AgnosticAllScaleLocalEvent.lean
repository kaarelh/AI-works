import NeuralGeneralization.AgnosticAllScaleVarianceBudget
import NeuralGeneralization.AgnosticAllScaleNetworkBounds
import NeuralGeneralization.AgnosticStrongRelu

/-! The common empirical-loss and operator-norm event for every
network width, Gaussian scale, and admissible temperature. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set SquaredSampling BatchTwoContinuous
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 4300000

abbrev UnitRegressionSample (d n : ℕ) :=
  {S : Fin n → RealInput d × ℝ // (∀ j, |(S j).2| ≤ 1) ∧ (∀ j k, |(S j).1 k| ≤ 1)}

theorem unit_regression_sample_measurableSet (d n : ℕ) :
    MeasurableSet {S : Fin n → RealInput d × ℝ |
      (∀ j, |(S j).2| ≤ 1) ∧ (∀ j k, |(S j).1 k| ≤ 1)} := by
  rw [show {S : Fin n → RealInput d × ℝ |
      (∀ j, |(S j).2| ≤ 1) ∧ (∀ j k, |(S j).1 k| ≤ 1)} =
    (⋂ j, {S : Fin n → RealInput d × ℝ | |(S j).2| ≤ 1}) ∩
    (⋂ j, ⋂ k, {S : Fin n → RealInput d × ℝ | |(S j).1 k| ≤ 1}) by ext S; simp]
  refine (MeasurableSet.iInter fun j => measurableSet_le
    ((measurable_snd.comp (measurable_pi_apply j)).abs) measurable_const).inter ?_
  exact MeasurableSet.iInter fun j => MeasurableSet.iInter fun k =>
    measurableSet_le (((measurable_pi_apply k).comp (measurable_fst.comp (measurable_pi_apply j))).abs)
      measurable_const

theorem unit_regression_sample_ae {d n : ℕ} (D : Measure (RealInput d × ℝ))
    [IsProbabilityMeasure D] (hD : unitData D) :
    ∀ᵐ S : Fin n → RealInput d × ℝ ∂iid D n,
      (∀ j, |(S j).2| ≤ 1) ∧ (∀ j k, |(S j).1 k| ≤ 1) := by
  have h (j : Fin n) : ∀ᵐ S : Fin n → RealInput d × ℝ ∂iid D n,
      (∀ k, |(S j).1 k| ≤ 1) ∧ |(S j).2| ≤ 1 :=
    (measurePreserving_eval (fun _ : Fin n => D) j).quasiMeasurePreserving.ae hD
  filter_upwards [ae_all_iff.mpr h] with S hS
  exact ⟨fun j => (hS j).2,fun j => (hS j).1⟩

/-- A single event for the manuscript's local certificate. The two
growth assumptions describe the function classes at each norm cap. -/
theorem all_scale_common_statistical_event {d n : ℕ} (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    {C L β U δ : ℝ} (hC : 1 ≤ C) (hL : 0 ≤ L) (hβ : 0 ≤ β) (hU : 1 ≤ U)
    (hδ : 0 < δ) (hδ1 : δ ≤ 1) :
    let a₀ := β+(d:ℝ)*L/2
    let θ := allScaleStatisticalCoefficient d n C L β U δ
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧
      1-δ/2 ≤ (iid D n).real E ∧
      ∀ S ∈ E, ((∀ j, |(S j).2| ≤ 1) ∧ (∀ j k, |(S j).1 k| ≤ 1)) ∧
        ∀ (f : RealInput d → ℝ) (K : ℝ), Measurable f → 128 ≤ K →
          (∀ k ≥ K, ∀ x, inCube x → |f x| ≤ C*k^(β/2)) →
          (∀ k ≥ K, ∀ x y, inCube x → inCube y → |f x-f y| ≤ C*k^(L/2)*dist x y) →
          ∀ l u : ℝ, 0 < l → (n:ℝ)⁻¹ ≤ l → 16*l ≤ u → u ≤ U →
            θ*u^(allScaleRiskPower d a₀) ≤ l^(allScalePower d a₀) →
            empiricalRisk S f+l*K/16 ≤ u →
            risk D f ≤ empiricalRisk S f+l*K/16 := by
  classical
  intro a₀ θ
  let J := AllScaleGridIndex n U
  let k (j : J) := allScaleGridCap j
  let a (j : J) := allScaleGridAccuracy j
  let B (j : J) := C*(k j)^(β/2)
  let Lip (j : J) := C*(k j)^(L/2)
  let G (j : J) := AllScaleGridCodes d C L β j
  let g (j : J) (c : G j) := cubeGridCenter (L := Lip j) (M := B j) (a := a j) c
  let ell (j : J) (c : G j) (z : RealInput d × ℝ) := (g j c z.1-z.2)^2
  let cap (j : J) := 9*(B j)^2
  have h0 (j : J) := (all_scale_grid_plan_bounds hn hU).2 j
  have hk (j : J) : 1 ≤ k j := (by norm_num : (1:ℝ) ≤ 128).trans (h0 j).1
  have ha (j : J) : 0 < a j := (by positivity [allScaleFinestIndexMultiplier_lower U] :
    0 < (4*allScaleFinestIndexMultiplier U*(n:ℝ))⁻¹).trans_le (h0 j).2.2.1
  have ha1 (j : J) : a j ≤ 1 := (h0 j).2.2.2.trans (by norm_num)
  have hB (j : J) : 1 ≤ B j := one_le_mul_of_one_le_of_one_le hC (Real.one_le_rpow (hk j) (by positivity))
  have hLip (j : J) : 1 ≤ Lip j := one_le_mul_of_one_le_of_one_le hC (Real.one_le_rpow (hk j) (by positivity))
  have hG (j : J) (c : G j) : Measurable (g j c) := cubeGridCenter_measurable c
  have hEll (j : J) (c : G j) : Measurable (ell j c) :=
    (((hG j c).comp measurable_fst).sub measurable_snd).pow_const _
  have hCap (j : J) (c : G j) : ∀ᵐ z ∂D, ell j c z ≤ cap j := by
    filter_upwards [hD] with z hz
    have h := cubeGridCenter_bound (ha j) (zero_le_one.trans (hB j)) c z.1
    have hZ := (abs_sub _ _).trans (add_le_add h hz.2)
    have h3 : |g j c z.1-z.2| ≤ 3*B j := by
      change _ ≤ B j+a j/2+1 at hZ
      linarith only [hZ,hB j,ha1 j]
    have hS := pow_le_pow_left₀ (abs_nonneg _) h3 2
    rw [sq_abs] at hS
    change (g j c z.1-z.2)^2 ≤ 9*(B j)^2
    nlinarith only [hS]
  have hCap0 (j : J) : 0 < cap j := by unfold cap; positivity [hB j]
  have h := finite_cover_relative_events G D ell hEll (fun _ _ _ => sq_nonneg _)
    hn cap hCap0 hCap hδ hδ1
  obtain ⟨F,hF,hProb,hBern⟩ := h
  let Bounded : Set (Fin n → RealInput d × ℝ) :=
    {S | (∀ j, |(S j).2| ≤ 1) ∧ (∀ j k, |(S j).1 k| ≤ 1)}
  have hBounded : MeasurableSet Bounded := unit_regression_sample_measurableSet d n
  have he : (F ∩ Bounded : Set (Fin n → RealInput d × ℝ)) =ᵐ[iid D n] F := by
    filter_upwards [unit_regression_sample_ae (n := n) D hD] with S hS
    change (S ∈ F ∩ Bounded) = (S ∈ F)
    simp only [mem_inter_iff,show S ∈ Bounded from hS,and_true]
  refine ⟨F ∩ Bounded,hF.inter hBounded,by rwa [measureReal_congr he],?_⟩
  intro S hS
  have hData : (∀ j, |(S j).2| ≤ 1) ∧ (∀ j k, |(S j).1 k| ≤ 1) := hS.2
  refine ⟨hData,?_⟩
  intro f K hf hK hAmp hLips l u hl hln h16 huU hRoot hJoint
  have hu : 0 < u := (by positivity : 0 < 16*l).trans_le h16
  have hEmp0 : 0 ≤ empiricalRisk S f :=
    div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (Nat.cast_nonneg _)
  have hJoin : l*K ≤ 16*u := by linarith only [hEmp0,hJoint]
  obtain ⟨j,hk1,hk2,hLK,haU,hSmall,hLow⟩ := select_all_scale_grid_pair hn hU hK hl hln hu huU hJoin
  change K ≤ k j at hk1
  change k j ≤ 2*K at hk2
  obtain ⟨c,hc⟩ := cubeGridCover_covers (L := Lip j) (M := B j) (zero_lt_one.trans_le (hLip j))
    (ha j) f (hAmp _ hk1) (hLips _ hk1)
  let v := cap j*Real.log ((Fintype.card (G j):ℝ)/allScaleGridConfidence (n := n) (U := U) δ)/(n:ℝ)
  obtain ⟨hv,hVar,hVSmall⟩ := all_scale_grid_selected_variance (d := d) hn hC hL hβ hU hδ hδ1 j hu hl hLK hLow hRoot
  change 0 ≤ v at hv
  change Real.sqrt (v*u) ≤ l*k j/1024 at hVar
  change v ≤ l*k j/1024 at hVSmall
  have hCInt : Integrable (ell j c) D := by
    apply (integrable_const (cap j)).mono' (hEll j c).aestronglyMeasurable
    filter_upwards [hCap j c] with z hz
    rw [Real.norm_of_nonneg (show 0 ≤ ell j c z from sq_nonneg _)]
    exact hz
  have hClose := sqrt_population_risk_close_le D f (g j c) hf (hG j c) hCInt (ha j).le
    (hD.mono fun z hz => hc z.1 hz.1)
  have hCloseEmp := sqrt_empirical_risk_close_le hn S (g j c) f (ha j).le
    (fun i => by rw [abs_sub_comm]; exact hc (S i).1 (hData.2 i))
  have hB' := hBern S hS.1 j c
  change risk D (g j c) ≤ empiricalRisk S (g j c)+3*Real.sqrt (v*empiricalRisk S (g j c))+4*v at hB'
  have hEmp : empiricalRisk S f ≤ u := by nlinarith only [hJoint,mul_nonneg hl.le (by linarith only [hK] : 0 ≤ K)]
  have hBound := all_scale_cover_transfer
    (integral_nonneg (fun _ => sq_nonneg _)) (integral_nonneg (fun _ => sq_nonneg _)) hEmp0
    (div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (Nat.cast_nonneg _))
    hu.le (ha j).le hv (mul_nonneg hl.le (zero_le_one.trans (hk j))) hLK hEmp haU hSmall hVar hVSmall hCloseEmp hClose hB'
  exact hBound.trans (by nlinarith only [mul_le_mul_of_nonneg_left hk2 hl.le])

end
end NeuralGeneralization.Agnostic
