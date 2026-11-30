import NeuralGeneralization.AgnosticReluLowerPrediction

/-! Direct population separation for individual predictions. It needs
only the singleton occupancy bound and the memorizer fitting loss. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set ConcreteModel BatchTwoContinuous

noncomputable section
set_option maxHeartbeats 3000000

theorem relu_individual_risk_of_signal_gap {D : ℕ} (δ : ℝ) (f : RealInput (D+2) → ℝ)
    (hf : Measurable f) (h : |f (reluSignalAtom δ)-f (reluSignalAtom (-δ))| ≤ 1) :
    (9/10:ℝ)+1/100 ≤ risk (reluMixtureDataLaw D δ) f := by
  rw [reluMixtureRisk_eq δ f hf]
  apply add_le_add_right
  let G (j : ReluMixtureAtom D) := reluMixtureMass D j*(f (reluMixtureInput δ j)-reluMixtureTarget j)^2
  have hG (j : ReluMixtureAtom D) : 0 ≤ G j := mul_nonneg (reluMixtureMass_pos D j).le (sq_nonneg _)
  let a := f (reluSignalAtom (D := D) δ)
  let b := f (reluSignalAtom (D := D) (-δ))
  have hDiff : a-b ≤ 1 := (abs_le.mp h).2
  have hDiff₂ : 1 ≤ (a-b-2)^2 := by
    have h₁ : 1 ≤ -(a-b-2) := by linarith only [hDiff]
    have h := pow_le_pow_left₀ (by norm_num : (0:ℝ) ≤ 1) h₁ 2
    simpa only [one_pow,neg_sq] using h
  have hPair : (1:ℝ)/2 ≤ (a-1)^2+(b+1)^2 := by
    nlinarith only [hDiff₂,sq_nonneg (a+b)]
  let T : Finset (ReluMixtureAtom D) := {Sum.inr 1,Sum.inr 2}
  have hT : (∑ j ∈ T,G j) = (1/40:ℝ)*((a-1)^2+(b+1)^2) := by
    unfold T
    rw [Finset.sum_insert (by simp),Finset.sum_singleton]
    change (1/40:ℝ)*(b- -1)^2+(1/40:ℝ)*(a-1)^2 = _
    ring
  have hp := Finset.sum_le_sum_of_subset_of_nonneg (Finset.subset_univ T) (fun j _ _ => hG j)
  change _ ≤ ∑ j,G j
  have hU := mul_le_mul_of_nonneg_left hPair (show 0 ≤ (1/40:ℝ) by norm_num)
  linarith only [hT,hp,hU]

theorem relu_individual_risk_of_noisy_fit {D n : ℕ} (hn : 0 < n) (hD : 2^D ≤ 2*n)
    (δ : ℝ) (f : RealInput (D+2) → ℝ) (hf : Measurable f)
    (S : Fin n → RealInput (D+2) × ℝ) (U : Finset (Fin n)) (z : Fin n → Cube D)
    (hNoisy : ∀ i ∈ U, (S i).1 = reluNoisyAtom (z i) ∧ ((S i).2)^2 = 1)
    (hSingle : (n:ℝ)/3 ≤ ((U.filter (fun i => (sampleCell U z (z i)).card = 1)).card:ℝ))
    (hFit : empiricalRisk S f ≤ (∑ i ∈ U, (sampleCellMean U z (fun i => (S i).2) (z i)-(S i).2)^2)/(n:ℝ)+1/7) :
    (9/10:ℝ)+1/100 ≤ risk (reluMixtureDataLaw D δ) f := by
  let y := fun i => (S i).2
  let Fs := f ∘ reluNoisyAtom (D := D)
  let b := sampleCellMean U z y
  let T := U.filter (fun i => (sampleCell U z (z i)).card = 1)
  let R := ∑ i ∈ U, (b (z i)-y i)^2
  have hn₀ : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hFit₀ : (∑ i, (f (S i).1-y i)^2) ≤ R+(n:ℝ)/7 := by
    change (∑ i, (f (S i).1-y i)^2)/(n:ℝ) ≤ R/n+1/7 at hFit
    have h := (div_le_iff₀ hn₀).mp hFit
    rw [add_mul,div_mul_cancel₀ _ hn₀.ne'] at h
    linarith only [h]
  have hFitU : (∑ i ∈ U,(Fs (z i)-y i)^2) ≤ R+(n:ℝ)/7 := by
    have hEq : (∑ i ∈ U,(Fs (z i)-y i)^2) = ∑ i ∈ U,(f (S i).1-y i)^2 :=
      Finset.sum_congr rfl (fun i hi => by change (f (reluNoisyAtom (z i)) - y i)^2 = _; rw [(hNoisy i hi).1])
    rw [hEq]
    exact (Finset.sum_le_sum_of_subset_of_nonneg (Finset.subset_univ U) (fun _ _ _ => sq_nonneg _)).trans hFit₀
  have hDec := sampleCell_square_decomposition U z y Fs
  change _ = (∑ i ∈ U,(Fs (z i)-b (z i))^2)+R at hDec
  have hResidual : (∑ i ∈ U,(Fs (z i)-b (z i))^2) ≤ (n:ℝ)/7 := by linarith only [hFitU,hDec]
  have hCell (i : Fin n) (hi : i ∈ T) : sampleCell U z (z i) = {i} := by
    obtain ⟨hiU,hiC⟩ := Finset.mem_filter.mp hi
    obtain ⟨j,hj⟩ := Finset.card_eq_one.mp hiC
    have h : i ∈ sampleCell U z (z i) := Finset.mem_filter.mpr ⟨hiU,rfl⟩
    rw [hj,Finset.mem_singleton] at h
    rwa [← h] at hj
  have hB (i : Fin n) (hi : i ∈ T) : (b (z i))^2 = 1 := by
    unfold b sampleCellMean
    simp only [hCell i hi,Finset.sum_singleton,Finset.card_singleton,Nat.cast_one,div_one]
    exact (hNoisy i (Finset.mem_filter.mp hi).1).2
  have hSquare (i : Fin n) (hi : i ∈ T) :
      (1:ℝ) ≤ 2*(Fs (z i))^2+2*(Fs (z i)-b (z i))^2 := by
    nlinarith only [hB i hi,sq_nonneg (2*Fs (z i)-b (z i))]
  have hSum := Finset.sum_le_sum hSquare
  simp only [Finset.sum_const,Finset.sum_add_distrib,← Finset.mul_sum,nsmul_eq_mul,mul_one] at hSum
  have hSub : T ⊆ U := Finset.filter_subset _ _
  have hResidualT := (Finset.sum_le_sum_of_subset_of_nonneg hSub
    (fun i _ _ => sq_nonneg (Fs (z i)-b (z i)))).trans hResidual
  have hPred : (n:ℝ)/42 ≤ ∑ i ∈ T,(Fs (z i))^2 := by
    change (n:ℝ)/3 ≤ (T.card:ℝ) at hSingle
    linarith only [hSum,hResidualT,hSingle]
  have hz : Set.InjOn z T := by
    intro i hi j hj hej
    have hj' : j ∈ sampleCell U z (z i) :=
      Finset.mem_filter.mpr ⟨(Finset.mem_filter.mp hj).1,hej.symm⟩
    rw [hCell i hi,Finset.mem_singleton] at hj'
    exact hj'.symm
  have hAll : (n:ℝ)/42 ≤ ∑ a : Cube D,(Fs a)^2 := by
    have h := Finset.sum_image (s := T) (g := z) (f := fun a => (Fs a)^2) hz
    rw [← h] at hPred
    exact hPred.trans (Finset.sum_le_sum_of_subset_of_nonneg (Finset.subset_univ _) (fun _ _ _ => sq_nonneg _))
  rw [reluMixtureRisk_eq δ f hf]
  apply add_le_add_right
  rw [Fintype.sum_sum_type]
  simp only [reluMixtureMass,reluMixtureInput,reluMixtureTarget,sub_zero,← Finset.mul_sum]
  have hSig : 0 ≤ ∑ i : Fin 4, (1/40:ℝ)*(f (reluSignalAtom (reluMixtureSignalValue δ i))-
      (![0,-1,1,0] : Fin 4 → ℝ) i)^2 := Finset.sum_nonneg fun _ _ => by positivity
  rw [← Finset.mul_sum] at hSig
  apply le_trans _ (le_add_of_nonneg_right hSig)
  have hD' : (2:ℝ)^D ≤ 2*(n:ℝ) := by exact_mod_cast hD
  have hMass : (9/10:ℝ)/(2:ℝ)^D ≥ (9/10)/(2*(n:ℝ)) :=
    div_le_div_of_nonneg_left (by norm_num) (by positivity) hD'
  have h := mul_le_mul hMass hAll (by positivity) (by positivity)
  change (1/100:ℝ) ≤ (9/10)/(2:ℝ)^D*∑ a : Cube D,(Fs a)^2
  apply le_trans _ h
  field_simp
  norm_num

end
end NeuralGeneralization.Agnostic
