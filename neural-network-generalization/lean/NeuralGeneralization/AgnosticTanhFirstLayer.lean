import NeuralGeneralization.BatchTwoShallowRidgeMixture
import NeuralGeneralization.BatchTwoContinuousModel
import NeuralGeneralization.FiniteProcessMax
import NeuralGeneralization.AgnosticVariableClip

/-! Sharp first-layer capacity without a first-layer norm constraint. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set SquaredSampling BatchTwoActivation BatchTwoShallow
open BatchTwoImprovedQuantile BatchTwoContinuous
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 2600000

private theorem finite_processSup_exp_le {A : Type*} [Fintype A] [Nonempty A] (f : A → ℝ) (t : ℝ) :
    Real.exp (t*processSup f) ≤ ∑ a, Real.exp (t*f a) := by
  classical
  obtain ⟨j,_,hj⟩ := Finset.exists_max_image Finset.univ f Finset.univ_nonempty
  have he : processSup f = f j := le_antisymm (processSup_le f (fun a => hj a (Finset.mem_univ a)))
    (le_processSup f (fun a => hj a (Finset.mem_univ a)) j)
  rw [he]
  exact Finset.single_le_sum (f := fun a => Real.exp (t*f a)) (fun _ _ => Real.exp_nonneg _) (Finset.mem_univ j)

/-- One-sided finite-class Rademacher bound with the exact logarithm
of the number of candidates. -/
theorem finite_processSup_sign_mean_le {A : Type*} [Fintype A] [Nonempty A] {n : ℕ}
    (hn : 0 < n) (f : A → Fin n → ℝ) (hf : ∀ a i, |f a i| ≤ 1) {L : ℝ}
    (hL : 0 < L) (hCard : Real.log (Fintype.card A) ≤ L) :
    finiteMean (fun ε : Fin n → Bool => processSup (fun a => ∑ i, cubeCoordinateSign (ε i)*f a i)) ≤
      Real.sqrt (2*(n:ℝ)*L) := by
  let X (ε : Fin n → Bool) (a : A) := ∑ i, cubeCoordinateSign (ε i)*f a i
  let t := Real.sqrt (2*L/(n:ℝ))
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have ht : 0 < t := by unfold t; positivity
  have hV (a : A) : (∑ i, (f a i)^2) ≤ (n:ℝ) := by
    calc
      _ ≤ ∑ _ : Fin n, (1:ℝ) := Finset.sum_le_sum fun i _ => by
        simpa only [sq_abs,one_pow] using pow_le_pow_left₀ (abs_nonneg _) (hf a i) 2
      _ = _ := by simp
  have hMax := finiteMean_mono (fun ε : Fin n → Bool => finite_processSup_exp_le (X ε) t)
  rw [finiteMean_sum] at hMax
  have hTerm (j : A) : finiteMean (fun ε : Fin n → Bool => Real.exp (t*X ε j)) ≤
      Real.exp (t^2*(n:ℝ)/2) := by
    apply (finite_rademacher_mgf_le n (f j) t).trans
    apply Real.exp_le_exp.mpr
    nlinarith only [mul_le_mul_of_nonneg_left (hV j) (sq_nonneg t)]
  have hJ := exp_finiteMean_le (fun ε : Fin n → Bool => t*processSup (X ε))
  rw [finiteMean_mul] at hJ
  have h := hJ.trans (hMax.trans (Finset.sum_le_sum (fun j _ => hTerm j)))
  have hc : 0 < (Fintype.card A:ℝ) := Nat.cast_pos.mpr Fintype.card_pos
  have hEq : (∑ _j : A, Real.exp (t^2*(n:ℝ)/2)) = Real.exp (Real.log (Fintype.card A)+t^2*(n:ℝ)/2) := by
    rw [Real.exp_add,Real.exp_log hc]
    simp [nsmul_eq_mul]
  rw [hEq,Real.exp_le_exp] at h
  have hSq : t^2 = 2*L/(n:ℝ) := Real.sq_sqrt (by positivity)
  have hMul : t^2*(n:ℝ) = 2*L := by rw [hSq,div_mul_cancel₀ _ hnR.ne']
  have hEq' : (n:ℝ)*t = Real.sqrt (2*(n:ℝ)*L) := by
    apply (sq_eq_sq₀ (by positivity) (Real.sqrt_nonneg _)).mp
    rw [mul_pow,hSq,Real.sq_sqrt (by positivity)]
    field_simp
  have h' : t*finiteMean (fun ε : Fin n → Bool => processSup (X ε)) ≤ t*((n:ℝ)*t) := by
    nlinarith only [h,hCard,hMul]
  rw [hEq'] at h'
  exact le_of_mul_le_mul_left h' ht

theorem uniformSeed_tanh_sign_mean (z : ℝ) :
    (∫ u, (if u < (1+Real.tanh z)/2 then (1:ℝ) else -1) ∂uniformSeed) = Real.tanh z := by
  let q := (1+Real.tanh z)/2
  have hq0 : 0 ≤ q := by unfold q; linarith only [Real.neg_one_lt_tanh z]
  have hq1 : q ≤ 1 := by unfold q; linarith only [Real.tanh_lt_one z]
  have he : (fun u => if u < q then (1:ℝ) else -1) =
      (fun u => 2*(Iio q).indicator (fun _ => (1:ℝ)) u-1) := by
    funext u
    by_cases hu : u < q <;> (simp [hu] <;> norm_num)
  change (∫ u, (if u < q then (1:ℝ) else -1) ∂uniformSeed) = _
  rw [he,integral_sub (((integrable_const (1:ℝ)).indicator measurableSet_Iio).const_mul 2)
    (integrable_const _),integral_const_mul,integral_indicator measurableSet_Iio]
  simp only [integral_const,Measure.restrict_apply_univ,Measure.real,smul_eq_mul,mul_one,measure_univ,ENNReal.toReal_one]
  rw [show (uniformSeed (Iio q)).toReal = q from uniformSeed_Iio hq0 hq1]
  unfold q
  ring

/-- The unrestricted tanh features on any finite real input list
have the manuscript's affine-halfspace complexity bound. -/
theorem tanh_first_layer_sign_mean_le {d n : ℕ} (hn : 0 < n) (x : Fin n → RealInput d) :
    let z (i : Fin n) := Fin.cases (1:ℝ) (x i)
    finiteMean (fun ε : Fin n → Bool => processSup (fun b : Fin (d+1) → ℝ =>
      ∑ i, cubeCoordinateSign (ε i)*Real.tanh (dot b (z i)))) ≤
        Real.sqrt (2*(n:ℝ)*((d:ℝ)+1)*Real.log ((n:ℝ)+1)) := by
  classical
  intro z
  let A := {s : Finset (Fin n) // s ∈ halfspacePatterns z}
  let f (s : A) (i : Fin n) := if i ∈ s.val then (1:ℝ) else -1
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  letI : Nonempty A := ⟨⟨∅,Finset.mem_filter.mpr ⟨Finset.mem_univ _,
    fun _ => 0,fun i => by simp [dot]⟩⟩⟩
  have hF (s : A) (i : Fin n) : |f s i| ≤ 1 := by
    unfold f
    split_ifs <;> norm_num
  have hc : 0 < (Fintype.card A:ℝ) := Nat.cast_pos.mpr Fintype.card_pos
  have hCard : Real.log (Fintype.card A) ≤ ((d:ℝ)+1)*Real.log ((n:ℝ)+1) := by
    have h := halfspace_card_le z
    simp only [Fintype.card_fin] at h
    have hc' : (Fintype.card A:ℝ) ≤ ((n:ℝ)+1)^(d+1) := by
      have h' : Fintype.card A ≤ (n+1)^(d+1) := by
        unfold A
        simpa only [Fintype.card_coe] using h
      exact_mod_cast h'
    apply (Real.log_le_log hc hc').trans_eq
    rw [Real.log_pow,Nat.cast_add,Nat.cast_one]
  have hL : 0 < ((d:ℝ)+1)*Real.log ((n:ℝ)+1) :=
    mul_pos (by positivity) (Real.log_pos (by linarith only [hnR]))
  have hM := finite_processSup_sign_mean_le hn f hF hL hCard
  let P (ε : Fin n → Bool) := processSup (fun s : A => ∑ i, cubeCoordinateSign (ε i)*f s i)
  have hPoint (ε : Fin n → Bool) : processSup (fun b : Fin (d+1) → ℝ =>
      ∑ i, cubeCoordinateSign (ε i)*Real.tanh (dot b (z i))) ≤ P ε := by
    apply processSup_le
    intro b
    let W (i : Fin n) (u : ℝ) := if u < (1+Real.tanh (dot b (z i)))/2 then (1:ℝ) else -1
    have hWI (i : Fin n) : Integrable (W i) uniformSeed := by
      have hMe : Measurable (W i) := Measurable.ite
        (measurableSet_lt measurable_id measurable_const) measurable_const measurable_const
      apply (integrable_const (1:ℝ)).mono' hMe.aestronglyMeasurable
      exact ae_of_all _ fun u => by unfold W; split_ifs <;> norm_num
    have hShift (u : ℝ) (hu : u ∈ Ioo 0 1) :
        ∃ s : A, ∀ i, f s i = W i u := by
      let t := Real.artanh (2*u-1)
      let b' : Fin (d+1) → ℝ := Fin.cases (b 0-t) (fun j => b j.succ)
      let H := Finset.univ.filter (fun i => 0 < dot b' (z i))
      let s : A := ⟨H,Finset.mem_filter.mpr ⟨Finset.mem_univ _,b',fun i => by simp [H]⟩⟩
      have ht : 2*u-1 ∈ Ioo (-1:ℝ) 1 := ⟨by linarith only [hu.1],by linarith only [hu.2]⟩
      refine ⟨s,fun i => ?_⟩
      have hz : Real.tanh (dot b (z i)) ∈ Ioo (-1:ℝ) 1 := ⟨Real.neg_one_lt_tanh _,Real.tanh_lt_one _⟩
      have hArt := Real.artanh_lt_artanh_iff ht hz
      rw [Real.artanh_tanh] at hArt
      have he : dot b' (z i) = dot b (z i)-t := by
        unfold dot
        rw [Fin.sum_univ_succ,Fin.sum_univ_succ]
        simp only [b',z,Fin.cases_zero,Fin.cases_succ,mul_one]
        ring
      have hPos : 0 < dot b' (z i) ↔ u < (1+Real.tanh (dot b (z i)))/2 := by
        rw [he,sub_pos]
        change Real.artanh (2*u-1) < dot b (z i) ↔ _
        rw [hArt]
        constructor <;> intro h <;> linarith only [h]
      simp only [f,s,H,Finset.mem_filter,Finset.mem_univ,true_and,W,hPos]
    let Z (u : ℝ) := ∑ i, cubeCoordinateSign (ε i)*W i u
    have hZI : Integrable Z uniformSeed :=
      integrable_finsetSum _ (fun i _ => (hWI i).const_mul _)
    have hZ : (∫ u, Z u ∂uniformSeed) = ∑ i, cubeCoordinateSign (ε i)*Real.tanh (dot b (z i)) := by
      unfold Z
      rw [integral_finsetSum _ (fun i _ => (hWI i).const_mul _)]
      simp only [integral_const_mul,show ∀ i, (∫ u, W i u ∂uniformSeed) =
        Real.tanh (dot b (z i)) from fun i => uniformSeed_tanh_sign_mean _]
    rw [← hZ]
    have hB : ∀ᵐ u ∂uniformSeed, Z u ≤ P ε := by
      filter_upwards [ae_restrict_mem measurableSet_Ioo] with u hu
      obtain ⟨s,hs⟩ := hShift u hu
      unfold Z
      simp_rw [← hs]
      exact le_processSup (fun a : A => ∑ i, cubeCoordinateSign (ε i)*f a i)
        (fun a => (le_abs_self _).trans (signed_sum_abs_le (f a) (hF a) ε)) s
    have h := integral_mono_ae hZI (integrable_const (P ε)) hB
    simpa only [integral_const,probReal_univ,one_smul] using h
  apply (finiteMean_mono hPoint).trans
  apply hM.trans_eq
  congr 1
  ring

end
end NeuralGeneralization.Agnostic
