import NeuralGeneralization.AgnosticCoordinateSplit
import NeuralGeneralization.AgnosticGammaReadoutMarkers
import NeuralGeneralization.AgnosticIndependentBackground
import NeuralGeneralization.AgnosticVariationReadout
import NeuralGeneralization.GaussianSmallBall

/-! Product window masses for the selected and inactive parts of the
actual normalized Gaussian readout. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set Function GaussianTail
open scoped BigOperators ENNReal NNReal

noncomputable section
set_option maxHeartbeats 3800000
set_option backward.isDefEq.respectTransparency false

def standardNormalMarker : ℝ := 2*(Real.sqrt (2*Real.pi))⁻¹*Real.exp (-1)

theorem standardNormalMarker_pos : 0 < standardNormalMarker := by unfold standardNormalMarker; positivity

theorem standardNormal_marker_mass (b ε : ℝ) (hε : ε ∈ Ioc (0:ℝ) 1) :
    standardNormalMarker*ε*Real.exp (-(b^2)) ≤ (gaussianReal 0 1).real (Icc (b-ε) (b+ε)) := by
  have h := gaussian_interval_mass_lower b ε hε.1.le 1 (by norm_num)
  simp only [NNReal.coe_one,mul_one] at h
  apply le_trans _ h
  have hB : (|b|+ε)^2/2 ≤ b^2+1 := by
    have hE : ε^2 ≤ 1 := pow_le_one₀ hε.1.le hε.2
    nlinarith only [sq_nonneg (|b|-ε),sq_abs b,hE]
  have hExp : Real.exp (-(b^2+1)) ≤ Real.exp (-(|b|+ε)^2/2) :=
    Real.exp_le_exp.mpr (by linarith only [hB])
  calc
    _ = (2*ε)*(Real.sqrt (2*Real.pi))⁻¹*Real.exp (-(b^2+1)) := by
      unfold standardNormalMarker
      rw [show -(b^2+1) = -1+-(b^2) by ring,Real.exp_add]
      ring
    _ ≤ _ := mul_le_mul_of_nonneg_left hExp (by positivity [hε.1])

theorem standardNormal_box_mass {J : Type*} [Fintype J] (b : J → ℝ) (ε : ℝ) (hε : ε ∈ Ioc (0:ℝ) 1) :
    (standardNormalMarker*ε)^Fintype.card J*Real.exp (-(∑ j, (b j)^2)) ≤
      (Measure.pi fun _ : J => gaussianReal 0 1).real (Set.pi univ fun j => Icc (b j-ε) (b j+ε)) := by
  have hP := Finset.prod_le_prod
    (s := (Finset.univ : Finset J))
    (f := fun j => (standardNormalMarker*ε)*Real.exp (-((b j)^2)))
    (g := fun j => (gaussianReal 0 1).real (Icc (b j-ε) (b j+ε)))
    (fun _ _ => by positivity [hε.1,standardNormalMarker_pos])
    (fun j _ => standardNormal_marker_mass (b j) ε hε)
  rw [Finset.prod_mul_distrib,Finset.prod_const,Finset.card_univ,← Real.exp_sum,Finset.sum_neg_distrib] at hP
  unfold Measure.real
  rw [Measure.pi_pi,ENNReal.toReal_prod]
  exact hP

def readoutPairWindow {N m : ℕ} (e : Fin m ↪ Fin N) (v c : Fin m → ℝ) (K ε : ℝ) :
    Set ((Fin N → ℝ) × (Fin N → ℝ)) := by
  classical
  exact {p | ((∑ i : {i // i ∉ range e}, p.1 i.val) ≤ ε^2 ∧
      (∑ i : {i // i ∉ range e}, Real.sqrt (p.1 i.val)*|p.2 i.val|) < K*ε) ∧
    (∀ j, p.1 (e j) ∈ Icc (variationGateCenter v j-ε) (variationGateCenter v j+ε)) ∧
    (∀ j, p.2 (e j) ∈ Icc (c j-ε) (c j+ε))}

theorem readoutPairWindow_measurable {N m : ℕ} (e : Fin m ↪ Fin N) (v c : Fin m → ℝ) (K ε : ℝ) :
    MeasurableSet (readoutPairWindow e v c K ε) := by
  classical
  unfold readoutPairWindow
  have h₁ : Measurable (fun p : (Fin N → ℝ) × (Fin N → ℝ) =>
      ∑ i : {i // i ∉ range e}, p.1 i.val) := Finset.measurable_sum _ (fun _ _ => by fun_prop)
  have h₂ : Measurable (fun p : (Fin N → ℝ) × (Fin N → ℝ) =>
      ∑ i : {i // i ∉ range e}, Real.sqrt (p.1 i.val)*|p.2 i.val|) :=
    Finset.measurable_sum _ (fun _ _ => by fun_prop)
  refine ((measurableSet_le h₁ measurable_const).inter (measurableSet_lt h₂ measurable_const)).inter ?_
  let A : Set (Fin m → ℝ) := Set.pi univ (fun j => Icc (variationGateCenter v j-ε) (variationGateCenter v j+ε))
  let B : Set (Fin m → ℝ) := Set.pi univ
    (fun j => Icc (c j-ε) (c j+ε))
  let f := fun p : (Fin N → ℝ) × (Fin N → ℝ) => fun j : Fin m => p.1 (e j)
  let g := fun p : (Fin N → ℝ) × (Fin N → ℝ) => fun j : Fin m => p.2 (e j)
  have hA : MeasurableSet A := MeasurableSet.univ_pi fun _ => measurableSet_Icc
  have hB : MeasurableSet B := MeasurableSet.univ_pi fun _ => measurableSet_Icc
  have hf : Measurable f := by unfold f; exact measurable_pi_lambda _ (fun _ => by fun_prop)
  have hg : Measurable g := by unfold g; exact measurable_pi_lambda _ (fun _ => by fun_prop)
  convert (hA.preimage hf).inter (hB.preimage hg) using 1
  ext p
  simp only [mem_inter_iff,mem_preimage,A,B,Set.mem_pi,mem_univ,true_implies,f,g]
  rfl

def variationReadoutPairEvent {N m : ℕ} (e : Fin m ↪ Fin N) (v : Fin m → ℝ) (K ε : ℝ) :
    Set ((Fin N → ℝ) × (Fin N → ℝ)) :=
  readoutPairWindow e v (variationGaussianCenter v) K ε

theorem variationReadoutPairEvent_measurable {N m : ℕ} (e : Fin m ↪ Fin N) (v : Fin m → ℝ)
    (K ε : ℝ) : MeasurableSet (variationReadoutPairEvent e v K ε) :=
  readoutPairWindow_measurable e v (variationGaussianCenter v) K ε

theorem complement_placement_card {N m : ℕ} (e : Fin m ↪ Fin N) :
    Fintype.card {i : Fin N // i ∉ range e} = N-m := by
  classical
  let S := Finset.univ.map e
  have hs : ∀ i, i ∈ S ↔ i ∈ range e := by intro i; simp [S,Finset.mem_map,mem_range]
  let iso : {i : Fin N // i ∉ range e} ≃ {i : Fin N // i ∈ Sᶜ} :=
    { toFun := fun i => ⟨i.val,Finset.mem_compl.mpr (fun h => i.prop ((hs _).mp h))⟩
      invFun := fun i => ⟨i.val,fun h => (Finset.mem_compl.mp i.prop) ((hs _).mpr h)⟩
      left_inv := fun _ => rfl
      right_inv := fun _ => rfl }
  rw [Fintype.card_congr iso,Fintype.card_coe,Finset.card_compl,Fintype.card_fin]
  simp [S]

theorem readout_pair_window_mass {θ : ℝ} (hθ : 0 < θ) (hθ₁ : θ ≤ 1) :
    ∃ K c k : ℝ, 0 < K ∧ 0 < c ∧ 0 < k ∧ ∀ {N m : ℕ}, 0 < m →
      ∀ (e : Fin m ↪ Fin N) (v g : Fin m → ℝ) (ε : ℝ), 0 < ε → ε ≤ 1/(4*(m:ℝ)) →
      let μ := (Measure.pi fun _ : Fin N => gammaMeasure (θ/(N:ℝ)) 1).prod
        (Measure.pi fun _ : Fin N => gaussianReal 0 1)
      ((3/4:ℝ)*(c/(m+1:ℝ)*(ε^2/2)^θ))*(k*ε/(N:ℝ))^m*
          ((standardNormalMarker*ε)^m*Real.exp (-(∑ i,(g i)^2))) ≤
        μ.real (readoutPairWindow e v g K ε) := by
  obtain ⟨K,c,hK,hc,hInactive⟩ := gamma_gaussian_inactive_mass hθ hθ₁
  obtain ⟨k,hk,hMarker⟩ := gamma_readout_marker_near_center hθ hθ₁
  refine ⟨K,c,k,hK,hc,hk,?_⟩
  intro N m hm e v g ε hε hεm μ
  classical
  have hmN : m ≤ N := by simpa only [Fintype.card_fin] using Fintype.card_le_of_injective e e.injective
  have hN : 0 < N := hm.trans_le hmN
  let I := {i : Fin N // i ∉ range e}
  let γ := gammaMeasure (θ/(N:ℝ)) 1
  let G := gaussianReal 0 1
  let R := {p : (I → ℝ) × (I → ℝ) | (∑ i, p.1 i) ≤ ε^2 ∧
    (∑ i, Real.sqrt (p.1 i)*|p.2 i|) < K*ε}
  let A : Set (Fin m → ℝ) := Set.pi univ (fun j => Icc (variationGateCenter v j-ε) (variationGateCenter v j+ε))
  let B : Set (Fin m → ℝ) := Set.pi univ
    (fun j => Icc (g j-ε) (g j+ε))
  letI : IsProbabilityMeasure γ := isProbabilityMeasure_gammaMeasure (div_pos hθ (Nat.cast_pos.mpr hN)) (by norm_num)
  have hA : MeasurableSet A := MeasurableSet.univ_pi (fun _ => measurableSet_Icc)
  have hB : MeasurableSet B := MeasurableSet.univ_pi (fun _ => measurableSet_Icc)
  have hR : MeasurableSet R := by
    have h₁ : Measurable (fun p : (I → ℝ) × (I → ℝ) => ∑ i, p.1 i) :=
      Finset.measurable_sum _ (fun _ _ => by fun_prop)
    have h₂ : Measurable (fun p : (I → ℝ) × (I → ℝ) => ∑ i, Real.sqrt (p.1 i)*|p.2 i|) :=
      Finset.measurable_sum _ (fun _ _ => by fun_prop)
    exact (measurableSet_le h₁ measurable_const).inter (measurableSet_lt h₂ measurable_const)
  have hMass := independent_coordinate_cylinders_real γ G e A B hA hB R hR
  have he : readoutPairWindow e v g K ε =
      {z : (Fin N → ℝ) × (Fin N → ℝ) |
        ((fun i => z.1 i.val), (fun i => z.2 i.val)) ∈ R ∧ (z.1 ∘ e) ∈ A ∧ (z.2 ∘ e) ∈ B} := by
    ext z
    unfold readoutPairWindow A B
    simp only [mem_setOf_eq,Set.mem_pi,mem_univ,true_implies,Function.comp_apply,R]
    rfl
  rw [he,hMass]
  have hε₁ : ε ≤ 1 := hεm.trans ((div_le_one (by positivity : 0 < 4*(m:ℝ))).mpr (by
    have hmR : (1:ℝ) ≤ m := by exact_mod_cast hm
    linarith only [hmR]))
  have hεI : ε ∈ Ioc (0:ℝ) 1 := ⟨hε,hε₁⟩
  have hFirst := hInactive I N m hN hmN (complement_placement_card e) ε hεI
  have hSecond : (k*ε/(N:ℝ))^m ≤ (Measure.pi fun _ : Fin m => γ).real A := by
    unfold A Measure.real
    rw [Measure.pi_pi,ENNReal.toReal_prod]
    calc
      _ = ∏ _i : Fin m, k*ε/(N:ℝ) := by simp only [Finset.prod_const,Finset.card_univ,Fintype.card_fin]
      _ ≤ _ := Finset.prod_le_prod (fun _ _ => by positivity) (fun i _ => by
        have hCenter := variationGateCenter_lower hm v i
        have hε' : ε ≤ variationGateCenter v i/2 := by
          have he : 1/(4*(m:ℝ)) = (1/(2*(m:ℝ)))/2 := by ring
          rw [he] at hεm
          linarith only [hεm,hCenter]
        exact hMarker hN _ ⟨variationGateCenter_pos hm v i,variationGateCenter_le_one hm v i⟩ ε ⟨hε,hε'⟩)
  have hThird := standardNormal_box_mass g ε hεI
  rw [Fintype.card_fin] at hThird
  exact mul_le_mul (mul_le_mul hFirst hSecond (by positivity) measureReal_nonneg) hThird
    (by positivity [standardNormalMarker_pos]) (mul_nonneg measureReal_nonneg measureReal_nonneg)

theorem variation_readout_pair_mass {θ : ℝ} (hθ : 0 < θ) (hθ₁ : θ ≤ 1) :
    ∃ K c k : ℝ, 0 < K ∧ 0 < c ∧ 0 < k ∧ ∀ {N m : ℕ}, 0 < m →
      ∀ (e : Fin m ↪ Fin N) (v : Fin m → ℝ) (ε : ℝ), 0 < ε → ε ≤ 1/(4*(m:ℝ)) →
      let μ := (Measure.pi fun _ : Fin N => gammaMeasure (θ/(N:ℝ)) 1).prod
        (Measure.pi fun _ : Fin N => gaussianReal 0 1)
      ((3/4:ℝ)*(c/(m+1:ℝ)*(ε^2/2)^θ))*(k*ε/(N:ℝ))^m*
          ((standardNormalMarker*ε)^m*Real.exp (-2*(readoutVariation v)^2)) ≤
        μ.real (variationReadoutPairEvent e v K ε) := by
  obtain ⟨K,c,k,hK,hc,hk,h⟩ := readout_pair_window_mass hθ hθ₁
  refine ⟨K,c,k,hK,hc,hk,?_⟩
  intro N m hm e v ε hε hεm μ
  have hE : Real.exp (-2*(readoutVariation v)^2) ≤
      Real.exp (-(∑ i,(variationGaussianCenter v i)^2)) :=
    Real.exp_le_exp.mpr (by linarith only [variationGaussianCenter_energy hm v])
  have hF : 0 ≤ ((3/4:ℝ)*(c/(m+1:ℝ)*(ε^2/2)^θ))*(k*ε/(N:ℝ))^m*(standardNormalMarker*ε)^m := by
    positivity [standardNormalMarker_pos]
  rw [← mul_assoc _ ((standardNormalMarker*ε)^m)]
  apply (mul_le_mul_of_nonneg_left hE hF).trans
  rw [mul_assoc _ ((standardNormalMarker*ε)^m)]
  exact h hm e v (variationGaussianCenter v) ε hε hεm

end
end NeuralGeneralization.Agnostic
