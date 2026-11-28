import NeuralGeneralization.AgnosticGaussianBoxIndicators
import NeuralGeneralization.AgnosticCountingTanhRealization
import NeuralGeneralization.AgnosticGaussianNativeLayer

/-! Literal Gaussian-width tanh architecture for the signed box
readout, with one constant wire and no internal biases. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 7100000

abbrev GaussianBoxWire (I : Type*) (d : ℕ) := Option (I × Option (Fin d × Bool))

def gaussianBoxNetworkWidth (d : ℕ) (I : Type*) [Fintype I] : ℕ :=
  Fintype.card (GaussianBoxWire I d)

theorem gaussian_box_network_width (d : ℕ) (I : Type*) [Fintype I] :
    gaussianBoxNetworkWidth d I = (Fintype.card I)*(2*d+1)+1 := by
  unfold gaussianBoxNetworkWidth
  simp only [Fintype.card_option,Fintype.card_prod,Fintype.card_fin,Fintype.card_bool]
  ring

abbrev gaussianBoxWireEquiv (d : ℕ) (I : Type*) [Fintype I] :
    GaussianBoxWire I d ≃ Fin (gaussianBoxNetworkWidth d I) := Fintype.equivFin _

private def gaussianBoxFirstRow {d : ℕ} {I : Type*} (k : ℝ) (lo hi : I → RealInput d) :
    GaussianBoxWire I d → Fin (d+1) → ℝ
  | none => Fin.cases 1 (fun _ => 0)
  | some (_,none) => fun _ => 0
  | some (i,some (j,b)) =>
    Fin.cases (if b then -k*lo i j else k*hi i j) (fun p =>
      if p = j then (if b then k else -k) else 0)

private def gaussianBoxLayerRow {d : ℕ} {I : Type*} [DecidableEq I] (g : ℝ) (s : ℕ) :
    GaussianBoxWire I d → GaussianBoxWire I d → ℝ
  | none,none => 1/CountingCircuit.constantValue
  | some (_,none),none => if s = 0 then -g*(2*(d:ℝ)-1)/CountingCircuit.constantValue else 0
  | some (i,none),some (j,some _) => if s = 0 ∧ i = j then g else 0
  | some (i,none),some (j,none) => if s ≠ 0 ∧ i = j then g else 0
  | _,_ => 0

private def gaussianBoxOutputRow {d : ℕ} {I : Type*} [Fintype I] (v : I → ℝ) :
    GaussianBoxWire I d → ℝ
  | none => (∑ i,v i)/(2*CountingCircuit.constantValue)
  | some (i,none) => v i/2
  | some (_,some _) => 0

def gaussianBoxNetworkWeights {d r : ℕ} {I : Type*} [Fintype I] [DecidableEq I] (k g : ℝ)
    (lo hi : I → RealInput d) (v : I → ℝ) : Weights d (gaussianBoxNetworkWidth d I) r
  | .inl (i,j) => gaussianBoxFirstRow k lo hi ((gaussianBoxWireEquiv d I).symm i) j
  | .inr (.inl (s,i,j)) => gaussianBoxLayerRow g s
      ((gaussianBoxWireEquiv d I).symm i) ((gaussianBoxWireEquiv d I).symm j)
  | .inr (.inr i) => gaussianBoxOutputRow v ((gaussianBoxWireEquiv d I).symm i)

private def gaussianBoxStage {d : ℕ} {I : Type*} (k g : ℝ) (lo hi : I → RealInput d) (x : RealInput d) :
    ℕ → GaussianBoxWire I d → ℝ
  | _,none => CountingCircuit.constantValue
  | 0,some (_,none) => 0
  | 0,some (i,some j) => Real.tanh (k*gaussianBoxMargin (lo i) (hi i) x j)
  | s+1,some (i,none) =>
    gaussianBoxSignedCopy g (Real.tanh (g*gaussianBoxScore k (lo i) (hi i) x)) s
  | _+1,some (_,some _) => 0

private theorem gaussian_box_first_row {d : ℕ} {I : Type*} (k g : ℝ) (lo hi : I → RealInput d)
    (x : RealInput d) (i : GaussianBoxWire I d) :
    Real.tanh (∑ j,gaussianBoxFirstRow k lo hi i j*augmentedInput x j) =
      gaussianBoxStage k g lo hi x 0 i := by
  rcases i with _ | ⟨i,_ | ⟨j,b⟩⟩
  · rw [Fin.sum_univ_succ]
    simp [gaussianBoxFirstRow,gaussianBoxStage,augmentedInput,CountingCircuit.constantValue]
  · simp [gaussianBoxFirstRow,gaussianBoxStage]
  · rw [Fin.sum_univ_succ]
    cases b <;> simp [gaussianBoxFirstRow,gaussianBoxStage,gaussianBoxMargin,augmentedInput,
      ite_mul,Finset.sum_ite_eq'] <;> congr 1 <;> ring

private theorem gaussian_box_layer_row {d : ℕ} {I : Type*} [Fintype I] [DecidableEq I]
    (k g : ℝ) (lo hi : I → RealInput d) (x : RealInput d) (s : ℕ) (i : GaussianBoxWire I d) :
    Real.tanh (∑ j,gaussianBoxLayerRow g s i j*gaussianBoxStage k g lo hi x s j) =
      gaussianBoxStage k g lo hi x (s+1) i := by
  let c := CountingCircuit.constantValue
  have hc : c ≠ 0 := (by linarith only [counting_tanh_constant_atLeast_half] : 0 < c).ne'
  rw [Fintype.sum_option]
  rcases i with _ | ⟨i,_ | j⟩
  · have hC : 1/CountingCircuit.constantValue*CountingCircuit.constantValue = 1 := div_mul_cancel₀ _ hc
    simp only [gaussianBoxLayerRow,gaussianBoxStage,zero_mul,Finset.sum_const_zero,add_zero,hC]
    rfl
  · rw [Fintype.sum_prod_type]
    cases s with
    | zero =>
      have hSum :
          (∑ a : I,∑ j : Option (Fin d × Bool),
            gaussianBoxLayerRow g 0 (some (i,none)) (some (a,j))*gaussianBoxStage k g lo hi x 0 (some (a,j))) =
            ∑ j : Fin d × Bool,g*Real.tanh (k*gaussianBoxMargin (lo i) (hi i) x j) := by
        simp only [Fintype.sum_option,gaussianBoxLayerRow,gaussianBoxStage,ne_eq,not_true_eq_false,
          false_and,if_false,true_and,zero_mul,zero_add,ite_mul]
        rw [Finset.sum_comm]
        simp
      rw [hSum,← Finset.mul_sum]
      have hC : -g*(2*(d:ℝ)-1)/CountingCircuit.constantValue*CountingCircuit.constantValue =
          -g*(2*(d:ℝ)-1) := div_mul_cancel₀ _ hc
      simp only [gaussianBoxLayerRow,gaussianBoxStage,if_true,gaussianBoxSignedCopy,gaussianBoxScore,hC]
      congr 1
      ring
    | succ s =>
      simp only [Fintype.sum_option,gaussianBoxLayerRow,gaussianBoxStage,ne_eq,Nat.succ_ne_zero,
        not_false_eq_true,true_and,false_and,if_false,zero_mul,Finset.sum_const_zero,add_zero,
        zero_add,ite_mul,gaussianBoxSignedCopy]
      simp
  · simp [gaussianBoxLayerRow,gaussianBoxStage]

theorem gaussian_box_network_output {d r : ℕ} (hr : 0 < r) {I : Type*} [Fintype I] [DecidableEq I]
    (k g : ℝ) (lo hi : I → RealInput d) (v : I → ℝ) (x : RealInput d) :
    output Real.tanh (gaussianBoxNetworkWeights (r := r) k g lo hi v) x =
      gaussianBoxReadout k g (r-1) lo hi v x := by
  let e := gaussianBoxWireEquiv d I
  let w := gaussianBoxNetworkWeights (r := r) k g lo hi v
  let H := gaussianNativeHiddenPrefix Real.tanh w x
  let S := gaussianBoxStage k g lo hi x
  have hStage (s : ℕ) (hs : s ≤ r) (i : GaussianBoxWire I d) : H s (e i) = S s i := by
    induction s generalizing i with
    | zero =>
      unfold H
      rw [gaussian_native_hidden_prefix_zero]
      unfold BatchTwoContinuous.firstHidden
      change Real.tanh (∑ j,gaussianBoxFirstRow k lo hi (e.symm (e i)) j*augmentedInput x j) = _
      rw [e.symm_apply_apply]
      exact gaussian_box_first_row k g lo hi x i
    | succ s ih =>
      let j : Fin r := ⟨s,by omega⟩
      change H (j.val+1) (e i) = _
      unfold H
      rw [gaussian_native_hidden_prefix_succ Real.tanh w x j]
      unfold hiddenStep
      change Real.tanh (∑ p,gaussianBoxLayerRow g s (e.symm (e i)) (e.symm p)*H s p) = _
      rw [e.symm_apply_apply]
      have hSum : (∑ p,gaussianBoxLayerRow g s i (e.symm p)*H s p) =
          ∑ p,gaussianBoxLayerRow g s i p*S s p := by
        have hEq (p : Fin (gaussianBoxNetworkWidth d I)) : H s p = S s (e.symm p) := by
          have h := ih (by omega) (e.symm p)
          rwa [e.apply_symm_apply] at h
        simp only [hEq]
        exact e.symm.sum_comp (fun p => gaussianBoxLayerRow g s i p*S s p)
      rw [hSum]
      exact gaussian_box_layer_row k g lo hi x s i
  unfold output
  change (∑ i,gaussianBoxOutputRow v (e.symm i)*BatchTwoContinuous.finalHidden Real.tanh w x i) = _
  have hS (i : Fin (gaussianBoxNetworkWidth d I)) :
      BatchTwoContinuous.finalHidden Real.tanh w x i = S r (e.symm i) := by
    rw [← gaussian_native_hidden_prefix_final]
    have h := hStage r le_rfl (e.symm i)
    rwa [e.apply_symm_apply] at h
  simp only [hS]
  rw [e.symm.sum_comp (fun i => gaussianBoxOutputRow v i*S r i)]
  rw [Fintype.sum_option,Fintype.sum_prod_type]
  have hC : CountingCircuit.constantValue ≠ 0 := by linarith only [counting_tanh_constant_atLeast_half]
  have hEq : (∑ i,v i)/(2*CountingCircuit.constantValue)*CountingCircuit.constantValue =
      (∑ i,v i)/2 := by field_simp [hC]
  have hr' : r-1+1 = r := by omega
  have hNone : S r none = CountingCircuit.constantValue := by cases r <;> rfl
  have hSome (i : I) : S r (some (i,none)) =
      gaussianBoxSignedCopy g (Real.tanh (g*gaussianBoxScore k (lo i) (hi i) x)) (r-1) := by
    rw [← hr'] at ⊢
    have h : r-1+1-1 = r-1 := by omega
    rw [h]
    rfl
  simp only [Fintype.sum_option,gaussianBoxOutputRow,hNone,hSome,
    zero_mul,Finset.sum_const_zero,add_zero,hEq]
  unfold gaussianBoxReadout gaussianBoxIndicator
  rw [Finset.sum_div,← Finset.sum_add_distrib]
  apply Finset.sum_congr rfl
  intro i _
  ring

def gaussianBoxCoefficientCap (d : ℕ) (I : Type*) [Fintype I] (k g : ℝ) : ℝ :=
  2+2*k+4*((d:ℝ)+1)*g+(Fintype.card I:ℝ)

theorem gaussian_box_network_cap {d r : ℕ} {I : Type*} [Fintype I] [DecidableEq I]
    {k g : ℝ} (hk : 0 ≤ k) (hg : 0 ≤ g) (lo hi : I → RealInput d)
    (hlo : ∀ i j, |lo i j| ≤ 2) (hhi : ∀ i j, |hi i j| ≤ 2)
    (v : I → ℝ) (hv : ∀ i, |v i| ≤ 1) :
    boundedWeights (gaussianBoxCoefficientCap d I k g) (gaussianBoxNetworkWeights (r := r) k g lo hi v) := by
  let C := gaussianBoxCoefficientCap d I k g
  have hc : 0 < CountingCircuit.constantValue := by linarith only [counting_tanh_constant_atLeast_half]
  have hcInv : CountingCircuit.constantValue⁻¹ ≤ 2 := by
    rw [inv_eq_one_div]
    apply (div_le_iff₀ hc).2
    linarith only [counting_tanh_constant_atLeast_half]
  have hD : 0 ≤ (d:ℝ) := Nat.cast_nonneg _
  have hK : 0 ≤ 4*((d:ℝ)+1)*g := by positivity
  have hCard : 0 ≤ (Fintype.card I:ℝ) := Nat.cast_nonneg _
  have hCb : max 2 (max (2*k) (max (4*((d:ℝ)+1)*g) (Fintype.card I:ℝ))) ≤ C := by
    unfold C gaussianBoxCoefficientCap
    exact max_le (by linarith only [hk,hK,hCard])
      (max_le (by linarith only [hK,hCard]) (max_le (by linarith only [hk,hCard]) (by linarith only [hk,hK])))
  have h₀ : 0 ≤ C := (by norm_num : (0:ℝ) ≤ 2).trans ((le_max_left _ _).trans hCb)
  have h₁ : (1:ℝ) ≤ C := (by norm_num : (1:ℝ) ≤ 2).trans ((le_max_left _ _).trans hCb)
  have h₂ : 2*k ≤ C := (le_max_left _ _).trans ((le_max_right _ _).trans hCb)
  have h₃ : 4*((d:ℝ)+1)*g ≤ C := (le_max_left _ _).trans ((le_max_right _ _).trans ((le_max_right _ _).trans hCb))
  have h₄ : (Fintype.card I:ℝ) ≤ C := (le_max_right _ _).trans ((le_max_right _ _).trans ((le_max_right _ _).trans hCb))
  have hG : g ≤ C := by
    apply le_trans _ h₃
    exact le_mul_of_one_le_left hg (by linarith only [hD])
  rintro (⟨i,j⟩ | (⟨s,i,j⟩ | i))
  · change |gaussianBoxFirstRow k lo hi ((gaussianBoxWireEquiv d I).symm i) j| ≤ C
    cases (gaussianBoxWireEquiv d I).symm i with
    | none => refine Fin.cases ?_ (fun _ => ?_) j <;> simp [gaussianBoxFirstRow,h₀,h₁]
    | some ij =>
      rcases ij with ⟨a,_ | ⟨p,b⟩⟩
      · simpa only [gaussianBoxFirstRow,abs_zero] using h₀
      · refine Fin.cases ?_ (fun j' => ?_) j
        · cases b <;> simp only [gaussianBoxFirstRow,Fin.cases_zero,if_false,if_true,Bool.false_eq_true,
            abs_mul,abs_neg,abs_of_nonneg hk]
          · exact (mul_le_mul_of_nonneg_left (hhi a p) hk).trans ((mul_comm k 2).le.trans h₂)
          · exact (mul_le_mul_of_nonneg_left (hlo a p) hk).trans ((mul_comm k 2).le.trans h₂)
        · simp only [gaussianBoxFirstRow,Fin.cases_succ]
          split_ifs <;> simp only [abs_neg,abs_of_nonneg hk,abs_zero]
          all_goals first | exact h₀ | exact (by linarith only [hk,h₂])
  · change |gaussianBoxLayerRow g s ((gaussianBoxWireEquiv d I).symm i)
      ((gaussianBoxWireEquiv d I).symm j)| ≤ C
    have hDC : |2*(d:ℝ)-1| ≤ 2*((d:ℝ)+1) := abs_le.mpr ⟨by linarith only [hD],by linarith only [hD]⟩
    have hOff : |-g*(2*(d:ℝ)-1)/CountingCircuit.constantValue| ≤ C := by
      rw [abs_div,abs_mul,abs_neg,abs_of_nonneg hg,abs_of_pos hc,div_eq_mul_inv]
      have h := mul_le_mul (mul_le_mul_of_nonneg_left hDC hg) hcInv (inv_nonneg.mpr hc.le) (by positivity)
      exact h.trans ((by ring : g*(2*((d:ℝ)+1))*2 = 4*((d:ℝ)+1)*g).le.trans h₃)
    rcases (gaussianBoxWireEquiv d I).symm i with _ | ⟨a,_ | a⟩ <;>
      rcases (gaussianBoxWireEquiv d I).symm j with _ | ⟨b,_ | b⟩ <;>
      simp only [gaussianBoxLayerRow]
    all_goals try split_ifs
    all_goals try simp only [abs_of_nonneg hg,abs_zero]
    all_goals first | exact h₀ | exact hG | exact hOff | exact
      (by simpa only [one_div,abs_of_nonneg (inv_nonneg.mpr hc.le)] using
        hcInv.trans ((le_max_left _ _).trans hCb))
  · change |gaussianBoxOutputRow v ((gaussianBoxWireEquiv d I).symm i)| ≤ C
    rcases (gaussianBoxWireEquiv d I).symm i with _ | ⟨a,_ | a⟩
    · unfold gaussianBoxOutputRow
      rw [abs_div,abs_of_nonneg (by positivity : 0 ≤ 2*CountingCircuit.constantValue)]
      have hS := (Finset.abs_sum_le_sum_abs v Finset.univ).trans
        (Finset.sum_le_sum (s := Finset.univ) (fun i _ => hv i))
      simp only [Finset.sum_const,Finset.card_univ,nsmul_eq_mul,mul_one] at hS
      apply (div_le_iff₀ (by positivity : 0 < 2*CountingCircuit.constantValue)).2
      exact hS.trans (h₄.trans (le_mul_of_one_le_right h₀
        (by linarith only [counting_tanh_constant_atLeast_half])))
    · simp only [gaussianBoxOutputRow,abs_div,abs_of_nonneg (by norm_num : 0 ≤ (2:ℝ))]
      exact (div_le_div_of_nonneg_right (hv a) (by norm_num)).trans ((by norm_num : (1:ℝ)/2 ≤ 1).trans h₁)
    · simpa only [gaussianBoxOutputRow,abs_zero] using h₀

end
end NeuralGeneralization.Agnostic
