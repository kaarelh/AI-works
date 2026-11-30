import NeuralGeneralization.AgnosticIntervalDesignCell
import NeuralGeneralization.AgnosticUniformSpline
import Mathlib.MeasureTheory.Integral.IntervalIntegral.Basic

/-! Summing the local squared-norm comparison across a uniform grid. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 8900000

theorem uniform_grid_integral_sum (μ : Measure ℝ) [IsFiniteMeasure μ]
    (hμ : ∀ᵐ x ∂μ, x ∈ Ioc (-1:ℝ) 1)
    {m : ℕ} (hm : 0 < m) (f : ℝ → ℝ) (hf : Continuous f) :
    (∫ x,f x ∂μ) = ∑ j : Fin m,
      ∫ x in Ioc (intervalGridPoint m j) (intervalGridPoint m ((j:ℕ)+1)),f x ∂μ := by
  let p := intervalGridPoint m
  have hS := intervalIntegral.sum_integral_adjacent_intervals (μ := μ) (a := p) (n := m)
    (fun k _ => hf.intervalIntegrable (p k) (p (k+1)))
  have hE (j : ℕ) : (∫ x in p j..p (j+1),f x ∂μ) =
      ∫ x in Ioc (p j) (p (j+1)),f x ∂μ :=
    intervalIntegral.integral_of_le (interval_grid_point_mono m (Nat.le_succ _))
  simp_rw [hE] at hS
  have hSum := Fin.sum_univ_eq_sum_range (n := m) (fun j => ∫ x in Ioc (p j) (p (j+1)),f x ∂μ)
  rw [← hSum] at hS
  have hP₀ : p 0 = -1 := interval_grid_point_zero m
  have hP₁ : p m = 1 := interval_grid_point_final hm
  rw [hP₀,hP₁,intervalIntegral.integral_of_le (by norm_num : (-1:ℝ) ≤ 1)] at hS
  refine Eq.trans ?_ hS.symm
  rw [← integral_indicator measurableSet_Ioc]
  apply integral_congr_ae
  exact hμ.mono fun x hx => (indicator_of_mem hx _).symm

theorem uniform_grid_sq_integral_discrepancy (μ ν : Measure ℝ)
    [IsFiniteMeasure μ] [IsFiniteMeasure ν]
    (hμ : ∀ᵐ x ∂μ, x ∈ Ioc (-1:ℝ) 1) (hν : ∀ᵐ x ∂ν, x ∈ Ioc (-1:ℝ) 1)
    {m : ℕ} (hm : 0 < m) {e p : ℝ} (he : 0 ≤ e) (hp : 0 < p)
    (hLo : ∀ {u v : ℝ}, -1 ≤ u → u ≤ v → v ≤ 1 → p*(v-u) ≤ μ.real (Ioc u v))
    (hCDF : ∀ j : Fin m, let a := intervalGridPoint m j; let b := intervalGridPoint m ((j:ℕ)+1)
       ∀ u ∈ Icc a b, |ν.real (Ioc u b)-μ.real (Ioc u b)| ≤ e)
    (f : ℝ → ℝ) (hf : Continuous f) (K : Fin m → ℝ) (hK : ∀ j, 0 ≤ K j)
    (hLip : ∀ j : Fin m, let a := intervalGridPoint m j; let b := intervalGridPoint m ((j:ℕ)+1)
      let r := fun x => f x-intervalChord a b (f a) (f b) x
      ∀ x ∈ Icc a b, ∀ y ∈ Icc a b, |r x-r y| ≤ K j*|x-y|) :
    let Δ := intervalGridSpacing m
    |(∫ x,(f x)^2 ∂ν)-(∫ x,(f x)^2 ∂μ)| ≤
      e*(800/(p*Δ)*(∫ x,(f x)^2 ∂μ)+224*Δ^2*(∑ j,K j)^2) := by
  intro Δ
  let a (j : Fin m) := intervalGridPoint m j
  let b (j : Fin m) := intervalGridPoint m ((j:ℕ)+1)
  let F (ρ : Measure ℝ) (j : Fin m) := ∫ x in Ioc (a j) (b j),(f x)^2 ∂ρ
  have hΔ := interval_grid_spacing_pos hm
  have hLen (j : Fin m) : b j-a j = Δ := by
    unfold a b Δ
    rw [interval_grid_point_succ,add_sub_cancel_left]
  have hCell (j : Fin m) : |F ν j-F μ j| ≤ e*(800/(p*Δ)*F μ j+224*Δ^2*(K j)^2) := by
    have hab : a j < b j := sub_pos.mp ((hLen j).symm ▸ hΔ)
    have hlo {u v : ℝ} (hU : a j ≤ u) (hUV : u ≤ v) (hV : v ≤ b j) : p*(v-u) ≤ μ.real (Ioc u v) :=
      hLo ((interval_grid_point_mem hm j.isLt.le).1.trans hU) hUV
        (hV.trans (interval_grid_point_mem hm (Nat.succ_le_of_lt j.isLt)).2)
    have h := interval_cell_sq_integral_discrepancy μ ν hab hp (hK j) (hCDF j) @hlo f hf (hLip j)
    change |F ν j-F μ j| ≤ e*(800/(p*(b j-a j))*F μ j+224*(K j)^2*(b j-a j)^2) at h
    rw [hLen j] at h
    rwa [show 224*Δ^2*(K j)^2 = 224*(K j)^2*Δ^2 by ring]
  have hSumInt (ρ : Measure ℝ) [IsFiniteMeasure ρ] (hρ : ∀ᵐ x ∂ρ, x ∈ Ioc (-1:ℝ) 1) :
      (∫ x,(f x)^2 ∂ρ) = ∑ j,F ρ j := uniform_grid_integral_sum ρ hρ hm _ (hf.pow 2)
  rw [hSumInt ν hν,hSumInt μ hμ,← Finset.sum_sub_distrib]
  apply (Finset.abs_sum_le_sum_abs _ _).trans
  apply (Finset.sum_le_sum (fun j _ => hCell j)).trans
  rw [← Finset.mul_sum,Finset.sum_add_distrib,← Finset.mul_sum,← Finset.mul_sum]
  have hK₂ : (∑ j,(K j)^2) ≤ (∑ j,K j)^2 := by
    have hsum (j : Fin m) : K j ≤ ∑ i,K i :=
      Finset.single_le_sum (fun i _ => hK i) (Finset.mem_univ j)
    calc
      _ ≤ ∑ j,K j*(∑ i,K i) := Finset.sum_le_sum fun j _ =>
        (pow_two (K j)).trans_le (mul_le_mul_of_nonneg_left (hsum j) (hK j))
      _ = _ := by rw [← Finset.sum_mul,pow_two]
  exact mul_le_mul_of_nonneg_left (add_le_add_right
    (mul_le_mul_of_nonneg_left hK₂ (by positivity : 0 ≤ 224*Δ^2)) _) he

end
end NeuralGeneralization.Agnostic
