import NeuralGeneralization.AgnosticTanhCapacityHull
import NeuralGeneralization.AgnosticFatShatteringCapacity
import NeuralGeneralization.BatchTwoActivationProductNormalizationEnergy

/-! The tanh energy capacity bound over the full width union. -/

namespace NeuralGeneralization.Agnostic
open Set ConcreteModel BatchTwoActivation SquaredSampling
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 2500000

private theorem scaled_signed_sum_mem {ι : Type*} [Fintype ι] {n : ℕ}
    {A : Set (Fin n → ℝ)} (hA : Convex ℝ A) (hz : (0 : Fin n → ℝ) ∈ A)
    (hNeg : ∀ z ∈ A, -z ∈ A) (c ρ : ι → ℝ) (hρ : ∀ j, 0 ≤ ρ j)
    (f : ι → Fin n → ℝ) (hf : ∀ j, ∃ z ∈ A, f j = ρ j • z) :
    ∃ z ∈ A, (fun i => ∑ j, c j*f j i) = (∑ j, |c j| *ρ j) • z := by
  classical
  choose w hw hFw using hf
  let a (j : ι) := |c j| *ρ j
  let t : ℝ := ∑ j, a j
  let v (j : ι) := if 0 ≤ c j then w j else -w j
  have hV (j : ι) : v j ∈ A := by
    unfold v
    split_ifs
    · exact hw j
    · exact hNeg _ (hw j)
  have ha (j : ι) : 0 ≤ a j := mul_nonneg (abs_nonneg _) (hρ j)
  have ht : 0 ≤ t := Finset.sum_nonneg (fun j _ => ha j)
  have hEq (j : ι) (i : Fin n) : c j*f j i = a j*v j i := by
    rw [hFw j]
    simp only [Pi.smul_apply,smul_eq_mul,v,a]
    split_ifs with h
    · rw [abs_of_nonneg h]
      ring
    · rw [abs_of_neg (lt_of_not_ge h),Pi.neg_apply]
      ring
  rcases ht.eq_or_lt with h | h
  · refine ⟨0,hz,?_⟩
    funext i
    change (∑ j, c j*f j i) = t*0
    rw [mul_zero]
    apply Finset.sum_eq_zero
    intro j hj
    have ha0 : a j = 0 := le_antisymm
      ((Finset.single_le_sum (fun j _ => ha j) hj).trans (le_of_eq h.symm)) (ha j)
    rw [hEq,ha0,zero_mul]
  · let z : Fin n → ℝ := ∑ j, (a j/t) • v j
    have hZ : z ∈ A :=
      hA.sum_mem (fun j _ => div_nonneg (ha j) h.le)
        (by rw [← Finset.sum_div,div_self h.ne']) (fun j _ => hV j)
    refine ⟨z,hZ,?_⟩
    funext i
    change (∑ j, c j*f j i) = t*z i
    simp only [z,Finset.sum_apply,Pi.smul_apply,smul_eq_mul,Finset.mul_sum]
    apply Finset.sum_congr rfl
    intro j _
    rw [hEq,← mul_assoc,mul_div_cancel₀ _ h.ne']

private def tanhRadiusStep {d N r : ℕ} (w : Weights d N r)
    (ρ : Fin N → ℝ) (s : Fin r) (i : Fin N) : ℝ :=
  ∑ j, |w (Sum.inr (Sum.inl (s,i,j)))| *ρ j

private theorem tanhRadiusStep_nonneg {d N r : ℕ} (w : Weights d N r)
    {ρ : Fin N → ℝ} (hρ : ∀ j, 0 ≤ ρ j) (s : Fin r) (i : Fin N) :
    0 ≤ tanhRadiusStep w ρ s i :=
  Finset.sum_nonneg (fun j _ => mul_nonneg (abs_nonneg _) (hρ j))

private theorem tanhStep_mem_hull {d N r n : ℕ} (w : Weights d N r)
    (x : Fin n → BatchTwoContinuous.RealInput d) (k : ℕ) (ρ : Fin N → ℝ)
    (hρ : ∀ j, 0 ≤ ρ j) (f : Fin n → Fin N → ℝ)
    (hf : ∀ j, ∃ z ∈ tanhFeatureHull x k, (fun i => f i j) = ρ j • z)
    (s : Fin r) (j : Fin N) :
    ∃ z ∈ tanhFeatureHull x (k+1),
      (fun i => hiddenStep Real.tanh w (f i) s j) = tanhRadiusStep w ρ s j • z := by
  obtain ⟨z,hz,hZ⟩ := scaled_signed_sum_mem (convex_tanhFeatureHull x k)
    (zero_mem_tanhFeatureHull x k) (fun _ => neg_mem_tanhFeatureHull x k)
    (fun l => w (Sum.inr (Sum.inl (s,j,l)))) ρ hρ (fun l i => f i l) hf
  let a := tanhRadiusStep w ρ s j
  change (fun i => ∑ l, w (Sum.inr (Sum.inl (s,j,l)))*f i l) = a • z at hZ
  change ∃ u ∈ tanhFeatureHull x (k+1), _ = a • u
  have he (i : Fin n) : hiddenStep Real.tanh w (f i) s j = Real.tanh (a*z i) := by
    unfold hiddenStep
    rw [congrFun hZ i]
    rfl
  rcases (tanhRadiusStep_nonneg w hρ s j).eq_or_lt with h | h
  · change 0 = a at h
    refine ⟨0,zero_mem_tanhFeatureHull x (k+1),?_⟩
    ext i
    simp [he,← h]
  · change 0 < a at h
    refine ⟨_,scaled_tanh_mem_clipped_hull hz (tanhFeatureHull_unit x k hz) h,?_⟩
    funext i
    rw [he]
    change _ = a*(Real.tanh (a*z i)/a)
    rw [mul_div_cancel₀ _ h.ne']

private theorem tanhFold_mem_hull {d N r n : ℕ} (w : Weights d N r)
    (x : Fin n → BatchTwoContinuous.RealInput d) (ss : List (Fin r))
    (k : ℕ) (ρ : Fin N → ℝ) (hρ : ∀ j, 0 ≤ ρ j) (f : Fin n → Fin N → ℝ)
    (hf : ∀ j, ∃ z ∈ tanhFeatureHull x k, (fun i => f i j) = ρ j • z) :
    (∀ j, 0 ≤ ss.foldl (tanhRadiusStep w) ρ j) ∧
      ∀ j, ∃ z ∈ tanhFeatureHull x (k+ss.length),
        (fun i => ss.foldl (hiddenStep Real.tanh w) (f i) j) =
          ss.foldl (tanhRadiusStep w) ρ j • z := by
  induction ss generalizing k ρ f with
  | nil => simpa only [List.length_nil,List.foldl_nil,Nat.add_zero] using And.intro hρ hf
  | cons s ss ih =>
    rw [List.foldl_cons,List.length_cons,show k+(ss.length+1) = k+1+ss.length by omega]
    exact ih _ _ (tanhRadiusStep_nonneg w hρ s) _ (tanhStep_mem_hull w x k ρ hρ f hf s)

def tanhPostFirstEnergy {d N r : ℕ} (w : Weights d N r) : ℝ :=
  (∑ s : Fin r, ∑ i, ∑ j, w (Sum.inr (Sum.inl (s,i,j)))^2) +
    (N:ℝ)*(∑ i, w (Sum.inr (Sum.inr i))^2)

theorem tanhPostFirstEnergy_le {d N r : ℕ} (w : Weights d N r) :
    tanhPostFirstEnergy w ≤ weightedSquaredNorm w := by
  have h : 0 ≤ (d:ℝ)/N*(∑ i, ∑ j, w (Sum.inl (i,j))^2) := by positivity
  unfold tanhPostFirstEnergy weightedSquaredNorm
  linarith only [h]

private def tanhOutputRadius {d N r : ℕ} (w : Weights d N r) : ℝ :=
  ∑ j, |w (Sum.inr (Sum.inr j))| *((List.finRange r).foldl (tanhRadiusStep w) (fun _ => 1) j)

private theorem tanhOutput_mem_hull {d N r n : ℕ} (w : Weights d N r)
    (x : Fin n → BatchTwoContinuous.RealInput d) :
    0 ≤ tanhOutputRadius w ∧
      ∃ z ∈ tanhFeatureHull x r,
        (fun i => BatchTwoContinuous.output Real.tanh w (x i)) = tanhOutputRadius w • z := by
  have h := tanhFold_mem_hull w x (List.finRange r) 0 (fun _ => 1) (fun _ => zero_le_one)
    (fun i => BatchTwoContinuous.firstHidden Real.tanh w (x i)) (fun j =>
      ⟨_,firstFeature_mem_tanhFeatureHull x (fun l => w (Sum.inl (j,l))),by simp [BatchTwoContinuous.firstHidden]⟩)
  simp only [List.length_finRange,Nat.zero_add] at h
  refine ⟨Finset.sum_nonneg (fun j _ => mul_nonneg (abs_nonneg _) (h.1 j)),?_⟩
  exact scaled_signed_sum_mem (convex_tanhFeatureHull x r) (zero_mem_tanhFeatureHull x r)
    (fun _ => neg_mem_tanhFeatureHull x r) (fun j => w (Sum.inr (Sum.inr j))) _ h.1
    (fun j i => BatchTwoContinuous.finalHidden Real.tanh w (x i) j) h.2

private def tanhIntermediateEnergy {d N r : ℕ} (w : Weights d N r) (s : Fin r) : ℝ :=
  ∑ i, ∑ j, w (Sum.inr (Sum.inl (s,i,j)))^2

private theorem tanhRadiusStep_energy_le {d N r : ℕ} (w : Weights d N r)
    (ρ : Fin N → ℝ) (s : Fin r) :
    (∑ i, (tanhRadiusStep w ρ s i)^2) ≤ tanhIntermediateEnergy w s*(∑ i, ρ i^2) := by
  rw [tanhIntermediateEnergy,Finset.sum_mul]
  apply Finset.sum_le_sum
  intro i _
  simpa only [tanhRadiusStep,sq_abs] using Finset.sum_mul_sq_le_sq_mul_sq Finset.univ
    (fun j => |w (Sum.inr (Sum.inl (s,i,j)))|) ρ

private theorem tanhFold_energy_le {d N r : ℕ} (w : Weights d N r)
    (ss : List (Fin r)) (ρ : Fin N → ℝ) :
    (∑ i, (ss.foldl (tanhRadiusStep w) ρ i)^2) ≤
      (ss.map (tanhIntermediateEnergy w)).prod*(∑ i, ρ i^2) := by
  induction ss generalizing ρ with
  | nil => simp
  | cons s ss ih =>
    simp only [List.foldl_cons,List.map_cons,List.prod_cons]
    have hp : 0 ≤ (ss.map (tanhIntermediateEnergy w)).prod := by
      apply List.prod_nonneg
      intro e he
      obtain ⟨l,_,rfl⟩ := List.mem_map.mp he
      unfold tanhIntermediateEnergy
      positivity
    exact (ih _).trans ((mul_le_mul_of_nonneg_left (tanhRadiusStep_energy_le w ρ s) hp).trans_eq
      (by ring))

private theorem tanhOutputRadius_le {d N r : ℕ} (w : Weights d N r) {q : ℝ}
    (hq : 0 < q) (hw : tanhPostFirstEnergy w ≤ q)
    (hP : 0 ≤ tanhOutputRadius w) :
    tanhOutputRadius w ≤ (q/(r+1:ℝ))^((r+1:ℝ)/2) := by
  let v (j : Fin N) := w (Sum.inr (Sum.inr j))
  let ρ := (List.finRange r).foldl (tanhRadiusStep w) (fun _ => 1)
  let e : Fin r ⊕ Unit → ℝ := Sum.elim (tanhIntermediateEnergy w)
    (fun _ => (N:ℝ)*(∑ j, v j^2))
  have he (i : Fin r ⊕ Unit) : 0 ≤ e i := by
    cases i <;> simp only [e,Sum.elim_inl,Sum.elim_inr,tanhIntermediateEnergy] <;> positivity
  have hSum : (∑ j, e j) ≤ q := by
    simpa only [e,v,Fintype.sum_sum_type,Sum.elim_inl,Sum.elim_inr,Fintype.sum_unique,
      tanhIntermediateEnergy,tanhPostFirstEnergy] using hw
  have hProd := product_le_average_power e he hq hSum
  simp only [e,Fintype.prod_sum_type,Sum.elim_inl,Sum.elim_inr,Fintype.prod_unique,
    Fintype.card_sum,Fintype.card_fin,Fintype.card_unit,Nat.cast_add,Nat.cast_one] at hProd
  have hRad : (∑ j, ρ j^2) ≤ (∏ s, tanhIntermediateEnergy w s)*(N:ℝ) := by
    have h := tanhFold_energy_le w (List.finRange r) (fun _ => 1)
    simpa only [← List.ofFn_eq_map,List.prod_ofFn,one_pow,Finset.sum_const,Fintype.card_fin,
      Finset.card_univ,nsmul_eq_mul,smul_eq_mul,mul_one] using h
  have hC : (tanhOutputRadius w)^2 ≤ (∑ j, v j^2)*(∑ j, ρ j^2) := by
    simpa only [tanhOutputRadius,v,ρ,sq_abs] using
      Finset.sum_mul_sq_le_sq_mul_sq Finset.univ (fun j => |v j|) ρ
  have hB : 0 ≤ q/(r+1:ℝ) := by positivity
  have hPow : ((q/(r+1:ℝ))^((r+1:ℝ)/2))^2 = (q/(r+1:ℝ))^(r+1) := by
    rw [← Real.rpow_mul_natCast hB _ 2]
    convert Real.rpow_natCast (q/(r+1:ℝ)) (r+1) using 2
    push_cast
    ring
  apply (sq_le_sq₀ hP (Real.rpow_nonneg hB _)).mp
  rw [hPow]
  exact hC.trans ((mul_le_mul_of_nonneg_left hRad (Finset.sum_nonneg fun j _ => sq_nonneg (v j))).trans
    ((show (∑ j, v j^2)*((∏ s, tanhIntermediateEnergy w s)*(N:ℝ)) =
      (∏ s, tanhIntermediateEnergy w s)*((N:ℝ)*(∑ j, v j^2)) by ring).le.trans hProd))

/-- The exact post-first-layer capacity, with no constraints on the
first-layer affine rows and with all positive widths in one class. -/
theorem deep_tanh_post_first_rademacher {d r n : ℕ} (hn : 0 < n)
    {q : ℝ} (hq : 0 < q) (x : Fin n → BatchTwoContinuous.RealInput d) :
    let W := {w : (Σ N : ℕ, Weights d N r) // 0 < w.1 ∧ tanhPostFirstEnergy w.2 ≤ q}
    absoluteRad (fun w : W => BatchTwoContinuous.output Real.tanh w.val.2) x ≤
      (q/(r+1:ℝ))^((r+1:ℝ)/2) *
        (Real.sqrt (2*((d:ℝ)+1)*Real.log ((n:ℝ)+1))+(r:ℝ)/2)/Real.sqrt n := by
  intro W
  letI : Nonempty W := ⟨⟨⟨1,0⟩,Nat.zero_lt_one,by simpa [tanhPostFirstEnergy] using hq.le⟩⟩
  let P := (q/(r+1:ℝ))^((r+1:ℝ)/2)
  have hP : 0 ≤ P := by unfold P; positivity
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hPoint (ε : Fin n → Bool) :
      envelope (fun w : W => (∑ i, cubeCoordinateSign (ε i)*
        BatchTwoContinuous.output Real.tanh w.val.2 (x i))/(n:ℝ)) ≤
      (P/(n:ℝ))*tanhHullSignSup x r ε := by
    apply envelope_le
    intro w
    obtain ⟨hw, z, hz, he⟩ := tanhOutput_mem_hull w.val.2 x
    have h := congrArg (signedVectorSum ε) he
    rw [signedVectorSum_apply,map_smul,smul_eq_mul] at h
    rw [h,abs_div,abs_of_pos hnR,abs_mul,abs_of_nonneg hw,div_mul_eq_mul_div]
    exact div_le_div_of_nonneg_right (mul_le_mul
      (tanhOutputRadius_le w.val.2 hq w.prop.2 hw)
      (signedVectorSum_abs_le_tanhHullSignSup x r ε hz) (abs_nonneg _) hP) hnR.le
  have h := finiteMean_mono hPoint
  rw [finiteMean_mul] at h
  refine h.trans ((mul_le_mul_of_nonneg_left (tanhHull_sign_mean_le hn x r)
    (div_nonneg hP hnR.le)).trans_eq ?_)
  have he : 2*(n:ℝ)*((d:ℝ)+1)*Real.log ((n:ℝ)+1) =
      n*(2*((d:ℝ)+1)*Real.log ((n:ℝ)+1)) := by ring
  rw [he,Real.sqrt_mul hnR.le]
  let b := Real.sqrt (2*((d:ℝ)+1)*Real.log ((n:ℝ)+1))
  let s := Real.sqrt n
  change P/(n:ℝ)*(s*b+(r:ℝ)*s/2) = P*(b+(r:ℝ)/2)/s
  rw [← Real.sq_sqrt hnR.le]
  change P/s^2*(s*b+(r:ℝ)*s/2) = P*(b+(r:ℝ)/2)/s
  field_simp [show s ≠ 0 from (Real.sqrt_pos.mpr hnR).ne']

end
end NeuralGeneralization.Agnostic
