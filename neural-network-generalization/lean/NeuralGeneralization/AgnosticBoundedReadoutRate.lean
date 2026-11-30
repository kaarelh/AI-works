import NeuralGeneralization.AgnosticBoundedReadoutRateLog

/-! At fixed input dimension and teacher depth the width-only resource
has the declared polynomial dependence on teacher width and learner depth. -/

namespace NeuralGeneralization.Agnostic
noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 1000000

theorem raw_bounded_readout_width_resource (d h : ℕ) {K α : ℝ} (hK : 1 ≤ K) (hα : 0 < α) :
    ∃ C > (0:ℝ), ∀ {d' J m H n : ℕ}, d' ≤ d*J+d →
      let L := boundedReadoutRateLog J m H n
      let W := rawBooleanOracleWidth d' m h n
      rawSlabOracleResource d J W h (H+1) (rawBooleanOraclePrecision n) K α (rawWidthAccuracy n) 1 ≤
        C*L^66*(((m:ℝ)+1)^(64*h)+(H:ℝ)+1) := by
  obtain ⟨T,hT,hPrec⟩ := raw_boolean_precision_log_bound
  let A := 4*((d:ℝ)+1+(d:ℝ))+T+2
  obtain ⟨V,hVDef⟩ : ∃ V : ℝ, V = A^32 := ⟨_,rfl⟩
  let E := ((d:ℝ)+1)^2*3^4+((d:ℝ)+1)*((h:ℝ)+1)*(V+1)^2+2*(T+2)^2
  let B := (1+α⁻¹)*(43+32*(h:ℝ)+Real.log ((V+2)*((d:ℝ)+2)*(K+2)*3))
  have hA : 1 ≤ A := by unfold A; linarith only [hT,Nat.cast_nonneg (α := ℝ) d]
  have hV : 1 ≤ V := hVDef.symm ▸ one_le_pow₀ hA
  have hLogC : 0 ≤ Real.log ((V+2)*((d:ℝ)+2)*(K+2)*3) := by
    apply Real.log_nonneg
    apply one_le_mul_of_one_le_of_one_le _ (by norm_num)
    apply one_le_mul_of_one_le_of_one_le _ (by linarith only [hK])
    exact one_le_mul_of_one_le_of_one_le (by linarith only [hV]) (by linarith only [Nat.cast_nonneg (α := ℝ) d])
  have hE : 0 ≤ E := by unfold E; positivity
  have hB : 0 ≤ B := by unfold B; positivity
  refine ⟨E*B^2+1,by positivity,?_⟩
  intro d' J m H n hd L W
  let M := (m:ℝ)+1
  let X := M^(64*h)+(H:ℝ)+1
  let Y := Real.sqrt X
  let G := rawSlabOracleLog d J W (H+1) K α (rawWidthAccuracy n) 1
  let U := (rawSlabOracleCount d J W h (H+1) (rawBooleanOraclePrecision n):ℝ)
  have hNLog : 0 ≤ Real.log ((n:ℝ)+2) := Real.log_nonneg (by linarith only [Nat.cast_nonneg (α := ℝ) n])
  have hMLog : 0 ≤ Real.log ((m:ℝ)+2) := Real.log_nonneg (by linarith only [Nat.cast_nonneg (α := ℝ) m])
  have hHLog : 0 ≤ Real.log ((H:ℝ)+3) := Real.log_nonneg (by linarith only [Nat.cast_nonneg (α := ℝ) H])
  have hNL : rawSampleLog n ≤ L := by
    unfold L boundedReadoutRateLog
    linarith only [hMLog,hHLog,Nat.cast_nonneg (α := ℝ) J]
  have hL : 1 ≤ L := (raw_sample_log_ge_one n).trans hNL
  have hJL : (J:ℝ) ≤ L := by unfold L boundedReadoutRateLog; linarith only [raw_sample_log_ge_one n,hMLog,hHLog]
  have hTL := (hPrec n).trans (mul_le_mul_of_nonneg_left hNL (zero_le_one.trans hT))
  have hM : 1 ≤ M := by unfold M; linarith only [Nat.cast_nonneg (α := ℝ) m]
  have hX : 1 ≤ X := by
    unfold X
    have h := pow_nonneg (zero_le_one.trans hM) (64*h)
    linarith only [h,Nat.cast_nonneg (α := ℝ) H]
  have hY₂ : Y^2 = X := Real.sq_sqrt (zero_le_one.trans hX)
  have hY : 1 ≤ Y := by unfold Y; rw [← Real.sqrt_one]; exact Real.sqrt_le_sqrt hX
  have hD' : (d':ℝ)+1 ≤ ((d:ℝ)+1+(d:ℝ))*L := by
    have hdR : (d':ℝ) ≤ (d:ℝ)*(J:ℝ)+(d:ℝ) := by exact_mod_cast hd
    have h1 := mul_le_mul_of_nonneg_left hJL (Nat.cast_nonneg (α := ℝ) d)
    have h2 := mul_le_mul_of_nonneg_left hL (show 0 ≤ (d:ℝ)+1 by positivity)
    nlinarith only [hdR,h1,h2]
  have hPrec' : (booleanCompilerPrecision (rawWidthAccuracy n):ℝ) ≤ T*L := by
    exact (Nat.cast_le.mpr (rawBooleanOraclePrecision_ge n)).trans hTL
  have hBase : (rawCompilerGrowthBase d' m h n:ℝ) ≤ A*L*M^h := by
    have hA' := mul_le_mul_of_nonneg_right hD' (pow_nonneg (zero_le_one.trans hM) h)
    have hV' : (booleanCompilerPrecision (rawWidthAccuracy n):ℝ)+2 ≤ (T+2)*L*M^h :=
      (by linarith only [hPrec',hL] : _ ≤ (T+2)*L).trans
      (le_mul_of_one_le_right (by positivity) (one_le_pow₀ hM))
    unfold rawCompilerGrowthBase
    push_cast
    change 4*(((d':ℝ)+1)*M^h)+(booleanCompilerPrecision (rawWidthAccuracy n):ℝ)+2 ≤ _
    have hh := mul_le_mul_of_nonneg_left hA' (by norm_num : (0:ℝ) ≤ 4)
    unfold A
    nlinarith only [hV',hh]
  have hW' : (W:ℝ) ≤ V*L^32*M^(32*h) := by
    have hw := pow_le_pow_left₀ (Nat.cast_nonneg (α := ℝ) (rawCompilerGrowthBase d' m h n)) hBase 32
    rw [show W = (rawCompilerGrowthBase d' m h n)^32 by rfl,Nat.cast_pow]
    exact hw.trans_eq (by rw [hVDef,mul_pow,mul_pow,← pow_mul,mul_comm h])
  have hMY : M^(32*h) ≤ Y := by
    apply (sq_le_sq₀ (pow_nonneg (zero_le_one.trans hM) _) (zero_le_one.trans hY)).mp
    rw [← pow_mul,hY₂,show 32*h*2 = 64*h by omega]
    unfold X
    linarith only [Nat.cast_nonneg (α := ℝ) H]
  have hWY : (W:ℝ) ≤ V*L^32*Y := hW'.trans (mul_le_mul_of_nonneg_left hMY (by positivity))
  have hHY : ((H+1:ℕ):ℝ) ≤ Y^2 := by
    rw [hY₂,Nat.cast_add,Nat.cast_one]
    unfold X
    have h := pow_nonneg (zero_le_one.trans hM) (64*h)
    linarith only [h]
  have hU : U ≤ E*L^64*Y^2 := by
    have hCount := raw_compiler_oracle_count_growth d J W h (H+1) (rawBooleanOraclePrecision n)
      (L := L) (Y := Y) (A := V) (B := 1) (C := T)
      hL hY (show 0 ≤ (1:ℝ) by norm_num) (zero_le_one.trans hT) hWY (by simpa only [one_mul] using hJL)
      hHY hTL
    simpa only [U,E,show (1:ℝ)+2 = 3 by norm_num] using hCount
  have hWL : (W:ℝ)+2 ≤ (V+2)*L^32*M^(32*h) := by
    let Q := L^32*M^(32*h)
    have h : 1 ≤ Q := one_le_mul_of_one_le_of_one_le (one_le_pow₀ hL) (one_le_pow₀ hM)
    have hm := mul_le_mul_of_nonneg_left h (by norm_num : (0:ℝ) ≤ 2)
    have hw : (W:ℝ) ≤ V*Q := by simpa only [Q,mul_assoc] using hW'
    calc
      _ ≤ V*Q+2*Q := add_le_add hw (by simpa only [mul_one] using hm)
      _ = _ := by rw [← add_mul]; unfold Q; rw [mul_assoc]

  have hWpos : 0 < (W:ℝ)+2 := add_pos_of_nonneg_of_pos (Nat.cast_nonneg _) (by norm_num)
  have hVpos : 0 < V+2 := add_pos_of_nonneg_of_pos (zero_le_one.trans hV) (by norm_num)
  have hLpos := zero_lt_one.trans_le hL
  have hMpos := zero_lt_one.trans_le hM
  have hLogW := Real.log_le_log hWpos hWL
  rw [Real.log_mul (mul_pos hVpos (pow_pos hLpos _)).ne' (pow_pos hMpos _).ne',
    Real.log_mul hVpos.ne' (pow_pos hLpos _).ne',
    Real.log_pow,Real.log_pow,Nat.cast_mul,Nat.cast_ofNat] at hLogW
  have hLogL : Real.log L ≤ L := (Real.log_le_sub_one_of_pos (zero_lt_one.trans_le hL)).trans (by linarith only)
  have hLogM : Real.log M ≤ L := by
    have hv : M ≤ (m:ℝ)+2 := by unfold M; linarith only
    exact (Real.log_le_log (zero_lt_one.trans_le hM) hv).trans (by
      unfold L boundedReadoutRateLog
      linarith only [raw_sample_log_ge_one n,hHLog,Nat.cast_nonneg (α := ℝ) J])
  have hLogH : Real.log ((H:ℝ)+3) ≤ L := by
    unfold L boundedReadoutRateLog
    linarith only [raw_sample_log_ge_one n,hMLog,Nat.cast_nonneg (α := ℝ) J]
  have hLogN : Real.log ((n:ℝ)+2) ≤ L := by unfold rawSampleLog at hNL; linarith only [hNL]
  let C := (V+2)*((d:ℝ)+2)*(K+2)*3
  have hConst : Real.log C =
      Real.log (V+2)+Real.log ((d:ℝ)+2)+Real.log (K+2)+Real.log 3 := by
    unfold C
    rw [Real.log_mul (by positivity) (by norm_num),Real.log_mul (by positivity) (by positivity),
      Real.log_mul (by positivity) (by positivity)]
  have hNpos : 0 < (n:ℝ)+2 := add_pos_of_nonneg_of_pos (Nat.cast_nonneg _) (by norm_num)
  have hHpos : 0 < (H:ℝ)+3 := add_pos_of_nonneg_of_pos (Nat.cast_nonneg _) (by norm_num)
  have hDpos : 0 < (d:ℝ)+2 := add_pos_of_nonneg_of_pos (Nat.cast_nonneg _) (by norm_num)
  have hKpos : 0 < K+2 := by linarith only [hK]
  have hConstL : Real.log C ≤ Real.log C*L := le_mul_of_one_le_right hLogC hL
  have hG' : G ≤ B*L := by
    unfold G rawSlabOracleLog
    rw [Nat.cast_add,Nat.cast_one,show ∀ x : ℝ, x+1+2=x+3 by intro x; ring,
      rawWidthAccuracy,div_div_eq_mul_div,div_one,show (1:ℝ)+2 = 3 by norm_num,
      Real.log_mul (mul_pos (mul_pos (mul_pos (mul_pos hHpos hWpos) hDpos) hKpos)
        (by norm_num : (0:ℝ) < 3)).ne' (pow_pos hNpos _).ne',Real.log_pow,
      Real.log_mul (mul_pos (mul_pos (mul_pos hHpos hWpos) hDpos) hKpos).ne' (by norm_num : (3:ℝ) ≠ 0),
      Real.log_mul (mul_pos (mul_pos hHpos hWpos) hDpos).ne' hKpos.ne',
      Real.log_mul (mul_pos hHpos hWpos).ne' hDpos.ne',Real.log_mul hHpos.ne' hWpos.ne']
    have hx : (J:ℝ)+(Real.log ((H:ℝ)+3)+Real.log ((W:ℝ)+2)+Real.log ((d:ℝ)+2)+
        Real.log (K+2)+Real.log 3+8*Real.log ((n:ℝ)+2)) ≤
          (43+32*(h:ℝ)+Real.log C)*L := by
      have hm := mul_le_mul_of_nonneg_left hLogM (show 0 ≤ 32*(h:ℝ) by positivity)
      have h8 := mul_le_mul_of_nonneg_left hLogN (show 0 ≤ (8:ℝ) by norm_num)
      have h32 := mul_le_mul_of_nonneg_left hLogL (show 0 ≤ (32:ℝ) by norm_num)
      nlinarith only [hConst,hConstL,hLogW,hJL,hLogH,hm,h8,h32,hL]
    have hm := mul_le_mul_of_nonneg_left hx (show 0 ≤ 1+α⁻¹ by positivity)
    change _ ≤ ((1+α⁻¹)*(43+32*(h:ℝ)+Real.log C))*L
    rw [mul_assoc]
    exact hm
  have hG : 0 ≤ G := by
    have hh : 1 ≤ (((H+1:ℕ):ℝ)+2)*((W:ℝ)+2)*((d:ℝ)+2)*(K+2)*(1+2) := by
      have hs (j : ℕ) : (1:ℝ) ≤ (j:ℝ)+2 := by linarith only [Nat.cast_nonneg (α := ℝ) j]
      exact one_le_mul_of_one_le_of_one_le (one_le_mul_of_one_le_of_one_le (one_le_mul_of_one_le_of_one_le
        (one_le_mul_of_one_le_of_one_le (hs _) (hs _)) (hs _)) (by linarith only [hK])) (by norm_num)
    obtain ⟨hζ,hζ₁⟩ := rawWidthAccuracy_properties n
    have he := Real.log_nonneg ((one_le_div₀ hζ).2 (hζ₁.trans hh))
    unfold G rawSlabOracleLog
    exact mul_nonneg (by positivity) (add_nonneg (Nat.cast_nonneg _) he)
  have hBnd := mul_le_mul hU (pow_le_pow_left₀ hG hG' 2) (sq_nonneg G)
    (show 0 ≤ E*L^64*Y^2 by positivity)
  have hLX : 1 ≤ L^66*X := one_le_mul_of_one_le_of_one_le (one_le_pow₀ hL) hX
  unfold rawSlabOracleResource
  change U*G^2+(1:ℝ)^2 ≤ (E*B^2+1)*L^66*X
  calc
    _ ≤ E*L^64*Y^2*(B*L)^2+L^66*X := add_le_add hBnd (by simpa only [one_pow] using hLX)
    _ = _ := by
      rw [hY₂]
      have combine (a b l x : ℝ) : a*l^64*x*(b*l)^2+l^66*x = (a*b^2+1)*l^66*x := by ring
      exact combine E B L X

theorem raw_bounded_readout_polylog_resource (d h : ℕ) {K α B : ℝ}
    (hK : 1 ≤ K) (hα : 0 < α) (hB : 0 ≤ B) :
    ∃ C > (0:ℝ), ∀ {d' J m H n : ℕ}, d' ≤ d*J+d →
      (J:ℝ) ≤ B*rawSampleLog (n+m) →
      let W := rawBooleanOracleWidth d' m h n
      rawSlabOracleResource d J W h (H+1) (rawBooleanOraclePrecision n) K α (rawWidthAccuracy n) 1 ≤
        C*(rawSampleLog (n+m+H+1))^66*(((m:ℝ)+1)^(64*h)+(H:ℝ)+1) := by
  obtain ⟨C,hC,hResource⟩ := raw_bounded_readout_width_resource d h hK hα
  refine ⟨C*(B+3)^66,by positivity,?_⟩
  intro d' J m H n hd hJ W
  have hL : 0 ≤ boundedReadoutRateLog J m H n := by
    unfold boundedReadoutRateLog
    have hm : 0 ≤ Real.log ((m:ℝ)+2) := Real.log_nonneg (by linarith only [Nat.cast_nonneg (α := ℝ) m])
    have hh : 0 ≤ Real.log ((H:ℝ)+3) := Real.log_nonneg (by linarith only [Nat.cast_nonneg (α := ℝ) H])
    exact add_nonneg (add_nonneg (add_nonneg (zero_le_one.trans (raw_sample_log_ge_one n)) (Nat.cast_nonneg _)) hm) hh
  let X := ((m:ℝ)+1)^(64*h)+(H:ℝ)+1
  have hX : 0 ≤ X := by unfold X; positivity
  have h := pow_le_pow_left₀ hL (bounded_readout_rate_log_le hB hJ (H := H)) 66
  apply (hResource (n := n) (m := m) (H := H) hd).trans
  change C*(boundedReadoutRateLog J m H n)^66*X ≤ C*(B+3)^66*(rawSampleLog (n+m+H+1))^66*X
  rw [mul_assoc C ((B+3)^66),← mul_pow]
  exact mul_le_mul_of_nonneg_right (mul_le_mul_of_nonneg_left h hC.le) hX


theorem raw_bounded_boolean_width_rate (d h : ℕ) :
    ∃ C > (0:ℝ), ∀ m H n : ℕ,
      let W := rawBooleanOracleWidth d m h n
      rawSlabOracleResource d 0 W h (H+1) (rawBooleanOraclePrecision n) 1 1 (rawWidthAccuracy n) 1 ≤
        C*(rawSampleLog (n+m+H+1))^66*(((m:ℝ)+1)^(64*h)+(H:ℝ)+1) := by
  obtain ⟨C,hC,hBound⟩ := raw_bounded_readout_polylog_resource d h
    (le_rfl : (1:ℝ) ≤ 1) zero_lt_one (B := 0) le_rfl
  exact ⟨C,hC,fun m H n => hBound (d' := d) (J := 0) (m := m) (H := H) (n := n) (by simp) (by simp)⟩

theorem raw_bounded_density_width_rate (d h : ℕ) (hd : 0 < d) {K : ℝ} (hK : 1 ≤ K) :
    ∃ C > (0:ℝ), ∀ m H n : ℕ,
      let J := rawDensityGridExponent d m h K (rawWidthAccuracy n)
      let W := rawBooleanOracleWidth (d*J) m h n
      rawSlabOracleResource d J W h (H+1) (rawBooleanOraclePrecision n) K 1 (rawWidthAccuracy n) 1 ≤
        C*(rawSampleLog (n+m+H+1))^66*(((m:ℝ)+1)^(64*h)+(H:ℝ)+1) := by
  obtain ⟨B,hB,hJ⟩ := raw_density_grid_width_log d h hd (K := K)
  obtain ⟨C,hC,hBound⟩ := raw_bounded_readout_polylog_resource d h hK zero_lt_one (zero_le_one.trans hB)
  refine ⟨C,hC,?_⟩
  intro m H n J W
  exact hBound (H := H) (by omega : d*J ≤ d*J+d) (hJ m n)

theorem raw_bounded_slab_width_rate (d h : ℕ) {K α : ℝ} (hK : 1 ≤ K) (hα : 0 < α) :
    ∃ C > (0:ℝ), ∀ m H n : ℕ,
      let J := rawSlabGridExponent d m h K α (rawWidthAccuracy n)
      let W := rawBooleanOracleWidth (d*J) m h n
      rawSlabOracleResource d J W h (H+1) (rawBooleanOraclePrecision n) K α (rawWidthAccuracy n) 1 ≤
        C*(rawSampleLog (n+m+H+1))^66*(((m:ℝ)+1)^(64*h)+(H:ℝ)+1) := by
  obtain ⟨B,hB,hJ⟩ := raw_slab_grid_width_log d h (zero_lt_one.trans_le hK) hα
  obtain ⟨C,hC,hBound⟩ := raw_bounded_readout_polylog_resource d h hK hα (zero_le_one.trans hB)
  refine ⟨C,hC,?_⟩
  intro m H n J W
  exact hBound (H := H) (by omega : d*J ≤ d*J+d) (hJ m n)


end
end NeuralGeneralization.Agnostic
