import NeuralGeneralization.AgnosticRawRisk

/-! The finite-support separator in `agnostic-relu-sharp`, including
the clipping and mixture conventions used in the negative result. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory
open scoped BigOperators

noncomputable section

def dot {ι : Type*} [Fintype ι] (f g : ι → ℝ) : ℝ := ∑ i, f i * g i

def sector {ι : Type*} [Fintype ι] (y f : ι → ℝ) : Prop := dot f f ≤ dot y f

theorem sector_norm {ι : Type*} [Fintype ι] {y f : ι → ℝ}
    (hs : sector y f) : dot f f ≤ dot y y := by
  unfold sector at hs
  have hcs : (dot y f)^2 ≤ dot y y * dot f f := by
    simpa [dot, pow_two] using Finset.sum_mul_sq_le_sq_mul_sq Finset.univ y f
  by_contra! h
  have hpos : 0 ≤ dot y y := Finset.sum_nonneg fun i _ => mul_self_nonneg _
  nlinarith [mul_pos (sub_pos.mpr h) (hpos.trans_lt h), sq_nonneg (dot y f - dot f f)]

theorem sector_clip {ι : Type*} [Fintype ι] {y f : ι → ℝ}
    (hy : ∀ i, |y i| ≤ 1) (hs : sector y f) : sector y (fun i => clip 1 (f i)) := by
  have hlo (i : ι) : -1 ≤ y i := (abs_le.mp (hy i)).1
  have hhi (i : ι) : y i ≤ 1 := (abs_le.mp (hy i)).2
  have hpoint (i : ι) : y i * f i - f i*f i ≤
      y i * clip 1 (f i) - clip 1 (f i)*clip 1 (f i) := by
    rcases le_total (f i) 1 with hi | hi
    · rw [clip, min_eq_right hi]
      rcases le_total (-1) (f i) with hj | hj
      · rw [max_eq_right hj]
      · rw [max_eq_left hj]
        nlinarith [mul_nonneg (show 0 ≤ -1-f i by linarith)
          (show 0 ≤ y i + 1 - f i by linarith [hlo i])]
    · rw [clip, min_eq_left hi, max_eq_right (by norm_num : (-1:ℝ) ≤ 1)]
      nlinarith [mul_nonneg (show 0 ≤ f i-1 by linarith)
        (show 0 ≤ f i + 1 - y i by linarith [hhi i])]
  have h := Finset.sum_le_sum (s := Finset.univ) fun i _ => hpoint i
  simp only [Finset.sum_sub_distrib] at h
  unfold sector dot at *
  linarith

theorem sector_mixture {ι Ω : Type*} [Fintype ι] [MeasurableSpace Ω]
    (π : Measure Ω) [IsProbabilityMeasure π] (y : ι → ℝ) (f : Ω → ι → ℝ)
    (hf : ∀ i, Integrable (fun w => f w i) π)
    (hf₂ : ∀ i, Integrable (fun w => f w i ^ 2) π)
    (hs : ∀ᵐ w ∂π, sector y (f w)) :
    sector y (rawMean π f) := by
  unfold sector dot
  calc
    _ ≤ ∑ i, ∫ w, f w i * f w i ∂π := by
      exact Finset.sum_le_sum fun i _ => by
        simpa [rawMean, pow_two] using sq_integral_le_integral_sq π _ (hf i) (hf₂ i)
    _ = ∫ w, ∑ i, f w i * f w i ∂π := by
      exact (integral_finsetSum _ fun i _ => by simpa [pow_two] using hf₂ i).symm
    _ ≤ ∫ w, ∑ i, y i * f w i ∂π := by
      apply integral_mono_ae
      · exact integrable_finsetSum _ fun i _ => by simpa [pow_two] using hf₂ i
      · exact integrable_finsetSum _ fun i _ => (hf i).const_mul _
      · exact hs
    _ = _ := by
      rw [integral_finsetSum _ fun i _ => (hf i).const_mul _]
      simp only [rawMean, integral_const_mul]

theorem sector_empirical_gap {ι : Type*} [Fintype ι] (y g f : ι → ℝ)
    {Δ : ℝ} (hs : sector y f) (hg : dot y g - dot g g ≤ Δ) :
    (∑ i, (f i - g i)^2) ≤ (∑ i, (y i - 2*g i)*(f i - g i)) + Δ := by
  have heq (i : ι) :
      (f i-g i)^2 - (y i-2*g i)*(f i-g i) =
        f i*f i-y i*f i + (y i*g i-g i*g i) := by ring
  unfold sector dot at hs
  unfold dot at hg
  have h := Finset.sum_congr (s₁ := Finset.univ) rfl (fun i _ => heq i)
  simp only [Finset.sum_sub_distrib, Finset.sum_add_distrib] at h
  linarith

/-- A common population separator for arbitrary probability mixtures, with the
paper's optional defect in the empirical target identity. The squared risk is
on the entire finite support, including atoms absent from the sample. -/
theorem mixture_population_separator {X Ω : Type*} [Fintype X] [DecidableEq X] [MeasurableSpace Ω]
    {n : ℕ} (hn : 0 < n) (x : Fin n → X) (y : Fin n → ℝ)
    (p g : X → ℝ) (hp : ∀ a, 0 < p a)
    (π : Measure Ω) [IsProbabilityMeasure π] (f : Ω → X → ℝ)
    (hf : ∀ a, Integrable (fun w => f w a) π)
    {c Δ : ℝ} (hc : Δ < c)
    (hg : dot y (g ∘ x) - dot (g ∘ x) (g ∘ x) ≤ n * Δ)
    (hs : ∀ᵐ w ∂π, sector y (f w ∘ x))
    (he : ∀ᵐ w ∂π, (n : ℝ) * c ≤ ∑ i, (f w (x i) - g (x i))^2) :
    let h := fun a => (∑ i : Fin n, if x i = a then y i - 2*g a else 0) / (n * p a)
    let V := ∑ a, p a * (h a)^2
    0 < V ∧ (c-Δ)^2 / V ≤ ∑ a, p a * (rawMean π f a - g a)^2 := by
  classical
  dsimp only
  let h := fun a => (∑ i : Fin n, if x i = a then y i - 2*g a else 0) / (n * p a)
  let V := ∑ a, p a * (h a)^2
  change 0 < V ∧ _ / V ≤ _
  have hnR : 0 < (n:ℝ) := by exact_mod_cast hn
  have hlin (u : X → ℝ) :
      (n:ℝ) * (∑ a, p a * h a * u a) = ∑ i, (y i-2*g (x i))*u (x i) := by
    rw [Finset.mul_sum]
    calc
      _ = ∑ a, ∑ i : Fin n, if x i = a then (y i-2*g a)*u a else 0 := by
        apply Finset.sum_congr rfl
        intro a _
        dsimp [h]
        have hp₀ := (hp a).ne'
        have hn₀ := hnR.ne'
        conv_rhs =>
          arg 2
          intro i
          rw [show (if x i = a then (y i - 2*g a)*u a else 0) =
            (if x i = a then y i - 2*g a else 0)*u a by split <;> simp]
        rw [← Finset.sum_mul]
        field_simp
      _ = _ := by rw [Finset.sum_comm]; simp
  have hmargin : ∀ᵐ w ∂π, c-Δ ≤ ∑ a, p a*h a*(f w a-g a) := by
    filter_upwards [hs, he] with w hsw hew
    have hgap := sector_empirical_gap y (g ∘ x) (f w ∘ x) hsw hg
    simp only [Function.comp_apply] at hgap
    rw [← hlin (fun a => f w a - g a)] at hgap
    apply le_of_mul_le_mul_left _ hnR
    nlinarith
  have hint (a : X) : Integrable (fun w => p a*h a*(f w a-g a)) π :=
    ((hf a).sub (integrable_const _)).const_mul _
  have hmarginMean : c-Δ ≤ ∑ a, p a*h a*(rawMean π f a-g a) := by
    have hle := integral_mono_ae (integrable_const (c-Δ))
      (integrable_finsetSum Finset.univ fun a _ => hint a) hmargin
    simpa only [integral_const, probReal_univ, one_smul,
      integral_finsetSum _ (fun a _ => hint a), integral_const_mul,
      integral_sub (hf _) (integrable_const _), rawMean] using hle
  have hcs := Finset.sum_mul_sq_le_sq_mul_sq Finset.univ
    (fun a => Real.sqrt (p a)*h a) (fun a => Real.sqrt (p a)*(rawMean π f a-g a))
  simp only [show ∀ a : X, (Real.sqrt (p a)*h a) *
      (Real.sqrt (p a)*(rawMean π f a-g a)) = p a*h a*(rawMean π f a-g a) by
    intro a
    calc
      _ = (Real.sqrt (p a))^2 * h a * (rawMean π f a-g a) := by ring
      _ = _ := by rw [Real.sq_sqrt (hp a).le]] at hcs
  simp only [mul_pow, Real.sq_sqrt (hp _).le] at hcs
  have hcs' : (∑ a, p a*h a*(rawMean π f a-g a))^2 ≤
      V * (∑ a, p a*(rawMean π f a-g a)^2) := hcs
  have hsq : (c-Δ)^2 ≤ V * ∑ a, p a * (rawMean π f a - g a)^2 :=
    (pow_le_pow_left₀ (sub_nonneg.mpr hc.le) hmarginMean 2).trans hcs'
  have hV : 0 < V := by
    by_contra! hV
    have hnneg : 0 ≤ ∑ a, p a*(rawMean π f a-g a)^2 :=
      Finset.sum_nonneg fun a _ => mul_nonneg (hp a).le (sq_nonneg _)
    have hm := mul_nonpos_of_nonpos_of_nonneg hV hnneg
    nlinarith [sq_pos_of_pos (sub_pos.mpr hc)]
  exact ⟨hV, (div_le_iff₀ hV).mpr (by simpa [mul_comm] using hsq)⟩

/-- The sector itself gives the needed integrability at observed atoms.
Any real prediction at an unobserved atom is allowed. -/
theorem mixture_separator_observed_only {X Ω : Type*} [Fintype X] [DecidableEq X]
    [MeasurableSpace Ω] {n : ℕ} (hn : 0 < n) (x : Fin n → X) (y : Fin n → ℝ)
    (p g extension : X → ℝ) (hp : ∀ a, 0 < p a)
    (π : Measure Ω) [IsProbabilityMeasure π] (f : Ω → X → ℝ)
    (hf : ∀ i, AEStronglyMeasurable (fun w => f w (x i)) π)
    {c Δ : ℝ} (hc : Δ < c)
    (hg : dot y (g ∘ x) - dot (g ∘ x) (g ∘ x) ≤ n*Δ)
    (hs : ∀ᵐ w ∂π, sector y (f w ∘ x))
    (he : ∀ᵐ w ∂π, (n : ℝ)*c ≤ ∑ i, (f w (x i)-g (x i))^2) :
    let h := fun a => (∑ i : Fin n, if x i = a then y i - 2*g a else 0) / (n*p a)
    let V := ∑ a, p a*(h a)^2
    0 < V ∧ (c-Δ)^2 / V ≤
      ∑ a, p a*((if a ∈ Finset.univ.image x then rawMean π f a else extension a)-g a)^2 := by
  classical
  let F := fun w a => if a ∈ Finset.univ.image x then f w a else extension a
  have hx (i : Fin n) : x i ∈ Finset.univ.image x :=
    Finset.mem_image.mpr ⟨i, Finset.mem_univ _, rfl⟩
  have hI (a : X) : Integrable (fun w => F w a) π := by
    by_cases ha : a ∈ Finset.univ.image x
    · obtain ⟨i, -, rfl⟩ := Finset.mem_image.mp ha
      simp only [F, if_pos (hx i)]
      apply (integrable_const (Real.sqrt (dot y y))).mono' (hf i)
      filter_upwards [hs] with w hw
      have hyy : 0 ≤ dot y y := Finset.sum_nonneg fun i _ => mul_self_nonneg _
      rw [Real.norm_eq_abs, Real.le_sqrt (abs_nonneg _) hyy]
      rw [sq_abs]
      apply le_trans _ (sector_norm hw)
      unfold dot
      simpa only [Function.comp_apply, pow_two] using
        (Finset.single_le_sum (s := Finset.univ)
          (f := fun j : Fin n => (f w (x j))^2)
          (fun j _ => sq_nonneg _) (Finset.mem_univ i))
    · simpa only [F, if_neg ha] using (integrable_const (μ := π) (extension a))
  have hS : ∀ᵐ w ∂π, sector y (F w ∘ x) := by
    filter_upwards [hs] with w hw
    simpa only [sector, dot, Function.comp_apply, F, if_pos (hx _)] using hw
  have hE : ∀ᵐ w ∂π, (n:ℝ)*c ≤ ∑ i, (F w (x i)-g (x i))^2 := by
    simpa only [F, if_pos (hx _)] using he
  have hmeans (a : X) :
      rawMean π F a = if a ∈ Finset.univ.image x then rawMean π f a else extension a := by
    by_cases ha : a ∈ Finset.univ.image x
    · simp only [rawMean, F, if_pos ha]
    · simp only [rawMean, F, if_neg ha, integral_const, probReal_univ, one_smul]
  simpa only [hmeans] using mixture_population_separator hn x y p g hp π F hI hc hg hS hE

end
end NeuralGeneralization.Agnostic
