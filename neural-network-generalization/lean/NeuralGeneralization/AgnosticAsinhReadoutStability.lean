import NeuralGeneralization.AgnosticAsinhReadoutWindows
import NeuralGeneralization.AgnosticAsinhRawPrior
import NeuralGeneralization.AgnosticReadoutStability

/-! Balanced gamma windows and explicit Gaussian base-factor windows
approximate the digital readout under the sinh-normal model. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Filter Set BatchTwoContinuous
open scoped BigOperators NNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 3300000

def asinhReadoutCenter {m : ℕ} (v : Fin m → ℝ) (i : Fin m) : ℝ :=
  v i/variationGateCenter v i

theorem asinh_readout_center_bound {m : ℕ} (hm : 0 < m) (v : Fin m → ℝ) (i : Fin m) :
    |asinhReadoutCenter v i| ≤ 2*readoutVariation v := by
  let L := readoutVariation v
  let a := variationGateCenter v i
  have hL := readoutVariation_nonneg v
  have ha := variationGateCenter_pos hm v i
  unfold asinhReadoutCenter
  rw [abs_div,abs_of_pos ha]
  apply (div_le_iff₀ ha).mpr
  change |v i| ≤ 2*L*a
  rcases eq_or_lt_of_le hL with h | h
  · have hv : |v i| ≤ L := by
      unfold L readoutVariation
      exact Finset.single_le_sum (fun j _ => abs_nonneg (v j)) (Finset.mem_univ i)
    have hz : L = 0 := h.symm
    rw [hz] at hv ⊢
    rw [mul_zero,zero_mul]
    exact hv
  · have he : 2*L*a = |v i|+L/(m:ℝ) := by
      unfold a variationGateCenter
      change 2*L*(if L = 0 then 1/(m:ℝ) else (|v i|+L/(m:ℝ))/(2*L)) = _
      rw [if_neg h.ne',mul_div_cancel₀ _ (by positivity : (2*L) ≠ 0)]
    rw [he]
    exact le_add_of_nonneg_right (div_nonneg h.le (Nat.cast_nonneg _))

theorem abs_arsinh_le_abs (z : ℝ) : |Real.arsinh z| ≤ |z| := by
  have h := arsinh_lipschitz_one.dist_le_mul z 0
  simpa only [Real.dist_eq,Real.arsinh_zero,sub_zero,NNReal.coe_one,one_mul] using h

theorem asinh_factor_window_error {z u ε : ℝ} (h : z ∈ Icc (Real.sinh u-ε) (Real.sinh u+ε)) :
    |Real.arsinh z-u| ≤ ε := by
  have hD : |z-Real.sinh u| ≤ ε := abs_le.mpr
    ⟨by linarith only [h.1],by linarith only [h.2]⟩
  have hL := arsinh_lipschitz_one.dist_le_mul z (Real.sinh u)
  rw [Real.dist_eq,Real.dist_eq,NNReal.coe_one,one_mul,Real.arsinh_sinh] at hL
  exact hL.trans hD

theorem asinh_readout_factor_perturbation {p a v z ε : ℝ} (hp : 0 ≤ p) (hp₁ : p ≤ 1)
    (ha : 0 < a) (h : |z-v/a| ≤ ε) :
    |p*z-v| ≤ ε+|v| *(|p-a|/a) := by
  have he : p*z-v = p*(z-v/a)+(p-a)*(v/a) := by field_simp; ring
  rw [he]
  apply (abs_add_le _ _).trans
  rw [abs_mul,abs_of_nonneg hp,abs_mul,abs_div,abs_of_pos ha]
  apply add_le_add
  · exact (mul_le_of_le_one_left (abs_nonneg _) hp₁).trans h
  · exact (by ring : |p-a| *(|v|/a) = |v| *(|p-a|/a)).le

theorem asinh_readout_marker_stability {N m : ℕ} (hm : 0 < m) (e : Fin m ↪ Fin N)
    (v : Fin m → ℝ) (b K ε : ℝ) (hε : 0 < ε) (hεm : ε ≤ 1/(4*(m:ℝ)))
    {p : (Fin N → ℝ) × (Fin (N+1) → ℝ)}
    (hp : p ∈ biasedReadoutWindow e v (Real.sinh ∘ asinhReadoutCenter v) (Real.sinh b) K ε) :
    let f (i : Fin N) := normalizedGamma p.1 i*Real.arsinh (p.2 i.succ)
    let E := variationReadoutErrorCap m (readoutVariation v) K*ε
    |Real.arsinh (p.2 0)|+∑ i,|f i| ≤ |b|+readoutVariation v+E ∧
    ∀ (x : Fin N → ℝ), (∀ i, |x i| ≤ 1) →
      |Real.arsinh (p.2 0)+(∑ i,f i*x i)-(b+∑ j,v j*x (e j))| ≤ E := by
  classical
  intro f E
  have hmN : m ≤ N := by simpa only [Fintype.card_fin] using Fintype.card_le_of_injective e e.injective
  have hN := hm.trans_le hmN
  let a := variationGateCenter v
  let Z := ∑ i,p.1 i
  let I := {i : Fin N // i ∉ range e}
  have hPos (i : Fin N) : 0 ≤ p.1 i := hp.2.2 i
  have hBias : |Real.arsinh (p.2 0)-b| ≤ ε := asinh_factor_window_error hp.2.1
  have hG (j : Fin m) : |p.1 (e j)-a j| ≤ ε := by
    have h := hp.1.2.1 j
    exact abs_le.mpr ⟨by dsimp [a]; linarith only [h.1],by dsimp [a]; linarith only [h.2]⟩
  have hInactive : (∑ i : I,p.1 i.val) ≤ ε^2 := hp.1.1.1
  obtain ⟨hZ₁,hZNear,hNormalize⟩ := readout_gate_window_geometry hm e v p.1 hε hεm hPos hG hInactive
  change ∀ i, normalizedGamma p.1 i = p.1 i/Z at hNormalize
  have hZ₀ : 0 < Z := lt_of_lt_of_le (by norm_num) hZ₁
  have hNorm₁ (i : Fin N) : normalizedGamma p.1 i ≤ 1 :=
    (Finset.single_le_sum (fun j _ => normalizedGamma_nonneg p.1 j) (Finset.mem_univ i)).trans_eq
      (normalizedGamma_sum hN p.1)
  have hSelection (j : Fin m) : |f (e j)-v j| ≤ ε+|v j| *((6*(m:ℝ)+2)*ε) := by
    have haj : 0 < a j := variationGateCenter_pos hm v j
    have hMark := asinh_factor_window_error (hp.1.2.2 j)
    apply (asinh_readout_factor_perturbation (normalizedGamma_nonneg _ _) (hNorm₁ _) haj hMark).trans
    apply add_le_add le_rfl
    apply mul_le_mul_of_nonneg_left _ (abs_nonneg _)
    rw [hNormalize]
    apply (readout_ratio_normalization_error haj hZ₁).trans
    have hScale : ε/a j ≤ 2*(m:ℝ)*ε := by
      have h := mul_le_mul_of_nonneg_right (variationGateCenter_lower hm v j)
        (show 0 ≤ 2*(m:ℝ)*ε by positivity)
      have he : (1/(2*(m:ℝ)))*(2*(m:ℝ)*ε) = ε := by field_simp
      rw [he] at h
      exact (div_le_iff₀ haj).mpr (h.trans_eq (mul_comm _ _))
    have hD := div_le_div_of_nonneg_right (hG j) haj.le
    linarith only [hD,hScale,hZNear]
  have hIn : (∑ i : I,|f i.val|) ≤ 2*K*ε := by
    have hmR : (1:ℝ) ≤ m := by exact_mod_cast hm
    have hε₁ : ε ≤ 1 := hεm.trans ((div_le_one (by positivity : 0 < 4*(m:ℝ))).mpr
      (by linarith only [hmR]))
    have hGate (i : I) : p.1 i.val ≤ 1 :=
      ((Finset.single_le_sum (fun j _ => hPos j.val) (Finset.mem_univ i)).trans hInactive).trans
        (pow_le_one₀ hε.le hε₁)
    have hInv : Z⁻¹ ≤ 2 := by
      rw [inv_eq_one_div,div_le_iff₀ hZ₀]
      linarith only [hZ₁]
    have hBG : (∑ i : I,Real.sqrt (p.1 i.val)* |p.2 i.val.succ|) ≤ K*ε := hp.1.1.2.le
    have hSm (i : I) : |f i.val| ≤ 2*(Real.sqrt (p.1 i.val)* |p.2 i.val.succ|) := by
      unfold f
      rw [abs_mul,abs_of_nonneg (normalizedGamma_nonneg _ _),hNormalize,div_eq_mul_inv]
      have hp' : p.1 i.val ≤ Real.sqrt (p.1 i.val) := by
        apply (Real.le_sqrt (hPos _) (hPos _)).mpr
        rw [pow_two]
        exact mul_le_of_le_one_right (hPos _) (hGate i)
      have hA := mul_le_mul hp' hInv (inv_nonneg.mpr hZ₀.le) (Real.sqrt_nonneg _)
      exact (mul_le_mul hA (abs_arsinh_le_abs _) (abs_nonneg _) (by positivity)).trans_eq (by ring)
    apply (Finset.sum_le_sum (fun i _ => hSm i)).trans
    rw [← Finset.mul_sum]
    exact (mul_le_mul_of_nonneg_left hBG (by norm_num : (0:ℝ) ≤ 2)).trans_eq (by ring)
  have hSum : (∑ j,|f (e j)-v j|) ≤ (m:ℝ)*ε+readoutVariation v*((6*(m:ℝ)+2)*ε) := by
    apply (Finset.sum_le_sum (fun j _ => hSelection j)).trans_eq
    simp only [readoutVariation,Finset.sum_add_distrib,Finset.sum_mul,Finset.sum_const,
      Finset.card_univ,Fintype.card_fin,nsmul_eq_mul]
  have hMass : |Real.arsinh (p.2 0)-b|+(∑ j,|f (e j)-v j|)+(∑ i : I,|f i.val|) ≤ E :=
    (add_le_add (add_le_add hBias hSum) hIn).trans_eq (by unfold E variationReadoutErrorCap; ring)
  constructor
  · rw [sum_split_embedding e]
    have hB : |Real.arsinh (p.2 0)| ≤ |b|+|Real.arsinh (p.2 0)-b| := by
      have h := abs_add_le b (Real.arsinh (p.2 0)-b)
      rwa [add_sub_cancel] at h
    have hS : (∑ j,|f (e j)|) ≤ readoutVariation v+∑ j,|f (e j)-v j| := by
      rw [readoutVariation,← Finset.sum_add_distrib]
      exact Finset.sum_le_sum fun j _ => by
        have h := abs_add_le (v j) (f (e j)-v j)
        rwa [add_sub_cancel] at h
    linarith only [hB,hS,hMass]
  · intro x hx
    rw [sum_split_embedding e]
    have he : Real.arsinh (p.2 0)+((∑ j,f (e j)*x (e j))+(∑ i : I,f i.val*x i.val))-
        (b+∑ j,v j*x (e j)) = (Real.arsinh (p.2 0)-b)+(∑ j,(f (e j)-v j)*x (e j))+(∑ i : I,f i.val*x i.val) := by
      simp_rw [sub_mul,Finset.sum_sub_distrib]
      ring
    rw [he]
    apply (abs_add_le _ _).trans
    apply (add_le_add (abs_add_le _ _) le_rfl).trans
    have hS : |∑ j,(f (e j)-v j)*x (e j)| ≤ ∑ j,|f (e j)-v j| :=
      (Finset.abs_sum_le_sum_abs _ _).trans (Finset.sum_le_sum fun j _ => by
        rw [abs_mul]; exact mul_le_of_le_one_right (abs_nonneg _) (hx (e j)))
    have hT : |∑ i : I,f i.val*x i.val| ≤ ∑ i : I,|f i.val| :=
      (Finset.abs_sum_le_sum_abs _ _).trans (Finset.sum_le_sum fun i _ => by
        rw [abs_mul]; exact mul_le_of_le_one_right (abs_nonneg _) (hx i.val))
    exact (add_le_add (add_le_add le_rfl hS) hT).trans hMass

end
end NeuralGeneralization.Agnostic
