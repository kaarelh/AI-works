import NeuralGeneralization.AgnosticRawDensityCrossing

/-! Direction-uniform slab bounds under a bounded density relative
to the uniform cube. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set ConcreteModel BatchTwoContinuous
open scoped ENNReal

noncomputable section
set_option maxHeartbeats 3300000

theorem raw_uniform_input_slab {d : ℕ} (u : Fin (d+1) → ℝ)
    (hu : (∑ j, (u j)^2) = 1) (y r : ℝ) (hr : 0 < r) :
    rawUniformInput (d+1) {x | |(∑ j,u j*x j)-y| ≤ r} ≤ ENNReal.ofReal (Real.sqrt (d+1)*r) := by
  let D := (d:ℝ)+1
  let s := Real.sqrt D
  have hD : 0 < D := by unfold D; positivity
  have hs : 0 < s := Real.sqrt_pos.mpr hD
  have hsq : s^2 = D := Real.sq_sqrt hD.le
  have hI : ∃ i : Fin (d+1), 1/s ≤ |u i| := by
    by_contra! h
    have hS : (∑ j, (u j)^2) < ∑ _ : Fin (d+1), (1/s)^2 := by
      apply Finset.sum_lt_sum_of_nonempty Finset.univ_nonempty
      intro j _
      simpa only [sq_abs] using pow_lt_pow_left₀ (h j) (abs_nonneg _) (by decide : (2:ℕ) ≠ 0)
    rw [hu,Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul,Nat.cast_succ] at hS
    change 1 < D*(1/s)^2 at hS
    rw [div_pow,one_pow,hsq,mul_one_div_cancel hD.ne'] at hS
    exact (lt_irrefl _) hS
  obtain ⟨i,hi⟩ := hI
  have hpos : 0 < |u i| := (one_div_pos.mpr hs).trans_le hi
  have hnz : u i ≠ 0 := abs_pos.mp hpos
  let B : Set (RealInput (d+1)) := {x | |(∑ j,u j*x j)-y| ≤ r}
  have hF : Measurable (fun x : RealInput (d+1) => ∑ j,u j*x j) :=
    Finset.measurable_sum _ (fun j _ => measurable_const.mul (measurable_pi_apply j))
  have hB : MeasurableSet B := measurableSet_le (hF.sub_const y).abs measurable_const
  apply rawUniformInput_coordinate_sections i B hB
  intro z
  let C := ∑ j : Fin d, u (i.succAbove j)*z j
  let c := (y-C)/u i
  have he (x : ℝ) : (∑ j,u j*(i.insertNth (α := fun _ : Fin (d+1) => ℝ) x z j))-y =
      u i*(x-c) := by
    rw [Fin.sum_univ_succAbove _ i]
    simp only [Fin.insertNth_apply_same,Fin.insertNth_apply_succAbove]
    change u i*x+C-y = _
    unfold c
    field_simp
    ring
  have hSet : {x : ℝ | i.insertNth x z ∈ B} = {x : ℝ | |x-c| ≤ r/|u i|} := by
    ext x
    change |(∑ j,u j*(i.insertNth (α := fun _ : Fin (d+1) => ℝ) x z j))-y| ≤ r ↔ _
    rw [he,abs_mul,mul_comm,← le_div_iff₀ hpos,mem_setOf_eq]
  rw [hSet]
  apply (rawUniformCoordinate_slab _ _).trans
  apply ENNReal.ofReal_le_ofReal
  change r/|u i| ≤ s*r
  have h := div_le_div_of_nonneg_left hr.le (one_div_pos.mpr hs) hi
  rwa [div_div_eq_mul_div,div_one,mul_comm] at h

/-- The cube compiler applies with the exact index and constant
in the uniform-cube part of the paper's corollary. -/
theorem RawDensityAtMost.slab_regular {d : ℕ} (hd : 0 < d)
    {D : Measure (RawInputCube d)} [IsProbabilityMeasure D] {κ : ℝ} (hD : RawDensityAtMost D κ) :
    RawSlabRegular D (κ*Real.sqrt d) 1 := by
  intro u hu y r hr
  let B : Set (RawInputCube d) := {x | |(∑ i,u i*x.val i)-y| ≤ r}
  let C : Set (RealInput d) := {x | |(∑ i,u i*x i)-y| ≤ r}
  have hF : Measurable (fun x : RawInputCube d => ∑ j,u j*x.val j) :=
    Finset.measurable_sum _ (fun j _ => measurable_const.mul ((measurable_pi_apply j).comp measurable_subtype_coe))
  have hB : MeasurableSet B := measurableSet_le (hF.sub_const y).abs measurable_const
  have he : (rawUniformCube d) B = (rawUniformInput d) C := by
    unfold rawUniformCube
    rw [Measure.map_apply (rawCubeProject_measurable d) hB]
    apply measure_congr
    filter_upwards [rawUniformInput_ae_supported d] with x hx
    change ((rawCubeProject x) ∈ B) = (x ∈ C)
    unfold B C
    rw [mem_setOf_eq,mem_setOf_eq,rawCubeProject_eq x hx]
  have hb : (rawUniformCube d) B ≤ ENNReal.ofReal (Real.sqrt d*r) := by
    rw [he]
    cases d with
    | zero => omega
    | succ k =>
      rw [Nat.cast_succ]
      exact raw_uniform_input_slab u hu y r hr
  have h := hD B
  rw [Measure.smul_apply,smul_eq_mul] at h
  have hκ : 0 ≤ κ := zero_le_one.trans hD.one_le
  have hFin : ENNReal.ofReal κ*ENNReal.ofReal (Real.sqrt (d:ℝ)*r) ≠ ∞ :=
    ENNReal.mul_ne_top ENNReal.ofReal_ne_top ENNReal.ofReal_ne_top
  have hReal := ENNReal.toReal_mono hFin (h.trans (mul_le_mul_right hb _))
  rw [ENNReal.toReal_mul,ENNReal.toReal_ofReal hκ,ENNReal.toReal_ofReal (by positivity),← mul_assoc] at hReal
  simpa only [Real.rpow_one,Measure.real] using hReal

end
end NeuralGeneralization.Agnostic
