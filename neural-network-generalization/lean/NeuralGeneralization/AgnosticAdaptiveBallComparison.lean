import NeuralGeneralization.AgnosticAdaptiveBallCapacity

/-! Balanced Gaussian comparison for the shallow adaptive path-variation
oracle. Both the perturbation and the entropy use the normalized coordinates. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory SquaredSampling
open scoped NNReal ENNReal RealInnerProductSpace

noncomputable section
set_option maxHeartbeats 3600000

private theorem cross_path_energy {d N : ℕ} (w v : BallPathWeights d N) :
    (∑ i, |ballPathReadout w i| * ‖ballPathRow v i‖) ≤
      Real.sqrt (squareEnergy w) * Real.sqrt (squareEnergy v) := by
  have hs : 0 ≤ ∑ i, |ballPathReadout w i| * ‖ballPathRow v i‖ :=
    Finset.sum_nonneg fun _ _ => mul_nonneg (abs_nonneg _) (norm_nonneg _)
  apply (sq_le_sq₀ hs (by positivity)).mp
  rw [mul_pow,Real.sq_sqrt (squareEnergy_nonneg _),Real.sq_sqrt (squareEnergy_nonneg _)]
  have h₁ : (∑ i, |ballPathReadout w i|^2) ≤ squareEnergy w := by
    rw [ball_path_split_energy]
    exact Finset.sum_le_sum fun i _ => by rw [sq_abs]; exact le_add_of_nonneg_left (sq_nonneg _)
  have h₂ : (∑ i, ‖ballPathRow v i‖^2) ≤ squareEnergy v := by
    rw [ball_path_split_energy]
    exact Finset.sum_le_sum fun _ _ => le_add_of_nonneg_right (sq_nonneg _)
  exact (Finset.sum_mul_sq_le_sq_mul_sq Finset.univ
    (fun i => |ballPathReadout w i|) (fun i => ‖ballPathRow v i‖)).trans
    (mul_le_mul h₁ h₂ (Finset.sum_nonneg fun _ _ => sq_nonneg _) (squareEnergy_nonneg _))

theorem ball_path_perturbation {d N : ℕ} (a u : BallPathWeights d N) (x : ProcessUnitBall d) :
    (ballPathOutput (a+u) x-ballPathOutput a x)^2 ≤
      8*squareEnergy a*squareEnergy u + (squareEnergy u)^2/2 := by
  let b := ballPathReadout a
  let c := ballPathReadout u
  let r := ballPathRow a
  let s := ballPathRow u
  let f (v : ProcessVector d) := reluBallFeature v x
  have hNorm : ‖x.val‖ ≤ 1 := by simpa only [Metric.mem_closedBall,dist_zero_right] using x.prop
  have hL (v z : ProcessVector d) : |f (v+z)-f v| ≤ ‖z‖ := by
    unfold f
    change |relu ⟪x.val,v+z⟫ - relu ⟪x.val,v⟫| ≤ _
    have he := relu_lipschitz_one.dist_le_mul ⟪x.val,v+z⟫ ⟪x.val,v⟫
    simp only [Real.dist_eq,NNReal.coe_one,one_mul,inner_add_right,add_sub_cancel_left] at he
    simpa only [inner_add_right] using he.trans ((abs_real_inner_le_norm _ _).trans (by
      simpa only [one_mul] using mul_le_mul_of_nonneg_right hNorm (norm_nonneg z)))
  have hF (v : ProcessVector d) : |f v| ≤ ‖v‖ :=
    (ContinuousMap.norm_coe_le_norm _ x).trans (reluBallFeature_norm_le v)
  have hRow (i) : ballPathRow (a+u) i = r i+s i := by ext j; rfl
  have hRead (i) : ballPathReadout (a+u) i = b i+c i := rfl
  have he : ballPathOutput (a+u) x-ballPathOutput a x =
      ∑ i, (b i*(f (r i+s i)-f (r i))+c i*f (r i)+c i*(f (r i+s i)-f (r i))) := by
    unfold ballPathOutput
    rw [← Finset.sum_sub_distrib]
    apply Finset.sum_congr rfl
    intro i _
    rw [hRow,hRead]
    change (b i+c i)*f (r i+s i)-b i*f (r i) = _
    ring
  have hPt (i : Fin N) :
      |b i*(f (r i+s i)-f (r i))+c i*f (r i)+c i*(f (r i+s i)-f (r i))| ≤
        |b i| * ‖s i‖ + |c i| * ‖r i‖ + |c i| * ‖s i‖ := by
    refine (abs_add_le _ _).trans (add_le_add ((abs_add_le _ _).trans (add_le_add ?_ ?_)) ?_)
    · rw [abs_mul]
      exact mul_le_mul_of_nonneg_left (hL _ _) (abs_nonneg _)
    · rw [abs_mul]
      exact mul_le_mul_of_nonneg_left (hF _) (abs_nonneg _)
    · rw [abs_mul]
      exact mul_le_mul_of_nonneg_left (hL _ _) (abs_nonneg _)
  let Z := Real.sqrt (squareEnergy a) * Real.sqrt (squareEnergy u)
  let U := squareEnergy u
  have hA : |ballPathOutput (a+u) x-ballPathOutput a x| ≤ 2*Z+U/2 := by
    rw [he]
    refine ((Finset.abs_sum_le_sum_abs _ _).trans (Finset.sum_le_sum fun i _ => hPt i)).trans ?_
    simp only [Finset.sum_add_distrib]
    have h₁ := cross_path_energy a u
    have h₂ := cross_path_energy u a
    have h₃ := ball_path_variation_energy u
    change (∑ i, |b i| * ‖s i‖)+(∑ i, |c i| * ‖r i‖)+(∑ i, |c i| * ‖s i‖) ≤ _
    change (∑ i, |b i| * ‖s i‖) ≤ Z at h₁
    rw [mul_comm] at h₂
    change (∑ i, |c i| * ‖r i‖) ≤ Z at h₂
    change (∑ i, |c i| * ‖s i‖) ≤ U/2 at h₃
    linarith only [h₁,h₂,h₃]
  have hSq := pow_le_pow_left₀ (abs_nonneg _) hA 2
  rw [sq_abs] at hSq
  have hZ : Z^2 = squareEnergy a*U := by
    unfold Z U
    rw [mul_pow,Real.sq_sqrt (squareEnergy_nonneg _),Real.sq_sqrt (squareEnergy_nonneg _)]
  change _ ≤ 8*squareEnergy a*U+U^2/2
  nlinarith only [hSq,hZ,sq_nonneg (2*Z-U/2)]

private theorem ball_gaussian_comparison_shift {I : Type*} [Fintype I] (a : I → ℝ) (v : ℝ≥0) :
    gaussianComparison a v = (isotropic v).map (fun u => a+u) := by
  unfold isotropic gaussianComparison
  change Measure.pi (fun i => gaussianReal (a i) v) =
    (Measure.pi (fun _ : I => gaussianReal 0 v)).map (fun u i => a i+u i)
  rw [Measure.pi_map_pi (f := fun i z => a i+z) (fun i => (continuous_id.const_add _).measurable.aemeasurable)]
  congr 1
  funext i
  rw [gaussianReal_map_const_add,zero_add]

theorem ball_path_gaussian_perturbation {d N : ℕ} (hN : 0 < N)
    (a : BallPathWeights d N) (x : ProcessUnitBall d)
    {s η : ℝ≥0} {P D₀ : ℝ} (hP : 0 ≤ P) (ha : squareEnergy a ≤ 2*P)
    (hBudget : (s:ℝ)*(Fintype.card (BallPathIndex d N):ℝ) ≤ D₀) (hη : (η:ℝ) ≤ 1) :
    let ρ := gaussianComparison a (η^2*s)
    let J := 24*(P+1)*(D₀+1)
    Integrable (fun w => (ballPathOutput w x-ballPathOutput a x)^2) ρ ∧
      Real.sqrt (∫ w, (ballPathOutput w x-ballPathOutput a x)^2 ∂ρ) ≤ J*η := by
  intro ρ J
  let I := BallPathIndex d N
  let L := Fintype.card I
  let v := η^2*s
  have hL : 1 ≤ (L:ℝ) := by
    have hL' : 0 < L := Fintype.card_pos_iff.mpr ⟨Sum.inr ⟨0,hN⟩⟩
    exact_mod_cast hL'
  have hD : 0 ≤ D₀ := (by positivity : 0 ≤ (s:ℝ)*(L:ℝ)).trans hBudget
  have hT (k : ℕ) (hk : k ≤ 2) : (v:ℝ)*((L:ℝ)+2*k) ≤ 5*D₀*(η:ℝ)^2 := by
    have hkR : (k:ℝ) ≤ 2 := by exact_mod_cast hk
    have h := mul_le_mul_of_nonneg_left
      (show (L:ℝ)+2*k ≤ 5*L by linarith only [hkR,hL]) (show 0 ≤ (s:ℝ) by positivity)
    have ht := mul_le_mul_of_nonneg_left (show (s:ℝ)*((L:ℝ)+2*k) ≤ 5*D₀ by
      linarith only [h,hBudget]) (sq_nonneg (η:ℝ))
    simpa only [v,NNReal.coe_mul,NNReal.coe_pow,mul_assoc,mul_left_comm,mul_comm] using ht
  let G (u : BallPathWeights d N) := (ballPathOutput (a+u) x-ballPathOutput a x)^2
  let B (u : BallPathWeights d N) := 8*squareEnergy a*squareEnergy u+(squareEnergy u)^2/2
  have hG : Measurable G := by
    apply Continuous.measurable
    exact (((ball_path_output_continuous.comp ((continuous_const.add continuous_id).prodMk
      continuous_const)).sub continuous_const).pow 2)
  have hs₁ := isotropic_power_bound (I := I) v 1 Nat.one_pos
  have hs₂ := isotropic_power_bound (I := I) v 2 (by decide)
  simp only [pow_one] at hs₁
  have hB : Integrable B (isotropic v) :=
    (hs₁.1.const_mul _).add (hs₂.1.div_const _)
  have hG₁ : Integrable G (isotropic v) := hB.mono' hG.aestronglyMeasurable
    (ae_of_all _ fun u => by rw [Real.norm_of_nonneg (sq_nonneg _)]; exact ball_path_perturbation a u x)
  let H (w : BallPathWeights d N) := (ballPathOutput w x-ballPathOutput a x)^2
  have hH : Measurable H := by
    exact (((ball_path_output_continuous.comp (continuous_id.prodMk continuous_const)).sub
      continuous_const).pow 2).measurable
  have hAdd : Measurable (fun u : BallPathWeights d N => a+u) :=
    (continuous_const.add continuous_id).measurable
  have hρ : ρ = (isotropic v).map (fun u => a+u) := ball_gaussian_comparison_shift a v
  rw [hρ,integrable_map_measure hH.aestronglyMeasurable hAdd.aemeasurable,
    integral_map hAdd.aemeasurable hH.aestronglyMeasurable]
  refine ⟨hG₁,?_⟩
  change Real.sqrt (∫ u,G u ∂isotropic v) ≤ _
  apply (Real.sqrt_le_iff).2
  refine ⟨by unfold J; positivity,?_⟩
  have hu := integral_mono hG₁ hB (ball_path_perturbation a · x)
  unfold B at hu
  rw [integral_add (hs₁.1.const_mul _) (hs₂.1.div_const _),integral_const_mul,integral_div] at hu
  have hM₁ := hs₁.2.trans (hT 1 (by decide))
  have hM₂ := hs₂.2.trans (pow_le_pow_left₀ (by positivity) (hT 2 le_rfl) 2)
  have hL₁ := mul_le_mul_of_nonneg_left hM₁ (show 0 ≤ 8*squareEnergy a by positivity [squareEnergy_nonneg a])
  have hL₂ := mul_le_mul_of_nonneg_right ha (show 0 ≤ 40*D₀*(η:ℝ)^2 by positivity)
  have hη₀ : 0 ≤ (η:ℝ)^2 := sq_nonneg _
  have hη₂ : (η:ℝ)^2 ≤ 1 := by simpa only [one_pow] using pow_le_pow_left₀ (by positivity) hη 2
  have hη₄ : ((η:ℝ)^2)^2 ≤ (η:ℝ)^2 := by nlinarith only [mul_nonneg hη₀ (sub_nonneg.mpr hη₂)]
  have hηD := mul_le_mul_of_nonneg_left hη₄ (sq_nonneg (5*D₀))
  have hJ : 0 ≤ (J^2-(80*P*D₀+(5*D₀)^2/2)) := by
    dsimp [J]
    nlinarith only [hP,hD,sq_nonneg P,sq_nonneg D₀,sq_nonneg (P*D₀),
      mul_nonneg hP hD,mul_nonneg hP (sq_nonneg D₀),mul_nonneg (sq_nonneg P) hD]
  have hFinal := mul_nonneg hJ hη₀
  nlinarith only [hu,hL₁,hL₂,hM₂,hηD,hFinal]

def ballPathShrinkDenominator (n : ℕ) (P D₀ : ℝ) : ℝ :=
  96*(P+1)^2*(D₀+1)*n

def ballPathComparisonCost (d n : ℕ) (P : ℝ) : ℝ :=
  1+2*P+2*ballPathDegreesBudget d*Real.log (ballPathShrinkDenominator n P (ballPathDegreesBudget d))

theorem ball_path_comparison_cost_lower {d n : ℕ} (hn : 0 < n) {P : ℝ} (hP : 0 ≤ P) :
    1+2*P ≤ ballPathComparisonCost d n P := by
  have hd : 0 ≤ ballPathDegreesBudget d := by unfold ballPathDegreesBudget; positivity
  have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn
  have hX : 1 ≤ ballPathShrinkDenominator n P (ballPathDegreesBudget d) := by
    unfold ballPathShrinkDenominator
    exact one_le_mul_of_one_le_of_one_le (one_le_mul_of_one_le_of_one_le
      (one_le_mul_of_one_le_of_one_le (by norm_num) (one_le_pow₀ (by linarith only [hP])))
        (by linarith only [hd])) hn₁
  unfold ballPathComparisonCost
  exact le_add_of_nonneg_right (mul_nonneg (by positivity) (Real.log_nonneg hX))

theorem ball_path_free_energy_comparison {d k N n : ℕ} (hd : 0 < d) (hN : 0 < N) (hn : 0 < n)
    (hkN : k ≤ N) (θ : Fin k → ProcessUnitBall d) (c : Fin k → ℝ)
    (S : BoundedRegressionSample (ProcessUnitBall d) n)
    {τ l : ℝ} (hτ : 0 < τ) (hτ₁ : τ ≤ 1) (hl : 0 < l) (hln : (n:ℝ)⁻¹ ≤ l) :
    let s := ballPathScale d N τ
    let L (w : BallPathWeights d N) := empiricalRisk S.val (ballPathOutput w)
    let g (x : ProcessUnitBall d) := ∑ i, c i*reluBallFeature (θ i).val x
    freeEnergy (isotropic s) L (2*l*s) ≤ empiricalRisk S.val g+l*ballPathComparisonCost d n (∑ i, |c i|) := by
  intro s L g
  let P := ∑ i, |c i|
  let D₀ := ballPathDegreesBudget d
  let J := 24*(P+1)*(D₀+1)
  let V := ballPathShrinkDenominator n P D₀
  let η := (V⁻¹).toNNReal
  have hD : 0 ≤ D₀ := by unfold D₀ ballPathDegreesBudget; positivity
  have hP : 0 ≤ P := Finset.sum_nonneg fun _ _ => abs_nonneg _
  have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn
  have hV : 1 ≤ V := by
    unfold V ballPathShrinkDenominator
    exact one_le_mul_of_one_le_of_one_le (one_le_mul_of_one_le_of_one_le
      (one_le_mul_of_one_le_of_one_le (by norm_num) (one_le_pow₀ (by linarith only [hP])))
        (by linarith only [hD])) hn₁
  have hV₀ : 0 < V := zero_lt_one.trans_le hV
  have hη : (η:ℝ) = V⁻¹ := Real.coe_toNNReal _ (inv_nonneg.mpr hV₀.le)
  have hη₀ : 0 < (η:ℝ) := by rw [hη]; positivity
  have hη₁ : (η:ℝ) ≤ 1 := by rw [hη]; exact inv_le_one_of_one_le₀ hV
  obtain ⟨a,hg,ha⟩ := ball_path_realize hkN θ c
  change (∀ x, ballPathOutput a x = g x) at hg
  have hs : 0 < (s:ℝ) := ball_path_scale_pos hd hN hτ
  have hBudget := (ball_path_scale_budget hd hN hτ hτ₁).2
  let ρ := gaussianComparison a (η^2*s)
  let ε := J*(η:ℝ)
  have hJ : 0 < J := by unfold J; positivity
  have hε : ε = (4*(P+1)*(n:ℝ))⁻¹ := by
    have he : V = J*(4*(P+1)*(n:ℝ)) := by unfold V J ballPathShrinkDenominator; ring
    unfold ε
    rw [hη,he]
    field_simp
  have hε₀ : 0 ≤ ε := by rw [hε]; positivity
  have hε₁ : ε ≤ 1 := by
    rw [hε]
    exact inv_le_one_of_one_le₀ (one_le_mul_of_one_le_of_one_le
      (one_le_mul_of_one_le_of_one_le (by norm_num) (by linarith only [hP])) hn₁)
  have hError : 2*(P+1)*ε+ε^2 ≤ l := by
    have hz : 4*(P+1)*ε = (n:ℝ)⁻¹ := by rw [hε]; field_simp
    nlinarith only [hz,hln,mul_le_mul_of_nonneg_left hε₁ hε₀,mul_nonneg hP hε₀]
  have hMe (x : ProcessUnitBall d) : Measurable (fun w : BallPathWeights d N => ballPathOutput w x) :=
    (ball_path_output_continuous.comp (continuous_id.prodMk continuous_const)).measurable
  have hMean (i : Fin n) := ball_path_gaussian_perturbation hN a (S.val i).1 hP ha hBudget hη₁
  simp only [hg] at hMean
  have hRes (i : Fin n) : |g (S.val i).1-(S.val i).2| ≤ P+1 :=
    (abs_sub _ _).trans (add_le_add (ball_path_teacher_bound θ c _) (S.prop i))
  obtain ⟨hInt,hRisk⟩ := empirical_perturbation_comparison ρ hn S.val ballPathOutput g
    (fun i => hMe (S.val i).1) (fun i => (hMean i).1) (fun i => (hMean i).2) hRes
  obtain ⟨hFinite,hKl⟩ := gaussianComparison_shrink_kl (a := a) hs hη₀ hη₁
  change 2*(s:ℝ)*(klDiv ρ (isotropic s)).toReal ≤
    squareEnergy a+2*(s:ℝ)*Fintype.card (BallPathIndex d N)*Real.log ((η:ℝ)⁻¹) at hKl
  rw [hη,inv_inv] at hKl
  have hLog := mul_le_mul_of_nonneg_right hBudget (Real.log_nonneg hV)
  have hCost : (2*l*(s:ℝ))*(klDiv ρ (isotropic s)).toReal ≤
      l*(2*P+2*D₀*Real.log V) := by
    have h := mul_le_mul_of_nonneg_left (show 2*(s:ℝ)*(klDiv ρ (isotropic s)).toReal ≤
      2*P+2*D₀*Real.log V by nlinarith only [hKl,hLog,ha]) hl.le
    nlinarith only [h]
  have hL : Measurable L := (Finset.measurable_sum _ (fun i _ =>
    ((hMe (S.val i).1).sub_const _).pow_const 2)).div_const _
  have hL₀ (w) : 0 ≤ L w := div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (Nat.cast_nonneg n)
  have hFree := freeEnergy_le_comparison (isotropic s) ρ hL hL₀ (by positivity : 0 < 2*l*(s:ℝ)) hFinite hInt
  change _ ≤ empiricalRisk S.val g+l*ballPathComparisonCost d n P
  unfold ballPathComparisonCost
  change _ ≤ empiricalRisk S.val g+l*(1+2*P+2*D₀*Real.log V)
  nlinarith only [hFree,hCost,hRisk,hError]

end
end NeuralGeneralization.Agnostic
