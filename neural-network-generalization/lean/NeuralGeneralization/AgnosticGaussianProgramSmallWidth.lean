import NeuralGeneralization.AgnosticGaussianNativeReadout
import NeuralGeneralization.AgnosticGaussianParameterGrid
import NeuralGeneralization.AgnosticGaussianProgramParameters
import NeuralGeneralization.BatchTwoContinuousCloning
import NeuralGeneralization.RobustCompressionGridPadding

/-! At smaller effective widths the common family can contain the actual
finite networks, padded to one prescribed maximum width. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory
open ConcreteModel BatchTwoContinuous
open BatchTwoContinuousDepthCritical (rowLinear)
open scoped BigOperators NNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6800000

theorem gaussian_matrix_entry_sq_le_norm {I J : Type*} [Fintype I] [Fintype J]
    (g : I × J → ℝ) (i : I) (j : J) : (g (i,j))^2 ≤ ‖coordinateMatrixOperator g‖^2 := by
  classical
  let e := EuclideanSpace.basisFun J ℝ j
  let A := coordinateMatrixOperator g
  have hE : ‖e‖ = 1 := (EuclideanSpace.basisFun J ℝ).orthonormal.norm_eq_one _
  have h := A.le_opNorm e
  rw [hE,mul_one] at h
  have hC : (A e) i = g (i,j) := by
    unfold A e coordinateMatrixOperator
    simp only [LinearMap.coe_toContinuousLinearMap',Matrix.toLpLin_apply,Matrix.mulVec,dotProduct,
      EuclideanSpace.basisFun_apply,PiLp.single_apply]
    simp [mul_ite]
  have hX : ((A e) i)^2 ≤ ‖A e‖^2 := by
    rw [EuclideanSpace.real_norm_sq_eq]
    exact Finset.single_le_sum (fun j _ => sq_nonneg ((A e) j)) (Finset.mem_univ i)
  rw [hC] at hX
  exact hX.trans (pow_le_pow_left₀ (norm_nonneg _) h 2)

theorem gaussian_native_weight_box {d N r M : ℕ} (hN : 0 < N) (hNM : N ≤ M)
    (w : Weights d N r) {K : ℝ} (hK : allScaleOperatorNormSq w ≤ K) :
    boundedWeights (((M:ℝ)+1)*(K+1)) w := by
  have hn : (1:ℝ) ≤ N := by exact_mod_cast hN
  have hM : (N:ℝ) ≤ M := by exact_mod_cast hNM
  have hK₁ : 1 ≤ K := (by norm_num : (1:ℝ) ≤ 128).trans ((allScaleOperatorNormSq_lower w).trans hK)
  have hKn : 0 ≤ K := zero_le_one.trans hK₁
  let B := ((M:ℝ)+1)*(K+1)
  have hBK : (N:ℝ)*K ≤ B := by
    unfold B
    have hm := mul_le_mul_of_nonneg_right hM hKn
    nlinarith only [hm,Nat.cast_nonneg (α := ℝ) M,hKn]
  have hB : 1 ≤ B := one_le_mul_of_one_le_of_one_le
    (le_add_of_nonneg_left (Nat.cast_nonneg _)) (le_add_of_nonneg_left hKn)
  have hB₂ : B ≤ B^2 := (le_mul_of_one_le_right (zero_le_one.trans hB) hB).trans_eq (by ring)
  intro k
  apply (sq_le_sq₀ (abs_nonneg _) (zero_le_one.trans hB)).mp
  rw [sq_abs]
  apply le_trans _ (hBK.trans hB₂)
  rcases k with ⟨i,j⟩ | (⟨s,i,j⟩ | i)
  · have h := (allScaleLayerNormSq_le w (.inr true)).trans hK
    change (∑ i : Fin N, ∑ j : Fin (d+1), (w (.inl (i,j)))^2)/(N:ℝ) ≤ K at h
    have hA := (div_le_iff₀ (Nat.cast_pos.mpr hN : (0:ℝ) < N)).mp h
    exact ((Finset.single_le_sum (fun k _ => sq_nonneg (w (.inl (i,k)))) (Finset.mem_univ j)).trans
      (Finset.single_le_sum (fun k _ => Finset.sum_nonneg (fun l _ => sq_nonneg (w (.inl (k,l)))))
        (Finset.mem_univ i))).trans (hA.trans_eq (mul_comm _ _))
  · exact (gaussian_matrix_entry_sq_le_norm (fun ij : Fin N × Fin N => w (.inr (.inl (s,ij)))) i j).trans
      (((allScaleLayerNormSq_le w (.inl s)).trans hK).trans (le_mul_of_one_le_left hKn hn))
  · have h := (allScaleLayerNormSq_le w (.inr false)).trans hK
    change (N:ℝ)*(∑ i : Fin N, (w (.inr (.inr i)))^2) ≤ K at h
    have hA : (∑ i : Fin N, (w (.inr (.inr i)))^2) ≤ K :=
      (le_mul_of_one_le_left (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) hn).trans h
    exact (Finset.single_le_sum (fun j _ => sq_nonneg (w (.inr (.inr j)))) (Finset.mem_univ i)).trans
      (hA.trans (le_mul_of_one_le_left hKn hn))

def gaussianDirectLipschitz (d M r : ℕ) (B : ℝ) : ℝ :=
  (2*((d:ℝ)+(M:ℝ)+2)*(B+1))^(r+2)

theorem gaussian_direct_parameter_perturbation {d N r : ℕ} {B ε : ℝ}
    (hB : 1 ≤ B) (hε : 0 ≤ ε) (w u : Weights d N r)
    (hu : boundedWeights B u) (hClose : ∀ j, |w j-u j| ≤ ε)
    (x : RealInput d) (hx : inCube x) :
    |BatchTwoContinuous.output Real.tanh w x-BatchTwoContinuous.output Real.tanh u x| ≤
      gaussianDirectLipschitz d N r B*ε := by
  let C := 2*((d:ℝ)+(N:ℝ)+2)*(B+1)
  let a (l : ℕ) := C^l*ε
  have hd₀ : 0 ≤ (d:ℝ) := Nat.cast_nonneg _
  have hN₀ : 0 ≤ (N:ℝ) := Nat.cast_nonneg _
  have hC : 1 ≤ C := by unfold C; nlinarith only [hB,hd₀,hN₀]
  have hA (l : ℕ) : 0 ≤ a l := mul_nonneg (pow_nonneg (zero_le_one.trans hC) _) hε
  have hAE (l : ℕ) : ε ≤ a l := le_mul_of_one_le_left hε (one_le_pow₀ hC)
  have hSized (l : ℕ) : (N:ℝ)*(ε+B*a l) ≤ a (l+1) := by
    have h := mul_le_mul_of_nonneg_left (add_le_add_left (hAE l) (B*a l)) hN₀
    have h₀ : (N:ℝ)*(a l+B*a l) = ((N:ℝ)*(B+1))*a l := by ring
    rw [h₀] at h
    have hNC : (N:ℝ)*(B+1) ≤ C := by
      unfold C
      exact mul_le_mul_of_nonneg_right (by linarith only [hd₀,hN₀]) (by linarith only [hB])
    exact h.trans ((mul_le_mul_of_nonneg_right hNC (hA l)).trans_eq (by unfold a; rw [pow_succ]; ring))
  have hAct (x y : ℝ) : |Real.tanh x-Real.tanh y| ≤ |x-y| := by
    simpa only [Real.dist_eq,NNReal.coe_one,one_mul] using tanh_lipschitzWith.dist_le_mul x y
  have hFirst (i : Fin N) : |gaussianNativeHiddenPrefix Real.tanh w x 0 i -
        gaussianNativeHiddenPrefix Real.tanh u x 0 i| ≤ a 1 := by
    simp only [gaussian_native_hidden_prefix_zero,BatchTwoContinuous.firstHidden]
    apply (hAct _ _).trans
    have hX (j : Fin (d+1)) : |augmentedInput x j| ≤ 1 := by
      refine Fin.cases ?_ (fun j => hx j) j
      simp [augmentedInput]
    have h := gaussian_program_row_parameter_error (fun j : Fin (d+1) => w (.inl (i,j)))
      (fun j => u (.inl (i,j))) (augmentedInput x) (augmentedInput x)
      (δ := 0) (zero_le_one.trans hB) (fun j => hu _) hX (fun j => hClose _) (fun _ => by simp)
    have he : ((d+1:ℕ):ℝ)*(ε+B*0) ≤ a 1 := by
      unfold a C
      simp only [mul_zero,add_zero,Nat.cast_add,Nat.cast_one,pow_one]
      apply mul_le_mul_of_nonneg_right _ hε
      have hd : (d:ℝ)+1 ≤ 2*((d:ℝ)+(N:ℝ)+2) := by linarith only [hd₀,hN₀]
      exact hd.trans (le_mul_of_one_le_right (by positivity) (by linarith only [hB]))
    exact h.trans he
  have hL (l : ℕ) (hl : l ≤ r) (i : Fin N) :
      |gaussianNativeHiddenPrefix Real.tanh w x l i-gaussianNativeHiddenPrefix Real.tanh u x l i| ≤ a (l+1) := by
    induction l generalizing i with
    | zero => exact hFirst i
    | succ l ih =>
      let s : Fin r := ⟨l,by omega⟩
      change |gaussianNativeHiddenPrefix Real.tanh w x (s.val+1) i-
        gaussianNativeHiddenPrefix Real.tanh u x (s.val+1) i| ≤ _
      simp only [gaussian_native_hidden_prefix_succ,hiddenStep]
      apply (hAct _ _).trans
      exact (gaussian_program_row_parameter_error (fun j : Fin N => w (.inr (.inl (s,i,j))))
        (fun j => u (.inr (.inl (s,i,j)))) _ _ (zero_le_one.trans hB)
        (fun j => hu _) (gaussian_native_hidden_prefix_bound Real.tanh
          (fun x => (Real.abs_tanh_lt_one x).le) w x l)
        (fun j => hClose _) (fun j => ih (by omega) j)).trans (hSized (l+1))
  unfold BatchTwoContinuous.output
  simp_rw [← gaussian_native_hidden_prefix_final]
  exact (gaussian_program_row_parameter_error (fun j : Fin N => w (.inr (.inr j)))
    (fun j => u (.inr (.inr j))) _ _ (zero_le_one.trans hB)
    (fun j => hu _) (gaussian_native_hidden_prefix_bound Real.tanh
      (fun x => (Real.abs_tanh_lt_one x).le) w x r)
    (fun j => hClose _) (hL r le_rfl)).trans (hSized (r+1))

def gaussianDirectOutput {d M r : ℕ} (K : ℝ) (w : Weights d M r) (x : RealInput d) : ℝ :=
  gaussianProgramClip (-Real.sqrt K) (Real.sqrt K) (BatchTwoContinuous.output Real.tanh w x)

theorem gaussian_direct_output_continuous {d M r : ℕ} (K : ℝ) (w : Weights d M r) :
    Continuous (gaussianDirectOutput K w) :=
  (gaussian_program_clip_lipschitz _ _).continuous.comp
    (continuous_output_input tanh_lipschitzWith.continuous w)

theorem gaussian_direct_output_bound {d M r : ℕ} (K : ℝ) (w : Weights d M r) (x : RealInput d) :
    |gaussianDirectOutput K w x| ≤ Real.sqrt K :=
  abs_le.mpr (gaussian_program_clip_range (neg_le_self (Real.sqrt_nonneg _)) _)

theorem gaussian_small_width_program_cover {d N r M : ℕ}
    (hN : 0 < N) (hNM : N ≤ M) {K u : ℝ} (hK : 1 ≤ K) (hu : 0 < u) (huK : u ≤ Real.sqrt K)
    (w : Weights d N r) (hNorm : allScaleOperatorNormSq w ≤ K) :
    let B := ((M:ℝ)+1)*(K+1)
    let L := gaussianDirectLipschitz d M r B
    let Codes := GaussianParameterCodes (WeightIndex d M r) B (u/L)
    (∃ c : Codes, ∀ x : RealInput d, inCube x →
      |BatchTwoContinuous.output Real.tanh w x-gaussianDirectOutput K (gaussianParameterGrid c) x| ≤ u) ∧
    Real.log (Fintype.card Codes) ≤ (Fintype.card (WeightIndex d M r):ℝ)*Real.log (4*B*L/u) := by
  intro B L Codes
  have hK₀ : 0 ≤ K := zero_le_one.trans hK
  have hB₁ : 1 ≤ B := one_le_mul_of_one_le_of_one_le
    (le_add_of_nonneg_left (Nat.cast_nonneg M)) (le_add_of_nonneg_left hK₀)
  have hB₀ : 0 < B := zero_lt_one.trans_le hB₁
  have hL₁ : 1 ≤ L := by
    unfold L gaussianDirectLipschitz
    have hd : 0 ≤ (d:ℝ) := Nat.cast_nonneg _
    have hm : 0 ≤ (M:ℝ) := Nat.cast_nonneg _
    have hD : 1 ≤ (d:ℝ)+(M:ℝ)+2 := by linarith only [hd,hm]
    have hC : 1 ≤ B+1 := le_add_of_nonneg_left hB₀.le
    exact one_le_pow₀ (one_le_mul_of_one_le_of_one_le
      (one_le_mul_of_one_le_of_one_le (by norm_num) hD) hC)
  have hL₀ : 0 < L := zero_lt_one.trans_le hL₁
  have hE : 0 < u/L := div_pos hu hL₀
  let W := widthPaddedWeights hNM w
  have hW : boundedWeights B W :=
    widthPaddedWeights_bounded hNM hB₀.le w (gaussian_native_weight_box hN hNM w hNorm)
  have hEq (x : RealInput d) : BatchTwoContinuous.output Real.tanh W x =
      BatchTwoContinuous.output Real.tanh w x :=
    output_clonedWeights (by decide : 0 < 1) Real.tanh (widthPaddingEquiv hNM) w x
  constructor
  · obtain ⟨c,hc⟩ := gaussian_parameter_grid_covers hB₀ hE W hW
    refine ⟨c,fun x hx => ?_⟩
    have hCap : BatchTwoContinuous.output Real.tanh W x ∈ Set.Icc (-Real.sqrt K) (Real.sqrt K) := by
      rw [hEq]
      exact abs_le.mp (gaussian_native_readout_bound hN w hNorm x)
    have h := (gaussian_program_clip_lipschitz (-Real.sqrt K) (Real.sqrt K)).dist_le_mul
      (BatchTwoContinuous.output Real.tanh W x) (BatchTwoContinuous.output Real.tanh (gaussianParameterGrid c) x)
    simp only [Real.dist_eq,NNReal.coe_one,one_mul] at h
    rw [gaussian_program_clip_fixed hCap,hEq] at h
    apply h.trans
    have h' := gaussian_direct_parameter_perturbation hB₁ hE.le W (gaussianParameterGrid c)
      (gaussian_parameter_grid_bound hB₀ hE c) hc x hx
    rw [hEq] at h'
    exact h'.trans_eq (mul_div_cancel₀ _ hL₀.ne')
  · have hKle : K ≤ B := by
      have hm : 1 ≤ (M:ℝ)+1 := le_add_of_nonneg_left (Nat.cast_nonneg _)
      exact (le_add_of_nonneg_right zero_le_one).trans
        (le_mul_of_one_le_left (by positivity) hm)
    have huB : u ≤ B := huK.trans ((Real.sqrt_le_self_iff.mpr (Or.inr hK)).trans hKle)
    have hEB : u/L ≤ B := (div_le_self hu.le hL₁).trans huB
    have h := gaussian_parameter_grid_log_card (J := WeightIndex d M r) hB₀ hE hEB
    have hId : 4*B/(u/L) = 4*B*L/u := by field_simp
    simpa only [hId] using h

end
end NeuralGeneralization.Agnostic
