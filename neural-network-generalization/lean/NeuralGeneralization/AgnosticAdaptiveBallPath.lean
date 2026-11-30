import NeuralGeneralization.AgnosticGaussianMultiplierRad

/-! The shallow adaptive ReLU model on the Euclidean unit ball. The
normalized coordinates make energy isotropic, with an exact map to the
paper's two physical Gaussian variances. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory SquaredSampling
open scoped NNReal RealInnerProductSpace

noncomputable section
set_option maxHeartbeats 2500000

abbrev BallPathIndex (d N : ℕ) := (Fin N × Fin d) ⊕ Fin N
abbrev BallPathWeights (d N : ℕ) := BallPathIndex d N → ℝ

def ballPathRow {d N : ℕ} (w : BallPathWeights d N) (i : Fin N) : ProcessVector d :=
  (EuclideanSpace.equiv (Fin d) ℝ).symm (fun j => w (.inl (i,j)))

def ballPathReadout {d N : ℕ} (w : BallPathWeights d N) (i : Fin N) : ℝ := w (.inr i)

def ballPathOutput {d N : ℕ} (w : BallPathWeights d N) (x : ProcessUnitBall d) : ℝ :=
  ∑ i, ballPathReadout w i * reluBallFeature (ballPathRow w i) x

theorem ball_path_row_norm_sq {d N : ℕ} (w : BallPathWeights d N) (i : Fin N) :
    ‖ballPathRow w i‖^2 = ∑ j, (w (.inl (i,j)))^2 := by
  rw [EuclideanSpace.real_norm_sq_eq]
  rfl

theorem ball_path_split_energy {d N : ℕ} (w : BallPathWeights d N) :
    squareEnergy w = ∑ i, (‖ballPathRow w i‖^2 + (ballPathReadout w i)^2) := by
  simp only [squareEnergy,Fintype.sum_sum_type,Fintype.sum_prod_type,ball_path_row_norm_sq,
    Finset.sum_add_distrib,ballPathReadout]

theorem ball_path_output_continuous {d N : ℕ} :
    Continuous (fun p : BallPathWeights d N × ProcessUnitBall d => ballPathOutput p.1 p.2) := by
  apply continuous_finsetSum
  intro i _
  apply Continuous.mul
  · exact (continuous_apply (Sum.inr i : BallPathIndex d N)).comp continuous_fst
  · change Continuous (fun p : BallPathWeights d N × ProcessUnitBall d => max 0 ⟪p.2.val,ballPathRow p.1 i⟫)
    refine continuous_const.max ((continuous_subtype_val.comp continuous_snd).inner ?_)
    exact ((EuclideanSpace.equiv (Fin d) ℝ).symm.continuous.comp
      (continuous_pi fun j => (continuous_apply (Sum.inl (i,j) : BallPathIndex d N)).comp continuous_fst))

theorem ball_path_score_bound {d N : ℕ} (w : BallPathWeights d N) (x : ProcessUnitBall d) :
    |ballPathOutput w x| ≤ squareEnergy w/2 := by
  rw [ball_path_split_energy,div_eq_mul_inv,Finset.sum_mul]
  exact (Finset.abs_sum_le_sum_abs _ _).trans (Finset.sum_le_sum fun i _ => by
    rw [abs_mul]
    have hb : |reluBallFeature (ballPathRow w i) x| ≤ ‖ballPathRow w i‖ :=
      (ContinuousMap.norm_coe_le_norm _ x).trans (reluBallFeature_norm_le _)
    have h := mul_le_mul_of_nonneg_left hb (abs_nonneg (ballPathReadout w i))
    have ht := sq_nonneg (‖ballPathRow w i‖-|ballPathReadout w i|)
    rw [sub_sq,sq_abs] at ht
    linarith only [h,ht])

def ballPathGain (d N : ℕ) : ℝ := Real.sqrt ((N:ℝ)/Real.sqrt d)

def ballPathPhysical {d N : ℕ} (w : BallPathWeights d N) : BallPathWeights d N
  | .inl ij => ballPathGain d N * w (.inl ij)
  | .inr i => (ballPathGain d N)⁻¹ * w (.inr i)

theorem ball_path_physical_continuous {d N : ℕ} :
    Continuous (ballPathPhysical (d := d) (N := N)) := by
  apply continuous_pi
  rintro (ij | i)
  · exact (continuous_apply (Sum.inl ij : BallPathIndex d N)).const_mul _
  · exact (continuous_apply (Sum.inr i : BallPathIndex d N)).const_mul _

def ballPathScale (d N : ℕ) (τ : ℝ) : ℝ≥0 :=
  (τ^2/((N:ℝ)*Real.sqrt d)).toNNReal

theorem ball_path_scale_coe (d N : ℕ) (τ : ℝ) :
    (ballPathScale d N τ:ℝ) = τ^2/((N:ℝ)*Real.sqrt d) :=
  Real.coe_toNNReal _ (by positivity)

def ballPathPrior (d N : ℕ) (τ : ℝ) : Measure (BallPathWeights d N) :=
  Measure.pi fun j => gaussianReal 0 (match j with
    | .inl _ => (τ^2/(d:ℝ)).toNNReal
    | .inr _ => (τ^2/(N:ℝ)^2).toNNReal)

theorem ball_path_physical_prior {d N : ℕ} (hd : 0 < d) (hN : 0 < N) (τ : ℝ) :
    (isotropic (ballPathScale d N τ)).map ballPathPhysical = ballPathPrior d N τ := by
  let m : BallPathIndex d N → ℝ → ℝ
    | .inl _ => fun v => ballPathGain d N*v
    | .inr _ => fun v => (ballPathGain d N)⁻¹*v
  have hM (i : BallPathIndex d N) : Measurable (m i) := by
    cases i <;> exact (continuous_id.const_mul _).measurable
  have he : ballPathPhysical (d := d) (N := N) = fun w i => m i (w i) := by
    funext w i
    cases i <;> rfl
  unfold isotropic ballPathPrior
  rw [he]
  change (Measure.pi (fun _ : BallPathIndex d N => gaussianReal 0 (ballPathScale d N τ))).map
    (fun w i => m i (w i)) = _
  rw [Measure.pi_map_pi (f := m) (fun i => (hM i).aemeasurable)]
  congr 1
  funext i
  have hdR : 0 < (d:ℝ) := Nat.cast_pos.mpr hd
  have hNR : 0 < (N:ℝ) := Nat.cast_pos.mpr hN
  have hS : 0 < Real.sqrt (d:ℝ) := Real.sqrt_pos.2 hdR
  have hg : ballPathGain d N^2 = (N:ℝ)/Real.sqrt d := Real.sq_sqrt (by positivity)
  have hs := ball_path_scale_coe d N τ
  cases i <;> dsimp only [m]
  · rw [gaussianReal_map_const_mul,mul_zero]
    congr 1
    apply NNReal.eq
    push_cast
    rw [Real.coe_toNNReal _ (by positivity),hg,hs]
    field_simp
    rw [Real.sq_sqrt hdR.le,mul_comm]
  · rw [gaussianReal_map_const_mul,mul_zero]
    congr 1
    apply NNReal.eq
    push_cast
    rw [Real.coe_toNNReal _ (by positivity),inv_pow,hg,hs]
    field_simp

theorem ball_path_physical_output {d N : ℕ} (hd : 0 < d) (hN : 0 < N)
    (w : BallPathWeights d N) (x : ProcessUnitBall d) :
    ballPathOutput (ballPathPhysical w) x = ballPathOutput w x := by
  have hdR : 0 < (d:ℝ) := Nat.cast_pos.mpr hd
  have hNR : 0 < (N:ℝ) := Nat.cast_pos.mpr hN
  have hg : 0 < ballPathGain d N := by unfold ballPathGain; positivity
  unfold ballPathOutput
  apply Finset.sum_congr rfl
  intro i _
  have he : ballPathRow (ballPathPhysical w) i = (ballPathGain d N) • ballPathRow w i := by
    ext j
    rfl
  rw [he]
  change ((ballPathGain d N)⁻¹ * ballPathReadout w i) *
    relu ⟪x.val,(ballPathGain d N) • ballPathRow w i⟫ = ballPathReadout w i * relu ⟪x.val,ballPathRow w i⟫
  rw [real_inner_smul_right,relu_mul_of_nonneg hg.le]
  field_simp


def ballPathVariation {d N : ℕ} (w : BallPathWeights d N) : ℝ :=
  ∑ i, |ballPathReadout w i| * ‖ballPathRow w i‖

theorem ball_path_variation_energy {d N : ℕ} (w : BallPathWeights d N) :
    ballPathVariation w ≤ squareEnergy w/2 := by
  rw [ball_path_split_energy,div_eq_mul_inv,Finset.sum_mul]
  apply Finset.sum_le_sum
  intro i _
  have ht := sq_nonneg (‖ballPathRow w i‖-|ballPathReadout w i|)
  rw [sub_sq,sq_abs] at ht
  linarith only [ht]

theorem ball_path_combine {d N : ℕ} (a : Fin N → ProcessVector d) (b : Fin N → ℝ) :
    ∃ w : BallPathWeights d N, (∀ i, ballPathRow w i = a i) ∧ (∀ i, ballPathReadout w i = b i) := by
  exact ⟨Sum.elim (fun ij => a ij.1 ij.2) b,fun _ => rfl,fun _ => rfl⟩

theorem ball_path_realize {d k N : ℕ} (hkN : k ≤ N)
    (θ : Fin k → ProcessUnitBall d) (c : Fin k → ℝ) :
    ∃ w : BallPathWeights d N,
      (∀ x, ballPathOutput w x = ∑ i, c i*reluBallFeature (θ i).val x) ∧
      squareEnergy w ≤ 2*(∑ i, |c i|) := by
  obtain ⟨p,rfl⟩ := Nat.exists_eq_add_of_le hkN
  let z : ProcessUnitBall d := ⟨0,by simp⟩
  let b : Fin (k+p) → ℝ := Fin.addCases c (fun _ => 0)
  let u : Fin (k+p) → ProcessUnitBall d := Fin.addCases θ (fun _ => z)
  let a (i : Fin (k+p)) := Real.sqrt |b i|
  obtain ⟨w,hrow,hv⟩ := ball_path_combine (fun i => a i • (u i).val) (fun i => b i / a i)
  have ha (i) : (a i)^2 = |b i| := Real.sq_sqrt (abs_nonneg _)
  have hba (i) : b i / a i * a i = b i := by
    by_cases h : a i = 0
    · have hb : |b i| = 0 := by rw [← ha,h]; norm_num
      simp [h,abs_eq_zero.mp hb]
    · exact div_mul_cancel₀ _ h
  have hb₂ (i) : (b i / a i)^2 = |b i| := by
    rw [div_pow,ha,← sq_abs (b i),pow_two,mul_div_assoc]
    by_cases h : |b i| = 0
    · simp [h]
    · rw [div_self h,mul_one]
  have hP : (∑ i, |b i|) = ∑ i, |c i| := by
    rw [Fin.sum_univ_add]
    simp [b,Fin.addCases_left,Fin.addCases_right]
  refine ⟨w,?_,?_⟩
  · intro x
    unfold ballPathOutput
    simp only [hrow,hv]
    have he (i : Fin (k+p)) :
        b i / a i * reluBallFeature (a i • (u i).val) x =
          b i * reluBallFeature (u i).val x := by
      change b i / a i * relu ⟪x.val,a i • (u i).val⟫ =
        b i * relu ⟪x.val,(u i).val⟫
      rw [real_inner_smul_right,relu_mul_of_nonneg (Real.sqrt_nonneg _),← mul_assoc,hba]
    simp_rw [he]
    rw [Fin.sum_univ_add (fun i => b i*reluBallFeature (u i).val x)]
    simp only [b,u,Fin.addCases_left,Fin.addCases_right,zero_mul,Finset.sum_const_zero,add_zero]
  · rw [ball_path_split_energy,← hP,Finset.mul_sum]
    apply Finset.sum_le_sum
    intro i _
    rw [hrow,hv,hb₂,norm_smul,Real.norm_eq_abs,abs_of_nonneg (Real.sqrt_nonneg _),mul_pow,ha]
    have hu : ‖(u i).val‖ ≤ 1 := by
      simpa only [Metric.mem_closedBall,dist_zero_right] using (u i).prop
    have hp : ‖(u i).val‖^2 ≤ 1 := by
      simpa only [one_pow] using pow_le_pow_left₀ (norm_nonneg _) hu 2
    have hh := mul_le_mul_of_nonneg_left hp (abs_nonneg (b i))
    linarith only [hh]

theorem ball_path_teacher_bound {d k : ℕ} (θ : Fin k → ProcessUnitBall d) (c : Fin k → ℝ)
    (x : ProcessUnitBall d) :
    |∑ i, c i*reluBallFeature (θ i).val x| ≤ ∑ i, |c i| := by
  refine (Finset.abs_sum_le_sum_abs _ _).trans (Finset.sum_le_sum fun i _ => ?_)
  rw [abs_mul]
  have hθ : ‖(θ i).val‖ ≤ 1 := by simpa only [Metric.mem_closedBall,dist_zero_right] using (θ i).prop
  have hb : |reluBallFeature (θ i).val x| ≤ 1 :=
    (ContinuousMap.norm_coe_le_norm _ x).trans ((reluBallFeature_norm_le _).trans hθ)
  simpa only [mul_one] using mul_le_mul_of_nonneg_left hb (abs_nonneg (c i))

/-- Every physical teacher has a representation by unit-ball directions
whose coefficient mass is exactly the original path variation. -/
theorem ball_path_teacher_normalized {d k : ℕ} (w : BallPathWeights d k) :
    ∃ (θ : Fin k → ProcessUnitBall d) (c : Fin k → ℝ),
      (∑ i, |c i|) = ballPathVariation w ∧
      ∀ x, ballPathOutput w x = ∑ i, c i*reluBallFeature (θ i).val x := by
  let a := ballPathRow w
  let ρ (i) := ‖a i‖
  let θ (i : Fin k) : ProcessUnitBall d := ⟨(ρ i)⁻¹ • a i, by
    change _ ∈ Metric.closedBall _ _
    rw [Metric.mem_closedBall,dist_zero_right,norm_smul,Real.norm_eq_abs,abs_of_nonneg (by positivity)]
    by_cases h : ρ i = 0
    · simp [h]
    · rw [show ‖a i‖ = ρ i from rfl,inv_mul_cancel₀ h]⟩
  let c (i) := ballPathReadout w i*ρ i
  refine ⟨θ,c,?_,?_⟩
  · simp only [c,ballPathVariation,abs_mul,ρ,a,abs_norm]
  intro x
  unfold ballPathOutput
  apply Finset.sum_congr rfl
  intro i _
  have hρ : 0 ≤ ρ i := norm_nonneg _
  have he : ρ i • (θ i).val = a i := by
    change ρ i • ((ρ i)⁻¹ • a i) = a i
    by_cases h : ρ i = 0
    · have hz : a i = 0 := norm_eq_zero.mp h
      rw [h,hz,smul_zero,smul_zero]
    · rw [smul_smul,mul_inv_cancel₀ h,one_smul]
  change ballPathReadout w i * relu ⟪x.val,a i⟫ = c i*relu ⟪x.val,(θ i).val⟫
  rw [← he,real_inner_smul_right,relu_mul_of_nonneg hρ]
  unfold c
  ring

end
end NeuralGeneralization.Agnostic
