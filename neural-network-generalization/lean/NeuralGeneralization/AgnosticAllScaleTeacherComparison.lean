import NeuralGeneralization.AgnosticAllScaleCylinderStability
import NeuralGeneralization.AgnosticAllScaleCylinderMass
import NeuralGeneralization.AgnosticAllScaleNetworkCertificate

/-! The explicit, width-independent comparison cost for the operator-norm
adaptive oracle, using the actual finite Gaussian prior. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set ConcreteModel BatchTwoContinuous BatchTwoMerging
open scoped BigOperators NNReal

noncomputable section
set_option maxHeartbeats 2800000
set_option backward.isDefEq.respectTransparency false

def allScaleUniformNeighborhood {d m N r : ℕ} (φ : ℝ → ℝ) (g : Weights d m r) (ε : ℝ) :
    Set (Weights d N r) :=
  {w | ∃ q : ℚ, (q:ℝ) < ε ∧ ∀ x : RealInput d, inCube x → |output φ w x-output φ g x| ≤ q}

theorem allScaleUniformNeighborhood_measurable {d m N r : ℕ} {φ : ℝ → ℝ}
    (hφ : Continuous φ) (g : Weights d m r) (ε : ℝ) :
    MeasurableSet (allScaleUniformNeighborhood (N := N) φ g ε) := by
  have h (q : ℚ) :
      IsClosed {w : Weights d N r | ∀ x : {x : RealInput d // inCube x},
        |output φ w x.val-output φ g x.val| ≤ (q:ℝ)} := by
    rw [setOf_forall]
    exact isClosed_iInter fun x =>
      isClosed_le (((continuous_output_weights hφ x.val).sub continuous_const).abs) continuous_const
  rw [show allScaleUniformNeighborhood (N := N) φ g ε =
    ⋃ q : {q : ℚ // (q:ℝ) < ε}, {w | ∀ x : {x : RealInput d // inCube x},
      |output φ w x.val-output φ g x.val| ≤ (q.val:ℝ)} by
        ext w
        simp only [allScaleUniformNeighborhood,mem_setOf_eq,mem_iUnion,Subtype.exists]
        constructor
        · rintro ⟨q,hq,hw⟩
          exact ⟨q,hq,fun x => hw x.val x.prop⟩
        · rintro ⟨q,hq,hw⟩
          exact ⟨q,hq,fun x hx => hw ⟨x,hx⟩⟩]
  exact MeasurableSet.iUnion fun q => (h q.val).measurableSet

theorem all_scale_teacher_neighborhood_mass {d m N r : ℕ} (hd : 0 < d) (hm : 0 < m) (hmN : m ≤ N)
    {φ : ℝ → ℝ} {A : ℝ≥0} (hA : 1 ≤ (A:ℝ)) (hφ : LipschitzWith A φ) (hZero : |φ 0| ≤ (A:ℝ))
    {b ε σ : ℝ} (hb : 1 ≤ b) (hε : 0 < ε) (hσ : 0 < σ) (hScale : (N:ℝ)*σ^2 ≤ 1)
    (g : Weights d m r) (hg : boundedWeights b g) :
    let G := allScaleUniformNeighborhood (N := N) φ g ε
    let D := (d:ℝ)+2+(r:ℝ)*(m:ℝ)
    let k := Real.log (1/((3/8)*allScaleTeacherRadius d m r A b ε))
    Real.exp (-tanhTeacherEnergy d m r b/(2*σ^2)-(N:ℝ)*D*k-Real.log 2) ≤
      (smallPrior d N r σ).real G := by
  intro G D k
  have hN := hm.trans_le hmN
  let e := balancedCloneEquiv (N := N) hm
  let v := groupedWeights e g
  let η := allScaleTeacherRadius d m r A b ε
  have hs := balancedCloneSize_pos hm hmN
  have hRatio := balancedCloneSize_ratio_le_two hm hmN
  have hRead := balancedCloneSize_parent_le_two hm hmN
  have hEnergy : weightedSquaredNorm v ≤ tanhTeacherEnergy d m r b :=
    groupedWeights_energy_le e hs hRatio hRead g hg
  have hBlock := groupedWeights_square_energy e hs hRatio hRead g hg
  obtain ⟨basis,J,hJ,hRows,hSupport⟩ := exists_adapted_grouped_clone e hs φ g
  obtain ⟨hη,hη₁,hηP⟩ := allScaleTeacherRadius_bounds d m r hA (zero_le_one.trans hb) hε
  have hMass := all_scale_sharpCylinder_mass hd hN v basis J hJ hEnergy hη hη₁ hσ hScale
  apply hMass.trans
  apply measureReal_mono _ (measure_ne_top _ _)
  intro w hw
  have hγ : ε/2 < ε := by linarith only [hε]
  obtain ⟨q,hq,hqε⟩ := exists_rat_btwn hγ
  refine ⟨q,hqε,?_⟩
  intro x hx
  have hBound (ss : List (Fin r)) (i : Fin N) :
      |ss.foldl (hiddenStep φ v) (BatchTwoContinuous.firstHidden φ v x) i| ≤
        (allScaleTeacherState d m r A b)^(ss.length+1) := by
    unfold v
    rw [firstHidden_grouped,hiddenFold_grouped e hs]
    exact all_scale_teacher_hidden_bound hA hφ hZero (zero_le_one.trans hb) g hg x hx ss (groupedNeuron e i)
  have h := all_scale_sharpCylinder_output hd hm hN hA hφ hb hη.le hη₁ hσ.le hScale
    v w basis J hJ hRows hBlock.2.1 hBlock.2.2 hw x hx (hSupport x) hBound
  change |output φ w x-output φ (groupedWeights e g) x| ≤ _ at h
  rw [output_grouped e hs] at h
  exact h.trans (hηP.trans hq.le)

theorem all_scale_teacher_neighborhood_log_cost {d m N r : ℕ} (hd : 0 < d) (hm : 0 < m) (hmN : m ≤ N)
    {φ : ℝ → ℝ} {A : ℝ≥0} (hA : 1 ≤ (A:ℝ)) (hφ : LipschitzWith A φ) (hZero : |φ 0| ≤ (A:ℝ))
    {b ε σ : ℝ} (hb : 1 ≤ b) (hε : 0 < ε) (hσ : 0 < σ) (hScale : (N:ℝ)*σ^2 ≤ 1)
    (g : Weights d m r) (hg : boundedWeights b g) :
    let G := allScaleUniformNeighborhood (N := N) φ g ε
    let D := (d:ℝ)+2+(r:ℝ)*(m:ℝ)
    let k := Real.log (1/((3/8)*allScaleTeacherRadius d m r A b ε))
    let ω := (σ^2)⁻¹
    0 < (smallPrior d N r σ).real G ∧
      -Real.log ((smallPrior d N r σ).real G) ≤ ω*tanhTeacherEnergy d m r b/2+(N:ℝ)*D*k+Real.log 2 ∧
      ω*tanhTeacherEnergy d m r b/2+(N:ℝ)*D*k+Real.log 2 ≤ ω*allScaleTeacherCost d m r A b ε := by
  intro G D k ω
  have hh := all_scale_teacher_neighborhood_mass hd hm hmN hA hφ hZero hb hε hσ hScale g hg
  have hPos := (Real.exp_pos _).trans_le hh
  refine ⟨hPos,?_,?_⟩
  · have h := Real.log_le_log (Real.exp_pos _) hh
    rw [Real.log_exp] at h
    change -tanhTeacherEnergy d m r b/(2*σ^2)-(N:ℝ)*D*k-Real.log 2 ≤
      Real.log ((smallPrior d N r σ).real G) at h
    have he : ω*tanhTeacherEnergy d m r b/2 = tanhTeacherEnergy d m r b/(2*σ^2) := by
      unfold ω
      field_simp
    rw [he,neg_div] at *
    linarith only [h]
  · have hN : (N:ℝ) ≤ ω := by
      unfold ω
      rwa [inv_eq_one_div,le_div_iff₀ (sq_pos_of_pos hσ)]
    have hω : 1 ≤ ω := (by exact_mod_cast hm.trans_le hmN : (1:ℝ) ≤ N).trans hN
    have hD : 0 ≤ D := by unfold D; positivity
    obtain ⟨hη,hη₁,_⟩ := allScaleTeacherRadius_bounds d m r hA (zero_le_one.trans hb) hε
    have hk : 0 ≤ k := Real.log_nonneg (by
      apply (le_div_iff₀ (show 0 < (3/8)*allScaleTeacherRadius d m r A b ε by positivity)).mpr
      linarith only [hη₁])
    have h := mul_le_mul_of_nonneg_right hN (mul_nonneg hD hk)
    have ht := le_mul_of_one_le_left (Real.log_nonneg (by norm_num : (1:ℝ) ≤ 2)) hω
    change _ ≤ ω*(tanhTeacherEnergy d m r b/2+D*k+Real.log 2)
    nlinarith only [h,ht]

def allScaleTeacherComparisonCost (d m r n : ℕ) (A b U : ℝ) : ℝ :=
  1+2*allScaleTeacherCost d m r A b (1/(4*(n:ℝ)*(U+1)))

theorem all_scale_teacher_freeEnergy_scaled_comparison {d m r n : ℕ} (hd : 0 < d) (hm : 0 < m) (hn : 0 < n)
    {φ : ℝ → ℝ} {A : ℝ≥0} (hA : 1 ≤ (A:ℝ)) (hφ : LipschitzWith A φ) (hZero : |φ 0| ≤ (A:ℝ))
    {b U l γ : ℝ} (hγ : 0 ≤ γ) (hγ₁ : γ ≤ 1) (hb : 1 ≤ b) (hU : 0 ≤ U) (hln : (n:ℝ)⁻¹ ≤ l)
    (S : UnitRegressionSample d n) (i : AllScaleGaussianIndex) (hmN : m ≤ i.1.val)
    (g : Weights d m r) (hg : boundedWeights b g) (hAmp : ∀ x, inCube x → |output φ g x| ≤ U) :
    let μ := smallPrior d i.1.val r (allScaleSigma i)
    let L (w : Weights d i.1.val r) := empiricalRisk S.val (fun x => γ*output φ w x)
    freeEnergy μ L (2*l/allScaleOmega i) ≤
      empiricalRisk S.val (fun x => γ*output φ g x)+l*allScaleTeacherComparisonCost d m r n A b U := by
  intro μ loss
  let ε := 1/(4*(n:ℝ)*(U+1))
  let G := allScaleUniformNeighborhood (N := i.1.val) φ g ε
  let ω := allScaleOmega i
  let t := 2*l/ω
  let u := empiricalRisk S.val (fun x => γ*output φ g x)
  have hl : 0 < l := (inv_pos.mpr (Nat.cast_pos.mpr hn)).trans_le hln
  have hω : 0 < ω := zero_lt_one.trans_le (allScaleOmega_one_le i)
  have ht : 0 < t := by unfold t; positivity
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hn1 : (1:ℝ) ≤ n := by exact_mod_cast hn
  have hε : 0 < ε := by unfold ε; positivity
  have hε1 : ε ≤ 1 := by
    unfold ε
    apply (div_le_iff₀ (by positivity)).mpr
    nlinarith only [hn1,hU,mul_nonneg (sub_nonneg.mpr hn1) hU]
  have hErr : 2*(U+1)*ε+ε^2 ≤ (n:ℝ)⁻¹ := by
    have hEq : 4*(U+1)*ε = (n:ℝ)⁻¹ := by unfold ε; field_simp
    nlinarith only [hEq,mul_le_mul_of_nonneg_left hε1 hε.le,mul_nonneg hU hε.le]
  have hG := allScaleUniformNeighborhood_measurable (N := i.1.val) hφ.continuous g ε
  have hLoss : Measurable loss := (Finset.measurable_sum _ (fun j _ =>
    ((((continuous_output_weights hφ.continuous (S.val j).1).measurable.const_mul γ).sub_const (S.val j).2).pow_const 2))).div_const _
  have hL0 (w : Weights d i.1.val r) : 0 ≤ loss w :=
    div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) (Nat.cast_nonneg n)
  obtain ⟨hMass,hCost,hUpper⟩ := all_scale_teacher_neighborhood_log_cost hd hm hmN hA hφ hZero hb hε
    (allScaleSigma_pos i) (allScaleSigma_width_budget i) g hg
  have hRisk (w : Weights d i.1.val r) (hw : w ∈ G) : loss w ≤ u+(n:ℝ)⁻¹ := by
    obtain ⟨q,hq,hApprox⟩ := hw
    let M := 2*(U+1)*ε+ε^2
    have hPoint (j : Fin n) : (γ*output φ w (S.val j).1-(S.val j).2)^2 ≤
        (γ*output φ g (S.val j).1-(S.val j).2)^2+M := by
      let a := γ*output φ g (S.val j).1-(S.val j).2
      let z := γ*(output φ w (S.val j).1-output φ g (S.val j).1)
      have hg' : |γ*output φ g (S.val j).1| ≤ U := by
        rw [abs_mul,abs_of_nonneg hγ]
        exact (mul_le_of_le_one_left (abs_nonneg _) hγ₁).trans (hAmp _ (S.prop.2 j))
      have ha : |a| ≤ U+1 := (abs_sub _ _).trans (add_le_add hg' (S.prop.1 j))
      have hz : |z| ≤ ε := by
        unfold z
        rw [abs_mul,abs_of_nonneg hγ]
        exact (mul_le_of_le_one_left (abs_nonneg _) hγ₁).trans ((hApprox _ (S.prop.2 j)).trans hq.le)
      have hz2 := pow_le_pow_left₀ (abs_nonneg z) hz 2
      rw [sq_abs] at hz2
      have haz' : a*z ≤ (U+1)*ε := (le_abs_self _).trans (by
        rw [abs_mul]
        exact mul_le_mul ha hz (abs_nonneg _) (by positivity))
      have hEq : γ*output φ w (S.val j).1-(S.val j).2 = a+z := by unfold a z; ring
      rw [hEq]
      unfold M
      nlinarith only [haz',hz2]
    have hSum := Finset.sum_le_sum (s := Finset.univ) (fun j _ => hPoint j)
    rw [Finset.sum_add_distrib,Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul] at hSum
    change (∑ j, (γ*output φ w (S.val j).1-(S.val j).2)^2)/n ≤
      (∑ j, (γ*output φ g (S.val j).1-(S.val j).2)^2)/n+(n:ℝ)⁻¹
    refine (div_le_div_of_nonneg_right hSum hnR.le).trans ?_
    rw [add_div,mul_comm (n:ℝ) M,mul_div_cancel_right₀ _ hnR.ne']
    exact add_le_add (le_refl _) hErr
  have hF := freeEnergy_le_neighborhood μ loss hLoss hL0 ht G hG hMass hRisk
  have hLogCost : -Real.log (μ.real G) ≤ ω*allScaleTeacherCost d m r A b ε := hCost.trans hUpper
  have hBound := mul_le_mul_of_nonneg_left hLogCost ht.le
  have heq : t*(ω*allScaleTeacherCost d m r A b ε) = 2*l*allScaleTeacherCost d m r A b ε := by
    unfold t
    field_simp
  rw [heq] at hBound
  change freeEnergy μ loss t ≤ u+l*(1+2*allScaleTeacherCost d m r A b ε)
  nlinarith only [hF,hBound,hln]

theorem all_scale_teacher_freeEnergy_comparison {d m r n : ℕ} (hd : 0 < d) (hm : 0 < m) (hn : 0 < n)
    {φ : ℝ → ℝ} {A : ℝ≥0} (hA : 1 ≤ (A:ℝ)) (hφ : LipschitzWith A φ) (hZero : |φ 0| ≤ (A:ℝ))
    {b U l : ℝ} (hb : 1 ≤ b) (hU : 0 ≤ U) (hln : (n:ℝ)⁻¹ ≤ l)
    (S : UnitRegressionSample d n) (i : AllScaleGaussianIndex) (hmN : m ≤ i.1.val)
    (g : Weights d m r) (hg : boundedWeights b g) (hAmp : ∀ x, inCube x → |output φ g x| ≤ U) :
    allScalePhysicalFreeEnergy (r := r) φ i S.val l ≤
      empiricalRisk S.val (output φ g)+l*allScaleTeacherComparisonCost d m r n A b U := by
  have h := all_scale_teacher_freeEnergy_scaled_comparison hd hm hn hA hφ hZero
    (γ := 1) zero_le_one le_rfl hb hU hln S i hmN g hg hAmp
  change freeEnergy (smallPrior d i.1.val r (allScaleSigma i))
    (fun w => empiricalRisk S.val (output φ w)) (2*l/allScaleOmega i) ≤ _
  simpa only [one_mul] using h

end
end NeuralGeneralization.Agnostic
