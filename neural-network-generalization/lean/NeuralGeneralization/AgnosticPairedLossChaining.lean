import NeuralGeneralization.AgnosticDyadicSupCover
import NeuralGeneralization.AgnosticRademacherChainingTail
import NeuralGeneralization.AgnosticSquaredLossLocalization

/-! Tails of paired squared loss on a pooled small-risk class. -/

namespace NeuralGeneralization.Agnostic
open SquaredSampling
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 2700000

private theorem sqrt_add_le {a b : ℝ} (ha : 0 ≤ a) (hb : 0 ≤ b) :
    Real.sqrt (a+b) ≤ Real.sqrt a+Real.sqrt b := by
  apply (sq_le_sq₀ (Real.sqrt_nonneg _) (by positivity)).mp
  rw [Real.sq_sqrt (add_nonneg ha hb)]
  nlinarith only [Real.sq_sqrt ha,Real.sq_sqrt hb,mul_nonneg (Real.sqrt_nonneg a) (Real.sqrt_nonneg b)]

private theorem sum_inverse_two_powers_le (L : ℕ) :
    (∑ k ∈ Finset.range L, 1/(2:ℝ)^k) ≤ 2 := by
  have hs : (∑ k ∈ Finset.range L, (1/2:ℝ)^k) = 2-2*(1/2:ℝ)^L := by
    induction L with
    | zero => norm_num
    | succ k ih =>
      rw [Finset.sum_range_succ,ih,pow_succ]
      ring
  simp_rw [← one_div_pow]
  rw [hs]
  exact sub_le_self _ (by positivity)

private theorem coverIncrement_sqrt_le {B κ J R u E : ℝ} (hB : 0 < B)
    (hκ : 0 ≤ κ) (hJ : 0 ≤ J) (hR : 0 ≤ R) (hu : 0 ≤ u) (hE : 0 ≤ E)
    (k : ℕ) (hBound : E ≤ 5120*(κ/B)^2*(4:ℝ)^k*J^2) :
    Real.sqrt (2*(144*R*B^2/(4:ℝ)^k)*(E+u)) ≤
      2048*κ*J*Real.sqrt R+(32*B*Real.sqrt u*Real.sqrt R)/(2:ℝ)^k := by
  let V := 144*R*B^2/(4:ℝ)^k
  have hV : 0 ≤ V := by unfold V; positivity
  have hA : 0 ≤ 2*V*E := by positivity
  have hU : 0 ≤ 2*V*u := by positivity
  rw [mul_add]
  apply (sqrt_add_le hA hU).trans
  apply add_le_add
  · apply (sq_le_sq₀ (Real.sqrt_nonneg _) (by positivity)).mp
    rw [Real.sq_sqrt hA,mul_pow,mul_pow,mul_pow,Real.sq_sqrt hR]
    have hMul := mul_le_mul_of_nonneg_left hBound (show 0 ≤ 2*V by positivity)
    apply hMul.trans
    have hEq : 2*V*(5120*(κ/B)^2*(4:ℝ)^k*J^2) = (288*5120)*R*κ^2*J^2 := by
      unfold V
      field_simp
      ring
    rw [hEq]
    nlinarith only [show 0 ≤ R*κ^2*J^2 by positivity]
  · apply (sq_le_sq₀ (Real.sqrt_nonneg _) (by positivity)).mp
    rw [Real.sq_sqrt hU,div_pow,mul_pow,mul_pow,mul_pow,Real.sq_sqrt hR,Real.sq_sqrt hu,
      ← pow_mul,Nat.mul_comm k 2,pow_mul,show (2:ℝ)^2 = 4 by norm_num]
    have he : 2*V*u = (288*R*B^2*u)/(4:ℝ)^k := by
      unfold V
      ring
    rw [he]
    apply div_le_div_of_nonneg_right _ (by positivity)
    nlinarith only [show 0 ≤ R*B^2*u by positivity]

private theorem signed_sum_sq_bound {n : ℕ} (a : Fin n → ℝ) (ε : Fin n → Bool) :
    (∑ i, cubeCoordinateSign (ε i)*a i)^2 ≤ (n:ℝ)*(∑ i,a i^2) := by
  have hs (i : Fin n) : (cubeCoordinateSign (ε i))^2 = 1 := by
    cases ε i <;> norm_num [cubeCoordinateSign]
  simpa only [hs,Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul,mul_one] using
    (Finset.sum_mul_sq_le_sq_mul_sq Finset.univ (fun i => cubeCoordinateSign (ε i)) a)

private theorem normalized_energy_le {n : ℕ} (a : Fin n → ℝ) {V : ℝ}
    (h : (∑ i, (a i)^2) ≤ V) :
    (∑ i, (a i/(n:ℝ))^2) ≤ V/(n:ℝ)^2 := by
  simpa only [div_pow,Finset.sum_div] using div_le_div_of_nonneg_right h (sq_nonneg (n:ℝ))

private theorem finiteProbability_or_le {X : Type*} [Fintype X] (P Q : X → Prop) :
    finiteProbability (fun x => P x ∨ Q x) ≤ finiteProbability P+finiteProbability Q := by
  classical
  unfold finiteProbability
  rw [← finiteMean_add]
  apply finiteMean_mono
  intro x
  by_cases hP : P x <;> by_cases hQ : Q x <;> norm_num [hP,hQ]

/-- Every fixed pair of samples has an exponential sign tail for the
small pooled square-loss class, with a logarithm squared in the
Rademacher term. -/
theorem paired_square_loss_class_tail_of_cover {Γ X : Type*} [Nonempty Γ] [MeasurableSpace X]
    (f : Γ → X → ℝ) {n : ℕ} (hn : 0 < n) (S S' : Fin n → X × ℝ)
    {B κ b r u : ℝ} (hB : 0 < B) (hκ : B ≤ κ) (hb : 0 < b) (hB_b : B ≤ Real.sqrt b)
    (hr : 0 < r) (hu : 1 ≤ u) (hAmp : ∀ g x, |f g x| ≤ B)
    (hCover : ∀ k ≤ Nat.clog 2 (n+n), ∃ U : Finset Γ,
      Real.log (2*(U.card:ℝ)) ≤ 1024*(κ/B)^2*(4:ℝ)^k*((Nat.clog 2 (n+n):ℝ)+1)^2 ∧
      ∀ a, ∃ v ∈ U, ∀ i : Fin (n+n),
        |f a (Fin.append (fun j => (S j).1) (fun j => (S' j).1) i)-
          f v (Fin.append (fun j => (S j).1) (fun j => (S' j).1) i)| ≤ B/(2:ℝ)^k)
    (hLoss : ∀ g, empiricalRisk S (f g)+empiricalRisk S' (f g) ≤ 2*r)
    (hLossBound : ∀ g i, (f g (S i).1-(S i).2)^2 ≤ b)
    (hLossBound' : ∀ g i, (f g (S' i).1-(S' i).2)^2 ≤ b) :
    let j := Nat.clog 2 (n+n)
    let θ := Real.sqrt (r/(n:ℝ))*(4096*κ*((j:ℝ)+1)^2+128*Real.sqrt b*Real.sqrt u)
    finiteProbability (fun ε : Fin n → Bool => ∃ g : Γ, θ <
      |∑ i, cubeCoordinateSign (ε i)*(pairedSquaredLoss S S' (f g) i/(n:ℝ))|) ≤
      ((j:ℝ)+1)*Real.exp (-u) := by
  classical
  intro j θ
  let Y := Fin.append (fun i => (S i).1) (fun i => (S' i).1)
  let R := r/(n:ℝ)
  let a (g : Γ) (i : Fin n) := pairedSquaredLoss S S' (f g) i/(n:ℝ)
  let g₀ : Γ := Classical.choice ‹Nonempty Γ›
  let A (g : Γ) (i : Fin n) := a g i-a g₀ i
  let V (k : ℕ) := 144*R*B^2/(4:ℝ)^k
  let T := 8*Real.sqrt r*B/(2:ℝ)^j
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hR : 0 < R := div_pos hr hnR
  have hκ0 : 0 ≤ κ := hB.le.trans hκ
  have hu0 : 0 < u := zero_lt_one.trans_le hu
  have hJ : 0 ≤ (j:ℝ)+1 := by positivity
  have hNet (k : ℕ) : ∃ N : Finset Γ,
      (k=0 → N={g₀}) ∧
      (k ≤ j → Real.log (2*(N.card:ℝ)) ≤ 1024*(κ/B)^2*(4:ℝ)^k*((j:ℝ)+1)^2) ∧
      ∀ g : Γ, ∃ v ∈ N, k ≤ j → ∀ i, |f g (Y i)-f v (Y i)| ≤ 2*B/(2:ℝ)^k := by
    by_cases hk : k=0
    · subst k
      refine ⟨{g₀},fun _ => rfl,?_ ,?_⟩
      · intro _
        norm_num
        have hρ : 1 ≤ κ/B := (le_div_iff₀ hB).2 (by simpa only [one_mul] using hκ)
        have hρ2 : 1 ≤ (κ/B)^2 := by nlinarith only [hρ,sq_nonneg (κ/B-1)]
        have hJ₂ : 1 ≤ ((j:ℝ)+1)^2 := by nlinarith only [Nat.cast_nonneg (α := ℝ) j, sq_nonneg (j:ℝ)]
        have h := mul_le_mul hρ2 hJ₂ (by norm_num : 0 ≤ (1:ℝ)) (sq_nonneg (κ/B))
        have hl : Real.log 2 ≤ 1 := by
          have h := Real.log_le_sub_one_of_pos (by norm_num : 0 < (2:ℝ))
          linarith only [h]
        nlinarith only [h,hl]
      · intro g
        refine ⟨g₀,Finset.mem_singleton_self _,fun _ i => ?_⟩
        simp only [pow_zero,div_one]
        exact (abs_sub _ _).trans (by linarith only [hAmp g (Y i),hAmp g₀ (Y i)])
    by_cases hkj : k ≤ j
    · obtain ⟨N,hCard,hD⟩ := hCover k hkj
      refine ⟨N,fun h => False.elim (hk h),fun _ => hCard,?_⟩
      intro g
      obtain ⟨v,hv,hd⟩ := hD g
      exact ⟨v,hv,fun _ i => (hd i).trans (by
        apply div_le_div_of_nonneg_right _ (by positivity)
        linarith only [hB])⟩
    · exact ⟨{g₀},fun h => False.elim (hk h),fun h => False.elim (hkj h),
      fun g => ⟨g₀,Finset.mem_singleton_self _,fun h => False.elim (hkj h)⟩⟩
  choose N hN0 hSize hApprox using hNet
  choose π hMem hDist using hApprox
  have hInit (g : Γ) (i : Fin n) : A (π 0 g) i = 0 := by
    have he := hMem 0 g
    rw [hN0 0 rfl,Finset.mem_singleton] at he
    simp [A,he]
  have hNear (k : ℕ) (hk : k ≤ j) (g : Γ) (i : Fin n) :
      |f g (S i).1-f (π k g) (S i).1| ≤ 2*B/(2:ℝ)^k ∧
      |f g (S' i).1-f (π k g) (S' i).1| ≤ 2*B/(2:ℝ)^k := by
    constructor
    · simpa only [Y,Fin.append_left] using hDist k g hk (Fin.castAdd n i)
    · simpa only [Y,Fin.append_right] using hDist k g hk (Fin.natAdd n i)
  have hDistInc (k : ℕ) (hk : k < j) (g : Γ) (i : Fin n) :
      |f (π (k+1) g) (S i).1-f (π k g) (S i).1| ≤ 3*B/(2:ℝ)^k ∧
      |f (π (k+1) g) (S' i).1-f (π k g) (S' i).1| ≤ 3*B/(2:ℝ)^k := by
    have h := hNear k hk.le g i
    have h' := hNear (k+1) (by omega) g i
    have ht : 2*B/(2:ℝ)^(k+1)+2*B/(2:ℝ)^k = 3*B/(2:ℝ)^k := by
      rw [pow_succ]
      ring
    constructor
    · exact ((abs_sub_le _ (f g (S i).1) _).trans (add_le_add
        (by simpa only [abs_sub_comm] using h'.1 : |f (π (k+1) g) (S i).1-f g (S i).1| ≤ 2*B/(2:ℝ)^(k+1)) h.1)).trans_eq ht
    · exact ((abs_sub_le _ (f g (S' i).1) _).trans (add_le_add
        (by simpa only [abs_sub_comm] using h'.2 : |f (π (k+1) g) (S' i).1-f g (S' i).1| ≤ 2*B/(2:ℝ)^(k+1)) h.2)).trans_eq ht
  have hInc (k : ℕ) (hk : k < j) (g : Γ) :
      (∑ i, (A (π (k+1) g) i-A (π k g) i)^2) ≤ V k := by
    have h := paired_squared_loss_localized_distance S S' (f (π (k+1) g)) (f (π k g))
      (hLoss _) (hLoss _) (fun i => (hDistInc k hk g i).1) (fun i => (hDistInc k hk g i).2)
    have hN := normalized_energy_le _ h
    have he (i : Fin n) : A (π (k+1) g) i-A (π k g) i =
        (pairedSquaredLoss S S' (f (π (k+1) g)) i-pairedSquaredLoss S S' (f (π k g)) i)/(n:ℝ) := by
      unfold A a
      ring
    simp only [he]
    apply hN.trans_eq
    unfold V R
    rw [div_pow,mul_pow,← pow_mul,Nat.mul_comm k 2,pow_mul,show (2:ℝ)^2=4 by norm_num]
    field_simp
    ring
  have hLast (ε : Fin n → Bool) (g : Γ) :
      |∑ i, cubeCoordinateSign (ε i)*(A g i-A (π j g) i)| ≤ T := by
    have h := paired_squared_loss_localized_distance S S' (f g) (f (π j g))
      (hLoss _) (hLoss _) (fun i => (hNear j le_rfl g i).1) (fun i => (hNear j le_rfl g i).2)
    have hN := normalized_energy_le _ h
    have he (i : Fin n) : A g i-A (π j g) i =
        (pairedSquaredLoss S S' (f g) i-pairedSquaredLoss S S' (f (π j g)) i)/(n:ℝ) := by
      unfold A a
      ring
    have hS := signed_sum_sq_bound (fun i => A g i-A (π j g) i) ε
    have hE : (∑ i, (A g i-A (π j g) i)^2) ≤ (16*(n:ℝ)*r*(2*B/(2:ℝ)^j)^2)/(n:ℝ)^2 := by
      simpa only [he] using hN
    apply (sq_le_sq₀ (abs_nonneg _) (by unfold T; positivity)).mp
    rw [sq_abs]
    apply hS.trans ((mul_le_mul_of_nonneg_left hE hnR.le).trans_eq ?_)
    unfold T
    simp only [div_pow,mul_pow,Real.sq_sqrt hr.le]
    field_simp
    ring
  have hV (k : ℕ) : 0 < V k := by unfold V; positivity
  let C (k : ℕ) := Real.sqrt (2*V k*(Real.log (2*((N (k+1)).card:ℝ)*(N k).card)+u))
  have hTail := finite_center_rademacher_chain_tail n j A π N V (fun _ => u)
    (fun k _ g => hMem k g) hInit T hLast (fun k _ => hV k) (fun _ _ => hu0) hInc
  change finiteProbability (fun ε : Fin n → Bool => ∃ g,
    T+(∑ k ∈ Finset.range j, C k) < |∑ i, cubeCoordinateSign (ε i)*A g i|) ≤ _ at hTail
  have hCountPos (k) : 0 < (N k).card := Finset.card_pos.mpr ⟨π k g₀,hMem k g₀⟩
  have hC (k : ℕ) (hk : k < j) :
      C k ≤ 2048*κ*((j:ℝ)+1)*Real.sqrt R+
        (32*B*Real.sqrt u*Real.sqrt R)/(2:ℝ)^k := by
    have hN1 : 0 < ((N (k+1)).card:ℝ) := Nat.cast_pos.mpr (hCountPos _)
    have hN0 : 0 < ((N k).card:ℝ) := Nat.cast_pos.mpr (hCountPos _)
    have hLog0 : 0 ≤ Real.log (2*((N (k+1)).card:ℝ)*(N k).card) := by
      apply Real.log_nonneg
      have h1 : 1 ≤ ((N (k+1)).card:ℝ) := by exact_mod_cast hCountPos (k+1)
      have h0 : 1 ≤ ((N k).card:ℝ) := by exact_mod_cast hCountPos k
      nlinarith only [h1,h0,mul_nonneg (sub_nonneg.mpr h1) (sub_nonneg.mpr h0)]
    have hLog : Real.log (2*((N (k+1)).card:ℝ)*(N k).card) ≤
        5120*(κ/B)^2*(4:ℝ)^k*((j:ℝ)+1)^2 := by
      rw [Real.log_mul (by positivity) hN0.ne']
      have hL : Real.log ((N k).card:ℝ) ≤ Real.log (2*((N k).card:ℝ)) :=
        Real.log_le_log hN0 (by linarith only [hN0])
      have hS1 := hSize (k+1) (by omega)
      have hS0 := hSize k hk.le
      rw [pow_succ (4:ℝ)] at hS1
      linarith only [hL,hS0,hS1]
    exact coverIncrement_sqrt_le hB hκ0 hJ hR.le hu0.le hLog0 k hLog
  have hChain : (∑ k ∈ Finset.range j,C k) ≤
      2048*κ*((j:ℝ)+1)^2*Real.sqrt R + 64*B*Real.sqrt u*Real.sqrt R := by
    calc
      _ ≤ ∑ k ∈ Finset.range j, (2048*κ*((j:ℝ)+1)*Real.sqrt R+
          (32*B*Real.sqrt u*Real.sqrt R)/(2:ℝ)^k) := Finset.sum_le_sum (fun k hk => hC k (Finset.mem_range.mp hk))
      _ = (j:ℝ)*(2048*κ*((j:ℝ)+1)*Real.sqrt R)+
          (32*B*Real.sqrt u*Real.sqrt R)*(∑ k ∈ Finset.range j, 1/(2:ℝ)^k) := by
        rw [Finset.sum_add_distrib,Finset.sum_const,Finset.card_range,nsmul_eq_mul,Finset.mul_sum]
        congr 1
        apply Finset.sum_congr rfl
        intro k _
        ring
      _ ≤ _ := by
        have h1 := mul_le_mul_of_nonneg_left (sum_inverse_two_powers_le j)
          (show 0 ≤ 32*B*Real.sqrt u*Real.sqrt R by positivity)
        have h2 := mul_le_mul_of_nonneg_right (show (j:ℝ) ≤ (j:ℝ)+1 by linarith)
          (show 0 ≤ 2048*κ*((j:ℝ)+1)*Real.sqrt R by positivity)
        nlinarith only [h1,h2]
  have hT : T ≤ 8*κ*Real.sqrt R := by
    have h := Nat.le_pow_clog (b := 2) (by decide) (n+n)
    have hEq : (n:ℝ) ≤ (2:ℝ)^j := by exact_mod_cast (show n ≤ 2^j from (Nat.le_add_right _ _).trans h)
    unfold T
    apply (div_le_iff₀ (by positivity)).2
    have hnr : (1:ℝ) ≤ n := by exact_mod_cast hn
    have hS : Real.sqrt r ≤ (n:ℝ)*Real.sqrt R := by
      apply (sq_le_sq₀ (Real.sqrt_nonneg _) (by positivity)).mp
      rw [Real.sq_sqrt hr.le,mul_pow,Real.sq_sqrt hR.le]
      have he : (n:ℝ)^2*R = (n:ℝ)*r := by
        unfold R
        field_simp
      rw [he]
      nlinarith only [mul_le_mul_of_nonneg_right hnr hr.le]
    have h1 := mul_le_mul hEq hκ hB.le (by positivity : 0 ≤ (2:ℝ)^j)
    nlinarith only [mul_le_mul_of_nonneg_left h1 (show 0 ≤ 8*Real.sqrt R by positivity),
      mul_le_mul_of_nonneg_right hS (show 0 ≤ 8*B by positivity)]
  let J := Real.sqrt (2*(2*b*R)*(Real.log (2*Fintype.card Unit)+u))
  have hAenergy : (∑ i, (a g₀ i)^2) ≤ 2*b*R := by
    have h := paired_squared_loss_energy S S' (f g₀) hb.le (hLossBound g₀) (hLossBound' g₀) (hLoss g₀)
    apply (normalized_energy_le _ h).trans_eq
    unfold R
    field_simp
  have hAnchor := finite_rademacher_max_tail_sqrt n (fun _ : Unit => a g₀)
    (by positivity : 0 < 2*b*R) (fun _ => hAenergy) hu0
  have hAevent : finiteProbability (fun ε : Fin n → Bool =>
      J < |∑ i, cubeCoordinateSign (ε i)*a g₀ i|) ≤ Real.exp (-u) := by
    apply (finiteProbability_mono ?_).trans hAnchor
    intro ε h
    exact h.trans_le (le_envelope_finite (fun _ : Unit => ∑ i, cubeCoordinateSign (ε i)*a g₀ i) ())
  have hJb : J ≤ 3*Real.sqrt b*Real.sqrt u*Real.sqrt R := by
    apply (sq_le_sq₀ (Real.sqrt_nonneg _) (by positivity)).mp
    rw [Real.sq_sqrt (by norm_num; positivity [Real.log_nonneg (show (1:ℝ) ≤ 2 by norm_num)]),
      mul_pow,mul_pow,mul_pow,Real.sq_sqrt hb.le,Real.sq_sqrt hu0.le,Real.sq_sqrt hR.le]
    simp only [Fintype.card_unit,Nat.cast_one,mul_one]
    have hLog2 : Real.log 2 ≤ 1 := (Real.log_le_sub_one_of_pos (by norm_num : (0:ℝ)<2)).trans_eq (by norm_num)
    have hU : Real.log 2+u ≤ 2*u := by linarith only [hLog2,hu]
    have h := mul_le_mul_of_nonneg_left hU (show 0 ≤ 2*(2*b*R) by positivity)
    nlinarith only [h, show 0 ≤ b*R*u by positivity]
  have hBound : J+T+(∑ k ∈ Finset.range j,C k) ≤ θ := by
    have h := mul_le_mul_of_nonneg_right hB_b (show 0 ≤ 64*Real.sqrt u*Real.sqrt R by positivity)
    have hD : (1:ℝ) ≤ ((j:ℝ)+1)^2 := by nlinarith only [Nat.cast_nonneg (α := ℝ) j,sq_nonneg (j:ℝ)]
    have hh := mul_le_mul_of_nonneg_left hD (show 0 ≤ 8*κ*Real.sqrt R by positivity)
    unfold θ
    nlinarith only [hT,hChain,hJb,h,hh,show 0 ≤ κ*((j:ℝ)+1)^2*Real.sqrt R by positivity,
      show 0 ≤ Real.sqrt b*Real.sqrt u*Real.sqrt R by positivity]
  have hE (ε : Fin n → Bool) (h : ∃ g,
      θ < |∑ i, cubeCoordinateSign (ε i)*a g i|) :
      (J < |∑ i, cubeCoordinateSign (ε i)*a g₀ i|) ∨
      ∃ g, T+(∑ k ∈ Finset.range j,C k) < |∑ i, cubeCoordinateSign (ε i)*A g i| := by
    by_contra! hn
    obtain ⟨g,hg⟩ := h
    have he : (∑ i, cubeCoordinateSign (ε i)*a g i) =
        (∑ i, cubeCoordinateSign (ε i)*a g₀ i)+(∑ i, cubeCoordinateSign (ε i)*A g i) := by
      unfold A
      simp only [mul_sub,Finset.sum_sub_distrib]
      ring
    rw [he] at hg
    have hU := (abs_add_le _ _).trans (add_le_add hn.1 (hn.2 g))
    linarith only [hBound,hg,hU]
  apply (finiteProbability_mono hE).trans
  apply (finiteProbability_or_le _ _).trans
  calc
    _ ≤ Real.exp (-u)+∑ _k ∈ Finset.range j, Real.exp (-u) := add_le_add hAevent hTail
    _ = _ := by simp [nsmul_eq_mul]; ring

theorem paired_square_loss_class_tail {Γ X : Type*} [Nonempty Γ] [MeasurableSpace X]
    (f : Γ → X → ℝ) {n : ℕ} (hn : 0 < n) (S S' : Fin n → X × ℝ)
    {B κ b r u : ℝ} (hB : 0 < B) (hκ : B ≤ κ) (hb : 0 < b) (hB_b : B ≤ Real.sqrt b)
    (hr : 0 < r) (hu : 1 ≤ u) (hAmp : ∀ g x, |f g x| ≤ B)
    (hRad : ∀ m : ℕ, 0 < m → m ≤ n+n → ∀ x : Fin m → X, absoluteRad f x ≤ κ/Real.sqrt m)
    (hLoss : ∀ g, empiricalRisk S (f g)+empiricalRisk S' (f g) ≤ 2*r)
    (hLossBound : ∀ g i, (f g (S i).1-(S i).2)^2 ≤ b)
    (hLossBound' : ∀ g i, (f g (S' i).1-(S' i).2)^2 ≤ b) :
    let j := Nat.clog 2 (n+n)
    let θ := Real.sqrt (r/(n:ℝ))*(4096*κ*((j:ℝ)+1)^2+128*Real.sqrt b*Real.sqrt u)
    finiteProbability (fun ε : Fin n → Bool => ∃ g : Γ, θ <
      |∑ i, cubeCoordinateSign (ε i)*(pairedSquaredLoss S S' (f g) i/(n:ℝ))|) ≤
      ((j:ℝ)+1)*Real.exp (-u) :=
  paired_square_loss_class_tail_of_cover f hn S S' hB hκ hb hB_b hr hu hAmp
    (fun k hk => empirical_dyadic_sup_cover f (Nat.add_pos_left hn _) _ hB hκ hAmp hRad k hk)
    hLoss hLossBound hLossBound'

end
end NeuralGeneralization.Agnostic
