module

public import Paulsen.Dec23.Projection

@[expose] public section
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

/-- Second inequality of Claim 3.3. Here q = √(d/H). -/
theorem gradient_limit {α D d H e q : ℝ} (hH : 0 < H) (he : 0 < e) (heu : e ≤ 1)
    (hα : 0 < α) (hq : 0 < q) (hd : q^2 * H = d) (hu : α*q ≤ e/2) :
    α^2 * min (d/2) D ≤ e*H := by
  subst d
  have hu₂ := mul_le_mul hu (show α*q ≤ 1/2 by linarith) (by positivity) (by positivity)
  linarith only [mul_le_mul_of_nonneg_left (min_le_left (q^2*H/2) D) (sq_nonneg α),
    mul_le_mul_of_nonneg_right hu₂ hH.le, mul_pos he hH]

/-- Denominator estimate after the second sampling bound, clearing T⁺ T⁻ H. -/
theorem mass_ratio {A B H G e E q : ℝ} (hA : 0 < A) (hB : 0 < B)
    (hq : 0 < q) (hG : G ≤ e*H) (h2 : H-G/2 ≤ B*(q*H) + A*H/2)
    (ha : H ≤ A*E) (hb : H ≤ 2*B*E) :
    (1-e/2+B+2*A)*H ≤ (6+q)*E*(A*B) := by
  linarith only [hG,h2,mul_le_mul_of_nonneg_left ha (show 0 ≤ (1+q)*B by positivity),
    mul_le_mul_of_nonneg_left hb hA.le]

theorem linear_ratio {H G e E q L α d : ℝ}
    (hH : 0 < H) (hE : 0 < E) (hq : 0 < q) (he : 0 < e) (heu : e ≤ 1)
    (hα : 0 < α) (hd : q^2 * H = d) (h₁ : G ≤ α^2 * (d/2))
    (heq : 1 ≤ q*E) (hl : e*L ≤ (-e + Real.sqrt (G / (2*H))) * E) :
    e*(L+α)/E ≤ -e + Real.sqrt (G/(2*H)) + e*α*q ∧
    -e + Real.sqrt (G/(2*H)) + e*α*q ≤ -e+3/2*α*q := by
  subst d
  have hroot : Real.sqrt (G / (2*H)) ≤ α*q/2 := by
    apply (Real.sqrt_le_iff).mpr
    exact ⟨by positivity, (div_le_iff₀ (by positivity)).mpr (by linarith only [h₁])⟩
  constructor
  · apply (div_le_iff₀ hE).mpr
    linarith only [hl,mul_le_mul_of_nonneg_left heq (mul_pos he hα).le]
  · linarith only [hroot,mul_le_mul_of_nonneg_right heu (mul_pos hα hq).le]

theorem overlap_ratio {A B H G e E q O α D d : ℝ}
    (hA : 0 < A) (hB : 0 < B) (hH : 0 < H) (hE : 0 < E) (hq : 0 < q)
    (hG : 0 ≤ G) (hg : G ≤ e*H) (h2 : H-G/2 ≤ B*(q*H) + A*H/2)
    (ha : H ≤ A*E) (hb : H ≤ 2*B*E)
    (h₁ : G ≤ α^2 * (d/2)) (h₂ : G ≤ α^2 * D)
    (ho : e*O ≤ G/4*(1-e/2+B+2*A)) :
    e*(O/(A*B))/E ≤ G/(4*H)*(6+q) ∧
    G/(4*H)*(6+q) ≤ 3*α^2*d/(4*H) + α^2/(4*H)*D*q := by
  constructor
  · have hr := mass_ratio hA hB hq hg h2 ha hb
    field_simp
    linarith only [mul_le_mul_of_nonneg_left hr hG,mul_le_mul_of_nonneg_left ho hH.le]
  · field_simp
    linarith only [h₁,mul_le_mul_of_nonneg_right h₂ hq.le]

theorem contradiction_scalar {A B H G e E q L O α D d : ℝ}
    (hA : 0 < A) (hB : 0 < B) (hH : 0 < H) (hE : 0 < E) (hq : 0 < q)
    (he : 0 < e) (heu : e ≤ 1) (hα : 0 < α) (hG : 0 ≤ G)
    (h2 : H-G/2 ≤ B*(q*H) + A*H/2) (heq : 1 ≤ q*E)
    (ha : H ≤ A*E) (hb : H ≤ 2*B*E)
    (hd : q^2 * H = d) (hu : α*q ≤ e/2)
    (hg : G ≤ α^2 * min (d/2) D)
    (hl : e*L ≤ (-e + Real.sqrt (G / (2*H))) * E)
    (ho : e*O ≤ G/4*(1-e/2+B+2*A))
    (hobj : 2*α*q + α^2/(4*H)*D*q ≤ e) : L + O/(A*B) + α < 0 := by
  have hc := hg.trans (gradient_limit hH he heu hα hq hd hu)
  rw [mul_min_of_nonneg _ _ (sq_nonneg _),le_min_iff] at hg
  obtain ⟨hl₁,hl₂⟩ := linear_ratio hH hE hq he heu hα hd hg.1 heq hl
  obtain ⟨ho₁,ho₂⟩ := overlap_ratio hA hB hH hE hq hG hc h2 ha hb hg.1 hg.2 ho
  have hlin := (div_le_iff₀ hE).mp (hl₁.trans hl₂)
  have hOv := (div_le_iff₀ hE).mp (ho₁.trans ho₂)
  rw [← hd,show 3*α^2*(q^2*H)/(4*H) = 3/4*(α*q)^2 by field_simp] at hOv
  have hut : α*q ≤ 1/2 := by linarith only [hu,heu]
  have hstrict : 3/2*α*q + 3/4*(α*q)^2 < 2*α*q := by
    linarith only [mul_le_mul_of_nonneg_right hut (mul_pos hα hq).le, mul_pos hα hq]
  apply lt_of_mul_lt_mul_left _ he.le
  linarith only [hlin,hOv,
    mul_lt_mul_of_pos_right hstrict hE, mul_le_mul_of_nonneg_right hobj hE.le]

end
end Paulsen.Dec23
