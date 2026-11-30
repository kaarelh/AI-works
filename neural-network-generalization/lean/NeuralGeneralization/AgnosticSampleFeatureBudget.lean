import NeuralGeneralization.AgnosticSampleLinkCapacity

/-! Realize the normalized hidden rows in the sample link hull. -/
namespace NeuralGeneralization.Agnostic
open BatchTwoContinuous Set
open scoped NNReal

noncomputable section

def SampleFeatureBudget {n : ℕ} (A : Set (Fin n → ℝ)) (f : Fin n → ℝ) (b : ℝ) : Prop :=
  ∃ v ∈ A, f = b • v

theorem sample_feature_budget_sum {I : Type*} [Fintype I] {n : ℕ}
    {A : Set (Fin n → ℝ)} (hA : AbsConvex ℝ A) (hZ : 0 ∈ A)
    (c : I → ℝ) (f : I → Fin n → ℝ) (b : I → ℝ)
    (hb : ∀ i, 0 ≤ b i) (hf : ∀ i, SampleFeatureBudget A (f i) (b i)) :
    SampleFeatureBudget A (fun j => ∑ i,c i*f i j) (∑ i,|c i| *b i) := by
  classical
  choose v hv he using hf
  let p := ∑ i,|c i| *b i
  have hp : 0 ≤ p := Finset.sum_nonneg fun i _ => mul_nonneg (abs_nonneg _) (hb i)
  by_cases hz : p = 0
  · have h0 (i : I) : c i*b i = 0 := by
      have h := Finset.single_le_sum (f := fun i => |c i| *b i)
        (fun j _ => mul_nonneg (abs_nonneg _) (hb j)) (Finset.mem_univ i)
      change |c i| *b i ≤ p at h
      rw [hz,← abs_of_nonneg (hb i),← abs_mul] at h
      exact abs_nonpos_iff.mp h
    refine ⟨0,hZ,?_⟩
    ext j
    simp only [Pi.smul_apply,Pi.zero_apply,smul_eq_mul,mul_zero]
    apply Finset.sum_eq_zero
    intro i _
    rw [he i,Pi.smul_apply,smul_eq_mul,← mul_assoc,h0,zero_mul]
  · let a (i : I) := c i*b i/p
    refine ⟨∑ i,a i • v i,absConvex_sum_smul_mem hA hZ a v hv ?_,?_⟩
    · have h (i : I) : |a i| = |c i| *b i/p := by
        unfold a
        rw [abs_div,abs_mul,abs_of_nonneg (hb i),abs_of_nonneg hp]
      simp_rw [h,← Finset.sum_div]
      exact div_self_le_one p
    · ext j
      simp only [Pi.smul_apply,smul_eq_mul,Finset.sum_apply,Finset.mul_sum]
      apply Finset.sum_congr rfl
      intro i _
      rw [he i,Pi.smul_apply,smul_eq_mul]
      change c i*(b i*v i j) = p*((c i*b i/p)*v i j)
      field_simp

theorem sample_feature_budget_enlarge {n : ℕ} {A : Set (Fin n → ℝ)}
    (hA : AbsConvex ℝ A) {f : Fin n → ℝ} {a b : ℝ} (ha : 0 ≤ a)
    (hab : a ≤ b) (hb : 0 < b) (hf : SampleFeatureBudget A f a) :
    SampleFeatureBudget A f b := by
  obtain ⟨v,hv,hvE⟩ := hf
  have h : ‖a/b‖ ≤ 1 := by
    rw [Real.norm_of_nonneg (div_nonneg ha hb.le),div_le_one hb]
    exact hab
  exact ⟨(a/b) • v,hA.1.smul_mem h hv,by rw [hvE,smul_smul,mul_div_cancel₀ _ hb.ne']⟩

private def normalizedScalarProfile (φ : ℝ → ℝ) {A : ℝ≥0} (hA : 0 < (A:ℝ))
    (hφ : LipschitzWith A φ) {p : ℝ} (hp : 0 < p) : UnitLipschitzLink := by
  refine ⟨fun t => (φ (p*t)-φ 0)/((A:ℝ)*p),⟨?_,by simp⟩⟩
  apply LipschitzWith.of_dist_le_mul
  intro u v
  rw [NNReal.coe_one,one_mul,Real.dist_eq,Real.dist_eq,← sub_div]
  have he : (φ (p*u)-φ 0)-(φ (p*v)-φ 0) = φ (p*u)-φ (p*v) := by ring
  rw [he,abs_div,abs_of_pos (mul_pos hA hp),div_le_iff₀ (mul_pos hA hp)]
  have hh := hφ.dist_le_mul (p*u) (p*v)
  rw [Real.dist_eq,Real.dist_eq,← mul_sub,abs_mul,abs_of_pos hp] at hh
  exact hh.trans_eq (by ring)

theorem sample_feature_budget_link {d n : ℕ} (x : Fin n → RealInput d) (h : ℕ)
    {φ : ℝ → ℝ} {A : ℝ≥0} (hA : 0 < (A:ℝ)) (hφ : LipschitzWith A φ)
    (f : Fin n → ℝ) {p : ℝ} (hp : 0 ≤ p)
    (hf : SampleFeatureBudget (sampleLinkHull x h) f p) :
    SampleFeatureBudget (sampleLinkHull x (h+1)) (fun i => φ (f i)) (|φ 0|+(A:ℝ)*p) := by
  obtain ⟨v,hv,hEq⟩ := hf
  let C := sampleLinkHull x (h+1)
  let ψ : UnitLipschitzLink := if hpos : 0 < p then normalizedScalarProfile φ hA hφ hpos
    else zeroUnitLipschitzLink
  let u (i : Fin n) := ψ.val (v i)
  have hu : u ∈ C := by
    apply subset_absConvexHull
    apply mem_insert_of_mem
    exact ⟨(ψ,⟨v,hv⟩),rfl⟩
  have hOne : (fun _ => 1) ∈ C := sampleLinkHull_one x (h+1)
  have hA₀ : 0 ≤ (A:ℝ)*p := mul_nonneg hA.le hp
  have he (i : Fin n) : φ (f i) = φ 0+(A:ℝ)*p*u i := by
    rw [hEq,Pi.smul_apply,smul_eq_mul]
    by_cases hpos : 0 < p
    · unfold u ψ
      rw [dif_pos hpos]
      change φ (p*v i) = φ 0+(A:ℝ)*p*((φ (p*v i)-φ 0)/((A:ℝ)*p))
      field_simp
      ring
    · have hP : p = 0 := le_antisymm (le_of_not_gt hpos) hp
      simp [hP]
  let c : Bool → ℝ := fun j => if j then φ 0 else (A:ℝ)*p
  let a : Bool → (Fin n → ℝ) := fun j => if j then (fun _ => 1) else u
  have hMem (j : Bool) : SampleFeatureBudget C (a j) 1 := by
    cases j <;> simp [a,SampleFeatureBudget,hu,hOne]
  have hSum := sample_feature_budget_sum (sampleLinkHull_absConvex x (h+1)) (sampleLinkHull_zero x (h+1))
    c a (fun _ => 1) (fun _ => zero_le_one) hMem
  have hS : (fun i => ∑ j,c j*a j i) = fun i => φ (f i) := by
    ext i
    rw [he]
    simp [c,a]
  rw [hS] at hSum
  simpa [c,Fintype.sum_bool,abs_of_nonneg hA₀,add_comm] using hSum

end
end NeuralGeneralization.Agnostic
