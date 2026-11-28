import NeuralGeneralization.AgnosticGaussianProgramStability
import NeuralGeneralization.RobustCompressionSampling

/-! The parameter space of one layer of a Gaussian feature program. The
factor vectors only enter the next layer through their contracted scalars. -/

namespace NeuralGeneralization.Agnostic
open RobustCompressionSampling
open BatchTwoContinuousDepthCritical (rowLinear)
open scoped BigOperators NNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 4300000

abbrev GaussianLayerParameter (P F V : ℕ) :=
  ((Fin F ⊕ (Fin V × Fin 3)) × Fin P) ⊕ Fin V ⊕ Unit

theorem gaussian_layer_parameter_count (P F V : ℕ) :
    Fintype.card (GaussianLayerParameter P F V) = (F+3*V)*P+V+1 := by
  simp only [GaussianLayerParameter,Fintype.card_sum,Fintype.card_prod,Fintype.card_fin,Fintype.card_unit]
  ring

def gaussianProgramClip (a b x : ℝ) : ℝ := max a (min b x)

theorem gaussian_program_clip_lipschitz (a b : ℝ) : LipschitzWith 1 (gaussianProgramClip a b) :=
  (LipschitzWith.id.const_min b).const_max a

theorem gaussian_program_clip_range {a b : ℝ} (hab : a ≤ b) (x : ℝ) :
    gaussianProgramClip a b x ∈ Set.Icc a b :=
  ⟨le_max_left _ _,max_le hab (min_le_left _ _)⟩

theorem gaussian_program_clip_fixed {a b x : ℝ} (hx : x ∈ Set.Icc a b) :
    gaussianProgramClip a b x = x := by
  unfold gaussianProgramClip
  rw [min_eq_right hx.2,max_eq_right hx.1]

theorem gaussian_program_clip_sq_error {a b x y : ℝ} (hy : y ∈ Set.Icc a b) :
    (gaussianProgramClip a b x-y)^2 ≤ (x-y)^2 := by
  have h := (gaussian_program_clip_lipschitz a b).dist_le_mul x y
  rw [Real.dist_eq,Real.dist_eq,NNReal.coe_one,one_mul,gaussian_program_clip_fixed hy] at h
  simpa only [sq_abs] using pow_le_pow_left₀ (abs_nonneg _) h 2

def gaussianProgramLayerVarianceArg {P F V : ℕ} (a : GaussianLayerParameter P F V → ℝ) (v : ℝ) : ℝ≥0 :=
  (a (.inr (.inr ()))*v).toNNReal

def gaussianProgramLayerFactor {P F V : ℕ}
    (a : GaussianLayerParameter P F V → ℝ) (h : Fin P → ℝ) (v : ℝ) (i : Fin F) : ℝ :=
  gaussianSmoothedFeature Real.tanh (rowLinear (fun j => a (.inl (.inl i,j))) h)
    (gaussianProgramLayerVarianceArg a v)

def gaussianProgramLayerVariance {P F V : ℕ}
    (a : GaussianLayerParameter P F V → ℝ) (h : Fin P → ℝ) (v : ℝ) : ℝ :=
  let s := gaussianProgramLayerVarianceArg a v
  let m (i : Fin V) (k : Fin 3) := rowLinear (fun j => a (.inl (.inr (i,k),j))) h
  let U := populationMean (fun i => gaussianSmoothedFeature (fun x => (Real.tanh x)^2) (m i 0) s)
  let W := populationMean (fun i => a (.inr (.inl i))*
    gaussianSmoothedFeature Real.tanh (m i 1) s*gaussianSmoothedFeature Real.tanh (m i 2) s)
  gaussianProgramClip 0 1 (U-W)

theorem gaussian_program_layer_range {P F V : ℕ}
    (a : GaussianLayerParameter P F V → ℝ) (h : Fin P → ℝ) (v : ℝ) :
    (∀ i, |gaussianProgramLayerFactor a h v i| ≤ 1) ∧
      gaussianProgramLayerVariance a h v ∈ Set.Icc (0:ℝ) 1 := by
  constructor
  · intro i
    apply (gaussian_tanh_smoothed_ranges _ _).1
  · apply gaussian_program_clip_range zero_le_one

theorem gaussian_program_layer_continuous {W : Type*} [TopologicalSpace W] {P F V : ℕ}
    (a : W → GaussianLayerParameter P F V → ℝ) (h : W → Fin P → ℝ) (v : W → ℝ)
    (ha : ∀ j, Continuous (fun x => a x j)) (hh : ∀ j, Continuous (fun x => h x j))
    (hv : Continuous v) :
    (∀ i, Continuous (fun x => gaussianProgramLayerFactor (a x) (h x) (v x) i)) ∧
      Continuous (fun x => gaussianProgramLayerVariance (a x) (h x) (v x)) := by
  let s (x : W) := gaussianProgramLayerVarianceArg (a x) (v x)
  let m (i : Fin F ⊕ (Fin V × Fin 3)) (x : W) := rowLinear (fun j => a x (.inl (i,j))) (h x)
  have hs : Continuous s := Real.lipschitzWith_toNNReal.continuous.comp ((ha _).mul hv)
  have hm (i : Fin F ⊕ (Fin V × Fin 3)) : Continuous (m i) :=
    continuous_finsetSum _ (fun j _ => (ha _).mul (hh j))
  have hμ (i : Fin F ⊕ (Fin V × Fin 3)) :
      Continuous (fun x => gaussianSmoothedFeature Real.tanh (m i x) (s x)) :=
    gaussian_tanh_smoothed_mean_lipschitzWith.continuous.comp ((hm i).prodMk hs)
  have hχ (i : Fin F ⊕ (Fin V × Fin 3)) :
      Continuous (fun x => gaussianSmoothedFeature (fun z => (Real.tanh z)^2) (m i x) (s x)) :=
    gaussian_tanh_smoothed_square_lipschitzWith.continuous.comp ((hm i).prodMk hs)
  refine ⟨fun i => hμ (.inl i),?_⟩
  have hMean : Continuous (fun x => populationMean (fun i : Fin V =>
      gaussianSmoothedFeature (fun z => (Real.tanh z)^2) (m (.inr (i,0)) x) (s x))) :=
    (continuous_finsetSum _ (fun i _ => hχ (.inr (i,0)))).div_const _
  have hPair : Continuous (fun x => populationMean (fun i : Fin V => a x (.inr (.inl i))*
      gaussianSmoothedFeature Real.tanh (m (.inr (i,1)) x) (s x)*
      gaussianSmoothedFeature Real.tanh (m (.inr (i,2)) x) (s x))) :=
    (continuous_finsetSum _ (fun i _ => ((ha _).mul (hμ (.inr (i,1)))).mul
      (hμ (.inr (i,2))))).div_const _
  exact (gaussian_program_clip_lipschitz 0 1).continuous.comp (hMean.sub hPair)

theorem gaussian_program_contracted_linear_form {J K : Type*} [Fintype J] [Fintype K]
    (a : J → ℝ) (w : K → J → ℝ) (s : K → ℝ) :
    rowLinear a (fun j => ∑ k, w k j*s k) = rowLinear (fun k => ∑ j, a j*w k j) s := by
  unfold rowLinear
  simp_rw [Finset.mul_sum,Finset.sum_mul,mul_assoc]
  rw [Finset.sum_comm]

theorem gaussian_program_row_parameter_error {P : ℕ} (a b h k : Fin P → ℝ)
    {B ε δ : ℝ} (hB : 0 ≤ B)
    (hb : ∀ j, |b j| ≤ B) (hh : ∀ j, |h j| ≤ 1)
    (hCoeff : ∀ j, |a j-b j| ≤ ε) (hInput : ∀ j, |h j-k j| ≤ δ) :
    |rowLinear a h-rowLinear b k| ≤ (P:ℝ)*(ε+B*δ) := by
  unfold rowLinear
  rw [← Finset.sum_sub_distrib]
  apply (Finset.abs_sum_le_sum_abs _ _).trans
  have hPt (j : Fin P) : |a j*h j-b j*k j| ≤ ε+B*δ := by
    rw [show a j*h j-b j*k j = (a j-b j)*h j+b j*(h j-k j) by ring]
    apply (abs_add_le _ _).trans
    rw [abs_mul,abs_mul]
    exact add_le_add ((mul_le_of_le_one_right (abs_nonneg _) (hh j)).trans (hCoeff j))
      (mul_le_mul (hb j) (hInput j) (abs_nonneg _) hB)
  exact (Finset.sum_le_sum (fun j _ => hPt j)).trans_eq (by simp [mul_add])

theorem gaussian_program_mean_abs_error {m : ℕ} (f g : Fin m → ℝ) {E : ℝ} (hE : 0 ≤ E)
    (h : ∀ j, |f j-g j| ≤ E) : |populationMean f-populationMean g| ≤ E := by
  by_cases hm : m = 0
  · subst m
    simpa [populationMean] using hE
  have hPos : (0:ℝ) < m := Nat.cast_pos.mpr (Nat.pos_of_ne_zero hm)
  rw [populationMean,populationMean,← sub_div,← Finset.sum_sub_distrib,abs_div,abs_of_pos hPos]
  apply (div_le_iff₀ hPos).mpr
  exact (Finset.abs_sum_le_sum_abs _ _).trans
    ((Finset.sum_le_sum (fun j _ => h j)).trans_eq (by simp [mul_comm]))

theorem gaussian_program_layer_parameter_error {P F V : ℕ}
    (a b : GaussianLayerParameter P F V → ℝ) (h k : Fin P → ℝ) (v w : ℝ)
    {B ε δ : ℝ} (hB : 1 ≤ B) (hε : 0 ≤ ε) (hδ : 0 ≤ δ)
    (hb : ∀ j, |b j| ≤ B) (hh : ∀ j, |h j| ≤ 1) (hv : |v| ≤ 1)
    (hCoeff : ∀ j, |a j-b j| ≤ ε) (hInput : ∀ j, |h j-k j| ≤ δ) (hVar : |v-w| ≤ δ) :
    let L := 20*((P:ℝ)+1)*(B+1)^2
    (∀ i, |gaussianProgramLayerFactor a h v i-gaussianProgramLayerFactor b k w i| ≤ L*(ε+δ)) ∧
    |gaussianProgramLayerVariance a h v-gaussianProgramLayerVariance b k w| ≤ L*(ε+δ) := by
  intro L
  let B₀ := ε+B*δ
  let C := ((P:ℝ)+1)*B₀
  let s := gaussianProgramLayerVarianceArg a v
  let t := gaussianProgramLayerVarianceArg b w
  have hC : 0 ≤ C := by unfold C B₀; positivity
  have hB₀ : 0 ≤ B₀ := by unfold B₀; positivity
  have hScale : |(s:ℝ)-(t:ℝ)| ≤ B₀ := by
    let j : GaussianLayerParameter P F V := .inr (.inr ())
    have hLip := Real.lipschitzWith_toNNReal.dist_le_mul (a j*v) (b j*w)
    rw [Real.dist_eq,NNReal.dist_eq,NNReal.coe_one,one_mul] at hLip
    apply hLip.trans
    rw [show a j*v-b j*w = (a j-b j)*v+b j*(v-w) by ring]
    apply (abs_add_le _ _).trans
    simp only [abs_mul]
    exact add_le_add ((mul_le_of_le_one_right (abs_nonneg _) hv).trans (hCoeff j))
      (mul_le_mul (hb j) hVar (abs_nonneg _) (zero_le_one.trans hB))
  let Q (r : Fin F ⊕ (Fin V × Fin 3)) := rowLinear (fun j => a (.inl (r,j))) h
  let R (r : Fin F ⊕ (Fin V × Fin 3)) := rowLinear (fun j => b (.inl (r,j))) k
  have hRow (j : Fin F ⊕ (Fin V × Fin 3)) : |Q j-R j| ≤ (P:ℝ)*B₀ :=
    gaussian_program_row_parameter_error _ _ h k (zero_le_one.trans hB)
      (fun i => hb _) hh (fun i => hCoeff _) hInput
  let ψ (j : Fin F ⊕ (Fin V × Fin 3)) := gaussianSmoothedFeature Real.tanh (Q j) s
  let ψ' (j : Fin F ⊕ (Fin V × Fin 3)) := gaussianSmoothedFeature Real.tanh (R j) t
  let χ (j : Fin F ⊕ (Fin V × Fin 3)) := gaussianSmoothedFeature (fun x => (Real.tanh x)^2) (Q j) s
  let χ' (j : Fin F ⊕ (Fin V × Fin 3)) := gaussianSmoothedFeature (fun x => (Real.tanh x)^2) (R j) t
  have hhψ (j : Fin F ⊕ (Fin V × Fin 3)) : |ψ j| ≤ 1 := (gaussian_tanh_smoothed_ranges _ _).1
  have hhψ' (j : Fin F ⊕ (Fin V × Fin 3)) : |ψ' j| ≤ 1 := (gaussian_tanh_smoothed_ranges _ _).1
  have hψ (j : Fin F ⊕ (Fin V × Fin 3)) : |ψ j-ψ' j| ≤ C := by
    have h := gaussian_tanh_mean_lipschitz (Q j) (R j) s t
    change |ψ j-ψ' j| ≤ _ at h
    unfold C
    linarith only [h,hRow j,hScale,hB₀]
  have hχ (j : Fin F ⊕ (Fin V × Fin 3)) : |χ j-χ' j| ≤ 2*C := by
    have h := gaussian_tanh_square_lipschitz (Q j) (R j) s t
    change |χ j-χ' j| ≤ _ at h
    unfold C
    linarith only [h,hRow j,hScale]
  let f (i : Fin V) := a (.inr (.inl i))*ψ (.inr (i,1))*ψ (.inr (i,2))
  let g (i : Fin V) := b (.inr (.inl i))*ψ' (.inr (i,1))*ψ' (.inr (i,2))
  have hDiff (i : Fin V) : |f i-g i| ≤ ε+2*B*C := by
    let j : GaussianLayerParameter P F V := .inr (.inl i)
    let r : Fin F ⊕ (Fin V × Fin 3) := .inr (i,1)
    let u : Fin F ⊕ (Fin V × Fin 3) := .inr (i,2)
    have hProd : |ψ r*ψ u-ψ' r*ψ' u| ≤ 2*C := by
      rw [show ψ r*ψ u-ψ' r*ψ' u = (ψ r-ψ' r)*ψ u+ψ' r*(ψ u-ψ' u) by ring]
      apply (abs_add_le _ _).trans
      simp only [abs_mul]
      exact (add_le_add
        ((mul_le_of_le_one_right (abs_nonneg _) (hhψ u)).trans (hψ r))
        ((mul_le_of_le_one_left (abs_nonneg _) (hhψ' r)).trans (hψ u))).trans_eq (by ring)
    change |a j*ψ r*ψ u-b j*ψ' r*ψ' u| ≤ _
    rw [show a j*ψ r*ψ u-b j*ψ' r*ψ' u =
      (a j-b j)*(ψ r*ψ u)+b j*(ψ r*ψ u-ψ' r*ψ' u) by ring]
    apply (abs_add_le _ _).trans
    rw [abs_mul,abs_mul (b j)]
    have hProd₀ : |ψ r*ψ u| ≤ 1 := by
      rw [abs_mul]
      exact (mul_le_of_le_one_right (abs_nonneg _) (hhψ u)).trans (hhψ r)
    exact (add_le_add ((mul_le_of_le_one_right (abs_nonneg _) hProd₀).trans (hCoeff j))
      (mul_le_mul (hb j) hProd (abs_nonneg _) (zero_le_one.trans hB))).trans_eq (by ring)
  have hC' : C ≤ ((P:ℝ)+1)*(B+1)*(ε+δ) := by
    unfold C B₀
    have h₁ : ε ≤ (B+1)*ε := by nlinarith only [hB,hε]
    have h₂ : B*δ ≤ (B+1)*δ := by nlinarith only [hδ]
    have he := mul_le_mul_of_nonneg_left (add_le_add h₁ h₂) (by positivity : 0 ≤ (P:ℝ)+1)
    linarith only [he]
  have hCL : ε+2*(B+1)*C ≤ L*(ε+δ) := by
    have hE : ε ≤ ((P:ℝ)+1)*(B+1)^2*(ε+δ) := by
      have hK : 1 ≤ ((P:ℝ)+1)*(B+1)^2 := by
        apply one_le_mul_of_one_le_of_one_le (le_add_of_nonneg_left (Nat.cast_nonneg P))
        exact one_le_pow₀ (by linarith only [hB])
      exact (le_add_of_nonneg_right hδ).trans (le_mul_of_one_le_left (add_nonneg hε hδ) hK)
    have hd := mul_le_mul_of_nonneg_left hC' (show 0 ≤ 2*(B+1) by positivity)
    unfold L
    nlinarith only [hE,hd,hε,hδ,hB,show 0 ≤ ((P:ℝ)+1)*(B+1)^2*(ε+δ) by positivity]
  constructor
  · intro i
    apply (hψ (.inl i)).trans
    apply le_trans _ hCL
    have hS : 1 ≤ 2*(B+1) := by linarith only [hB]
    exact (le_mul_of_one_le_left hC hS).trans (le_add_of_nonneg_left hε)
  · let x := populationMean (fun i => χ (.inr (i,0)))-populationMean f
    let y := populationMean (fun i => χ' (.inr (i,0)))-populationMean g
    have hc := (gaussian_program_clip_lipschitz 0 1).dist_le_mul x y
    simp only [Real.dist_eq,NNReal.coe_one,one_mul] at hc
    apply hc.trans
    rw [show x-y = (populationMean (fun i => χ (.inr (i,0)))-
        populationMean (fun i => χ' (.inr (i,0))))-(populationMean f-populationMean g) by
      unfold x y
      ring]
    apply (abs_sub _ _).trans
    exact ((add_le_add (gaussian_program_mean_abs_error _ _ (by positivity) (fun i => hχ (.inr (i,0))))
      (gaussian_program_mean_abs_error f g (by positivity) hDiff)).trans_eq (by ring)).trans hCL

end
end NeuralGeneralization.Agnostic
