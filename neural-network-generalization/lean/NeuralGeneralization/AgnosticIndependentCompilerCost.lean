import NeuralGeneralization.AgnosticIndependentResource
import NeuralGeneralization.AgnosticIndependentQuantized
import NeuralGeneralization.AgnosticRawQuantizedWindowLog

/-! The continuous compiler pays logarithmically for its grid, precision
and prescribed learner width. The complexity budget counts the final
output-only padding at its actual number of wires. -/
namespace NeuralGeneralization.Agnostic
open ConcreteModel CountingGate Set Function
open scoped BigOperators
noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 1800000

private theorem pad_bound {m N : ℕ} (e : Fin m ↪ Fin N) (a : Fin m → ℝ) {B : ℝ}
    (hB : 0 ≤ B) (ha : ∀ j, |a j| ≤ B) (i : Fin N) : |independentPad e a i| ≤ B := by
  by_cases h : i ∈ range e
  · obtain ⟨j,rfl⟩ := h
    simpa [independentPad,e.injective.extend_apply] using ha j
  · have hz : independentPad e a i = 0 := Function.extend_apply' _ _ _ h
    simpa only [hz,abs_zero] using hB

private theorem rows_bound {d r N : ℕ} (T : SharedRawMarkerTeacher d r)
    (e : ∀ s, Fin (T.width s) ↪ Fin N) {B : ℝ} (hB : 0 ≤ B)
    (hf : ∀ i, |T.first i| ≤ B) (hb : ∀ s i, |T.bias s i| ≤ B)
    (hw : ∀ s i, |T.hidden s i| ≤ B) (i : IndependentRowIndex N r)
    (j : Fin (independentFanIn d N r i)) : |independentTeacherRows T e i j| ≤ B := by
  rcases i with i | ⟨⟨s,i⟩|⟨s,i⟩⟩
  · exact pad_bound _ _ hB (fun k => hf (k,j)) _
  · exact pad_bound _ _ hB (fun k => pad_bound _ _ hB (fun l => hw s (k,l)) _) _
  · exact pad_bound _ _ hB (hb s) _

private theorem precision_floor (d m : ℕ) {b X : ℝ} (hX : 1 ≤ X)
    (hD : (d:ℝ)+m+10 ≤ 16*X) (hb : 1/(16*X^2) ≤ b) :
    1/(256*X^3) ≤ independentPrecision d m b := by
  have hx : 0 < X := zero_lt_one.trans_le hX
  have hd : 0 < (d:ℝ)+m+10 := by positivity
  apply le_min
  · apply (div_le_iff₀ (by positivity)).mpr
    nlinarith only [one_le_pow₀ (n := 3) hX]
  · apply (le_div_iff₀ hd).mpr
    apply le_trans _ hb
    rw [div_mul_eq_mul_div]
    apply (div_le_div_iff₀ (by positivity) (by positivity)).mpr
    nlinarith only [mul_le_mul_of_nonneg_right hD (sq_nonneg X)]

theorem independent_compiler_entropy_bound {k g q c p θ : ℝ} (hc : 0 ≤ c) (hp : 0 ≤ p) (hθ : 0 ≤ θ) :
    ∃ A : ℝ, 1 ≤ A ∧ ∀ {d J r S N : ℕ} (P : RawCountingTrace (d*J) r)
      (sh : Fin d → ℝ), (∀ i, |sh i| ≤ 1/2) → ∀ {ρ ζ M : ℝ},
      0 < ρ → ρ ≤ 1/4 → 0 < ζ → ζ ≤ 1 → 1 ≤ M →
      (∀ i, (P.first i).fanIn ≤ S ∧ (P.first i).threshold ≤ S+1) → (∀ s i, (P.internal s i).fanIn ≤ S ∧ (P.internal s i).threshold ≤ S+1) →
      ∀ (v : Fin (P.width (Fin.last r)) → ℝ) (b : ℝ), |b|+readoutVariation v ≤ 3*M →
      let τ := rawQuantizerScale J ρ
      let K := rawQuantizerGain ρ (rawQuantizedBitTolerance J S ρ ζ)
      let G := rawCountingGain S ζ
      let T := rawQuantizedMarkerTeacher P sh τ K G v b
      ∀ e : ∀ j, Fin (T.width j) ↪ Fin N,
      let ε := fun s : Fin (rawQuantizedDepth J r+1) => independentPrecision d (S+1) (if s.val ≤ 2*J then τ^3 else G/8)
      let er := independentPrecision 0 (S+1) (rawBitTolerance S ζ)
      max (independentDenseEntropy k g q c p θ T e ε er) 0 ≤
        A*(sharedRawMarkerCount T:ℝ)*(1+Real.log (rawQuantizedResourceArgument d S J ζ M ρ)+Real.log ((N:ℝ)+2))+6*M := by
  let C := 1+|-2*Real.log k+c*hiddenJumpIntensity p|+|Real.log c|+|Real.log g|+|Real.log q|+|Real.log θ|+
    Real.log 512+3*Real.log 30000000000000000000
  have hC : 1 ≤ C  := by
    unfold C
    linarith only [abs_nonneg (-2*Real.log k+c*hiddenJumpIntensity p),abs_nonneg (Real.log c),
      abs_nonneg (Real.log g),abs_nonneg (Real.log q),abs_nonneg (Real.log θ),
      Real.log_nonneg (by norm_num : (1:ℝ) ≤ 512),Real.log_nonneg (by norm_num : (1:ℝ) ≤ 30000000000000000000)]
  let A := (20+4*c+2*p+8*θ)*(C+24)
  refine ⟨A,by unfold A; nlinarith only [hC,hc,hp,hθ,mul_nonneg (show 0 ≤ 4*c+2*p+8*θ by positivity) (show 0 ≤ C+24 by linarith)],?_⟩
  intro d J r S N P sh hSh ρ ζ M hρ hρ₁ hζ hζ₁ hM hF₀ hF v b hV τ K G T e ε er
  let R := rawQuantizedResourceArgument d S J ζ M ρ
  let S' := rawQuantizedProxySize S τ K
  let ζ' := rawQuantizedProxyTolerance τ ζ
  let X := rawCountingResourceArgument d S' ζ' M
  let B := rawCountingCoefficientCap S' ζ'
  let L := C+24*Real.log R+Real.log ((N:ℝ)+2)
  have hM₀ : 0 ≤ M := zero_le_one.trans hM
  obtain ⟨hδ,hδD,hδA⟩ := rawQuantizedBitTolerance_properties J S hρ hζ
  obtain ⟨hτ,_,hK,_,_,_,_,_⟩ := rawQuantizer_calibration hρ hρ₁ hδ hδA
  obtain ⟨hS,hζ',hZZ,hZT,hB⟩ := rawQuantizedProxy_bounds S (k := K) hτ hζ hζ₁
  obtain ⟨hR₂,hXR⟩ := rawQuantized_proxy_polynomial d S J hζ hζ₁ hM₀ hρ hρ₁
  obtain ⟨hX₂,hd,hS',_,hInv⟩ := rawCountingResourceArgument_bounds d S' hζ' (hZZ.trans hζ₁) hM₀
  change 2 ≤ R at hR₂
  change X ≤ 30000000000000000000*R^8 at hXR
  change 2 ≤ X at hX₂
  have hX : 1 ≤ X := by linarith
  have hx : 0 < X := zero_lt_one.trans_le hX
  have hr : 0 < R := by linarith
  have hlogX := Real.log_nonneg hX
  have hlogR : 0 ≤ Real.log R := Real.log_nonneg (by linarith)
  have hlogN : 0 ≤ Real.log ((N:ℝ)+2) := Real.log_nonneg (by linarith only [Nat.cast_nonneg (α := ℝ) N])
  have hlog := Real.log_le_log hx hXR
  rw [Real.log_mul (by norm_num) (pow_pos hr _).ne',Real.log_pow] at hlog
  norm_num only [Nat.cast_ofNat] at hlog
  let W : SharedRawWindowConstants := ⟨1,1,1,1,1,1,1,1,one_pos,one_pos,one_pos,one_pos,one_pos,one_pos,one_pos,one_pos⟩
  obtain ⟨_,_,hCaps⟩ := rawCounting_precisions_polynomial W
  have hCap : 1+B ≤ 100*X^2 := (hCaps d S' hζ' (hZZ.trans hζ₁) hM₀).1
  have hs : (S:ℝ)+2 ≤ X := (add_le_add (Nat.cast_le.mpr hS) (le_refl (2:ℝ))).trans hS'
  have hD : (d:ℝ)+((S+1:ℕ):ℝ)+10 ≤ 16*X := by push_cast; linarith only [hd,hs,hX]
  have hD' : (0:ℝ)+((S+1:ℕ):ℝ)+10 ≤ 16*X := by push_cast; linarith only [hs,hX]
  have hfloor : 1/X ≤ ζ' := by rw [one_div]; exact (inv_le_comm₀ hx hζ').2 hInv
  have hsmall : 1/(16*X^2) ≤ 1/X := by
    apply one_div_le_one_div_of_le hx
    nlinarith only [mul_le_mul_of_nonneg_right hX hx.le,hx]
  have hGain : 1 ≤ G := (rawCountingGain_properties S hζ hζ₁).2.2.1
  have hPrecision (s) : 1/(256*X^3) ≤ ε s := by
    apply precision_floor _ _ hX hD
    split
    · exact hsmall.trans (hfloor.trans hZT)
    · apply (div_le_div_iff₀ (by positivity) (by norm_num)).mpr
      nlinarith only [mul_le_mul_of_nonneg_right hGain (sq_nonneg X),one_le_pow₀ (n := 2) hX]
  have hRead : 1/(256*X^3) ≤ er := by
    apply precision_floor _ _ hX (by simpa only [Nat.cast_zero] using hD')
    unfold rawBitTolerance
    apply (div_le_div_iff₀ (by positivity) (by positivity)).mpr
    have hOne : 1 ≤ ζ*X := (div_le_iff₀ hx).mp (hfloor.trans hZZ)
    nlinarith only [mul_le_mul_of_nonneg_right hOne hx.le,hs]
  have hBound : Real.log 512+3*Real.log X ≤ L := by
    unfold L C
    linarith only [hlog,abs_nonneg (-2*Real.log k+c*hiddenJumpIntensity p),abs_nonneg (Real.log c),
      abs_nonneg (Real.log g),abs_nonneg (Real.log q),abs_nonneg (Real.log θ),hlogN]
  have hWin {w : ℝ} (hw : 1/(256*X^3) ≤ w) : -Real.log w+Real.log 2 ≤ L := by
    have h := Real.log_le_log (by positivity) hw
    rw [Real.log_div one_ne_zero (by positivity),Real.log_one,Real.log_mul (by norm_num) (pow_pos hx _).ne',Real.log_pow] at h
    norm_num only [Nat.cast_ofNat] at h
    have hlog2 := Real.log_mul (by norm_num : (2:ℝ) ≠ 0) (by norm_num : (256:ℝ) ≠ 0)
    norm_num only [show (2:ℝ)*256 = 512 by norm_num] at hlog2
    linarith only [h,hBound,hlog2]
  have hL : 0 ≤ L := by unfold L; linarith
  have hC' : C ≤ L := by unfold L; linarith
  have hh := rawQuantizedMarkerTeacher_coefficients P sh (fun i => (hSh i).trans (by norm_num))
    hτ hK.le (zero_le_one.trans hGain) v b hF₀ hF
  have hRow := rows_bound T e (hh.1.trans hB) (fun i => (hh.2.1 i).trans hB)
    (fun s i => (hh.2.2.1 s i).trans hB) (fun s i => (hh.2.2.2 s i).trans hB)
  have he i : ε i ≤ 1 := min_le_left _ _
  have hcoef i j : Real.log (1+|independentTeacherRows T e i j|+ε (independentStage i)) ≤ L := by
    have hw : 0 < ε (independentStage i) := lt_of_lt_of_le (by positivity) (hPrecision _)
    have h := Real.log_le_log (show 0 < 1+|independentTeacherRows T e i j|+ε (independentStage i) by positivity)
      (show 1+|independentTeacherRows T e i j|+ε (independentStage i) ≤ 512*X^3 by
        nlinarith only [hRow i j,he (independentStage i),hCap,one_le_pow₀ (n := 2) hX,
          pow_le_pow_right₀ hX (by decide : 2 ≤ 3)])
    rw [Real.log_mul (by norm_num) (pow_pos hx _).ne',Real.log_pow] at h
    norm_num only [Nat.cast_ofNat] at h
    linarith only [h,hBound]
  have hOthers : -2*Real.log k+c*hiddenJumpIntensity p ≤ C ∧ -Real.log c ≤ C ∧
      -Real.log g ≤ C ∧ -Real.log q ≤ C ∧ -Real.log θ ≤ C := by
    unfold C
    constructor <;> repeat' constructor
    all_goals linarith only [le_abs_self (-2*Real.log k+c*hiddenJumpIntensity p),
      abs_nonneg (-2*Real.log k+c*hiddenJumpIntensity p),abs_nonneg (Real.log c),abs_nonneg (Real.log g),
      abs_nonneg (Real.log q),abs_nonneg (Real.log θ),neg_le_abs (Real.log c),neg_le_abs (Real.log g),
      neg_le_abs (Real.log q),neg_le_abs (Real.log θ),Real.log_nonneg (by norm_num : (1:ℝ) ≤ 512),
      Real.log_nonneg (by norm_num : (1:ℝ) ≤ 30000000000000000000)]
  have hCost := independent_dense_entropy_resource T e hc hp hθ hL (hOthers.1.trans hC') (hOthers.2.1.trans hC')
    (hOthers.2.2.1.trans hC') (hOthers.2.2.2.1.trans hC') (hOthers.2.2.2.2.trans hC')
    (fun s => lt_of_lt_of_le (by positivity) (hPrecision s)) (lt_of_lt_of_le (by positivity) hRead)
    (fun s => hWin (hPrecision s)) (hWin hRead)
    ((Real.log_le_log (by positivity : 0 < (d:ℝ)+1) (by linarith only [hd] : (d:ℝ)+1 ≤ X)).trans (by
      linarith only [hBound,hlogX,Real.log_nonneg (by norm_num : (1:ℝ) ≤ 512)]))
    (by unfold L; linarith only [hC,hlogR]) (fun i _ j => hcoef i j)
  have hL' : L ≤ (C+24)*(1+Real.log R+Real.log ((N:ℝ)+2)) := by
    unfold L
    nlinarith only [hC,hlogR,hlogN,mul_nonneg (zero_le_one.trans hC) hlogR,mul_nonneg (zero_le_one.trans hC) hlogN]
  have hVar : readoutVariation T.readout = readoutVariation v := rawQuantizedMarkerTeacher_readoutVariation ..
  rw [hVar] at hCost
  have hPay := mul_le_mul_of_nonneg_left hL' (show 0 ≤ (20+4*c+2*p+8*θ)*(sharedRawMarkerCount T:ℝ) by positivity)
  apply max_le
  · change independentDenseEntropy _ _ _ _ _ _ _ _ _ _ ≤ A*_* (1+Real.log R+_)+_
    unfold A
    change |b|+readoutVariation v ≤ _ at hV
    change _ ≤ _ + 2*(|b|+readoutVariation v) at hCost
    nlinarith only [hCost,hPay,hV]
  · change 0 ≤ A*_*(1+Real.log R+Real.log ((N:ℝ)+2))+6*M
    unfold A
    positivity

end
end NeuralGeneralization.Agnostic
