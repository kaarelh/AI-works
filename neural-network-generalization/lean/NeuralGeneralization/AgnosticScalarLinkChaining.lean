import NeuralGeneralization.AgnosticScalarLinkProcess

/-! A logarithmic unknown-link Rademacher bound using internal scalar nets. -/
namespace NeuralGeneralization.Agnostic
open BatchTwoActivation SquaredSampling Set

noncomputable section

def rawSignRadius {U : Type*} {n : ℕ} (x : U → Fin n → ℝ) : ℝ :=
  finiteMean (fun ε => envelope (fun u => signedScalarTotal (x u) ε))

theorem raw_sign_radius_nonneg {U : Type*} [Nonempty U] {n : ℕ}
    (x : U → Fin n → ℝ) {B : ℝ} (hB : ∀ u i, |x u i| ≤ B) : 0 ≤ rawSignRadius x := by
  exact finiteMean_nonneg fun ε => envelope_nonneg _ fun u => signed_sum_abs_le _ (hB u) ε

private def scalarNetApprox (m : ℕ) (φ : UnitLipschitzLink) :=
  scalarLinkRep m (scalarLinkCode m φ)

private def ScalarNetAdjacent (m : ℕ) :=
  {c : GridCode 1 m m × GridCode 1 (2*m) (2*m) //
    ∀ t : ℝ, |t| ≤ 1 → |(scalarLinkRep (2*m) c.2).val t-(scalarLinkRep m c.1).val t| ≤ 9/(m:ℝ)}

private def scalarNetAdjacentIndex {m : ℕ} (hm : 0 < m) (φ : UnitLipschitzLink) :
    ScalarNetAdjacent m := by
  refine ⟨(scalarLinkCode m φ,scalarLinkCode (2*m) φ),?_⟩
  intro t ht
  have h₁ := scalar_link_internal_cover m hm φ t ht
  have h₂ := scalar_link_internal_cover (2*m) (by omega) φ t ht
  rw [abs_sub_comm] at h₂
  push_cast at h₂
  have h := abs_add_le ((scalarNetApprox (2*m) φ).val t-φ.val t)
    (φ.val t-(scalarNetApprox m φ).val t)
  change |(scalarNetApprox (2*m) φ).val t-(scalarNetApprox m φ).val t| ≤ _
  rw [sub_add_sub_cancel] at h
  refine h.trans ((add_le_add h₂ h₁).trans_eq ?_)
  field_simp
  ring

private theorem scalar_net_radius_change {U : Type*} [Nonempty U] {n : ℕ}
    (hn : 0 < n) (x : U → Fin n → ℝ) (hx : ∀ u i, |x u i| ≤ 1)
    {m : ℕ} (hm : 0 < m) :
    rawSignRadius (fun (p : UnitLipschitzLink × U) i => (scalarNetApprox (2*m) p.1).val (x p.2 i)) ≤
      rawSignRadius (fun (p : UnitLipschitzLink × U) i => (scalarNetApprox m p.1).val (x p.2 i))+
        (4*rawSignRadius x+65*Real.sqrt n) := by
  classical
  let I := ScalarNetAdjacent m
  letI : Fintype I := by unfold I ScalarNetAdjacent; infer_instance
  letI : Nonempty I := ⟨scalarNetAdjacentIndex hm default⟩
  let ψ (c : I) (t : ℝ) := (scalarLinkRep (2*m) c.val.2).val t-(scalarLinkRep m c.val.1).val t
  have hLip (c : I) (t v : ℝ) : |ψ c t-ψ c v| ≤ 2*|t-v| := by
    let p := scalarLinkRep (2*m) c.val.2
    let q := scalarLinkRep m c.val.1
    have he : ψ c t-ψ c v = (p.val t-p.val v)-(q.val t-q.val v) := by unfold ψ p q; ring
    rw [he]
    exact (abs_sub _ _).trans ((add_le_add (unit_link_lipschitz p t v) (unit_link_lipschitz q t v)).trans_eq (by ring))
  have hCard : Real.log (Fintype.card I) ≤ 24*(m:ℝ)^2 := by
    apply (Real.log_le_log (Nat.cast_pos.mpr Fintype.card_pos) _).trans (scalar_link_two_grid_log_card hm)
    exact_mod_cast Fintype.card_le_of_injective (fun c : I => c.val) Subtype.val_injective
  have hBound (c : I) (u : U) (i : Fin n) : |ψ c (x u i)| ≤ 9/(m:ℝ) := c.property _ (hx u i)
  have h := scalar_link_sign_family_bound hn x hx ψ (fun c => by simp [ψ,(scalarLinkRep _ _).property.2])
    hLip (Nat.cast_pos.mpr hm) hCard hBound
  apply (finiteMean_mono (g := fun ε => envelope (fun (p : UnitLipschitzLink × U) =>
    signedScalarTotal (fun i => (scalarNetApprox m p.1).val (x p.2 i)) ε) +
      envelope (fun c : I => scalarLinkSignSup x (ψ c) ε)) ?_).trans
  · rw [finiteMean_add]
    exact add_le_add_right h _
  · intro ε
    apply envelope_le
    intro p
    let c : I := scalarNetAdjacentIndex hm p.1
    let a (u : U) := signedScalarTotal (fun i => ψ c (x u i)) ε
    let F (p : UnitLipschitzLink × U) := signedScalarTotal
      (fun i => (scalarNetApprox m p.1).val (x p.2 i)) ε
    have hEq : signedScalarTotal (fun j => (scalarNetApprox (2*m) p.1).val (x p.2 j)) ε =
        F p+a p.2 := by
      unfold F a ψ
      simp only [signedScalarTotal]
      rw [← Finset.sum_add_distrib]
      apply Finset.sum_congr rfl
      intro j _
      change _ = cubeCoordinateSign (ε j)*(scalarNetApprox m p.1).val (x p.2 j)+
        cubeCoordinateSign (ε j)*((scalarNetApprox (2*m) p.1).val (x p.2 j)-
          (scalarNetApprox m p.1).val (x p.2 j))
      ring
    rw [hEq]
    apply (abs_add_le _ _).trans
    apply add_le_add
    · exact le_envelope F (fun q => signed_sum_abs_le _
        (fun j => (unit_link_abs_le _ _).trans (hx q.2 j)) ε) p
    · have ha := le_envelope a (fun q => signed_sum_abs_le _ (hBound c q) ε) p.2
      change |a p.2| ≤ scalarLinkSignSup x (ψ c) ε at ha
      apply ha.trans
      apply (le_abs_self _).trans
      exact le_envelope (fun j : I => scalarLinkSignSup x (ψ j) ε) (B := (n:ℝ)*(9/(m:ℝ)))
        (fun j => by
          unfold scalarLinkSignSup
          have hmB : ∀ q : U, |signedScalarTotal (fun i => ψ j (x q i)) ε| ≤ (n:ℝ)*(9/(m:ℝ)) :=
            fun q => signed_sum_abs_le _ (hBound j q) ε
          rw [abs_of_nonneg (envelope_nonneg _ hmB)]
          exact envelope_le _ hmB) c

theorem scalar_link_rademacher_sum_bound {U : Type*} [Nonempty U] {n : ℕ} (hn : 0 < n)
    (x : U → Fin n → ℝ) (hx : ∀ u i, |x u i| ≤ 1) (k : ℕ) :
    rawSignRadius (fun (p : UnitLipschitzLink × U) i => p.1.val (x p.2 i)) ≤
      ((4:ℝ)*(k+1))*rawSignRadius x+(65*(k+1))*Real.sqrt n+6*(n:ℝ)/(2:ℝ)^k := by
  classical
  let A (m : ℕ) := rawSignRadius (fun (p : UnitLipschitzLink × U) i => (scalarNetApprox m p.1).val (x p.2 i))
  let T := 4*rawSignRadius x+65*Real.sqrt n
  have hBase : A 1 ≤ T := by
    let J := GridCode 1 1 1 × GridCode 1 (2*1) (2*1)
    let φ (j : J) := (scalarLinkRep 1 j.1).val
    have hcard : Real.log (Fintype.card J) ≤ 24*(1:ℝ)^2 :=
      by simpa only [Nat.cast_one] using scalar_link_two_grid_log_card (m := 1) (by decide)
    have hEnv (j : J) (u : U) (i : Fin n) : |φ j (x u i)| ≤ 9/(1:ℝ) :=
      ((unit_link_abs_le _ _).trans (hx u i)).trans (by norm_num)
    have h := scalar_link_sign_family_bound hn x hx φ (fun j => (scalarLinkRep 1 j.1).property.2)
      (fun j t v => (unit_link_lipschitz _ _ _).trans (le_mul_of_one_le_left (abs_nonneg _) (by norm_num)))
      (by norm_num : (0:ℝ) < 1) hcard hEnv
    apply (finiteMean_mono (g := fun ε => envelope (fun j : J => scalarLinkSignSup x (φ j) ε)) ?_).trans h
    intro ε
    apply envelope_le
    intro p
    let j : J := (scalarLinkCode 1 p.1,fun _ => 0)
    have hb (i : J) (u : U) : |signedScalarTotal (fun a => φ i (x u a)) ε| ≤ (n:ℝ)*(9/(1:ℝ)) :=
      signed_sum_abs_le _ (hEnv i u) ε
    have h₁ := le_envelope _ (hb j) p.2
    have h₂ := le_envelope (fun i : J => scalarLinkSignSup x (φ i) ε)
      (B := (n:ℝ)*(9/(1:ℝ))) (fun i => by
        unfold scalarLinkSignSup
        rw [abs_of_nonneg (envelope_nonneg _ (hb i))]
        exact envelope_le _ (hb i)) j
    exact h₁.trans ((le_abs_self _).trans h₂)
  have hA (k : ℕ) : A (2^k) ≤ ((k:ℝ)+1)*T := by
    induction k with
    | zero => simpa using hBase
    | succ k ih =>
      have h := scalar_net_radius_change hn x hx (show 0 < (2:ℕ)^k by positivity)
      rw [show 2^(k+1) = 2*(2:ℕ)^k by rw [pow_succ,mul_comm]]
      change A (2*(2:ℕ)^k) ≤ _
      have hh : A (2*(2:ℕ)^k) ≤ A (2^k)+T := h
      push_cast
      linarith only [hh,ih]
  let m := (2:ℕ)^k
  have hm : 0 < m := by unfold m; positivity
  have hFinal : rawSignRadius (fun (p : UnitLipschitzLink × U) i => p.1.val (x p.2 i)) ≤ A m+(n:ℝ)*(6/(m:ℝ)) := by
    apply (finiteMean_mono (g := fun ε => envelope (fun (p : UnitLipschitzLink × U) =>
      signedScalarTotal (fun i => (scalarNetApprox m p.1).val (x p.2 i)) ε)+(n:ℝ)*(6/(m:ℝ))) ?_).trans
    · rw [finiteMean_add,finiteMean_const]
      exact le_rfl
    · intro ε
      apply envelope_le
      intro p
      let g (p : UnitLipschitzLink × U) := signedScalarTotal (fun i => (scalarNetApprox m p.1).val (x p.2 i)) ε
      let f := signedScalarTotal (fun i => p.1.val (x p.2 i)) ε
      have he : f-g p = signedScalarTotal (fun i =>
          p.1.val (x p.2 i)-(scalarNetApprox m p.1).val (x p.2 i)) ε := by
        unfold f g signedScalarTotal
        rw [← Finset.sum_sub_distrib]
        simp only [mul_sub]
      have hd : |f-g p| ≤ (n:ℝ)*(6/(m:ℝ)) := he ▸ signed_sum_abs_le _
        (fun i => scalar_link_internal_cover m hm p.1 _ (hx p.2 i)) ε
      have hE := le_envelope g (fun q => signed_sum_abs_le _
        (fun i => (unit_link_abs_le _ _).trans (hx q.2 i)) ε) p
      change |f| ≤ envelope g+_
      have hh := abs_add_le (g p) (f-g p)
      rw [add_sub_cancel] at hh
      linarith only [hh,hE,hd]
  apply hFinal.trans
  have hLast : (n:ℝ)*(6/(m:ℝ)) = 6*(n:ℝ)/(2:ℝ)^k := by
    unfold m
    push_cast
    ring
  rw [hLast]
  change _ ≤ _
  have h := hA k
  unfold T at h
  change A m ≤ _ at h
  linarith only [h]

end
end NeuralGeneralization.Agnostic
