import NeuralGeneralization.AgnosticStudentTruncatedReadout

/-! The final gate array is fresh relative to the hidden network.
Its propagated and deleted absolute masses have different estimates. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set ProbabilityTheory ConcreteModel
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 7400000

theorem shared_raw_hidden_layers_readout_marginal {d N r : ℕ} (hN : 0 < N)
    {ν a θ : ℝ} (hν : 0 < ν) (hθ : 0 < θ) :
    let H := Measure.pi (fun _ : Fin r => sharedRawLayerPrior N ν a θ)
    let G := Measure.pi (fun _ : Fin N => gammaMeasure (θ/(N:ℝ)) 1)
    let F := isotropic (I := Fin (N+1)) 1
    MeasurePreserving (fun w : SharedRawLatents d N r => (w.1.1.2,(w.1.2,w.2)))
      (sharedRawPrior d N r ν a θ) (H.prod (G.prod F)) := by
  intro H G F
  let A := Measure.pi (fun _ : Fin N × Fin (d+1) => centeredStudent ν a)
  letI : IsProbabilityMeasure (centeredStudent ν a) := centeredStudent_probability hν
  letI : IsProbabilityMeasure (gammaMeasure (θ/(N:ℝ)) 1) :=
    isProbabilityMeasure_gammaMeasure (div_pos hθ (Nat.cast_pos.mpr hN)) (by norm_num)
  letI : IsProbabilityMeasure (sharedRawLayerPrior N ν a θ) := by rw [sharedRawLayerPrior_eq]; infer_instance
  letI : IsProbabilityMeasure H := inferInstanceAs (IsProbabilityMeasure (Measure.pi _))
  letI : IsProbabilityMeasure G := inferInstanceAs (IsProbabilityMeasure (Measure.pi _))
  rw [sharedRawPrior_eq_parts]
  change MeasurePreserving (fun w : SharedRawLatents d N r => (w.1.1.2,(w.1.2,w.2)))
    (((A.prod H).prod G).prod F) (H.prod (G.prod F))
  exact measurePreserving_snd.comp ((measurePreserving_prodAssoc A H (G.prod F)).comp
    (measurePreserving_prodAssoc (A.prod H) G F))

theorem shared_raw_readout_coeff_nonneg {N : ℕ} (p : (Fin N → ℝ) × (Fin (N+1) → ℝ)) (j : Fin N) :
    0 ≤ Real.sqrt (normalizedGamma p.1 j)*|p.2 j.succ| :=
  mul_nonneg (Real.sqrt_nonneg _) (abs_nonneg _)

theorem shared_raw_readout_coeff_measurable {N : ℕ} (j : Fin N) :
    Measurable (fun p : (Fin N → ℝ) × (Fin (N+1) → ℝ) =>
      Real.sqrt (normalizedGamma p.1 j)*|p.2 j.succ|) :=
  (Real.continuous_sqrt.measurable.comp ((measurable_normalizedGamma j).comp measurable_fst)).mul
    ((measurable_pi_apply j.succ).comp measurable_snd).abs

theorem raw_student_readout_abs_first_moment {θ : ℝ} (hθ : 0 < θ) (hθ₁ : θ ≤ 1) :
    ∃ C > (0:ℝ), ∀ {N : ℕ}, 0 < N →
      let G := Measure.pi (fun _ : Fin N => gammaMeasure (θ/(N:ℝ)) 1)
      let F := isotropic (I := Fin (N+1)) 1
      let g (p : (Fin N → ℝ) × (Fin (N+1) → ℝ)) :=
        ∑ j : Fin N, Real.sqrt (normalizedGamma p.1 j)*|p.2 j.succ|
      Integrable g (G.prod F) ∧ (∫ p,g p ∂G.prod F) ≤ C := by
  obtain ⟨A,hA,hMom⟩ := normalizedReadoutAbs_uniform_moments hθ hθ₁
  refine ⟨Real.sqrt A,Real.sqrt_pos.2 hA,?_⟩
  intro N hN G F g
  let J := isotropic (I := Fin N) 1
  letI : IsProbabilityMeasure (gammaMeasure (θ/(N:ℝ)) 1) :=
    isProbabilityMeasure_gammaMeasure (div_pos hθ (Nat.cast_pos.mpr hN)) (by norm_num)
  letI : IsProbabilityMeasure G := inferInstanceAs (IsProbabilityMeasure (Measure.pi _))
  have hP : MeasurePreserving (fun z : Fin (N+1) → ℝ => fun j : Fin N => z j.succ) F J := by
    have h := (measurePreserving_piFinSuccAbove (fun _ : Fin (N+1) => gaussianReal 0 1) 0)
    have hm := (measurePreserving_snd (μ := gaussianReal 0 1) (ν := J)).comp h
    have hEq : Prod.snd ∘ MeasurableEquiv.piFinSuccAbove (fun _ : Fin (N+1) => ℝ) 0 =
        fun z : Fin (N+1) → ℝ => fun j : Fin N => z j.succ := by
      funext z j
      change z ((0:Fin (N+1)).succAbove j) = z j.succ
      rw [Fin.succAbove_zero]
    rwa [hEq] at hm
  let R (p : (Fin N → ℝ) × (Fin N → ℝ)) := normalizedReadoutAbs p.1 p.2
  have hR : Measurable R := by
    unfold R normalizedReadoutAbs
    apply Finset.measurable_sum
    intro j _
    exact (Real.continuous_sqrt.measurable.comp ((measurable_normalizedGamma j).comp measurable_fst)).mul
      ((measurable_pi_apply j).comp measurable_snd).abs
  have hR₀ (p : (Fin N → ℝ) × (Fin N → ℝ)) : 0 ≤ R p :=
    Finset.sum_nonneg (fun j _ => mul_nonneg (Real.sqrt_nonneg _) (abs_nonneg _))
  obtain ⟨hSq,hM⟩ := hMom hN (k := 1) (by decide)
  change Integrable (fun p => (R p)^2) (G.prod J) at hSq
  have hI : Integrable R (G.prod J) :=
    ((memLp_two_iff_integrable_sq hR.aestronglyMeasurable).2 hSq).integrable (by norm_num)
  have hB : (∫ p,R p ∂G.prod J) ≤ Real.sqrt A := by
    apply (sq_le_sq₀ (integral_nonneg hR₀) (Real.sqrt_nonneg _)).1
    rw [Real.sq_sqrt hA.le]
    exact (sq_integral_le_integral_sq (G.prod J) R hI hSq).trans (by simpa only [Nat.cast_one,mul_one,pow_one] using hM)
  have h := (MeasurePreserving.id G).prod hP
  refine ⟨h.integrable_comp_of_integrable hI,?_⟩
  have hEq := integral_map (μ := G.prod F) h.measurable.aemeasurable (f := R) hR.aestronglyMeasurable
  rw [h.map_eq] at hEq
  exact hEq.symm.trans_le hB

theorem raw_student_readout_propagation_expected {θ : ℝ} (hθ : 0 < θ) (hθ₁ : θ ≤ 1) :
    ∃ C > (0:ℝ), ∀ {d N r : ℕ}, 0 < N → ∀ {ν a t C₁ : ℝ},
      1 < ν → 0 < t → 0 < C₁ →
      (∫ x in Ioc (0:ℝ) t,x^(1:ℝ) ∂gammaMeasure (θ/(N:ℝ)) 1) ≤ C₁*(θ/(N:ℝ))*t →
      let μ := sharedRawPrior d N r ν a θ
      let m := ∫ x,|x| ∂centeredStudent ν a
      let E := C₁*t*(1+2*(m*θ))^r
      Integrable (rawStudentReadoutPropagation t) μ ∧
        (∫ w,rawStudentReadoutPropagation t w ∂μ) ≤ C*E := by
  obtain ⟨C,hC,hAbs⟩ := raw_student_readout_abs_first_moment hθ hθ₁
  refine ⟨C,hC,?_⟩
  intro d N r hN ν a t C₁ hν ht hC₁ hSmall μ m E
  let H := Measure.pi (fun _ : Fin r => sharedRawLayerPrior N ν a θ)
  let G := Measure.pi (fun _ : Fin N => gammaMeasure (θ/(N:ℝ)) 1)
  let F := isotropic (I := Fin (N+1)) 1
  letI : IsProbabilityMeasure (centeredStudent ν a) := centeredStudent_probability (zero_lt_one.trans hν)
  letI : IsProbabilityMeasure (gammaMeasure (θ/(N:ℝ)) 1) :=
    isProbabilityMeasure_gammaMeasure (div_pos hθ (Nat.cast_pos.mpr hN)) (by norm_num)
  letI : IsProbabilityMeasure (sharedRawLayerPrior N ν a θ) := by rw [sharedRawLayerPrior_eq]; infer_instance
  letI : IsProbabilityMeasure H := inferInstanceAs (IsProbabilityMeasure (Measure.pi _))
  letI : IsProbabilityMeasure G := inferInstanceAs (IsProbabilityMeasure (Measure.pi _))
  let A (j : Fin N) (p : (Fin N → ℝ) × (Fin (N+1) → ℝ)) :=
    Real.sqrt (normalizedGamma p.1 j)*|p.2 j.succ|
  let φ (j : Fin N) (p : (Fin r → RawLayerLatents N) × ((Fin N → ℝ) × (Fin (N+1) → ℝ))) :=
    rawStudentTruncationError t p.1 j*A j p.2
  let K := fun p => ∑ j,φ j p
  have hP := shared_raw_hidden_layers_readout_marginal (d := d) (r := r) hN (a := a)
    (zero_lt_one.trans hν) hθ
  obtain ⟨hI,hB⟩ := hAbs hN
  change Integrable (fun p => ∑ j,A j p) (G.prod F) at hI
  change (∫ p,∑ j,A j p ∂G.prod F) ≤ C at hB
  have hA (j : Fin N) : Integrable (A j) (G.prod F) := hI.mono'
    (shared_raw_readout_coeff_measurable j).aestronglyMeasurable (ae_of_all _ fun p => by
      rw [Real.norm_of_nonneg (shared_raw_readout_coeff_nonneg p j)]
      exact Finset.single_le_sum (fun i _ => shared_raw_readout_coeff_nonneg p i) (Finset.mem_univ j))
  have hTr (j : Fin N) := raw_student_truncated_features_expectation hN (a := a) hν hθ hθ₁ ht hC₁ hSmall r j
  have hΦ (j : Fin N) : Integrable (φ j) (H.prod (G.prod F)) := (hTr j).1.mul_prod (hA j)
  have hK : Integrable K (H.prod (G.prod F)) := integrable_finsetSum _ (fun j _ => hΦ j)
  have hKm : Measurable K := by
    unfold K φ
    apply Finset.measurable_sum
    intro j _
    exact (((measurable_pi_apply j).comp (raw_student_truncation_error_measurable t)).comp measurable_fst).mul
      ((shared_raw_readout_coeff_measurable j).comp measurable_snd)
  have he : rawStudentReadoutPropagation (d := d) t = K ∘ (fun w : SharedRawLatents d N r => (w.1.1.2,(w.1.2,w.2))) := by
    funext w
    simp only [rawStudentReadoutPropagation,K,φ,Function.comp_apply]
    apply Finset.sum_congr rfl
    intro j _
    exact mul_comm _ _
  rw [he]
  refine ⟨hP.integrable_comp_of_integrable hK,?_⟩
  have hEq := integral_map (μ := μ) hP.measurable.aemeasurable (f := K) hKm.aestronglyMeasurable
  rw [hP.map_eq] at hEq
  change (∫ w,K (w.1.1.2,(w.1.2,w.2)) ∂μ) ≤ _
  rw [← hEq]
  unfold K
  rw [integral_finsetSum _ (fun j _ => hΦ j)]
  have hPay (j : Fin N) : (∫ p,φ j p ∂H.prod (G.prod F)) ≤ E*(∫ p,A j p ∂G.prod F) := by
    unfold φ
    rw [integral_prod_mul (fun w => rawStudentTruncationError t w j) (A j)]
    exact mul_le_mul_of_nonneg_right (hTr j).2 (integral_nonneg (fun p => shared_raw_readout_coeff_nonneg p j))
  have h := Finset.sum_le_sum (s := Finset.univ) (fun j _ => hPay j)
  rw [← Finset.mul_sum,← integral_finsetSum _ (fun j _ => hA j)] at h
  have hE₀ : 0 ≤ E := by
    have hm : 0 ≤ m := integral_nonneg (fun _ => abs_nonneg _)
    unfold E
    positivity
  exact h.trans ((mul_le_mul_of_nonneg_left hB hE₀).trans_eq (mul_comm _ _))

theorem raw_student_readout_deletion_expected {d N r : ℕ} (hN : 0 < N)
    {ν a θ C t u : ℝ} (hν : 0 < ν) (hθ : 0 < θ) (hu : 0 < u)
    (hSmall : (∫ x in Ioc (0:ℝ) t,x^(1/2:ℝ) ∂gammaMeasure (θ/(N:ℝ)) 1) ≤
      C*(θ/(N:ℝ))*Real.sqrt t) :
    let μ := sharedRawPrior d N r ν a θ
    let m := ∫ x,|x| ∂gaussianReal 0 1
    Integrable (rawStudentReadoutDeletion t u) μ ∧
      (∫ w,rawStudentReadoutDeletion t u w ∂μ) ≤ C*θ*m*Real.sqrt t/Real.sqrt u := by
  intro μ m
  let α := θ/(N:ℝ)
  have hN₀ : (0:ℝ) < N := Nat.cast_pos.mpr hN
  have hα : 0 < α := div_pos hθ hN₀
  let γ := gammaMeasure α 1
  let ν₀ := gaussianReal 0 1
  letI : IsProbabilityMeasure γ := isProbabilityMeasure_gammaMeasure hα (by norm_num)
  have hAbs : Integrable (fun x : ℝ => |x|) ν₀ :=
    ((memLp_id_gaussianReal' (μ := 0) (v := 1) 1 (by norm_num)).integrable (by norm_num)).abs
  have hD := gamma_deleted_root_mean hα hSmall
  have hMe : Measurable (rawStudentDeletedRootMass t) :=
    measurable_const.piecewise (measurableSet_lt measurable_const measurable_id) Real.continuous_sqrt.measurable
  let P (p : ℝ × ℝ) := rawStudentDeletedRootMass t p.1*|p.2|
  have hP : Integrable P (γ.prod ν₀) := hD.1.mul_prod hAbs
  have hPm : Measurable P := (hMe.comp measurable_fst).mul measurable_snd.abs
  have hm : 0 ≤ m := integral_nonneg (fun _ => abs_nonneg _)
  have hPE : (∫ p,P p ∂γ.prod ν₀) ≤ C*α*Real.sqrt t*m := by
    unfold P
    rw [integral_prod_mul (rawStudentDeletedRootMass t) (fun x : ℝ => |x|)]
    exact mul_le_mul_of_nonneg_right hD.2 hm
  have hMap₀ := sharedRawPrior_readout_marginal (d := d) (r := r) hN (a := a) hν hθ
  let v (j : Fin N) (w : SharedRawLatents d N r) := (w.1.2 j,w.2 j.succ)
  have hMap (j : Fin N) : MeasurePreserving (v j) μ (γ.prod ν₀) := by
    have hp := (measurePreserving_eval (fun _ : Fin N => γ) j).prod
      (measurePreserving_eval (fun _ : Fin (N+1) => ν₀) j.succ)
    exact hp.comp hMap₀
  have hI (j : Fin N) : Integrable (fun w => P (v j w)) μ :=
    (hMap j).integrable_comp_of_integrable hP
  have hE (j : Fin N) : (∫ w,P (v j w) ∂μ) ≤ C*α*Real.sqrt t*m := by
    have h := integral_map (μ := μ) (hMap j).measurable.aemeasurable (f := P) hPm.aestronglyMeasurable
    rw [(hMap j).map_eq] at h
    exact h.symm.trans_le hPE
  have hSum : Integrable (fun w => ∑ j,P (v j w)) μ := integrable_finsetSum _ (fun j _ => hI j)
  refine ⟨hSum.div_const _,?_⟩
  change (∫ w,(∑ j,P (v j w))/Real.sqrt u ∂μ) ≤ _
  rw [integral_div,integral_finsetSum _ (fun j _ => hI j)]
  apply div_le_div_of_nonneg_right _ (Real.sqrt_pos.2 hu).le
  apply (Finset.sum_le_sum (fun j _ => hE j)).trans_eq
  simp only [Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul]
  have he : (N:ℝ)*α = θ := by unfold α; field_simp
  rw [← he]
  ring

end
end NeuralGeneralization.Agnostic
