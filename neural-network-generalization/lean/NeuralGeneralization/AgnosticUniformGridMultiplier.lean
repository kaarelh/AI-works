import NeuralGeneralization.AgnosticUniformGridDesignEvent

/-! Localized linear discrepancy from interval tails. Large affine
components are controlled by the population quadratic norm, while
the secant residuals add only their total variation. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 8500000

theorem interval_cell_integral_discrepancy_from_secant (ρ μ ν : Measure ℝ)
    [IsFiniteMeasure ρ] [IsFiniteMeasure μ] [IsFiniteMeasure ν]
    {a b e p K : ℝ} (hab : a < b) (hp : 0 < p) (hK : 0 ≤ K)
    (hCDF : ∀ u ∈ Icc a b, |ν.real (Ioc u b)-μ.real (Ioc u b)| ≤ e)
    (hLo : ∀ {u v : ℝ}, a ≤ u → u ≤ v → v ≤ b → p*(v-u) ≤ ρ.real (Ioc u v))
    (f : ℝ → ℝ) (hf : Continuous f)
    (hLip : let r := fun x => f x-intervalChord a b (f a) (f b) x
      ∀ x ∈ Icc a b, ∀ y ∈ Icc a b, |r x-r y| ≤ K*|x-y|) :
    let Δ := b-a
    |(∫ x in Ioc a b,f x ∂ν)-(∫ x in Ioc a b,f x ∂μ)| ≤
      e*(42*Real.sqrt ((∫ x in Ioc a b,(f x)^2 ∂ρ)/(p*Δ))+24*K*Δ) := by
  intro Δ
  let U := max |f a| |f b|
  let T := (∫ x in Ioc a b,(f x)^2 ∂ρ)/(p*Δ)
  let s := intervalChord a b (f a) (f b)
  let r (x : ℝ) := f x-s x
  have hΔ : 0 < Δ := sub_pos.mpr hab
  have hU : 0 ≤ U := (abs_nonneg _).trans (le_max_left _ _)
  have hT : 0 ≤ T := div_nonneg (integral_nonneg fun _ => sq_nonneg _) (by positivity)
  have hEnd := interval_cell_endpoint_sq_bound ρ hab hp hK @hLo f hf hLip
  change U^2 ≤ 32/(p*Δ)*(∫ x in Ioc a b,(f x)^2 ∂ρ)+8*K^2*Δ^2 at hEnd
  have hU' : U ≤ 6*Real.sqrt T+3*K*Δ := by
    apply (sq_le_sq₀ hU (by positivity)).mp
    have hEq : 32/(p*Δ)*(∫ x in Ioc a b,(f x)^2 ∂ρ) = 32*T := by dsimp [T]; ring
    rw [hEq] at hEnd
    have hCross : 0 ≤ Real.sqrt T*(K*Δ) := by positivity
    nlinarith only [hEnd,Real.sq_sqrt hT,hCross,hT,sq_nonneg (K*Δ)]
  have hFL (x : ℝ) (hx : x ∈ Icc a b) (y : ℝ) (hy : y ∈ Icc a b) :
      |f x-f y| ≤ (2*U/Δ+K)*|x-y| := by
    have hs : |s x-s y| ≤ (2*U/Δ)*|x-y| := interval_chord_lipschitz hab (f a) (f b) x y
    rw [show f x-f y = (s x-s y)+(r x-r y) by unfold r; ring]
    exact ((abs_add_le _ _).trans (add_le_add hs (hLip x hx y hy))).trans_eq (by ring)
  have hDiff := lipschitz_interval_integral_discrepancy μ ν hab.le hCDF f hf
    (show 0 ≤ 2*U/Δ+K by positivity) hFL
  apply hDiff.trans
  apply mul_le_mul_of_nonneg_left _ ((abs_nonneg _).trans (hCDF a ⟨le_rfl,hab.le⟩))
  change |f a|+3*(2*U/Δ+K)*Δ ≤ 42*Real.sqrt T+24*K*Δ
  rw [mul_assoc (3:ℝ),add_mul (2*U/Δ),div_mul_cancel₀ _ hΔ.ne']
  linarith only [hU',le_max_left |f a| |f b|]

theorem uniform_grid_integral_discrepancy_from_secants (ρ μ ν : Measure ℝ)
    [IsFiniteMeasure ρ] [IsFiniteMeasure μ] [IsFiniteMeasure ν]
    (hρ : ∀ᵐ x ∂ρ, x ∈ Ioc (-1:ℝ) 1)
    (hμ : ∀ᵐ x ∂μ, x ∈ Ioc (-1:ℝ) 1) (hν : ∀ᵐ x ∂ν, x ∈ Ioc (-1:ℝ) 1)
    {m : ℕ} (hm : 0 < m) {e p : ℝ} (he : 0 ≤ e) (hp : 0 < p)
    (hLo : ∀ {u v : ℝ}, -1 ≤ u → u ≤ v → v ≤ 1 → p*(v-u) ≤ ρ.real (Ioc u v))
    (hCDF : ∀ j : Fin m, let a := intervalGridPoint m j; let b := intervalGridPoint m ((j:ℕ)+1)
       ∀ u ∈ Icc a b, |ν.real (Ioc u b)-μ.real (Ioc u b)| ≤ e)
    (f : ℝ → ℝ) (hf : Continuous f) (K : Fin m → ℝ) (hK : ∀ j, 0 ≤ K j)
    (hLip : GridSecantBound m f K) :
    let Δ := intervalGridSpacing m
    |(∫ x,f x ∂ν)-(∫ x,f x ∂μ)| ≤
      e*(42*Real.sqrt ((m:ℝ)/(p*Δ)*(∫ x,(f x)^2 ∂ρ))+24*Δ*(∑ j,K j)) := by
  intro Δ
  let a (j : Fin m) := intervalGridPoint m j
  let b (j : Fin m) := intervalGridPoint m ((j:ℕ)+1)
  let F (τ : Measure ℝ) (j : Fin m) := ∫ x in Ioc (a j) (b j),f x ∂τ
  let T (j : Fin m) := ∫ x in Ioc (a j) (b j),(f x)^2 ∂ρ
  let U (j : Fin m) := Real.sqrt (T j/(p*Δ))
  have hΔ := interval_grid_spacing_pos hm
  have hLen (j : Fin m) : b j-a j = Δ := by
    unfold a b Δ
    rw [interval_grid_point_succ,add_sub_cancel_left]
  have hCell (j : Fin m) : |F ν j-F μ j| ≤ e*(42*U j+24*Δ*K j) := by
    have hab : a j < b j := sub_pos.mp ((hLen j).symm ▸ hΔ)
    have hlo {u v : ℝ} (hU : a j ≤ u) (hUV : u ≤ v) (hV : v ≤ b j) : p*(v-u) ≤ ρ.real (Ioc u v) :=
      hLo ((interval_grid_point_mem hm j.isLt.le).1.trans hU) hUV
        (hV.trans (interval_grid_point_mem hm (Nat.succ_le_of_lt j.isLt)).2)
    have h := interval_cell_integral_discrepancy_from_secant ρ μ ν hab hp (hK j) (hCDF j) @hlo f hf (hLip j)
    change |F ν j-F μ j| ≤ e*(42*Real.sqrt (T j/(p*(b j-a j)))+24*K j*(b j-a j)) at h
    rw [hLen j,show ∀ k : ℝ,24*k*Δ=24*Δ*k from fun k => by ring] at h
    exact h
  have hSumInt (τ : Measure ℝ) [IsFiniteMeasure τ] (hτ : ∀ᵐ x ∂τ, x ∈ Ioc (-1:ℝ) 1) :
      (∫ x,f x ∂τ) = ∑ j,F τ j := uniform_grid_integral_sum τ hτ hm f hf
  have hTu (j : Fin m) : (U j)^2 = T j/(p*Δ) :=
    Real.sq_sqrt (div_nonneg (integral_nonneg fun _ => sq_nonneg _) (by positivity))
  have hU : (∑ j,U j) ≤ Real.sqrt ((m:ℝ)/(p*Δ)*(∫ x,(f x)^2 ∂ρ)) := by
    have h := Finset.sum_mul_sq_le_sq_mul_sq Finset.univ (fun _ : Fin m => (1:ℝ)) U
    have hTsum : (∑ j,T j) = ∫ x,(f x)^2 ∂ρ :=
      (uniform_grid_integral_sum ρ hρ hm _ (hf.pow 2)).symm
    simp only [one_mul,one_pow,hTu,Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul,
      mul_one] at h
    rw [← Finset.sum_div,hTsum] at h
    apply Real.le_sqrt_of_sq_le
    exact h.trans_eq (by ring)
  rw [hSumInt ν hν,hSumInt μ hμ,← Finset.sum_sub_distrib]
  apply (Finset.abs_sum_le_sum_abs _ _).trans
  apply (Finset.sum_le_sum (fun j _ => hCell j)).trans
  rw [← Finset.mul_sum,Finset.sum_add_distrib,← Finset.mul_sum,← Finset.mul_sum]
  exact mul_le_mul_of_nonneg_left
    (add_le_add_left (mul_le_mul_of_nonneg_left hU (by norm_num)) _) he

end
end NeuralGeneralization.Agnostic
