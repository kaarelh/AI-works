import NeuralGeneralization.AgnosticAdaptiveBallPath
import NeuralGeneralization.AgnosticAdaptiveAbstract
import NeuralGeneralization.AgnosticAdaptiveNetworkPrior
import Mathlib.Topology.Homeomorph.Lemmas

/-! The common all-width capacity class and the Gaussian energy law for
the shallow adaptive ReLU corollary. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory SquaredSampling
open scoped NNReal RealInnerProductSpace

noncomputable section
set_option maxHeartbeats 2600000

abbrev AdaptiveBallPathWeights (d : ℕ) := Σ N : {N : ℕ // 0 < N}, BallPathWeights d N.1
abbrev AdaptiveBallPathIndex := {N : ℕ // 0 < N} × {τ : ℝ // 0 < τ ∧ τ ≤ 1}

local instance ballWeightsMeasurable {d : ℕ} : MeasurableSpace (AdaptiveBallPathWeights d) := borel _
local instance ballWeightsBorel {d : ℕ} : BorelSpace (AdaptiveBallPathWeights d) := ⟨rfl⟩

def adaptiveBallPathEnergy {d : ℕ} (w : AdaptiveBallPathWeights d) : ℝ := squareEnergy w.2

def adaptiveBallPathScore {d : ℕ} (w : AdaptiveBallPathWeights d) : ProcessUnitBall d → ℝ :=
  ballPathOutput w.2

theorem adaptive_ball_path_energy_continuous {d : ℕ} :
    Continuous (adaptiveBallPathEnergy (d := d)) :=
  continuous_sigma_iff.mpr fun _ => squareEnergy_continuous

theorem adaptive_ball_path_score_continuous {d : ℕ} :
    Continuous (fun p : AdaptiveBallPathWeights d × ProcessUnitBall d => adaptiveBallPathScore p.1 p.2) := by
  let F (p : Σ N : {N : ℕ // 0 < N}, BallPathWeights d N.1 × ProcessUnitBall d) :=
    ballPathOutput p.2.1 p.2.2
  have hF : Continuous F := continuous_sigma_iff.mpr fun _ => ball_path_output_continuous
  exact hF.comp Homeomorph.sigmaProdDistrib.continuous

theorem adaptive_ball_path_capacity {d m : ℕ} (hm : 0 < m) {q : ℝ} (hq : 1 ≤ q)
    (x : Fin m → ProcessUnitBall d) :
    absoluteRad (fun w : {w : AdaptiveBallPathWeights d // adaptiveBallPathEnergy w ≤ q} =>
      adaptiveBallPathScore w.val) x ≤ (1+q)/Real.sqrt m := by
  let A := {w : AdaptiveBallPathWeights d // adaptiveBallPathEnergy w ≤ q}
  let H (ε : Fin m → Bool) := ‖∑ i, (cubeCoordinateSign (ε i)) • reluBallFeature (x i).val‖
  letI : Nonempty A := ⟨⟨⟨⟨1,by decide⟩,0⟩,by
    simpa [adaptiveBallPathEnergy,squareEnergy] using (zero_le_one.trans hq)⟩⟩
  have hmR : 0 < (m:ℝ) := Nat.cast_pos.mpr hm
  have hAtom (ε : Fin m → Bool) (v : ProcessVector d) :
      |∑ i, cubeCoordinateSign (ε i)*reluBallFeature v (x i)| ≤ ‖v‖*H ε := by
    by_cases hz : v = 0
    · simp [hz,reluBallFeature,relu]
    let u : ProcessUnitBall d := ⟨‖v‖⁻¹ • v,by
      simp [Metric.mem_closedBall,dist_zero_right,norm_smul,norm_inv,inv_mul_cancel₀ (norm_ne_zero_iff.mpr hz)]⟩
    have he : |∑ i, cubeCoordinateSign (ε i)*reluBallFeature (x i).val u| ≤ H ε := by
      have h := ContinuousMap.norm_coe_le_norm (∑ i, (cubeCoordinateSign (ε i)) • reluBallFeature (x i).val) u
      simpa only [ContinuousMap.sum_apply,ContinuousMap.smul_apply,smul_eq_mul,Real.norm_eq_abs,H] using h
    have hu : ‖v‖ • u.val = v := by
      change ‖v‖ • (‖v‖⁻¹ • v) = v
      rw [smul_smul,mul_inv_cancel₀ (norm_ne_zero_iff.mpr hz),one_smul]
    have hFeature (i : Fin m) : reluBallFeature v (x i) =
        ‖v‖*reluBallFeature (x i).val u := by
      change relu ⟪(x i).val,v⟫ = ‖v‖ * relu ⟪u.val,(x i).val⟫
      calc
        _ = relu ⟪(x i).val,‖v‖ • u.val⟫ := by rw [hu]
        _ = _ := by rw [real_inner_smul_right,relu_mul_of_nonneg (norm_nonneg v),real_inner_comm (x i).val u.val]
    simp_rw [hFeature,mul_left_comm (cubeCoordinateSign _),← Finset.mul_sum,abs_mul,abs_norm]
    exact mul_le_mul_of_nonneg_left he (norm_nonneg v)
  have hPoint (ε : Fin m → Bool) (w : A) :
      |(∑ i, cubeCoordinateSign (ε i)*adaptiveBallPathScore w.val (x i))/(m:ℝ)| ≤
        (q/2)*H ε/(m:ℝ) := by
    let v := w.val.2
    rw [abs_div,abs_of_pos hmR]
    apply div_le_div_of_nonneg_right _ hmR.le
    change |∑ i, cubeCoordinateSign (ε i)*(∑ j, ballPathReadout v j*reluBallFeature (ballPathRow v j) (x i))| ≤ _
    simp only [Finset.mul_sum,mul_left_comm (cubeCoordinateSign _)]
    rw [Finset.sum_comm]
    simp only [← Finset.mul_sum]
    refine ((Finset.abs_sum_le_sum_abs _ _).trans (Finset.sum_le_sum fun j _ => ?_)).trans
      (show (∑ j, |ballPathReadout v j| * (‖ballPathRow v j‖*H ε)) ≤ _ by
        simp_rw [← mul_assoc,← Finset.sum_mul]
        apply mul_le_mul_of_nonneg_right _ (norm_nonneg _)
        exact (ball_path_variation_energy v).trans (div_le_div_of_nonneg_right w.prop (by norm_num)))
    rw [abs_mul]
    exact mul_le_mul_of_nonneg_left (hAtom ε _) (abs_nonneg _)
  have hSecond : finiteMean (fun ε => H ε^2) ≤ 2*(m:ℝ) := by
    have h := relu_ball_feature_weighted_rad (fun i => (x i).val) (fun _ => 1)
    simp only [mul_one,one_smul] at h
    apply h.trans
    apply mul_le_mul_of_nonneg_left _ (by norm_num)
    calc
      _ ≤ ∑ _i : Fin m, (1:ℝ) := Finset.sum_le_sum fun i _ => by
        have hx : ‖(x i).val‖ ≤ 1 := by simpa only [Metric.mem_closedBall,dist_zero_right] using (x i).prop
        simpa only [one_pow] using pow_le_pow_left₀ (norm_nonneg _) hx 2
      _ = _ := by simp
  have hMean : finiteMean H ≤ 2*Real.sqrt m := by
    apply (sq_le_sq₀ (finiteMean_nonneg fun _ => norm_nonneg _) (by positivity)).mp
    rw [mul_pow,Real.sq_sqrt hmR.le]
    have hJ := finiteMean_square_jensen H
    linarith only [hSecond,hJ,hmR.le]
  have hh := finiteMean_mono (fun ε => envelope_le _ (hPoint ε))
  change absoluteRad _ x ≤ _ at hh
  refine hh.trans ?_
  have he (ε : Fin m → Bool) : q/2*H ε/(m:ℝ) = (q/(2*(m:ℝ)))*H ε := by ring
  simp_rw [he]
  rw [finiteMean_mul]
  have hS := Real.sq_sqrt hmR.le
  have hS₀ := Real.sqrt_pos.2 hmR
  apply (le_div_iff₀ hS₀).2
  have h := mul_le_mul_of_nonneg_left hMean (show 0 ≤ q/(2*(m:ℝ)) by positivity [zero_le_one.trans hq])
  have h' := mul_le_mul_of_nonneg_right h hS₀.le
  have he' : (q/(2*(m:ℝ)))*(2*Real.sqrt m)*Real.sqrt m = q := by
    rw [show q/(2*(m:ℝ))*(2*Real.sqrt m)*Real.sqrt m = q/(m:ℝ)*(Real.sqrt m)^2 by ring,
      hS,div_mul_cancel₀ _ hmR.ne']
  rw [he'] at h'
  exact h'.trans (by linarith)

def ballPathDegreesBudget (d : ℕ) : ℝ := ((d:ℝ)+1)/Real.sqrt d

theorem ball_path_scale_pos {d N : ℕ} (hd : 0 < d) (hN : 0 < N) {τ : ℝ} (hτ : 0 < τ) :
    0 < (ballPathScale d N τ:ℝ) := by
  rw [ball_path_scale_coe]
  positivity

theorem ball_path_scale_budget {d N : ℕ} (hd : 0 < d) (hN : 0 < N) {τ : ℝ}
    (hτ : 0 < τ) (hτ₁ : τ ≤ 1) :
    (ballPathScale d N τ:ℝ) ≤ 1 ∧
      (ballPathScale d N τ : ℝ)*(Fintype.card (BallPathIndex d N):ℝ) ≤ ballPathDegreesBudget d := by
  have hdR : (1:ℝ) ≤ d := by exact_mod_cast hd
  have hNR : (1:ℝ) ≤ N := by exact_mod_cast hN
  have hS : 1 ≤ Real.sqrt (d:ℝ) := by rw [Real.le_sqrt (by norm_num) (by positivity)]; simpa
  have hτ₂ : τ^2 ≤ 1 := by simpa using pow_le_pow_left₀ hτ.le hτ₁ 2
  rw [ball_path_scale_coe]
  constructor
  · exact (div_le_one (by positivity)).2 (hτ₂.trans (one_le_mul_of_one_le_of_one_le hNR hS))
  · simp only [Fintype.card_sum,Fintype.card_prod,Fintype.card_fin,Nat.cast_add,Nat.cast_mul,ballPathDegreesBudget]
    have he : τ^2/((N:ℝ)*Real.sqrt d)*((N:ℝ)*d+N) = τ^2*(((d:ℝ)+1)/Real.sqrt d) := by
      field_simp
    rw [he]
    exact mul_le_of_le_one_left (by positivity) hτ₂

def adaptiveBallPathPrior {d : ℕ} (hd : 0 < d) (i : AdaptiveBallPathIndex) :
    AdaptiveGaussianPrior (adaptiveBallPathEnergy (d := d)) (ballPathDegreesBudget d) := by
  let s := ballPathScale d i.1.val i.2.val
  let ι : BallPathWeights d i.1.val → AdaptiveBallPathWeights d := fun w => ⟨i.1,w⟩
  have hι : Measurable ι := continuous_sigmaMk.measurable
  refine ⟨(isotropic s).map ι,Measure.isProbabilityMeasure_map hι.aemeasurable,s,
    ball_path_scale_pos hd i.1.prop i.2.prop.1,(ball_path_scale_budget hd i.1.prop i.2.prop.1 i.2.prop.2).1,
    Fintype.card _,(ball_path_scale_budget hd i.1.prop i.2.prop.1 i.2.prop.2).2,?_⟩
  rw [Measure.map_map adaptive_ball_path_energy_continuous.measurable hι]
  exact isotropic_squareEnergy_map_fin s

end
end NeuralGeneralization.Agnostic
