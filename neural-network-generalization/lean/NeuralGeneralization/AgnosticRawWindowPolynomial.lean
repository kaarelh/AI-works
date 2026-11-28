import NeuralGeneralization.AgnosticRawCountingCost

/-! Quantitative control of the elementary hidden and readout windows
by a single polynomial in the resources and inverse tolerance. -/

namespace NeuralGeneralization.Agnostic

noncomputable section
set_option maxHeartbeats 5500000
set_option backward.isDefEq.respectTransparency false

def rawCountingResourceArgument (d S : ℕ) (ζ M : ℝ) : ℝ :=
  ((d:ℝ)+2)*((S:ℝ)+2)*(M+2)/ζ

theorem rawCountingResourceArgument_bounds (d S : ℕ) {ζ M : ℝ}
    (hζ : 0 < ζ) (hζ₁ : ζ ≤ 1) (hM : 0 ≤ M) :
    let P := rawCountingResourceArgument d S ζ M
    2 ≤ P ∧ (d:ℝ)+2 ≤ P ∧ (S:ℝ)+2 ≤ P ∧ M+2 ≤ P ∧ ζ⁻¹ ≤ P := by
  intro P
  let A := ((d:ℝ)+2)*((S:ℝ)+2)*(M+2)
  have hd : 1 ≤ (d:ℝ)+2 := by linarith only [Nat.cast_nonneg (α := ℝ) d]
  have hS : 1 ≤ (S:ℝ)+2 := by linarith only [Nat.cast_nonneg (α := ℝ) S]
  have hm : 1 ≤ M+2 := by linarith only [hM]
  have h₁ : (d:ℝ)+2 ≤ A :=
    (le_mul_of_one_le_right (by positivity) hS).trans
      (le_mul_of_one_le_right (by positivity) hm)
  have h₂ : (S:ℝ)+2 ≤ A :=
    (le_mul_of_one_le_left (by positivity) hd).trans
      (le_mul_of_one_le_right (by positivity) hm)
  have h₃ : M+2 ≤ A := le_mul_of_one_le_left (by positivity)
    (one_le_mul_of_one_le_of_one_le hd hS)
  have hA : A ≤ P := le_div_self (by positivity) hζ hζ₁
  refine ⟨(by linarith only [Nat.cast_nonneg (α := ℝ) d] : (2:ℝ) ≤ (d:ℝ)+2).trans (h₁.trans hA),
    h₁.trans hA,h₂.trans hA,h₃.trans hA,?_⟩
  rw [inv_eq_one_div]
  exact div_le_div_of_nonneg_right (hd.trans h₁) hζ.le

theorem rawCounting_precisions_polynomial (C : SharedRawWindowConstants) :
    ∃ A : ℝ, 1 ≤ A ∧ ∀ (d S : ℕ) {ζ M : ℝ}, 0 < ζ → ζ ≤ 1 → 0 ≤ M →
      let P := rawCountingResourceArgument d S ζ M
      1+rawCountingCoefficientCap S ζ ≤ 100*P^2 ∧
      1/(A*P^4) ≤ rawHiddenWindowPrecision d S ζ C.hiddenBackground ∧
      1/(A*P^4) ≤ rawCountingReadoutPrecision C S ζ M := by
  let K := C.hiddenBackground
  let Kr := C.readoutBackground
  have hK := C.hiddenBackground_pos
  have hKr := C.readoutBackground_pos
  let B₀ := 100+K+2*Kr
  let A := 32*B₀
  have hB₀ : 1 ≤ B₀ := by unfold B₀; linarith only [hK,hKr]
  have hA : 1 ≤ A := by unfold A; linarith only [hB₀]
  refine ⟨A,hA,?_⟩
  intro d S ζ M hζ hζ₁ hM P
  obtain ⟨hP₂,hd,hS,hM',hInv⟩ := rawCountingResourceArgument_bounds d S hζ hζ₁ hM
  have hP : 1 ≤ P := by linarith only [hP₂]
  have hp : 0 < P := zero_lt_one.trans_le hP
  have hPow₂ : 1 ≤ P^2 := one_le_pow₀ hP
  have hPow₃ : 1 ≤ P^3 := one_le_pow₀ hP
  have hP2 : P ≤ P^2 := by simpa only [pow_one] using pow_le_pow_right₀ hP (by decide : 1 ≤ 2)
  have hP3 : P ≤ P^3 := by simpa only [pow_one] using pow_le_pow_right₀ hP (by decide : 1 ≤ 3)
  have hP23 : P^2 ≤ P^3 := pow_le_pow_right₀ hP (by decide)
  let δ := rawBitTolerance S ζ
  let G := rawCountingGain S ζ
  let B := rawCountingCoefficientCap S ζ
  have hδ := (rawCountingGain_properties S hζ hζ₁).1
  have hg : 1 ≤ G := (rawCountingGain_properties S hζ hζ₁).2.2.1
  have hB : 0 ≤ B := mul_nonneg (zero_le_one.trans hg) (by positivity)
  have hSX : (S:ℝ)+1 ≤ ((d:ℝ)+2)*((S:ℝ)+2)*(M+2) := by
    have hd₁ : (1:ℝ) ≤ (d:ℝ)+2 := by linarith only [Nat.cast_nonneg (α := ℝ) d]
    have hM₁ : (1:ℝ) ≤ M+2 := by linarith only [hM]
    calc
      _ ≤ (S:ℝ)+2 := by norm_num
      _ ≤ ((d:ℝ)+2)*((S:ℝ)+2) := le_mul_of_one_le_left (by positivity) hd₁
      _ ≤ _ := le_mul_of_one_le_right (by positivity) hM₁
  have hG : G ≤ 32*P := by
    have h := Real.log_le_sub_one_of_pos (show 0 < 2/δ by positivity)
    have he : 2/δ = 32*(((S:ℝ)+1)/ζ) := by unfold δ rawBitTolerance; field_simp; ring
    have hh : G ≤ 2/δ := by unfold G rawCountingGain; linarith only [h]
    rw [he] at hh
    exact hh.trans (mul_le_mul_of_nonneg_left (div_le_div_of_nonneg_right hSX hζ.le) (by norm_num))
  have hB' : B ≤ 96*P^2 := by
    have h : 3*(S:ℝ)+3 ≤ 3*P := by linarith only [hS]
    unfold B rawCountingCoefficientCap
    exact (mul_le_mul hG h (by positivity) (by positivity)).trans_eq (by ring)
  have h1B : 1+B ≤ 100*P^2 := by linarith only [hB',hPow₂]
  let D := ((d:ℝ)+1)+internalHiddenErrorCap (S+1) (S+1) B K+1
  let Dread := variationReadoutErrorCap (S+1) (3*M) Kr+((S+1:ℕ):ℝ)+1
  have hDpos : 0 < D := by unfold D internalHiddenErrorCap; positivity
  have hDrpos : 0 < Dread := by unfold Dread variationReadoutErrorCap; positivity
  have hD : D ≤ B₀*P^3 := by
    have hS' : ((S+1:ℕ):ℝ) ≤ P := by push_cast; linarith only [hS]
    have hB2 : B+2 ≤ 98*P^2 := by linarith only [hB',hPow₂]
    have h := mul_le_mul hS' hB2 (by positivity) hp.le
    have hK' := mul_le_mul_of_nonneg_left (hS'.trans hP3) hK.le
    unfold D internalHiddenErrorCap B₀
    nlinarith only [h,hK',hd,hP3,hPow₃,mul_nonneg hKr.le (pow_nonneg hp.le 3)]
  have hDr : Dread ≤ B₀*P^3 := by
    have hS' : ((S+1:ℕ):ℝ) ≤ P := by push_cast; linarith only [hS]
    have hS'' : 6*((S+1:ℕ):ℝ)+2 ≤ 8*P := by linarith only [hS',hP]
    have hM'' : 3*M ≤ 3*P := by linarith only [hM']
    have h := mul_le_mul hS'' hM'' (by positivity) (by positivity)
    have hK' := mul_le_mul_of_nonneg_left hPow₃ (show 0 ≤ 2*Kr by positivity)
    unfold Dread variationReadoutErrorCap B₀
    nlinarith only [h,hK',hS',hP3,hP23,hPow₃,mul_nonneg hK.le (pow_nonneg hp.le 3)]
  have hGeneric {v : ℝ} (hv : 0 < v) (hvP : v ≤ B₀*P^3) : 1/(A*P^4) ≤ ζ/(32*v) := by
    have hDen : 32*v/ζ ≤ A*P^4 := by
      rw [div_eq_mul_inv]
      have h := mul_le_mul (mul_le_mul_of_nonneg_left hvP (show 0 ≤ (32:ℝ) by norm_num))
        hInv (inv_nonneg.mpr hζ.le) (by positivity)
      exact h.trans_eq (by unfold A; ring)
    have h := div_le_div_of_nonneg_left (show 0 ≤ (1:ℝ) by norm_num) (by positivity : 0 < 32*v/ζ) hDen
    exact h.trans_eq (by field_simp)
  exact ⟨h1B,hGeneric hDpos hD,hGeneric hDrpos hDr⟩

private theorem mul_div_rpow (P a b x y : ℝ) (hP : 0 < P)
    (ha : 0 ≤ a) (hb : 0 ≤ b) {u v : ℝ}
    (hu : a/P^x ≤ u) (hv : b/P^y ≤ v) :
    (a*b)/P^(x+y) ≤ u*v := by
  rw [Real.rpow_add hP, ← div_mul_div_comm]
  exact mul_le_mul hu hv (by positivity) ((by positivity : 0 ≤ a/P^x).trans hu)

theorem rawCountingWindowLog_le_log_resources (C : SharedRawWindowConstants) {ν θ : ℝ}
    (hν : 1 < ν) (hθ₁ : θ ≤ 1) :
    ∃ c : ℝ, 0 < c ∧ ∀ (d S : ℕ) {ζ M : ℝ}, 0 < ζ → ζ ≤ 1 → 0 ≤ M →
      rawCountingWindowLog C ν θ d S ζ M ≤ c*Real.log (rawCountingResourceArgument d S ζ M) := by
  obtain ⟨A,hA,hpoly⟩ := rawCounting_precisions_polynomial C
  let a := A⁻¹
  let b := (100:ℝ)^(-(ν+1))
  let a₀ : Fin 7 → ℝ := ![C.initialStudent*a*b,C.hiddenStudent*a*b,
    C.hiddenMarker*a/2,3*C.hiddenInactive*a/8,C.readoutMarker*a/2,
    3*C.readoutInactive*a^2/8,standardNormalMarker*a]
  let q := min 1 (Finset.univ.inf' Finset.univ_nonempty a₀)
  let k := 9+2*(ν+1)
  have ha : 0 < a := by positivity
  have hb : 0 < b := by unfold b; positivity
  have hq : 0 < q := by
    refine lt_min zero_lt_one ((Finset.lt_inf'_iff Finset.univ_nonempty).mpr ?_)
    intro j _
    fin_cases j
    · change 0 < C.initialStudent*a*b; positivity [C.initialStudent_pos]
    · change 0 < C.hiddenStudent*a*b; positivity [C.hiddenStudent_pos]
    · change 0 < C.hiddenMarker*a/2; positivity [C.hiddenMarker_pos]
    · change 0 < 3*C.hiddenInactive*a/8; positivity [C.hiddenInactive_pos]
    · change 0 < C.readoutMarker*a/2; positivity [C.readoutMarker_pos]
    · change 0 < 3*C.readoutInactive*a^2/8; positivity [C.readoutInactive_pos]
    · change 0 < standardNormalMarker*a; positivity [standardNormalMarker_pos]
  have hq₁ : q ≤ 1 := min_le_left _ _
  have hqa (j : Fin 7) : q ≤ a₀ j := (min_le_right _ _).trans (Finset.inf'_le _ (Finset.mem_univ j))
  have hlogq : 0 ≤ -Real.log q := neg_nonneg.mpr (Real.log_nonpos hq.le hq₁)
  have hlog₂ : 0 < Real.log 2 := Real.log_pos (by norm_num)
  let c := k+(-Real.log q)/Real.log 2
  have hk : 9 ≤ k := by unfold k; linarith only [hν]
  refine ⟨c,by unfold c; linarith only [hk,div_nonneg hlogq hlog₂.le],?_⟩
  intro d S ζ M hζ hζ₁ hM
  let P := rawCountingResourceArgument d S ζ M
  let B := rawCountingCoefficientCap S ζ
  let ε := rawHiddenWindowPrecision d S ζ C.hiddenBackground
  let er := rawCountingReadoutPrecision C S ζ M
  obtain ⟨hP₂,_,hS,_,_⟩ := rawCountingResourceArgument_bounds d S hζ hζ₁ hM
  have hP : 1 ≤ P := by linarith only [hP₂]
  have hp : 0 < P := by linarith only [hP₂]
  obtain ⟨hB,hLε,hLer⟩ := hpoly d S hζ hζ₁ hM
  have hε := (rawHiddenWindowPrecision_properties (d := d) (S := S) hζ hζ₁ C.hiddenBackground_pos).1
  have her := (rawReadoutWindowPrecision_properties (Nat.succ_pos S) hζ hζ₁
    (show 0 ≤ 3*M by positivity) C.readoutBackground_pos).1
  have hε₁ : ε ≤ 1 := hε.2.trans (by norm_num)
  have her₁ : er ≤ 1 := by
    have hden : (1:ℝ) ≤ 4*(((S+1:ℕ):ℝ)) := by push_cast; linarith [Nat.cast_nonneg (α := ℝ) S]
    exact her.2.trans ((div_le_iff₀ (by positivity)).mpr (by simpa only [one_mul] using hden))
  have hε' : a/P^(4:ℝ) ≤ ε := by
    have he : a/P^(4:ℝ) = 1/(A*P^4) := by rw [show (4:ℝ) = ((4:ℕ):ℝ) by norm_num, Real.rpow_natCast]; unfold a; ring
    rw [he]
    exact hLε
  have her' : a/P^(4:ℝ) ≤ er := by
    have he : a/P^(4:ℝ) = 1/(A*P^4) := by rw [show (4:ℝ) = ((4:ℕ):ℝ) by norm_num, Real.rpow_natCast]; unfold a; ring
    rw [he]
    exact hLer
  have hG : 0 ≤ rawCountingGain S ζ :=
    zero_le_one.trans (rawCountingGain_properties S hζ hζ₁).2.2.1
  have hB₀ : 0 ≤ B := by unfold B rawCountingCoefficientCap; positivity
  have hB' : b/P^(2*(ν+1)) ≤ (1+B)^(-(ν+1)) := by
    have h := Real.rpow_le_rpow_of_nonpos (show 0 < 1+B by positivity) hB
      (show -(ν+1) ≤ 0 by linarith only [hν])
    rw [Real.mul_rpow (by norm_num : 0 ≤ (100:ℝ)) (sq_nonneg P),
      ← Real.rpow_natCast_mul hp.le] at h
    rw [div_eq_mul_inv, ← Real.rpow_neg hp.le]
    unfold b
    rwa [show ((2:ℕ):ℝ)*(-(ν+1)) = -(2*(ν+1)) by push_cast; ring] at h
  have hmin {j : Fin 7} {e : ℝ} (he : e ≤ k)
      (hf : a₀ j/P^e ≤ rawCountingUnitMass C ν θ d S ζ M j) :
      q/P^k ≤ rawCountingUnitMass C ν θ d S ζ M j := by
    exact (div_le_div_of_nonneg_left hq.le (Real.rpow_pos_of_pos hp _) (Real.rpow_le_rpow_of_exponent_le hP he)).trans
      ((div_le_div_of_nonneg_right (hqa j) (Real.rpow_nonneg hp.le _)).trans hf)
  have hstudent {v : ℝ} (hv : 0 ≤ v) :
      v*a*b/P^(4+2*(ν+1)) ≤ v*ε*(1+B)^(-(ν+1)) := by
    have h := mul_div_rpow P a b 4 (2*(ν+1)) hp ha.le hb.le hε' hB'
    calc
      _ = v*(a*b/P^(4+2*(ν+1))) := by ring
      _ ≤ v*(ε*(1+B)^(-(ν+1))) := mul_le_mul_of_nonneg_left h hv
      _ = _ := by ring
  have hmarker {v u : ℝ} (hv : 0 < v) (hu : a/P^(4:ℝ) ≤ u) :
      v*a/2/P^(5:ℝ) ≤ v*u/(2*((S:ℝ)+1)) := by
    have hv' : (v/2)/P^(1:ℝ) ≤ v/(2*((S:ℝ)+1)) := by
      rw [Real.rpow_one,div_div]
      exact div_le_div_of_nonneg_left hv.le (by positivity) (by linarith only [hS])
    have hh := mul_div_rpow P (v/2) a 1 4 hp (by positivity) ha.le hv' hu
    calc
      _ = (v/2*a)/P^(1+4:ℝ) := by rw [show (1+4:ℝ) = 5 by norm_num]; ring
      _ ≤ _ := hh.trans_eq (by ring)
  have hinactive {v u r : ℝ} (hv : 0 < v) (hu : 0 < u) (hu₁ : u ≤ 1)
      (hr : r/P^(4:ℝ) ≤ u) (hr₀ : 0 ≤ r) :
      3*v*r/8/P^(5:ℝ) ≤ (3/4:ℝ)*(v/((S:ℝ)+2)*(u/2)^θ) := by
    have hv' : v/P^(1:ℝ) ≤ v/((S:ℝ)+2) := by
      rw [Real.rpow_one]
      exact div_le_div_of_nonneg_left hv.le (by positivity) hS
    have h := mul_div_rpow P v r 1 4 hp hv.le hr₀ hv' hr
    have hpow : u/2 ≤ (u/2)^θ := by
      simpa only [Real.rpow_one] using
        Real.rpow_le_rpow_of_exponent_ge (show 0 < u/2 by positivity) (by linarith only [hu₁]) hθ₁
    calc
      _ = (3/8:ℝ)*(v*r/P^(1+4:ℝ)) := by rw [show (1+4:ℝ) = 5 by norm_num]; ring
      _ ≤ (3/8:ℝ)*(v/((S:ℝ)+2)*u) := mul_le_mul_of_nonneg_left h (by norm_num)
      _ = (3/4:ℝ)*(v/((S:ℝ)+2)*(u/2)) := by ring
      _ ≤ _ := mul_le_mul_of_nonneg_left (mul_le_mul_of_nonneg_left hpow (by positivity)) (by norm_num)
  have hread : 3*C.readoutInactive*a^2/8/P^(9:ℝ) ≤
      (3/4:ℝ)*(C.readoutInactive/((S:ℝ)+2)*(er^2/2)^θ) := by
    have hv' : C.readoutInactive/P^(1:ℝ) ≤ C.readoutInactive/((S:ℝ)+2) := by
      rw [Real.rpow_one]
      exact div_le_div_of_nonneg_left C.readoutInactive_pos.le (by positivity) hS
    have hr : a*a/P^(4+4:ℝ) ≤ er*er := mul_div_rpow P a a 4 4 hp ha.le ha.le her' her'
    have h := mul_div_rpow P C.readoutInactive (a*a) 1 (4+4) hp C.readoutInactive_pos.le (by positivity) hv' hr
    have hpow : er^2/2 ≤ (er^2/2)^θ := by
      simpa only [Real.rpow_one] using Real.rpow_le_rpow_of_exponent_ge
        (show 0 < er^2/2 by positivity [her.1])
        (by have hh : er^2 ≤ 1 := pow_le_one₀ (show 0 ≤ er from her.1.le) her₁
            linarith only [hh]) hθ₁
    calc
      _ = (3/8:ℝ)*(C.readoutInactive*(a*a)/P^(1+(4+4):ℝ)) := by rw [show (1+(4+4):ℝ) = 9 by norm_num]; ring
      _ ≤ (3/8:ℝ)*(C.readoutInactive/((S:ℝ)+2)*(er*er)) := mul_le_mul_of_nonneg_left h (by norm_num)
      _ = (3/4:ℝ)*(C.readoutInactive/((S:ℝ)+2)*(er^2/2)) := by ring
      _ ≤ _ := mul_le_mul_of_nonneg_left (mul_le_mul_of_nonneg_left hpow (by positivity [C.readoutInactive_pos])) (by norm_num)
  have hf (j : Fin 7) : q/P^k ≤ rawCountingUnitMass C ν θ d S ζ M j := by
    fin_cases j
    · exact hmin (e := 4+2*(ν+1)) (by unfold k; linarith) (hstudent C.initialStudent_pos.le)
    · exact hmin (e := 4+2*(ν+1)) (by unfold k; linarith) (hstudent C.hiddenStudent_pos.le)
    · exact hmin (e := 5) (by linarith only [hk]) (hmarker C.hiddenMarker_pos hε')
    · exact hmin (e := 5) (by linarith only [hk]) (hinactive C.hiddenInactive_pos hε.1 hε₁ hε' ha.le)
    · exact hmin (e := 5) (by linarith only [hk]) (hmarker C.readoutMarker_pos her')
    · exact hmin (e := 9) hk hread
    · apply hmin (e := 4) (by linarith only [hk])
      change standardNormalMarker*a/P^(4:ℝ) ≤ standardNormalMarker*er
      rw [mul_div_assoc]
      exact mul_le_mul_of_nonneg_left her' standardNormalMarker_pos.le
  have hfloor : q/P^k ≤ rawCountingWindowFloor C ν θ d S ζ M := by
    refine le_min ?_ ((Finset.le_inf'_iff Finset.univ_nonempty _).mpr (fun j _ => hf j))
    exact (div_le_self hq.le (Real.one_le_rpow hP (by linarith only [hk]))).trans hq₁
  have hlog := Real.log_le_log (show 0 < q/P^k by positivity) hfloor
  rw [Real.log_div hq.ne' (Real.rpow_pos_of_pos hp _).ne',Real.log_rpow hp] at hlog
  have hL := Real.log_le_log (show 0 < (2:ℝ) by norm_num) hP₂
  have hlast : -Real.log q ≤ (-Real.log q)/Real.log 2*Real.log P := by
    calc
      _ = (-Real.log q)/Real.log 2*Real.log 2 := by field_simp
      _ ≤ _ := mul_le_mul_of_nonneg_left hL (div_nonneg hlogq hlog₂.le)
  unfold rawCountingWindowLog c
  nlinarith only [hlog,hlast]

end
end NeuralGeneralization.Agnostic
