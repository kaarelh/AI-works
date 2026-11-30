import NeuralGeneralization.AgnosticReluUpperGrowingResources

/-! Uniform polynomial remainder bounds for the strict ReLU subcritical range. -/
namespace NeuralGeneralization.Agnostic
open Filter
open scoped Topology

noncomputable section

private theorem relu_finite_comparison_log_bound {d r : ℕ} {C_E C_U q : ℝ}
    (hCE : 0 < C_E) (hCU : 1 ≤ C_U) (hq₀ : 0 ≤ q) (hq₁ : q ≤ 1) :
    ∃ G₀ > (0:ℝ), ∀ {n : ℕ}, 0 < n → ∀ {E U l : ℝ}, 0 ≤ E → 0 ≤ U →
      E ≤ C_E*(n:ℝ)^q → U+1 ≤ C_U*(n:ℝ) → (n:ℝ)⁻¹ ≤ l →
      let D₀ := (d:ℝ)+r+2
      let K := Real.sqrt 2*(r+2:ℝ)*(Real.sqrt (E/(r+2:ℝ))+1)^(r+1)
      E+1+D₀*Real.log 2+2*D₀*Real.log (4*K*(U+1)/l) ≤ G₀*rawSampleLog n*(n:ℝ)^q := by
  let L := (r+2:ℝ)
  let D₀ := (d:ℝ)+r+2
  let C_K := Real.sqrt 2*L*(Real.sqrt (C_E/L)+1)^(r+1)
  let J := 4*C_K*C_U
  let G₀ := C_E+1+D₀*Real.log 2+2*D₀*(|Real.log J|+(r+1:ℝ)+2)
  have hL : 0 < L := by unfold L; positivity
  have hCK : 0 < C_K := by unfold C_K; positivity
  have hJ : 0 < J := by unfold J; positivity
  have hG₀ : 0 < G₀ := by
    have hLog := Real.log_nonneg (by norm_num : (1:ℝ) ≤ 2)
    unfold G₀ D₀
    positivity
  refine ⟨G₀,hG₀,?_⟩
  intro n hn E U l hE hU hE' hU' hl₀ _ K
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn
  have hl : 0 < l := (inv_pos.mpr hnR).trans_le hl₀
  have hln : l⁻¹ ≤ (n:ℝ) := (inv_anti₀ (inv_pos.mpr hnR) hl₀).trans_eq (inv_inv _)
  let s := rawSampleLog n
  let x := (n:ℝ)^q
  have hs : 1 ≤ s := raw_sample_log_ge_one n
  have hx : 1 ≤ x := Real.one_le_rpow hn₁ hq₀
  have hxN : x ≤ (n:ℝ) :=
    (Real.rpow_le_rpow_of_exponent_le hn₁ hq₁).trans_eq (Real.rpow_one _)
  have hSq : Real.sqrt (E/L) ≤ Real.sqrt (C_E/L)*(n:ℝ) := by
    have hEN := hE'.trans (mul_le_mul_of_nonneg_left hxN hCE.le)
    have h := Real.sqrt_le_sqrt (div_le_div_of_nonneg_right hEN hL.le)
    have he : C_E*(n:ℝ)/L = (C_E/L)*(n:ℝ) := by ring
    rw [he,Real.sqrt_mul (by positivity)] at h
    have hnR' : Real.sqrt (n:ℝ) ≤ n :=
      (Real.sqrt_le_iff).2 ⟨hnR.le,by nlinarith only [mul_le_mul_of_nonneg_right hn₁ hnR.le]⟩
    exact h.trans (mul_le_mul_of_nonneg_left hnR' (Real.sqrt_nonneg _))
  have hK : K ≤ C_K*(n:ℝ)^(r+1) := by
    have hh : Real.sqrt (E/L)+1 ≤ (Real.sqrt (C_E/L)+1)*(n:ℝ) := by
      nlinarith only [hSq,hn₁]
    have h := mul_le_mul_of_nonneg_left (pow_le_pow_left₀ (by positivity) hh (r+1))
      (show 0 ≤ Real.sqrt 2*L by positivity)
    rw [mul_pow,← mul_assoc] at h
    exact h
  have hK₀ : 0 < K := by unfold K; positivity
  have hLog : Real.log (4*K*(U+1)/l) ≤ (|Real.log J|+(r+1:ℝ)+2)*s := by
    have hArg : 4*K*(U+1)/l ≤ J*(n:ℝ)^((r+1)+2) := by
      rw [div_eq_mul_inv]
      have hKU := mul_le_mul (mul_le_mul_of_nonneg_left hK (by norm_num : 0 ≤ (4:ℝ))) hU'
        (by positivity : 0 ≤ U+1) (by positivity)
      have hh := mul_le_mul hKU hln (inv_nonneg.mpr hl.le) (by positivity)
      apply hh.trans_eq
      unfold J
      rw [pow_add]
      ring
    have h := Real.log_le_log (by positivity : 0 < 4*K*(U+1)/l) hArg
    rw [Real.log_mul hJ.ne' (by positivity),Real.log_pow] at h
    push_cast at h
    have hlog := Real.log_le_log hnR (show (n:ℝ) ≤ (n:ℝ)+2 by linarith)
    have hlog' : Real.log (n:ℝ) ≤ s := by unfold s rawSampleLog; linarith only [hlog]
    nlinarith only [h,mul_le_mul_of_nonneg_left hlog' (show 0 ≤ (r:ℝ)+1+2 by positivity),
      le_mul_of_one_le_right (abs_nonneg (Real.log J)) hs,le_abs_self (Real.log J)]
  have hsx : 1 ≤ s*x := one_le_mul_of_one_le_of_one_le hs hx
  have hh := mul_le_mul_of_nonneg_left hLog (show 0 ≤ 2*D₀ by unfold D₀; positivity)
  let C := |Real.log J|+(r+1:ℝ)+2
  have hF := le_mul_of_one_le_right (show 0 ≤ 1+D₀*Real.log 2 by
    have hl := Real.log_nonneg (by norm_num : (1:ℝ) ≤ 2)
    unfold D₀; positivity) hsx
  have hP := le_mul_of_one_le_left (show 0 ≤ C_E*x by positivity) hs
  have hQ := le_mul_of_one_le_right (show 0 ≤ 2*D₀*C*s by unfold D₀ C; positivity) hx
  change E+1+D₀*Real.log 2+2*D₀*Real.log (4*K*(U+1)/l) ≤ G₀*s*x
  change 2*D₀*Real.log (4*K*(U+1)/l) ≤ 2*D₀*(C*s) at hh
  unfold G₀
  change _ ≤ (C_E+1+D₀*Real.log 2+2*D₀*C)*s*x
  nlinarith only [hE',hh,hF,hP,hQ]

private theorem relu_exp_temperature_le {l : ℝ} (hl : 0 < l) : Real.exp (-1/l) ≤ l := by
  have h : l⁻¹ ≤ Real.exp l⁻¹ := by linarith only [Real.add_one_le_exp l⁻¹]
  simpa only [neg_div,one_div,Real.exp_neg,inv_inv] using inv_anti₀ (inv_pos.mpr hl) h

theorem relu_upper_growing_remainders {d r : ℕ} (hd : 0 < d) {T δ a b : ℝ}
    (hT : 1 ≤ T) (hδ : 0 < δ) (hδ₁ : δ ≤ 1) (ha : 0 ≤ a) (hb : 0 ≤ b)
    (hSub : (r+1:ℝ)*a+(r+2:ℝ)*b < 1/2) (M : ℝ) (hM : 0 ≤ M) :
    ∃ C > (0:ℝ), ∀ n ≥ 2,
      let m := reluGrowingComparisonWidth n a
      let B := (n:ℝ)^b
      let β := (1-2*((r+1:ℝ)*a+(r+2:ℝ)*b))/(r+2:ℝ)
      let D₀ := (d:ℝ)+r+2
      let A := reluShellDeviation d r n (reluUpperShellCount n T) δ
      let l := reluUpperRegularization d r n T δ
      let E := reluTeacherEnergy d m r B
      let U := reluTeacherAmplitude d m r B
      let K := Real.sqrt 2*(r+2:ℝ)*(Real.sqrt (E/(r+2:ℝ))+1)^(r+1)
      let G := E+1+D₀*Real.log 2+2*D₀*Real.log (4*K*(U+1)/l)
      let err := C*(rawSampleLog n)^4*(n:ℝ)^(-β)
      l ≤ C*(rawSampleLog n)^2*(n:ℝ)^(-(1/(r+2:ℝ))) ∧
        ∀ {R : ℝ}, 0 ≤ R → R ≤ 1 →
          l*E+(A+A^2)+reluTeacherDeviation n δ R U ≤ err ∧
          l*G+(Real.sqrt T*A+A^2)+reluTeacherDeviation n δ R U+2*M*Real.exp (-1/l) ≤ err := by
  let L := (r+2:ℝ)
  let s := (r+1:ℝ)*a+L*b
  let β := (1-2*s)/L
  let q := 2*s/L
  let C_E := L*((d:ℝ)*((d:ℝ)+1))^(L⁻¹)
  let C_U := (d:ℝ)+2
  have hD : 0 < (d:ℝ) := Nat.cast_pos.mpr hd
  have hL₂ : 2 ≤ L := by unfold L; linarith only [Nat.cast_nonneg (α := ℝ) r]
  have hL : 0 < L := by linarith only [hL₂]
  have hs : 0 ≤ s := by unfold s L; positivity
  have hq : 0 ≤ q := by unfold q; positivity
  have hq₁ : q ≤ 1 := (div_le_one hL).2 (by linarith only [hSub,hL₂])
  have hβ : β ≤ 1/2-s := by
    apply (div_le_iff₀ hL).2
    nlinarith only [mul_nonneg (sub_nonneg.mpr hL₂) (sub_nonneg.mpr hSub.le)]
  have hβ₀ : 0 < β := by unfold β; exact div_pos (by linarith only [hSub]) hL
  have hβ' : β ≤ 1/L := div_le_div_of_nonneg_right (by linarith only [hs]) hL.le
  have hβ₁ : β ≤ 1/2 := by linarith only [hβ,hs]
  have hCE : 0 < C_E := by unfold C_E; positivity
  have hCU : 1 ≤ C_U := by unfold C_U; linarith only [hD]
  obtain ⟨D,hD₁,hScale⟩ := relu_upper_regularization_log_bound (r := r) hd hT hδ hδ₁
  obtain ⟨G₀,hG₀,hG⟩ := relu_finite_comparison_log_bound (d := d) (r := r) hCE hCU hq hq₁
  let X := C_U*Real.sqrt (2*Real.log (2/δ))+2*C_U^2*Real.log (2/δ)/3
  let C := D+D*(C_E+G₀)+(1+Real.sqrt T)*D+D^2+X+2*M*D
  have hX : 0 ≤ X := by
    have hlog : 0 ≤ Real.log (2/δ) :=
      Real.log_nonneg ((le_div_iff₀ hδ).2 (by linarith only [hδ₁]))
    unfold X C_U
    positivity
  have hC : 0 < C := by unfold C; positivity
  refine ⟨C,hC,?_⟩
  intro n hn m B _ _ A l E U K G err
  have hn₀ : 0 < n := by omega
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn₀
  have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn₀
  let t := rawSampleLog n
  let Z := t^4*(n:ℝ)^(-β)
  have ht : 1 ≤ t := raw_sample_log_ge_one n
  have hz : 0 ≤ Z := by unfold Z; positivity
  obtain ⟨hl,hlN,hlD,hAD⟩ := hScale n hn
  change l ≤ D*t^2*(n:ℝ)^(-(1/L)) at hlD
  change A ≤ D*t^2*(n:ℝ)^(-(1/2):ℝ) at hAD
  have hA : 0 ≤ A := reluShellDeviation_nonneg hd
  obtain ⟨_,_,⟨hE,hEU⟩,⟨hU,hUU⟩⟩ := relu_growing_comparison_resources (d := d) (r := r) hn₀ ha hb
  change E ≤ C_E*(n:ℝ)^q at hEU
  change U+1 ≤ C_U*(n:ℝ)^s at hUU
  have hUL : U+1 ≤ C_U*(n:ℝ) := hUU.trans (mul_le_mul_of_nonneg_left
    ((Real.rpow_le_rpow_of_exponent_le hn₁ (by linarith only [hSub] : s ≤ 1)).trans_eq (Real.rpow_one _))
    (by linarith only [hCU]))
  have hGU : G ≤ G₀*t*(n:ℝ)^q := hG hn₀ hE hU hEU hUL hlN
  have hBridge {p : ℕ} (hp : p ≤ 4) {u : ℝ} (hu : β ≤ u) :
      t^p*(n:ℝ)^(-u) ≤ Z := by
    have h := Real.rpow_le_rpow_of_exponent_le hn₁ (neg_le_neg hu)
    exact mul_le_mul (pow_le_pow_right₀ ht hp) h (Real.rpow_nonneg hnR.le _) (by positivity)
  have hlZ : l ≤ D*Z := hlD.trans (by
    rw [mul_assoc]
    exact mul_le_mul_of_nonneg_left (hBridge (by decide) hβ') hD₁.le)
  have hAZ : A ≤ D*Z := hAD.trans (by
    rw [mul_assoc]
    exact mul_le_mul_of_nonneg_left (hBridge (by decide) hβ₁) hD₁.le)
  have hAA : A^2 ≤ D^2*Z := by
    have h := pow_le_pow_left₀ hA hAD 2
    rw [mul_pow,mul_pow,← pow_mul,← Real.rpow_mul_natCast hnR.le] at h
    rw [show (-(1/2):ℝ)*(↑(2:ℕ):ℝ) = -(1:ℝ) by norm_num] at h
    rw [mul_assoc] at h
    exact h.trans (mul_le_mul_of_nonneg_left
      (hBridge (p := 4) (u := 1) le_rfl (by linarith only [hβ₁])) (sq_nonneg _))
  have hEq : -(1/L)+q = -β := by unfold q β; ring
  have hlE : l*E ≤ D*C_E*Z := by
    calc
      _ ≤ (D*t^2*(n:ℝ)^(-(1/L)))*(C_E*(n:ℝ)^q) :=
        mul_le_mul hlD hEU hE (by positivity)
      _ = D*C_E*(t^2*((n:ℝ)^(-(1/L))*(n:ℝ)^q)) := by ring
      _ ≤ _ := by
        rw [← Real.rpow_add hnR,hEq]
        exact mul_le_mul_of_nonneg_left (hBridge (by decide) le_rfl) (by positivity)
  have hlG : l*G ≤ D*G₀*Z := by
    have h := mul_le_mul_of_nonneg_right hGU hl.le
    rw [mul_comm G l] at h
    refine h.trans ?_
    calc
      _ ≤ (G₀*t*(n:ℝ)^q)*(D*t^2*(n:ℝ)^(-(1/L))) :=
        mul_le_mul_of_nonneg_left hlD (by positivity)
      _ = D*G₀*(t^3*((n:ℝ)^(-(1/L))*(n:ℝ)^q)) := by ring
      _ ≤ _ := by
        rw [← Real.rpow_add hnR,hEq]
        exact mul_le_mul_of_nonneg_left (hBridge (by decide) le_rfl) (by positivity)
  have hCge : D ≤ C := by
    unfold C
    have h₁ : 0 ≤ D*(C_E+G₀) := by positivity
    have h₂ : 0 ≤ (1+Real.sqrt T)*D := by positivity
    have h₃ : 0 ≤ 2*M*D := by positivity
    linarith only [h₁,h₂,h₃,sq_nonneg D,hX]
  refine ⟨hlD.trans (mul_le_mul_of_nonneg_right (mul_le_mul_of_nonneg_right hCge (sq_nonneg t))
    (Real.rpow_nonneg hnR.le _)),?_⟩
  intro R hR hR₁
  have hDev := relu_growing_teacher_deviation hn₀ hs hSub hβ hδ hδ₁ hR hR₁ hU hUU
  change reluTeacherDeviation n δ R U ≤ X*(n:ℝ)^(-β) at hDev
  have hDevZ : reluTeacherDeviation n δ R U ≤ X*Z := hDev.trans (mul_le_mul_of_nonneg_left
    (by simpa only [pow_zero,one_mul] using hBridge (p := 0) (by decide) le_rfl) hX)
  have hTail := mul_le_mul_of_nonneg_left ((relu_exp_temperature_le hl).trans hlZ)
    (show 0 ≤ 2*M by positivity)
  have hTA := mul_le_mul_of_nonneg_left hAZ (Real.sqrt_nonneg T)
  have hErr : err = C*Z := by unfold err Z; ring
  rw [hErr]
  unfold C
  constructor
  · nlinarith only [hlE,hAZ,hAA,hDevZ,mul_nonneg hD₁.le hz,
      mul_nonneg (show 0 ≤ D*G₀ by positivity) hz,
      mul_nonneg (show 0 ≤ Real.sqrt T*D by positivity) hz,
      mul_nonneg (show 0 ≤ 2*M*D by positivity) hz]
  · nlinarith only [hlG,hTA,hAA,hDevZ,hTail,mul_nonneg hD₁.le hz,
      mul_nonneg (show 0 ≤ D*C_E by positivity) hz]

end
end NeuralGeneralization.Agnostic
