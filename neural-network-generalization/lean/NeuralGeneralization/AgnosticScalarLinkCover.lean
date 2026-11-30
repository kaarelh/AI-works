import NeuralGeneralization.AgnosticFiniteCover

/-! Internal covers of the scalar Lipschitz links used in the adaptive capacity bound. -/
namespace NeuralGeneralization.Agnostic
open Set

noncomputable section

def UnitLipschitzLink := {φ : ℝ → ℝ // LipschitzWith 1 φ ∧ φ 0 = 0}

def zeroUnitLipschitzLink : UnitLipschitzLink :=
  ⟨fun _ => 0,(LipschitzWith.const (0:ℝ)).weaken (by norm_num),rfl⟩

instance : Inhabited UnitLipschitzLink := ⟨zeroUnitLipschitzLink⟩

theorem unit_link_lipschitz (φ : UnitLipschitzLink) (x y : ℝ) :
    |φ.val x-φ.val y| ≤ |x-y| := by
  simpa only [Real.dist_eq,NNReal.coe_one,one_mul] using φ.property.1.dist_le_mul x y

theorem unit_link_abs_le (φ : UnitLipschitzLink) (x : ℝ) : |φ.val x| ≤ |x| := by
  simpa only [φ.property.2,sub_zero] using unit_link_lipschitz φ x 0

private theorem scalar_link_grid_cover (m : ℕ) (hm : 0 < m) (φ : UnitLipschitzLink) :
    ∃ c : GridCode 1 m m, ∀ x : ℝ, |x| ≤ 1 →
      |φ.val x-gridCenter (1/(m:ℝ)) c (fun _ : Fin 1 => x)| ≤ 3/(m:ℝ) := by
  have hmR : 0 < (m:ℝ) := Nat.cast_pos.mpr hm
  let f := fun x : Fin 1 → ℝ => φ.val (x 0)
  obtain ⟨c,hc⟩ := cube_grid_covers (d := 1) (q := m) (B := m) hm
    (one_div_pos.mpr hmR) zero_le_one f (by
      intro x hx
      unfold f
      rw [one_div,inv_mul_cancel₀ hmR.ne']
      exact (unit_link_abs_le φ (x 0)).trans (hx 0)) (by
      intro x y _ _
      rw [one_mul]
      exact (unit_link_lipschitz φ (x 0) (y 0)).trans
        (by rw [← Real.dist_eq]; exact dist_le_pi_dist x y 0))
  refine ⟨c,?_⟩
  intro x hx
  have h := hc (fun _ => x) (fun _ => hx)
  change |φ.val x-gridCenter (1/(m:ℝ)) c (fun _ : Fin 1 => x)| ≤ 1*(2/(m:ℝ))+1/(m:ℝ) at h
  exact h.trans_eq (by ring)

def scalarLinkCode (m : ℕ) (φ : UnitLipschitzLink) : GridCode 1 m m :=
  if h : 0 < m then (scalar_link_grid_cover m h φ).choose else fun _ => 0

def scalarLinkRep (m : ℕ) (c : GridCode 1 m m) : UnitLipschitzLink := by
  classical
  exact if h : ∃ φ, scalarLinkCode m φ = c then h.choose else zeroUnitLipschitzLink

theorem scalar_link_internal_cover (m : ℕ) (hm : 0 < m) (φ : UnitLipschitzLink) (x : ℝ)
    (hx : |x| ≤ 1) :
    |φ.val x-(scalarLinkRep m (scalarLinkCode m φ)).val x| ≤ 6/(m:ℝ) := by
  have hChoice (ψ : UnitLipschitzLink) :
      |ψ.val x-gridCenter (1/(m:ℝ)) (scalarLinkCode m ψ) (fun _ : Fin 1 => x)| ≤ 3/(m:ℝ) := by
    unfold scalarLinkCode
    rw [dif_pos hm]
    exact (scalar_link_grid_cover m hm ψ).choose_spec x hx
  let c := scalarLinkCode m φ
  let ψ := scalarLinkRep m c
  have hCode : scalarLinkCode m ψ = c := by
    have h : ∃ ψ, scalarLinkCode m ψ = c := ⟨φ,rfl⟩
    unfold ψ scalarLinkRep
    rw [dif_pos h]
    exact h.choose_spec
  have h := hChoice ψ
  rw [hCode] at h
  let y := gridCenter (1/(m:ℝ)) c (fun _ : Fin 1 => x)
  change |ψ.val x-y| ≤ 3/(m:ℝ) at h
  have hf : |φ.val x-y| ≤ 3/(m:ℝ) := hChoice φ
  change |φ.val x-ψ.val x| ≤ _
  calc
    _ = |(φ.val x-y)-(ψ.val x-y)| := by congr 1; ring
    _ ≤ |φ.val x-y|+|ψ.val x-y| := abs_sub _ _
    _ ≤ _ := (add_le_add hf h).trans_eq (by ring)

theorem scalar_link_two_grid_log_card {m : ℕ} (hm : 0 < m) :
    Real.log ((Fintype.card (GridCode 1 m m × GridCode 1 (2*m) (2*m))):ℝ) ≤
      24*(m:ℝ)^2 := by
  have hm₁ : 1 ≤ (m:ℝ) := by exact_mod_cast hm
  simp only [Fintype.card_prod,card_gridCode,pow_one,Nat.cast_mul,Nat.cast_pow,Nat.cast_add,
    Nat.cast_ofNat,Nat.cast_one]
  rw [Real.log_mul (by positivity) (by positivity),Real.log_pow,Real.log_pow]
  push_cast
  have h₁ := Real.log_le_sub_one_of_pos (show 0 < 2*(m:ℝ)+1 by positivity)
  have h₂ := Real.log_le_sub_one_of_pos (show 0 < 2*(2*(m:ℝ))+1 by positivity)
  nlinarith only [mul_le_mul_of_nonneg_left h₁ (show 0 ≤ (m:ℝ)+1 by positivity),
    mul_le_mul_of_nonneg_left h₂ (show 0 ≤ 2*(m:ℝ)+1 by positivity),
    mul_le_mul_of_nonneg_left hm₁ (show 0 ≤ (m:ℝ) by positivity)]

end
end NeuralGeneralization.Agnostic
