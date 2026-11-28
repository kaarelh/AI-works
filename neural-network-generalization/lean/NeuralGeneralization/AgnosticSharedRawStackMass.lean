import NeuralGeneralization.AgnosticStackPlacementUnion

/-! The native latent prior assigns a positive width-independent mass
to stable hidden and readout windows for any finite selected stack. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Function Set
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 5400000
set_option backward.isDefEq.respectTransparency false

structure SharedRawWindowConstants where
  initialStudent : ℝ
  hiddenStudent : ℝ
  hiddenMarker : ℝ
  hiddenInactive : ℝ
  hiddenBackground : ℝ
  readoutMarker : ℝ
  readoutInactive : ℝ
  readoutBackground : ℝ
  initialStudent_pos : 0 < initialStudent
  hiddenStudent_pos : 0 < hiddenStudent
  hiddenMarker_pos : 0 < hiddenMarker
  hiddenInactive_pos : 0 < hiddenInactive
  hiddenBackground_pos : 0 < hiddenBackground
  readoutMarker_pos : 0 < readoutMarker
  readoutInactive_pos : 0 < readoutInactive
  readoutBackground_pos : 0 < readoutBackground

def sharedRawMarkerNumerator {r : ℕ} (C : SharedRawWindowConstants) (ε : Fin (r+1) → ℝ) (εread : ℝ) :
    Fin (r+1) → ℝ :=
  Fin.lastCases (C.readoutMarker*εread) (fun s => C.hiddenMarker*ε s.succ)

def sharedRawOtherWindowMassAtEnergy {d r : ℕ} (C : SharedRawWindowConstants) (ν θ : ℝ)
    (T : SharedRawMarkerTeacher d r) (B ε : Fin (r+1) → ℝ) (εread E : ℝ) : ℝ :=
  (C.initialStudent*ε 0*(1+B 0)^(-(ν+1)))^(T.width 0*(d+1)) *
    (∏ s : Fin r,
      ((3/4:ℝ)*(C.hiddenInactive/(T.width s.castSucc+1:ℝ)*(ε s.succ/2)^θ) *
      (C.hiddenStudent*ε s.succ*(1+B s.succ)^(-(ν+1)))^(T.width s.succ*(T.width s.castSucc+1)))) *
    ((3/4:ℝ)*(C.readoutInactive/(T.width (Fin.last r)+1:ℝ)*(εread^2/2)^θ) *
      (standardNormalMarker*εread)^(T.width (Fin.last r)+1) *
      Real.exp (-E))

def sharedRawBalancedWindowMassAtEnergy {d r : ℕ} (C : SharedRawWindowConstants) (ν θ : ℝ)
    (T : SharedRawMarkerTeacher d r) (B ε : Fin (r+1) → ℝ) (εread E : ℝ) : ℝ :=
  (∏ j, (sharedRawMarkerNumerator C ε εread j/(2*(T.width j:ℝ)))^(T.width j)) *
    sharedRawOtherWindowMassAtEnergy C ν θ T B ε εread E

def sharedRawOtherWindowMass {d r : ℕ} (C : SharedRawWindowConstants) (ν θ : ℝ)
    (T : SharedRawMarkerTeacher d r) (B ε : Fin (r+1) → ℝ) (εread : ℝ) : ℝ :=
  sharedRawOtherWindowMassAtEnergy C ν θ T B ε εread (2*(readoutVariation T.readout)^2+T.readoutBias^2)

def sharedRawBalancedWindowMass {d r : ℕ} (C : SharedRawWindowConstants) (ν θ : ℝ)
    (T : SharedRawMarkerTeacher d r) (B ε : Fin (r+1) → ℝ) (εread : ℝ) : ℝ :=
  sharedRawBalancedWindowMassAtEnergy C ν θ T B ε εread (2*(readoutVariation T.readout)^2+T.readoutBias^2)

theorem shared_raw_stack_readout_window_mass {ν a θ : ℝ} (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) :
    ∃ C : SharedRawWindowConstants, ∀ {d N r : ℕ} (T : SharedRawMarkerTeacher d r)
      (hm : ∀ j, 0 < T.width j), (∀ j, T.width j ≤ N) →
      ∀ (g : Fin (T.width (Fin.last r)) → ℝ) (b E : ℝ), (∑ i,(g i)^2)+b^2 ≤ E →
      ∀ (B ε : Fin (r+1) → ℝ), (∀ j, 0 ≤ B j) →
      (∀ p, |T.first p| ≤ B 0) →
      (∀ s j, |T.bias s j| ≤ B s.succ) → (∀ s p, |T.hidden s p| ≤ B s.succ) →
      (∀ j, ε j ∈ Ioc (0:ℝ) (1/4)) →
      ∀ εread ∈ Ioc (0:ℝ) (1/(4*(T.width (Fin.last r):ℝ))),
        let L := sharedRawBalancedWindowMassAtEnergy C ν θ T B ε εread E
        0 < L ∧ L ≤ (sharedRawPrior d N r ν a θ).real
          (sharedRawBalancedStackReadoutWindows T hm g b C.hiddenBackground C.readoutBackground ε εread) := by
  have hν₀ : 0 < ν := zero_lt_one.trans hν
  obtain ⟨c₀,hc₀,hInitial⟩ := initial_hidden_window_mass hν₀ ha
  obtain ⟨K,c,k,s,hK,hc,hk,hs,hHidden⟩ := internal_hidden_window_mass hν ha hθ
  obtain ⟨Kread,cread,kread,hKr,hcr,hkr,hReadout⟩ := biased_readout_window_mass hθ hθ₁
  let C := SharedRawWindowConstants.mk c₀ s k c K kread cread Kread hc₀ hs hk hc hK hkr hcr hKr
  refine ⟨C,?_⟩
  intro d N r T hm hmN g b E hE B ε hB hCap₀ hCapb hCapx hε er her L
  have hN : 0 < N := (hm 0).trans_le (hmN 0)
  let μ := sharedRawPrior d N r ν a θ
  letI : IsProbabilityMeasure μ := sharedRawPrior_probability hN hν₀ hθ
  let u := sharedRawMarkerNumerator C ε er
  let D := sharedRawOtherWindowMassAtEnergy C ν θ T B ε er E
  have hu (j : Fin (r+1)) : 0 < u j := by
    refine Fin.lastCases ?_ (fun i => ?_) j
    · unfold u sharedRawMarkerNumerator
      rw [Fin.lastCases_last]
      exact mul_pos hkr her.1
    · unfold u sharedRawMarkerNumerator
      rw [Fin.lastCases_castSucc]
      exact mul_pos hk (hε _).1
  have hε₀ (j : Fin (r+1)) : 0 < ε j := (hε j).1
  have hBase (j : Fin (r+1)) : 0 < 1+B j := by linarith only [hB j]
  have hD : 0 < D := by
    unfold D sharedRawOtherWindowMassAtEnergy
    have hProd : 0 < ∏ j : Fin r,
        ((3/4:ℝ)*(C.hiddenInactive/(T.width j.castSucc+1:ℝ)*(ε j.succ/2)^θ) *
        (C.hiddenStudent*ε j.succ*(1+B j.succ)^(-(ν+1)))^(T.width j.succ*(T.width j.castSucc+1))) := by
      refine Finset.prod_pos fun j _ => ?_
      have h := hBase j.succ
      have hεt := hε₀ j.succ
      positivity [C.hiddenStudent_pos,C.hiddenInactive_pos]
    apply mul_pos (mul_pos (pow_pos (mul_pos (mul_pos C.initialStudent_pos (hε₀ 0)) (Real.rpow_pos_of_pos (hBase 0) _)) _) hProd)
    positivity [C.readoutInactive_pos,standardNormalMarker_pos,her.1]
  refine ⟨mul_pos (Finset.prod_pos (fun j _ => pow_pos (by positivity [hu j,hm j]) _)) hD,?_⟩
  apply varying_balanced_placement_union_mass μ hN T.width hm hmN
    (fun z => sharedRawStackReadoutWindows T (sharedRawPlacementEmbedding T hm z) g b K Kread ε er)
    (fun _ => sharedRawStackReadoutWindows_measurable _ _ _ _ _ _ _ _)
    (sharedRaw_stack_readout_windows_disjoint T hm g b K Kread ε (fun j => (hε j).2) her.1 her.2)
    u (fun j => (hu j).le) hD.le
  intro z
  let e := sharedRawPlacementEmbedding T hm z
  have hP := shared_raw_windows_product hN (a := a) hν₀ hθ
    (initialHiddenWindow (e 0) T.first (ε 0))
    (fun j => internalHiddenWindow (e j.castSucc) (e j.succ) (T.bias j) (T.hidden j) K (ε j.succ))
    (biasedReadoutWindow (e (Fin.last r)) T.readout g b Kread er)
    (coordinateMarkerBox_measurable _ _ _) (fun _ => internalHiddenWindow_measurable _ _ _ _ _ _)
    (biasedReadoutWindow_measurable _ _ _ _ _ _)
  change μ.real (sharedRawStackReadoutWindows T e g b K Kread ε er) = _ at hP
  change _ ≤ μ.real (sharedRawStackReadoutWindows T e g b K Kread ε er)
  rw [hP]
  let L₀ := (c₀*ε 0*(1+B 0)^(-(ν+1)))^(T.width 0*(d+1))
  let L₁ (j : Fin r) := (k*ε j.succ/(N:ℝ))^(T.width j.castSucc) *
    ((3/4:ℝ)*(c/(T.width j.castSucc+1:ℝ)*(ε j.succ/2)^θ) *
    (s*ε j.succ*(1+B j.succ)^(-(ν+1)))^(T.width j.succ*(T.width j.castSucc+1)))
  let L₂ := (kread*er/(N:ℝ))^(T.width (Fin.last r)) *
    ((3/4:ℝ)*(cread/(T.width (Fin.last r)+1:ℝ)*(er^2/2)^θ) *
      (standardNormalMarker*er)^(T.width (Fin.last r)+1) *
      Real.exp (-E))
  have hLo := hInitial (e 0) T.first (hB _) hCap₀ (ε 0) ⟨(hε₀ _),(hε _).2.trans (by norm_num)⟩
  have hHi (j : Fin r) := hHidden hN (hm j.succ) (e j.castSucc) (e j.succ) (T.bias j) (T.hidden j)
    (hB _) (hCapb j) (hCapx j) (ε j.succ) ⟨hε₀ _,(hε _).2.trans (by norm_num)⟩
  have hRand := hReadout (hm (Fin.last r)) (e (Fin.last r)) T.readout g b er her.1 her.2
  have hRd : L₂ ≤ (sharedReadoutPrior N θ).real (biasedReadoutWindow (e (Fin.last r)) T.readout g b Kread er) := by
    apply le_trans _ hRand
    unfold L₂
    apply mul_le_mul_of_nonneg_left _ (by positivity [hk,her.1])
    apply mul_le_mul_of_nonneg_left _ (by positivity [her.1,standardNormalMarker_pos])
    exact Real.exp_le_exp.mpr (neg_le_neg hE)
  have hL₁ (j : Fin r) : 0 ≤ L₁ j := by
    unfold L₁
    have h := hBase j.succ
    have hεt := hε₀ j.succ
    positivity
  have hL₂ : 0 ≤ L₂ := by unfold L₂; positivity [her.1,standardNormalMarker_pos]
  change L₀ ≤ _ at hLo
  change L₂ ≤ _ at hRd
  have hAll := mul_le_mul (mul_le_mul hLo
    (Finset.prod_le_prod (s := Finset.univ) (f := L₁) (fun j _ => hL₁ j) (fun j _ => hHi j))
    (Finset.prod_nonneg (s := Finset.univ) (fun j _ => hL₁ j)) measureReal_nonneg) hRd
    hL₂ (mul_nonneg measureReal_nonneg (Finset.prod_nonneg (s := Finset.univ) fun _ _ => measureReal_nonneg))
  apply (le_of_eq ?_).trans hAll
  unfold L₀ L₁ L₂ D sharedRawOtherWindowMassAtEnergy
  rw [Fin.prod_univ_castSucc (fun j => (u j/(N:ℝ))^(T.width j))]
  simp only [u,sharedRawMarkerNumerator,Fin.lastCases_last,Fin.lastCases_castSucc,C,Finset.prod_mul_distrib]
  ring

theorem shared_raw_stack_window_mass {ν a θ : ℝ} (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) :
    ∃ C : SharedRawWindowConstants, ∀ {d N r : ℕ} (T : SharedRawMarkerTeacher d r)
      (hm : ∀ j, 0 < T.width j), (∀ j, T.width j ≤ N) →
      ∀ (B ε : Fin (r+1) → ℝ), (∀ j, 0 ≤ B j) →
      (∀ p, |T.first p| ≤ B 0) →
      (∀ s j, |T.bias s j| ≤ B s.succ) → (∀ s p, |T.hidden s p| ≤ B s.succ) →
      (∀ j, ε j ∈ Ioc (0:ℝ) (1/4)) →
      ∀ εread ∈ Ioc (0:ℝ) (1/(4*(T.width (Fin.last r):ℝ))),
        let L := sharedRawBalancedWindowMass C ν θ T B ε εread
        0 < L ∧ L ≤ (sharedRawPrior d N r ν a θ).real
          (sharedRawBalancedStackWindows T hm C.hiddenBackground C.readoutBackground ε εread) := by
  obtain ⟨C,h⟩ := shared_raw_stack_readout_window_mass hν ha hθ hθ₁
  refine ⟨C,?_⟩
  intro d N r T hm hmN B ε hB hCap₀ hCapb hCapx hε er her L
  have hE := add_le_add_left (variationGaussianCenter_energy (hm (Fin.last r)) T.readout) (T.readoutBias^2)
  exact h T hm hmN (variationGaussianCenter T.readout) T.readoutBias _ hE B ε hB hCap₀ hCapb hCapx hε er her

end
end NeuralGeneralization.Agnostic
