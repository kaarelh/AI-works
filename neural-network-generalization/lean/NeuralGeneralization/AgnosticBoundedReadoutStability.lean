import NeuralGeneralization.AgnosticBoundedReadoutWindows
import NeuralGeneralization.AgnosticReadoutStability

/-! The normalized uniform readout is stable on its selected windows. -/

namespace NeuralGeneralization.Agnostic
open Function Set MeasureTheory ProbabilityTheory
open scoped ENNReal

noncomputable section
set_option maxHeartbeats 5600000
set_option backward.isDefEq.respectTransparency false

theorem normalized_gate_window_geometry {N m : ℕ} (hm : 0 < m) (e : Fin m ↪ Fin N)
    (g : Fin m → ℝ) (hg : (∑ j, g j) = 1) (s : Fin N → ℝ) {ε : ℝ}
    (hεm : ε ≤ 1/(4*(m:ℝ))) (hPos : ∀ i, 0 ≤ s i)
    (hG : ∀ j, |s (e j)-g j| ≤ ε)
    (hInactive : (∑ i : {i : Fin N // i ∉ range e},s i.val) ≤ ε) :
    let Z := ∑ i,s i
    (1/2:ℝ) ≤ Z ∧ |Z-1| ≤ ((m:ℝ)+1)*ε ∧
      (∀ i, normalizedGamma s i = s i/Z) := by
  classical
  intro Z
  let I := {i : Fin N // i ∉ range e}
  have hε₄ : ε ≤ 1/4 := by
    have h : (1:ℝ) ≤ m := by exact_mod_cast hm
    exact hεm.trans (div_le_div_of_nonneg_left zero_le_one (by norm_num) (by linarith only [h]))
  have hZsel : |(∑ j, s (e j))-1| ≤ (m:ℝ)*ε := by
    rw [← hg,← Finset.sum_sub_distrib]
    apply (Finset.abs_sum_le_sum_abs _ _).trans
    calc
      _ ≤ ∑ _j : Fin m, ε := Finset.sum_le_sum fun j _ => hG j
      _ = _ := by simp [nsmul_eq_mul]
  have hIn₀ : 0 ≤ ∑ i : I, s i.val := Finset.sum_nonneg fun i _ => hPos i.val
  have hZNear : |Z-1| ≤ ((m:ℝ)+1)*ε := by
    unfold Z
    rw [sum_split_embedding e]
    have he : (∑ j, s (e j))+(∑ i : I, s i.val)-1 =
        ((∑ j, s (e j))-1)+(∑ i : I, s i.val) := by ring
    rw [he]
    apply (abs_add_le _ _).trans
    rw [abs_of_nonneg hIn₀]
    linarith only [hZsel,hInactive]
  have hZ₁ : (1/2:ℝ) ≤ Z := by
    have hProd : (m:ℝ)*ε ≤ 1/4 := by
      have h := (le_div_iff₀ (show 0 < 4*(m:ℝ) by positivity)).mp hεm
      nlinarith only [h]
    have h := (abs_le.mp hZNear).1
    linarith only [h,hProd,hε₄]
  have hZ₀ : 0 < Z := lt_of_lt_of_le (by norm_num) hZ₁
  have hNormalize (i : Fin N) : normalizedGamma s i = s i/Z := by
    unfold normalizedGamma
    simp only [max_eq_right (hPos _)]
    rw [if_neg hZ₀.ne']
  exact ⟨hZ₁,hZNear,hNormalize⟩

theorem bounded_readout_window_stability {N m : ℕ} (hm : 0 < m) (e : Fin m ↪ Fin N)
    (v : Fin m → ℝ) (b ε : ℝ) (hV : ∀ j, 0 ≤ v j) (hL : (∑ j, v j) < 1)
    (hε : 0 < ε) (hεm : ε ≤ 1/(4*(m:ℝ)))
    (w : (Fin N → ℝ) × (Fin (N+1) → ℝ)) (hw : w ∈ boundedReadoutWindow e v b ε)
    (x : Fin N → ℝ) (hx : ∀ i, |x i| ≤ 1) :
    |boundedRawReadout w.1 w.2 x-(b+∑ j,v j*x (e j))| ≤ (2*(m:ℝ)+5)*ε := by
  classical
  have hmN : m ≤ N := by simpa only [Fintype.card_fin] using Fintype.card_le_of_injective e e.injective
  have hN := hm.trans_le hmN
  let g := boundedReadoutGateCenter v
  let u := boundedReadoutFactorCenter v
  let Z := ∑ i,w.1 i
  let I := {i : Fin N // i ∉ range e}
  obtain ⟨hGap,hSum,hG,hU⟩ := bounded_readout_centers hm v hV hL
  have hG₀ (j : Fin m) : 0 ≤ g j := hGap.le.trans (hG j).1
  have hGe (j : Fin m) : |w.1 (e j)-g j| ≤ ε := by
    have h := hw.1.2.1 j
    exact abs_le.mpr ⟨by linarith only [h.1],by linarith only [h.2]⟩
  have hUe (j : Fin m) : |w.2 (e j).succ-u j| ≤ ε := by
    have h := hw.1.2.2 j
    exact abs_le.mpr ⟨by linarith only [h.1],by linarith only [h.2]⟩
  obtain ⟨hZ,hZclose,hNorm⟩ := normalized_gate_window_geometry hm e g hSum w.1 hεm hw.2.2.1 hGe hw.1.1
  have hZp : 0 < Z := (by norm_num : (0:ℝ) < 1/2).trans_le hZ
  have hBias : |w.2 0-b| ≤ ε := by
    have hh := hw.2.1
    exact abs_le.mpr ⟨by linarith only [hh.1],by linarith only [hh.2]⟩
  have hEntry (j : Fin m) : |normalizedGamma w.1 (e j)*w.2 (e j).succ-v j| ≤
      normalizedGamma w.1 (e j)*|Z-1|+ε+g j*ε := by
    let p := normalizedGamma w.1 (e j)
    let U := w.2 (e j).succ
    have hDel : p-w.1 (e j) = p*(1-Z) := by
      unfold p
      rw [hNorm]
      change w.1 (e j)/Z-w.1 (e j) = w.1 (e j)/Z*(1-Z)
      field_simp [hZp.ne']
    have hProd : g j*u j = v j := (hU j).2.2
    have he : p*U-v j = ((p-w.1 (e j))*U+(w.1 (e j)-g j)*U)+g j*(U-u j) := by
      rw [← hProd]
      ring
    have h₁ : |(p-w.1 (e j))*U| ≤ p*|Z-1| := by
      rw [hDel,abs_mul,abs_mul,abs_of_nonneg (normalizedGamma_nonneg _ _),abs_sub_comm (1:ℝ) Z]
      exact mul_le_of_le_one_right (by positivity [normalizedGamma_nonneg w.1 (e j)]) (hw.2.2.2 _)
    have h₂ : |(w.1 (e j)-g j)*U| ≤ ε := by
      rw [abs_mul]
      exact (mul_le_of_le_one_right (abs_nonneg _) (hw.2.2.2 _)).trans (hGe j)
    have h₃ : |g j*(U-u j)| ≤ g j*ε := by
      rw [abs_mul,abs_of_nonneg (hG₀ j)]
      exact mul_le_mul_of_nonneg_left (hUe j) (hG₀ j)
    change |p*U-v j| ≤ p*|Z-1|+ε+g j*ε
    rw [he]
    exact (abs_add_le _ _).trans (add_le_add ((abs_add_le _ _).trans (add_le_add h₁ h₂)) h₃)
  have hSelected : (∑ j, normalizedGamma w.1 (e j)) ≤ 1 := by
    have h := normalizedGamma_sum hN w.1
    rw [sum_split_embedding e] at h
    have hh : 0 ≤ ∑ i : I, normalizedGamma w.1 i.val :=
      Finset.sum_nonneg (fun _ _ => normalizedGamma_nonneg _ _)
    linarith only [h,hh]
  have hErr : (∑ j, |normalizedGamma w.1 (e j)*w.2 (e j).succ-v j|) ≤ (2*(m:ℝ)+2)*ε := by
    apply (Finset.sum_le_sum (fun j _ => hEntry j)).trans
    rw [Finset.sum_add_distrib,Finset.sum_add_distrib,← Finset.sum_mul,← Finset.sum_mul,hSum,
      one_mul,Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul]
    have h := mul_le_mul_of_nonneg_right hSelected (abs_nonneg (Z-1))
    nlinarith only [h,hZclose]
  have hIn : |∑ i : I, normalizedGamma w.1 i.val*w.2 i.val.succ*x i.val| ≤ 2*ε := by
    apply (Finset.abs_sum_le_sum_abs _ _).trans
    have hSumI : (∑ i : I, normalizedGamma w.1 i.val) ≤ 2*ε := by
      simp_rw [hNorm]
      rw [← Finset.sum_div]
      apply (div_le_iff₀ hZp).2
      have he := mul_le_mul_of_nonneg_left hZ (mul_nonneg (by norm_num : 0 ≤ (2:ℝ)) hε.le)
      have hs : (∑ i : I, w.1 i.val) ≤ ε := hw.1.1
      nlinarith only [he,hs]
    apply le_trans _ hSumI
    apply Finset.sum_le_sum
    intro i _
    rw [abs_mul,abs_mul,abs_of_nonneg (normalizedGamma_nonneg _ _)]
    exact (mul_le_of_le_one_right (by positivity [normalizedGamma_nonneg w.1 i.val]) (hx _)).trans
      (mul_le_of_le_one_right (normalizedGamma_nonneg _ _) (hw.2.2.2 _))
  have hSel : |∑ j, (normalizedGamma w.1 (e j)*w.2 (e j).succ-v j)*x (e j)| ≤ (2*(m:ℝ)+2)*ε := by
    apply (Finset.abs_sum_le_sum_abs _ _).trans
    apply le_trans _ hErr
    exact Finset.sum_le_sum fun j _ => by
      rw [abs_mul]
      exact mul_le_of_le_one_right (abs_nonneg _) (hx (e j))
  unfold boundedRawReadout
  rw [sum_split_embedding e]
  have he : w.2 0+((∑ j, normalizedGamma w.1 (e j)*w.2 (e j).succ*x (e j))+
      ∑ i : I, normalizedGamma w.1 i.val*w.2 i.val.succ*x i.val)-(b+∑ j,v j*x (e j)) =
      (w.2 0-b)+(∑ j, (normalizedGamma w.1 (e j)*w.2 (e j).succ-v j)*x (e j))+
      ∑ i : I, normalizedGamma w.1 i.val*w.2 i.val.succ*x i.val := by
    simp only [sub_mul,Finset.sum_sub_distrib]
    ring
  rw [he]
  exact ((abs_add_le _ _).trans (add_le_add ((abs_add_le _ _).trans (add_le_add hBias hSel)) hIn)).trans_eq (by ring)

theorem bounded_readout_windows_disjoint {N m : ℕ} (hm : 0 < m)
    (v : Fin m → ℝ) (b ε : ℝ) (hV : ∀ j, 0 ≤ v j) (hL : (∑ j,v j) < 1)
    (hε : 0 < ε) (hGap : ε ≤ (1-∑ j,v j)/(4*(m:ℝ))) :
    Pairwise (Disjoint on (fun z : GammaPlacementChoices m N =>
      boundedReadoutWindow (gammaPlacementEmbedding hm z) v b ε)) := by
  intro s t hst
  classical
  have hne : gammaPlacementSlots hm s ≠ gammaPlacementSlots hm t :=
    fun h => hst (gammaPlacementSlots_injective hm h)
  have hSub : ¬ gammaPlacementSlots hm s ⊆ gammaPlacementSlots hm t := by
    intro h
    exact hne (Finset.eq_of_subset_of_card_le h (by simp only [gammaPlacementSlots_card,le_refl]))
  obtain ⟨i,hi,hj⟩ := Finset.not_subset.mp hSub
  obtain ⟨j,hj'⟩ := mem_range.mp ((gammaPlacementEmbedding_range hm s i).mpr hi)
  have hj₀ : i ∉ range (gammaPlacementEmbedding hm t) := fun h => hj ((gammaPlacementEmbedding_range hm t i).mp h)
  apply Set.disjoint_left.mpr
  intro w hw hz
  have hLo := (hw.1.2.1 j).1
  rw [hj'] at hLo
  let i' : {i' : Fin N // i' ∉ range (gammaPlacementEmbedding hm t)} := ⟨i,hj₀⟩
  have hMax : w.1 i ≤ ε := (Finset.single_le_sum
    (fun j _ => hz.2.2.1 j.val) (Finset.mem_univ i')).trans hz.1.1
  have hCenter := (bounded_readout_centers hm v hV hL).2.2.1 j |>.1
  have hGap' : 4*ε ≤ (1-∑ j,v j)/(m:ℝ) := by
    have hh := mul_le_mul_of_nonneg_left hGap (by norm_num : (0:ℝ) ≤ 4)
    exact hh.trans_eq (by ring)
  linarith only [hLo,hMax,hCenter,hGap',hε]

end
end NeuralGeneralization.Agnostic
