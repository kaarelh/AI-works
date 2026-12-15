import NeuralGeneralization.AgnosticScalarLinkChaining

/-! A summable error for the scalar-link chain. The logarithm of the
number of adjacent grid pairs at level k is at most 24 · 3^k, while the
increment has size at most 9 / 2^k. A geometric choice of the exponential
parameter thus keeps the additive term of order √n in the sign sum. -/

namespace NeuralGeneralization.Agnostic
open BatchTwoActivation SquaredSampling Set

noncomputable section
set_option maxHeartbeats 1200000

namespace ScalarLinkChain

private theorem log_grid_scale (k : ℕ) :
    Real.log (4*(2:ℝ)^k+1) ≤ 4*(3/2:ℝ)^k := by
  induction k with
  | zero =>
    have h := Real.log_le_sub_one_of_pos (by norm_num : (0:ℝ) < 5)
    norm_num at h ⊢
    exact h
  | succ k ih =>
    have h := Real.log_le_log (by positivity : 0 < 4*(2:ℝ)^(k+1)+1)
      (show 4*(2:ℝ)^(k+1)+1 ≤ 2*(4*2^k+1) by rw [pow_succ]; linarith)
    rw [Real.log_mul (by norm_num) (by positivity)] at h
    rw [pow_succ (3/2:ℝ)]
    linarith only [h,ih,Real.log_le_sub_one_of_pos (by norm_num : (0:ℝ) < 2),
      one_le_pow₀ (n := k) (show (1:ℝ) ≤ 3/2 by norm_num)]

/-- A subquadratic bound on the logarithm of the grid cardinality.
Only its value at dyadic scales enters the sum. -/
theorem adjacent_grid_log_card (k : ℕ) :
    let m := (2:ℕ)^k
    Real.log ((Fintype.card (GridCode 1 m m × GridCode 1 (2*m) (2*m))):ℝ) ≤
      24*(m:ℝ)^2*((7/8:ℝ)^k)^2 := by
  intro m
  have hm : 1 ≤ (m:ℝ) := by unfold m; push_cast; exact one_le_pow₀ (by norm_num)
  simp only [Fintype.card_prod,card_gridCode,pow_one,Nat.cast_mul,Nat.cast_pow,Nat.cast_add,
    Nat.cast_ofNat,Nat.cast_one]
  rw [Real.log_mul (by positivity) (by positivity),Real.log_pow,Real.log_pow]
  push_cast
  have hLog : Real.log (4*(m:ℝ)+1) ≤ 4*(3/2:ℝ)^k := by
    unfold m
    push_cast
    exact log_grid_scale k
  have h₁ := (Real.log_le_log (by positivity : 0 < 2*(m:ℝ)+1)
    (show 2*(m:ℝ)+1 ≤ 4*(m:ℝ)+1 by linarith only [hm])).trans hLog
  have h₂ : Real.log (2*(2*(m:ℝ))+1) ≤ 4*(3/2:ℝ)^k := by
    rw [show 2*(2*(m:ℝ)) = 4*(m:ℝ) by ring]
    exact hLog
  calc
    _ ≤ 20*(m:ℝ)*(3/2:ℝ)^k := by
      nlinarith only [mul_le_mul_of_nonneg_left h₁ (show 0 ≤ (m:ℝ)+1 by positivity),
        mul_le_mul_of_nonneg_left h₂ (show 0 ≤ 2*(m:ℝ)+1 by positivity),
        mul_le_mul_of_nonneg_right hm (show 0 ≤ (3/2:ℝ)^k by positivity)]
    _ = 20*3^k := by unfold m; push_cast; rw [mul_assoc,← mul_pow]; norm_num
    _ ≤ 24*((2:ℝ)^2*(7/8:ℝ)^2)^k :=
      mul_le_mul (by norm_num) (pow_le_pow_left₀ (by norm_num) (by norm_num) k)
        (by positivity) (by norm_num)
    _ = _ := by
      unfold m
      push_cast
      rw [mul_pow,← pow_mul,← pow_mul,Nat.mul_comm 2 k,pow_mul,pow_mul,mul_assoc]

private theorem scalar_link_sign_sup_diff {U : Type*} [Nonempty U] {n : ℕ}
    (x : U → Fin n → ℝ) (ψ : ℝ → ℝ) {B : ℝ} (hB : ∀ u i, |ψ (x u i)| ≤ B)
    (j : Fin n) (ε η : Fin n → Bool) (hEq : ∀ i, i ≠ j → ε i = η i) :
    |scalarLinkSignSup x ψ ε-scalarLinkSignSup x ψ η| ≤ 2*B := by
  have hPt (u : U) :
      |signedScalarTotal (fun i => ψ (x u i)) ε-signedScalarTotal (fun i => ψ (x u i)) η| ≤ 2*B := by
    unfold signedScalarTotal
    rw [← Finset.sum_sub_distrib]
    simp_rw [← sub_mul]
    rw [Finset.sum_eq_single_of_mem j (Finset.mem_univ _) (fun i _ hij => by rw [hEq i hij,sub_self,zero_mul])]
    rw [abs_mul]
    have hS := abs_sub (cubeCoordinateSign (ε j)) (cubeCoordinateSign (η j))
    have hsign (b : Bool) : |cubeCoordinateSign b| = 1 := by cases b <;> norm_num [cubeCoordinateSign]
    simp only [hsign] at hS
    exact (mul_le_mul hS (hB u j) (abs_nonneg _) (by norm_num)).trans_eq (by ring)
  have hLe (u : U) (ε : Fin n → Bool) :
      |signedScalarTotal (fun i => ψ (x u i)) ε| ≤ scalarLinkSignSup x ψ ε :=
    le_envelope _ (fun u => signed_sum_abs_le _ (hB u) ε) u
  have hAbs (u : U) := (abs_abs_sub_abs_le_abs_sub _ _).trans (hPt u)
  have h1 : scalarLinkSignSup x ψ ε ≤ scalarLinkSignSup x ψ η+2*B := by
    apply envelope_le
    intro u
    linarith only [(abs_le.mp (hAbs u)).2,hLe u η]
  have h2 : scalarLinkSignSup x ψ η ≤ scalarLinkSignSup x ψ ε+2*B := by
    apply envelope_le
    intro u
    linarith only [(abs_le.mp (hAbs u)).1,hLe u ε]
  exact abs_le.mpr ⟨by linarith only [h2],by linarith only [h1]⟩

private theorem family_bound {U I : Type*} [Nonempty U] [Fintype I] [Nonempty I]
    {n : ℕ} (hn : 0 < n) (x : U → Fin n → ℝ) (hx : ∀ u j, |x u j| ≤ 1)
    (ψ : I → ℝ → ℝ) (h0 : ∀ i, ψ i 0 = 0)
    (hLip : ∀ i v w, |ψ i v-ψ i w| ≤ 2*|v-w|)
    {m b : ℝ} (hm : 0 < m) (hb0 : 0 < b) (hCard : Real.log (Fintype.card I) ≤ 24*m^2*b^2)
    (hEnv : ∀ i u j, |ψ i (x u j)| ≤ 9/m) :
    finiteMean (fun ε => envelope (fun i => scalarLinkSignSup x (ψ i) ε)) ≤
      4*finiteMean (scalarLinkSignSup x id)+65*b*Real.sqrt n := by
  let D := Real.sqrt (n:ℝ)
  let B := 9/m
  let t := m^2*b/D
  have hD : 0 < D := Real.sqrt_pos.mpr (Nat.cast_pos.mpr hn)
  have hD2 : D^2 = (n:ℝ) := Real.sq_sqrt (Nat.cast_nonneg n)
  have hb : 0 ≤ B := by unfold B; positivity
  have ht : 0 < t := by unfold t; positivity
  have hMean (i : I) : finiteMean (scalarLinkSignSup x (ψ i)) ≤ 4*finiteMean (scalarLinkSignSup x id) := by
    let ϕ := fun w => ψ i w/2
    have hϕ : ∀ v w, |ϕ v-ϕ w| ≤ |v-w| := by
      intro v w
      dsimp [ϕ]
      rw [← sub_div,abs_div,abs_of_pos (by norm_num : 0 < (2:ℝ)),div_le_iff₀ (by norm_num : 0 < (2:ℝ))]
      linarith only [hLip i v w]
    have h := absolute_rademacher_contraction n ϕ (by simp [ϕ,h0]) hϕ x hx
    have he (ε : Fin n → Bool) : scalarLinkSignSup x (ψ i) ε ≤ 2*scalarLinkSignSup x ϕ ε := by
      let f (u : U) := signedScalarTotal (fun j => ϕ (x u j)) ε
      let g (u : U) := signedScalarTotal (fun j => ψ i (x u j)) ε
      have hg (u : U) : g u = 2*f u := by
        unfold f g signedScalarTotal ϕ
        rw [Finset.mul_sum]
        apply Finset.sum_congr rfl
        intro j _
        ring
      have hBound (u : U) : |g u| ≤ (n:ℝ)*(9/m) := signed_sum_abs_le _ (hEnv i u) ε
      have hf (u : U) : |f u| ≤ (n:ℝ)*(9/m)/2 := by
        have hh := hBound u
        rw [hg,abs_mul,abs_of_nonneg (by norm_num : 0 ≤ (2:ℝ))] at hh
        linarith only [hh]
      change envelope g ≤ 2*envelope f
      apply envelope_le
      intro u
      rw [hg,abs_mul,abs_of_nonneg (by norm_num : 0 ≤ (2:ℝ))]
      exact mul_le_mul_of_nonneg_left (le_envelope f hf u) (by norm_num)
    apply (finiteMean_mono (g := fun ε => 2*scalarLinkSignSup x ϕ ε) he).trans
    rw [finiteMean_mul]
    change finiteMean (scalarLinkSignSup x ϕ) ≤ 2*finiteMean (scalarLinkSignSup x id) at h
    linarith only [h]
  have h := finite_sign_bounded_difference_max (fun i => scalarLinkSignSup x (ψ i))
    (show 0 ≤ 2*B by positivity) ht
    (fun i ε => envelope_nonneg _ fun u => signed_sum_abs_le _ (hEnv i u) ε)
    hMean (fun i j ε η h => scalar_link_sign_sup_diff x (ψ i) (hEnv i) j ε η h)
  refine h.trans ?_
  apply add_le_add_right
  apply (div_le_iff₀ ht).2
  have hErr : t^2*((n:ℝ)*(2*B)^2/4)/2 = (81/2)*m^2*b^2 := by
    rw [← hD2]
    unfold t B
    field_simp
    ring
  have hR : 65*b*D*t = 65*m^2*b^2 := by unfold t; field_simp
  rw [hErr,hR]
  linarith only [hCard,mul_nonneg (sq_nonneg m) (sq_nonneg b)]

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
    {m : ℕ} (hm : 0 < m) {b : ℝ} (hb : 0 < b)
    (hLog : Real.log ((Fintype.card (GridCode 1 m m × GridCode 1 (2*m) (2*m))):ℝ) ≤
      24*(m:ℝ)^2*b^2) :
    rawSignRadius (fun (p : UnitLipschitzLink × U) i => (scalarNetApprox (2*m) p.1).val (x p.2 i)) ≤
      rawSignRadius (fun (p : UnitLipschitzLink × U) i => (scalarNetApprox m p.1).val (x p.2 i))+
        (4*rawSignRadius x+65*b*Real.sqrt n) := by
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
  have hCard : Real.log (Fintype.card I) ≤ 24*(m:ℝ)^2*b^2 := by
    apply (Real.log_le_log (Nat.cast_pos.mpr Fintype.card_pos) _).trans hLog
    exact_mod_cast Fintype.card_le_of_injective (fun c : I => c.val) Subtype.val_injective
  have hBound (c : I) (u : U) (i : Fin n) : |ψ c (x u i)| ≤ 9/(m:ℝ) := c.property _ (hx u i)
  have h := family_bound hn x hx ψ (fun c => by simp [ψ,(scalarLinkRep _ _).property.2])
    hLip (Nat.cast_pos.mpr hm) hb hCard hBound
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

end ScalarLinkChain
open ScalarLinkChain

/-- Each dyadic increment costs four times the original complexity plus
a geometrically decreasing error. -/
theorem scalar_link_sum_summable {U : Type*} [Nonempty U] {n : ℕ} (hn : 0 < n)
    (x : U → Fin n → ℝ) (hx : ∀ u i, |x u i| ≤ 1) (k : ℕ) :
    rawSignRadius (fun (p : UnitLipschitzLink × U) i => p.1.val (x p.2 i)) ≤
      ((4:ℝ)*(k+1))*rawSignRadius x+585*Real.sqrt n+6*(n:ℝ)/(2:ℝ)^k := by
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
  have hA (k : ℕ) : A (2^k) ≤ 4*((k:ℝ)+1)*rawSignRadius x+
      (585-520*(7/8:ℝ)^k)*Real.sqrt n := by
    induction k with
    | zero =>
      unfold T at hBase
      norm_num
      linarith only [hBase]
    | succ k ih =>
      have h := scalar_net_radius_change hn x hx (show 0 < (2:ℕ)^k by positivity)
        (show 0 < (7/8:ℝ)^k by positivity) (adjacent_grid_log_card k)
      rw [show 2^(k+1) = 2*(2:ℕ)^k by rw [pow_succ,mul_comm]]
      change A (2*(2:ℕ)^k) ≤ _
      have hh : A (2*(2:ℕ)^k) ≤ A (2^k)+(4*rawSignRadius x+65*(7/8:ℝ)^k*Real.sqrt n) := h
      push_cast
      rw [pow_succ (7/8:ℝ)]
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
  change A m ≤ _ at h
  linarith only [h, show 0 ≤ (7/8:ℝ)^k*Real.sqrt n by positivity]

/-- The normalized bound for absolute sign suprema. -/
theorem scalar_link_absolute_rademacher {U : Type*} [Nonempty U] {n : ℕ}
    (hn : 2 ≤ n) (x : U → Fin n → ℝ) (hx : ∀ u i, |x u i| ≤ 1) :
    rawSignRadius (fun (p : UnitLipschitzLink × U) i => p.1.val (x p.2 i))/(n:ℝ) ≤
      600*Real.log (2*(n:ℝ))^(3/2:ℝ)*(rawSignRadius x/(n:ℝ)) + 600/Real.sqrt n := by
  let k := Nat.clog 2 n
  have hnR : 2 ≤ (n:ℝ) := by exact_mod_cast hn
  have hn0 : 0 < n := by omega
  have hn1 : 1 < n := hn
  have hk : 0 < k := Nat.clog_pos (by decide) hn1
  have hK : (1:ℝ) ≤ k := by exact_mod_cast hk
  have h2 : (1:ℝ)/2 ≤ Real.log 2 := by
    have h := Real.log_le_sub_one_of_pos (show 0 < (2:ℝ)⁻¹ by positivity)
    rw [Real.log_inv] at h
    norm_num at h ⊢
    linarith only [h]
  have hkL : (k:ℝ) ≤ 2*Real.log (n:ℝ)+1 := by
    have hpow : (2:ℝ)^(k-1) < (n:ℝ) := by
      exact_mod_cast Nat.pow_pred_clog_lt_self (b := 2) (by decide) hn1
    have hlog := Real.log_le_log (by positivity : 0 < (2:ℝ)^(k-1)) hpow.le
    rw [Real.log_pow,Nat.cast_sub hk,Nat.cast_one] at hlog
    linarith only [hlog,mul_le_mul_of_nonneg_right h2 (sub_nonneg.mpr hK)]
  have hL : 1 ≤ Real.log (2*(n:ℝ)) := by
    rw [Real.log_mul (by norm_num) (by positivity)]
    linarith only [h2,Real.log_le_log (by norm_num) hnR]
  have hPL : Real.log (2*(n:ℝ)) ≤ Real.log (2*(n:ℝ))^(3/2:ℝ) := by
    simpa only [Real.rpow_one] using Real.rpow_le_rpow_of_exponent_le hL
      (show (1:ℝ) ≤ 3/2 by norm_num)
  have hC : 4*((k:ℝ)+1) ≤ 600*Real.log (2*(n:ℝ))^(3/2:ℝ) := by
    have hmul := Real.log_mul (by norm_num : (2:ℝ) ≠ 0) (by positivity : (n:ℝ) ≠ 0)
    linarith only [hkL,h2,hmul,hPL,hL]
  have hR := scalar_link_sum_summable hn0 x hx k
  have hE : 6*(n:ℝ)/(2:ℝ)^k ≤ 6 := by
    apply (div_le_iff₀ (by positivity)).mpr
    exact mul_le_mul_of_nonneg_left
      (by exact_mod_cast Nat.le_pow_clog (b := 2) (by decide) n) (by norm_num)
  have hD : 1 ≤ Real.sqrt n := Real.one_le_sqrt.mpr (by linarith only [hnR])
  have hDN : 0 < Real.sqrt n := zero_lt_one.trans_le hD
  have hD2 := Real.sq_sqrt (Nat.cast_nonneg (α := ℝ) n)
  apply (div_le_iff₀ (by positivity : 0 < (n:ℝ))).mpr
  rw [add_mul,mul_assoc,div_mul_cancel₀ _ (by positivity)]
  have hEq : 600 / Real.sqrt n * (n:ℝ) = 600 * Real.sqrt n := by
    conv_lhs => rhs; rw [← hD2]
    field_simp
  rw [hEq]
  linarith only [hR,hE,hD,mul_le_mul_of_nonneg_right hC (raw_sign_radius_nonneg x hx)]

/-- The ordinary empirical Rademacher complexity, using the supremum of
the signed sum without an absolute value and normalization by n. -/
def empiricalSignComplexity {U : Type*} {n : ℕ} (x : U → Fin n → ℝ) : ℝ :=
  finiteMean (fun ε => processSup (fun u => signedScalarTotal (x u) ε))/(n:ℝ)

/-- The unknown scalar Lipschitz link lemma with C = 600. The indexing
types may be arbitrary. The link family may, in particular, contain every
function vanishing at zero and one-Lipschitz on the closed unit interval.
Its values outside the interval are immaterial. -/
theorem unknown_scalar_lipschitz_link {U T : Type*} [Nonempty U] [Nonempty T] {n : ℕ}
    (hn : 2 ≤ n) (x : U → Fin n → ℝ) (hx : ∀ u i, |x u i| ≤ 1)
    (hSym : ∀ u, ∃ v, ∀ i, x v i = -x u i)
    (ψ : T → ℝ → ℝ) (h0 : ∀ t, ψ t 0 = 0)
    (hLip : ∀ t a b, |a| ≤ 1 → |b| ≤ 1 → |ψ t a-ψ t b| ≤ |a-b|) :
    empiricalSignComplexity (fun (p : T × U) i => ψ p.1 (x p.2 i)) ≤
      600*Real.log (2*(n:ℝ))^(3/2:ℝ)*empiricalSignComplexity x + 600/Real.sqrt n := by
  let clip (a : ℝ) := min (max a (-1)) 1
  have hc : LipschitzWith 1 clip := (LipschitzWith.id.max_const (-1)).min_const 1
  have hclip (a : ℝ) : |clip a| ≤ 1 :=
    abs_le.mpr ⟨le_min (le_max_right _ _) (by norm_num), min_le_right _ _⟩
  have hId (a : ℝ) (ha : |a| ≤ 1) : clip a = a := by
    obtain ⟨h₁,h₂⟩ := abs_le.mp ha
    unfold clip
    rw [max_eq_left h₁,min_eq_left h₂]
  let extLink (t : T) : UnitLipschitzLink :=
    ⟨fun a => ψ t (clip a), LipschitzWith.of_dist_le_mul (by
      intro a b
      rw [Real.dist_eq]
      apply (hLip t _ _ (hclip a) (hclip b)).trans
      rw [← Real.dist_eq]
      exact hc.dist_le_mul a b), by simp only [hId 0 (by norm_num),h0]⟩
  have hIn : rawSignRadius x/(n:ℝ) ≤ empiricalSignComplexity x := by
    apply div_le_div_of_nonneg_right _ (Nat.cast_nonneg n)
    apply finiteMean_mono
    intro ε
    let g (u : U) := signedScalarTotal (x u) ε
    have hbound (u : U) : g u ≤ (n:ℝ)*1 :=
      (le_abs_self _).trans (signed_sum_abs_le _ (hx u) ε)
    apply envelope_le
    intro u
    obtain ⟨v,hv⟩ := hSym u
    have hneg : g v = -g u := by
      simp only [g,signedScalarTotal,hv,mul_neg,Finset.sum_neg_distrib]
    change |g u| ≤ processSup g
    exact abs_le'.mpr ⟨le_processSup g hbound u, hneg ▸ le_processSup g hbound v⟩
  have hOut : empiricalSignComplexity (fun (p : T × U) i => ψ p.1 (x p.2 i)) ≤
      rawSignRadius (fun (p : UnitLipschitzLink × U) i => p.1.val (x p.2 i))/(n:ℝ) := by
    apply div_le_div_of_nonneg_right _ (Nat.cast_nonneg n)
    apply finiteMean_mono
    intro ε
    apply processSup_le
    intro p
    let g (q : UnitLipschitzLink × U) := signedScalarTotal (fun i => q.1.val (x q.2 i)) ε
    have hb (q : UnitLipschitzLink × U) : |g q| ≤ (n:ℝ)*1 :=
      signed_sum_abs_le _ (fun i => (unit_link_abs_le _ _).trans (hx q.2 i)) ε
    have he : signedScalarTotal (fun i => ψ p.1 (x p.2 i)) ε = g (extLink p.1,p.2) := by
      simp only [g,extLink,hId _ (hx p.2 _)]
    rw [he]
    exact (le_abs_self _).trans (le_envelope g hb _)
  apply (hOut.trans (scalar_link_absolute_rademacher hn x hx)).trans
  exact add_le_add (mul_le_mul_of_nonneg_left hIn (by
    have h2 : (2:ℝ) ≤ n := by exact_mod_cast hn
    have hL : 0 ≤ Real.log (2*(n:ℝ)) := Real.log_nonneg (by linarith only [h2])
    positivity)) le_rfl


end
end NeuralGeneralization.Agnostic
