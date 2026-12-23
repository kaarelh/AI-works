module

public import Paulsen.Dec23.Projection

@[expose] public section
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

/-- Denominator estimate in §3.2, clearing T⁺ T⁻ H. Here q = √(d/H), E = E(wⱼ-wₖ). -/
theorem mass_ratio {A B H G e E q : ℝ} (hA : 0 < A) (hB : 0 < B) (_hH : 0 < H)
    (hq : 0 < q) (hG : G ≤ e*H) (hdiff : A-B = H/2)
    (hs : A+B ≤ q*H) (h2 : H-G/2 ≤ A^2+B^2)
    (ha : H ≤ A*E) (hb : H ≤ 2*B*E) :
    (1-e/2+B+2*A)*H ≤ (6+q)*E*(A*B) := by
  have h : (1-e/2)*H ≤ B*(q*H) + H/2*A := by
    linarith only [hG,h2,mul_le_mul_of_nonneg_left hs hB.le,congrArg (· * A) hdiff]
  linarith only [h, mul_le_mul_of_nonneg_left ha (show 0 ≤ (1+q)*B by positivity),
    mul_le_mul_of_nonneg_left hb hA.le]

theorem contradiction_scalar {A B H G e E q L O α D d : ℝ}
    (hA : 0 < A) (hB : 0 < B) (hH : 0 < H) (hE : 0 < E) (hq : 0 < q)
    (he : 0 < e) (heu : e ≤ 1) (hα : 0 < α) (hG : 0 ≤ G)
    (hdiff : A-B = H/2) (hs : A+B ≤ q*H) (h2 : H-G/2 ≤ A^2+B^2)
    (ha : H ≤ A*E) (hb : H ≤ 2*B*E)
    (hd : q^2 * H = d) (hu : α*q ≤ e/2)
    (h₁ : G ≤ α^2 * (d/2)) (h₂ : G ≤ α^2 * D)
    (hl : e*L ≤ (-e + Real.sqrt (G / (2*H))) * E)
    (ho : e*O ≤ G/4*(1-e/2+B+2*A))
    (hobj : 2*α*q + α^2/(4*H)*D*q ≤ e) : L + O/(A*B) + α < 0 := by
  subst d
  have hut : α*q ≤ 1/2 := by linarith
  have hg : G ≤ e*H := by
    have hu₂ := mul_le_mul hu hut (by positivity) (by positivity)
    linarith only [h₁,mul_le_mul_of_nonneg_right hu₂ hH.le, mul_pos he hH]
  have hroot : Real.sqrt (G / (2*H)) ≤ α*q/2 := by
    apply (Real.sqrt_le_iff).mpr
    exact ⟨by positivity, (div_le_iff₀ (by positivity)).mpr (by linarith only [h₁])⟩
  have heq : 1 ≤ q*E := by
    apply le_of_mul_le_mul_left _ hH
    linarith only [ha, mul_le_mul_of_nonneg_right hs hE.le, mul_pos hB hE]
  have hlin : e*(L+α) ≤ (-e+3/2*α*q)*E := by
    linarith only [hl, mul_le_mul_of_nonneg_right hroot hE.le,
      mul_le_mul_of_nonneg_left (heu.trans heq) hα.le]
  have hr := mass_ratio hA hB hH hq hg hdiff hs h2 ha hb
  have hOv : e*(O / (A*B)) ≤ (3/4*(α*q)^2 + α^2/(4*H)*D*q)*E := by
    apply le_of_mul_le_mul_left _ (show 0 < H*(A*B) by positivity)
    have h₃ := mul_le_mul_of_nonneg_left hr hG
    have h₄ := mul_le_mul_of_nonneg_right h₁ (show 0 ≤ E*A*B by positivity)
    have h₅ := mul_le_mul_of_nonneg_right h₂ (show 0 ≤ q*E*A*B by positivity)
    have ht : H*(A*B)*(e*(O/(A*B))) = H*(e*O) := by field_simp
    have ht' : H*(A*B)*((3/4*(α*q)^2 + α^2/(4*H)*D*q)*E) =
        (A*B)*((H*(3/4*(α*q)^2) + α^2/4*D*q)*E) := by field_simp
    rw [ht,ht']
    linarith only [h₃,h₄,h₅,mul_le_mul_of_nonneg_left ho hH.le]
  have hstrict : 3/2*α*q + 3/4*(α*q)^2 < 2*α*q := by
    linarith only [mul_le_mul_of_nonneg_right hut (mul_pos hα hq).le, mul_pos hα hq]
  apply lt_of_mul_lt_mul_left _ he.le
  linarith only [hlin,hOv,
    mul_lt_mul_of_pos_right hstrict hE, mul_le_mul_of_nonneg_right hobj hE.le]

end
end Paulsen.Dec23
