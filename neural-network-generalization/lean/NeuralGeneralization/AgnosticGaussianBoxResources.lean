import NeuralGeneralization.AgnosticGaussianWidthContinuousCompilers

/-! Counting the native box wires and bounding the coefficient cap.
Only the grid resolution and the inverse strip width enter these powers. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 7300000

theorem dyadic_log_ceiling_upper {A : ℝ} (hA : 1 ≤ A) :
    (2:ℝ)^⌈Real.log A/Real.log 2⌉₊ ≤ 2*A := by
  let t := Real.log A/Real.log 2
  let J := ⌈t⌉₊
  have hTwo : 0 < Real.log 2 := Real.log_pos (by norm_num)
  have ht : 0 ≤ t := div_nonneg (Real.log_nonneg hA) hTwo.le
  have hJ : (J:ℝ) < t+1 := Nat.ceil_lt_add_one ht
  have h := mul_le_mul_of_nonneg_right hJ.le hTwo.le
  unfold t at h
  rw [add_mul,div_mul_cancel₀ _ hTwo.ne',one_mul] at h
  have hE := Real.exp_le_exp.mpr h
  rw [Real.exp_nat_mul,Real.exp_log (by norm_num : 0 < (2:ℝ)),
    Real.exp_add,Real.exp_log (zero_lt_one.trans_le hA),Real.exp_log (by norm_num : 0 < (2:ℝ)),mul_comm A] at hE
  exact hE

theorem gaussian_box_resource_bounds (d : ℕ) (hd : 0 < d) {a p b q : ℝ}
    (ha : 1 ≤ a) (hp : 0 ≤ p) (hb : 1 ≤ b) :
    ∃ C ≥ 1, ∀ {J : ℕ} {R w ζ : ℝ}, 1 ≤ R → 0 < w → 0 < ζ → ζ ≤ 1 →
      (2:ℝ)^J ≤ a*R^p → w⁻¹ ≤ b*R^q →
      (gaussianDyadicCompilerWidth d J:ℝ) ≤ C*R^(p*(d:ℝ)) ∧
      gaussianDyadicCompilerCap d J w ζ ≤ C*R^(max (p*(d:ℝ)) q)*Real.log (C*R/ζ) := by
  let s := p*(d:ℝ)
  let v := max s q
  let A := 32*a^d+Real.exp 1
  let C := A+(2*(d:ℝ)+2)*a^d+2+
    Real.log (32*(d:ℝ))*b+4*((d:ℝ)+1)*(1+s)+a^d
  have hS : 0 ≤ s := by unfold s; positivity
  have hV : 0 ≤ v := hS.trans (le_max_left _ _)
  have hA : 1 ≤ A := by
    have h := one_le_pow₀ (n := d) ha
    unfold A
    linarith only [h,Real.exp_nonneg 1]
  have haD : 0 ≤ a^d := pow_nonneg (zero_le_one.trans ha) _
  have hBC : 0 ≤ Real.log (32*(d:ℝ))*b := by
    have hD : (1:ℝ) ≤ d := by exact_mod_cast hd
    exact mul_nonneg (Real.log_nonneg (by linarith only [hD])) (zero_le_one.trans hb)
  have hC' : A ≤ C := by
    unfold C
    have h : 0 ≤ (2*(d:ℝ)+2)*a^d := by positivity
    have h' : 0 ≤ 4*((d:ℝ)+1)*(1+s) := by positivity
    linarith only [h,h',hBC,haD]
  refine ⟨C,hA.trans hC',?_⟩
  intro J R w ζ hR hw hζ hζ₁ hGrid hStrip
  let M := (gaussianDyadicBoxCount d J:ℝ)
  let L := Real.log (C*R/ζ)
  let F := (2*(d:ℝ)+2)*a^d
  let B := Real.log (32*(d:ℝ))*b
  let G := 4*((d:ℝ)+1)*(1+s)
  have hM : M ≤ a^d*R^s := by
    have h := pow_le_pow_left₀ (by positivity : 0 ≤ (2:ℝ)^J) hGrid d
    unfold M gaussianDyadicBoxCount
    push_cast
    rw [mul_pow,← Real.rpow_natCast (R^p),← Real.rpow_mul (zero_le_one.trans hR)] at h
    exact h
  have hM₀ : 0 < M := by unfold M gaussianDyadicBoxCount; positivity
  have hR₀ : 0 < R := zero_lt_one.trans_le hR
  have hRpow : 1 ≤ R^s := Real.one_le_rpow hR hS
  have hRpow' : 1 ≤ R^v := Real.one_le_rpow hR hV
  have hAexp : Real.exp 1 ≤ A := le_add_of_nonneg_left (by positivity)
  have hL : 1 ≤ L := by
    have hC₀ : 0 < C := zero_lt_one.trans_le (hA.trans hC')
    have h₁ : C ≤ C*R := le_mul_of_one_le_right hC₀.le hR
    have h₂ : C*R ≤ C*R/ζ := le_div_self (by positivity) hζ hζ₁
    exact (Real.le_log_iff_exp_le (by positivity)).2 (hAexp.trans (hC'.trans (h₁.trans h₂)))
  have hLogM : Real.log (32*M/ζ) ≤ (1+s)*L := by
    have hFactor : 32*a^d ≤ C := (le_add_of_nonneg_right (Real.exp_nonneg 1)).trans hC'
    have hTop : 32*M/ζ ≤ (C/ζ)*R^s := by
      have h := div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_left hM (by norm_num : (0:ℝ) ≤ 32)) hζ.le
      apply h.trans
      have h' := mul_le_mul_of_nonneg_right hFactor (Real.rpow_nonneg hR₀.le s)
      exact div_le_div_of_nonneg_right ((by ring : 32*(a^d*R^s) = (32*a^d)*R^s).le.trans h') hζ.le |>.trans_eq (by ring)
    apply (Real.log_le_log (by positivity) hTop).trans
    have hC₀ : 0 < C := zero_lt_one.trans_le (hA.trans hC')
    rw [Real.log_mul (by positivity) (Real.rpow_pos_of_pos hR₀ s).ne',Real.log_rpow hR₀]
    have hCζ : Real.log (C/ζ) ≤ L := Real.log_le_log (by positivity)
      (div_le_div_of_nonneg_right (le_mul_of_one_le_right hC₀.le hR) hζ.le)
    have hRL : Real.log R ≤ L := Real.log_le_log hR₀ ((le_div_iff₀ hζ).2
      ((mul_le_of_le_one_right hR₀.le hζ₁).trans (le_mul_of_one_le_left hR₀.le (hA.trans hC'))))
    nlinarith only [hCζ,mul_le_mul_of_nonneg_left hRL hS]
  have hW : (gaussianDyadicCompilerWidth d J:ℝ) ≤ F*R^s := by
    unfold F gaussianDyadicCompilerWidth
    push_cast
    change (2*(d:ℝ)+1)*M+1 ≤ (2*(d:ℝ)+2)*a^d*R^s
    have h := mul_le_mul_of_nonneg_left hM (by positivity : 0 ≤ 2*(d:ℝ)+1)
    have h' : 1 ≤ a^d*R^s := one_le_mul_of_one_le_of_one_le (one_le_pow₀ ha) hRpow
    nlinarith only [h,h']
  have hFC : F ≤ C := by
    simp only [C,F]
    have h : 0 ≤ 4*((d:ℝ)+1)*(1+s) := by positivity
    linarith only [hA,hBC,h,haD]
  refine ⟨hW.trans (mul_le_mul_of_nonneg_right hFC (Real.rpow_nonneg hR₀.le _)),?_⟩
  have hPay (t : ℝ) (ht : t ≤ v) : R^t ≤ R^v*L :=
    (Real.rpow_le_rpow_of_exponent_le hR ht).trans (le_mul_of_one_le_right (Real.rpow_nonneg hR₀.le _) hL)
  have hK : 2*gaussianDyadicCompilerFirstGain d w ≤ B*(R^v*L) := by
    have he : 2*gaussianDyadicCompilerFirstGain d w = Real.log (32*(d:ℝ))*w⁻¹ := by
      unfold gaussianDyadicCompilerFirstGain
      field_simp
    have hlog : 0 ≤ Real.log (32*(d:ℝ)) := by
      have hD : (1:ℝ) ≤ d := by exact_mod_cast hd
      exact Real.log_nonneg (by linarith only [hD])
    rw [he]
    have h := mul_le_mul_of_nonneg_left hStrip hlog
    exact (h.trans_eq (mul_assoc _ _ _).symm).trans (mul_le_mul_of_nonneg_left (hPay q (le_max_right _ _)) hBC)
  have hG : 4*((d:ℝ)+1)*gaussianDyadicCompilerCopyGain d J ζ ≤ G*(R^v*L) := by
    unfold gaussianDyadicCompilerCopyGain G
    have h := mul_le_mul_of_nonneg_left hLogM (by positivity : 0 ≤ 4*((d:ℝ)+1))
    apply (h.trans_eq (mul_assoc _ _ _).symm).trans
    exact mul_le_mul_of_nonneg_left (le_mul_of_one_le_left (zero_le_one.trans hL) hRpow') (by positivity)
  have hMP : M ≤ a^d*(R^v*L) := hM.trans (mul_le_mul_of_nonneg_left (hPay s (le_max_left _ _)) haD)
  have hTwo : (2:ℝ) ≤ 2*(R^v*L) :=
    le_mul_of_one_le_right (by norm_num) (one_le_mul_of_one_le_of_one_le hRpow' hL)
  have hC₁ : 2+B+G+a^d ≤ C := by
    simp only [C,B,G]
    have h : 0 ≤ (2*(d:ℝ)+2)*a^d := by positivity
    linarith only [h,hA]
  change 2+2*gaussianDyadicCompilerFirstGain d w+4*((d:ℝ)+1)*gaussianDyadicCompilerCopyGain d J ζ+M ≤ C*R^v*L
  calc
    _ ≤ 2*(R^v*L)+B*(R^v*L)+G*(R^v*L)+a^d*(R^v*L) := add_le_add (add_le_add (add_le_add hTwo hK) hG) hMP
    _ = (2+B+G+a^d)*(R^v*L) := by ring
    _ ≤ C*(R^v*L) := mul_le_mul_of_nonneg_right hC₁ (by positivity)
    _ = _ := by ring

end
end NeuralGeneralization.Agnostic
