import NeuralGeneralization.AgnosticIndependentDenseComparison

/-! Expanding the joint small-ball probability into additive relative-entropy
costs. Every marked input coordinate pays log(d+1), every marked matrix
coordinate pays log N, and bias rows of fan-in one pay no location cost. -/
namespace NeuralGeneralization.Agnostic
open Set
open scoped BigOperators
noncomputable section
set_option backward.isDefEq.respectTransparency false

def independentHiddenRowCost {F : ℕ} (k c p ε : ℝ) (S : Finset (Fin F)) (a : Fin F → ℝ) : ℝ :=
  -2*(Real.log k+c*Real.log (ε/2))+c*hiddenJumpIntensity p+
    ∑ j ∈ S,(Real.log (F:ℝ)-Real.log c-Real.log (2*ε)+(p+1)*Real.log (1+|a j|+ε))

def independentGammaRowCost {F : ℕ} (k q θ ε : ℝ) (S : Finset (Fin F)) (a : Fin F → ℝ) : ℝ :=
  -2*(Real.log q-Real.log ((S.card:ℝ)+1)+θ*Real.log (ε/2))+
    ∑ i : {j : Fin F // j ∈ S},
      (2*(Real.log (F:ℝ)-Real.log k-Real.log θ-(θ+1)*Real.log ε)+2*|a i.val|)

theorem independent_hidden_row_entropy {F : ℕ} (hF : 0 < F) {k c p ε : ℝ}
    (hk : 0 < k) (hc : 0 < c) (hε : 0 < ε) (S : Finset (Fin F)) (a : Fin F → ℝ) :
    -Real.log (hiddenRowMass k c p ε S a) = independentHiddenRowCost k c p ε S a := by
  classical
  have hj j : 0 < hiddenMarkFactor c p ε S a j := by unfold hiddenMarkFactor; split <;> positivity
  rw [hiddenRowMass,Real.log_mul (by positivity) (Finset.prod_pos (fun i _ => hj i)).ne',
    Real.log_mul (by positivity) (Real.exp_pos _).ne',Real.log_pow,Real.log_mul hk.ne' (by positivity),
    Real.log_rpow (by positivity),Real.log_exp,Real.log_prod (fun j _ => (hj j).ne')]
  have he : (∑ j, -Real.log (hiddenMarkFactor c p ε S a j)) =
      ∑ j ∈ S,(Real.log (F:ℝ)-Real.log c-Real.log (2*ε)+(p+1)*Real.log (1+|a j|+ε)) := by
    rw [← Fintype.sum_ite_mem S]
    apply Finset.sum_congr rfl
    intro j _
    by_cases h : j ∈ S
    · simp only [hiddenMarkFactor,if_pos h]
      rw [Real.log_mul (by positivity) (by positivity),Real.log_mul (by positivity) (by positivity),
        Real.log_div hc.ne' (by positivity),Real.log_rpow (by positivity)]
      ring
    · simp [hiddenMarkFactor,h]
  rw [Finset.sum_neg_distrib] at he
  unfold independentHiddenRowCost
  rw [← he]
  push_cast
  ring

theorem independent_gamma_row_entropy {F : ℕ} (hF : 0 < F) {k q θ ε : ℝ}
    (hk : 0 < k) (hq : 0 < q) (hθ : 0 < θ) (hε : 0 < ε) (S : Finset (Fin F)) (a : Fin F → ℝ) :
    -Real.log (signedGammaFactor k q θ ε S a) = independentGammaRowCost k q θ ε S a := by
  rw [signedGammaFactor,Real.log_mul (by positivity) (Finset.prod_pos (fun _ _ => by positivity)).ne',
    Real.log_pow,Real.log_mul (by positivity) (by positivity),Real.log_div hq.ne' (by positivity),
    Real.log_rpow (by positivity),Real.log_prod (fun _ _ => by positivity)]
  have he (i : {j : Fin F // j ∈ S}) : -Real.log ((k*(θ/(F:ℝ))*ε^(θ+1))^2*Real.exp (-2*|a i.val|)) =
      2*(Real.log (F:ℝ)-Real.log k-Real.log θ-(θ+1)*Real.log ε)+2*|a i.val| := by
    rw [Real.log_mul (by positivity) (by positivity),Real.log_pow,Real.log_exp,Real.log_mul (by positivity) (by positivity),
      Real.log_mul hk.ne' (by positivity),Real.log_div hθ.ne' (by positivity),Real.log_rpow hε]
    push_cast
    ring
  unfold independentGammaRowCost
  simp_rw [← he]
  rw [Finset.sum_neg_distrib]
  push_cast
  ring

def independentDenseEntropy {d N r : ℕ} (k g q c p θ : ℝ) (T : SharedRawMarkerTeacher d r)
    (e : ∀ s, Fin (T.width s) ↪ Fin N) (ε : Fin (r+1) → ℝ) (er : ℝ) : ℝ :=
  let a := independentTeacherRows T e
  let v := independentPad (e (Fin.last r)) T.readout
  (∑ i ∈ independentSelectedRows T e, independentHiddenRowCost k c p (ε (independentStage i)) (independentSupport (a i)) (a i)) +
    (independentGammaRowCost g q θ er (independentSupport v) v +
     independentGammaRowCost g q θ er Finset.univ (fun _ : Fin 1 => T.readoutBias))

theorem independent_dense_entropy_eq {d N r : ℕ} (hN : 0 < N) {k g q c p θ : ℝ}
    (hk : 0 < k) (hg : 0 < g) (hq : 0 < q) (hc : 0 < c) (hθ : 0 < θ)
    (T : SharedRawMarkerTeacher d r) (e : ∀ s, Fin (T.width s) ↪ Fin N)
    {ε : Fin (r+1) → ℝ} (hε : ∀ s, 0 < ε s) {er : ℝ} (her : 0 < er) :
    -Real.log (independentDenseMass k g q c p θ T e ε er) = independentDenseEntropy k g q c p θ T e ε er := by
  have hF (i : IndependentRowIndex N r) : 0 < independentFanIn d N r i := by
    rcases i with j|⟨j|j⟩; exact Nat.zero_lt_succ _; exact hN; exact Nat.zero_lt_one
  unfold independentDenseMass independentDenseEntropy
  dsimp only
  rw [Real.log_mul (Finset.prod_pos (fun j _ => hidden_row_mass_pos (hF j) hk hc (hε _) _ _)).ne'
    (mul_pos (signed_gamma_factor_pos hN hg hq hθ her _ _) (signed_gamma_factor_pos (by decide) hg hq hθ her _ _)).ne',
    Real.log_mul (signed_gamma_factor_pos hN hg hq hθ her _ _).ne'
      (signed_gamma_factor_pos (by decide) hg hq hθ her _ _).ne',
    Real.log_prod (fun j _ => (hidden_row_mass_pos (hF j) hk hc (hε _) _ _).ne')]
  simp_rw [← independent_gamma_row_entropy hN hg hq hθ her,← independent_gamma_row_entropy (by decide : 0 < 1) hg hq hθ her,
    ← independent_hidden_row_entropy (hF _) hk hc (hε _)]
  rw [Finset.sum_neg_distrib]
  ring

end
end NeuralGeneralization.Agnostic
