import NeuralGeneralization.AgnosticScalarLinkCover
import NeuralGeneralization.AgnosticFiniteSignProcessMax
import NeuralGeneralization.AgnosticReluCapacity
import NeuralGeneralization.SquaredResponseScaling

/-! Chaining only the scalar link, while retaining the original class
inside each Rademacher supremum. -/
namespace NeuralGeneralization.Agnostic
open BatchTwoActivation SquaredSampling

noncomputable section

def signedScalarTotal {n : ℕ} (f : Fin n → ℝ) (ε : Fin n → Bool) : ℝ :=
  ∑ i,cubeCoordinateSign (ε i)*f i

def scalarLinkSignSup {U : Type*} {n : ℕ} (x : U → Fin n → ℝ)
    (ψ : ℝ → ℝ) (ε : Fin n → Bool) : ℝ :=
  envelope (fun u => signedScalarTotal (fun i => ψ (x u i)) ε)

private theorem scalar_link_sign_sup_diff {U : Type*} [Nonempty U] {n : ℕ}
    (x : U → Fin n → ℝ) (ψ : ℝ → ℝ) {B : ℝ} (hB : ∀ u i, |ψ (x u i)| ≤ B)
    (j : Fin n) (ε η : Fin n → Bool) (hEq : ∀ i, i ≠ j → ε i = η i) :
    |scalarLinkSignSup x ψ ε-scalarLinkSignSup x ψ η| ≤ 2*B := by
  have hPt (u : U) :
      |signedScalarTotal (fun i => ψ (x u i)) ε-signedScalarTotal (fun i => ψ (x u i)) η| ≤ 2*B := by
    unfold signedScalarTotal
    rw [← Finset.sum_sub_distrib]
    simp_rw [← sub_mul]
    rw [Finset.sum_eq_single_of_mem j (Finset.mem_univ _) (fun i _ hij => by rw [hEq i hij,sub_self,zero_mul])]
    rw [abs_mul]
    have hS := abs_sub (cubeCoordinateSign (ε j)) (cubeCoordinateSign (η j))
    have hsign (b : Bool) : |cubeCoordinateSign b| = 1 := by cases b <;> norm_num [cubeCoordinateSign]
    simp only [hsign] at hS
    exact (mul_le_mul hS (hB u j) (abs_nonneg _) (by norm_num)).trans_eq (by ring)
  have hLe (u : U) (ε : Fin n → Bool) :
      |signedScalarTotal (fun i => ψ (x u i)) ε| ≤ scalarLinkSignSup x ψ ε :=
    le_envelope _ (fun u => signed_sum_abs_le _ (hB u) ε) u
  have h1 : scalarLinkSignSup x ψ ε ≤ scalarLinkSignSup x ψ η+2*B := by
    apply envelope_le
    intro u
    exact (le_trans (by
      convert abs_add_le (signedScalarTotal (fun i => ψ (x u i)) η)
        (signedScalarTotal (fun i => ψ (x u i)) ε-signedScalarTotal (fun i => ψ (x u i)) η) using 1
      ring)
      (add_le_add (hLe u η) (hPt u)))
  have h2 : scalarLinkSignSup x ψ η ≤ scalarLinkSignSup x ψ ε+2*B := by
    apply envelope_le
    intro u
    have hh := hPt u
    rw [abs_sub_comm] at hh
    exact (le_trans (by
      convert abs_add_le (signedScalarTotal (fun i => ψ (x u i)) ε)
        (signedScalarTotal (fun i => ψ (x u i)) η-signedScalarTotal (fun i => ψ (x u i)) ε) using 1
      ring)
      (add_le_add (hLe u ε) hh))
  exact abs_le.mpr ⟨by linarith only [h2],by linarith only [h1]⟩

theorem scalar_link_sign_family_bound {U I : Type*} [Nonempty U] [Fintype I] [Nonempty I]
    {n : ℕ} (hn : 0 < n) (x : U → Fin n → ℝ) (hx : ∀ u j, |x u j| ≤ 1)
    (ψ : I → ℝ → ℝ) (h0 : ∀ i, ψ i 0 = 0)
    (hLip : ∀ i v w, |ψ i v-ψ i w| ≤ 2*|v-w|)
    {m : ℝ} (hm : 0 < m) (hCard : Real.log (Fintype.card I) ≤ 24*m^2)
    (hEnv : ∀ i u j, |ψ i (x u j)| ≤ 9/m) :
    finiteMean (fun ε => envelope (fun i => scalarLinkSignSup x (ψ i) ε)) ≤
      4*finiteMean (scalarLinkSignSup x id)+65*Real.sqrt n := by
  let D := Real.sqrt (n:ℝ)
  let B := 9/m
  let t := m^2/D
  have hD : 0 < D := Real.sqrt_pos.mpr (Nat.cast_pos.mpr hn)
  have hD2 : D^2 = (n:ℝ) := Real.sq_sqrt (Nat.cast_nonneg n)
  have hb : 0 ≤ B := by unfold B; positivity
  have ht : 0 < t := by unfold t; positivity
  have hMean (i : I) : finiteMean (scalarLinkSignSup x (ψ i)) ≤ 4*finiteMean (scalarLinkSignSup x id) := by
    let ϕ := fun w => ψ i w/2
    have hϕ : ∀ v w, |ϕ v-ϕ w| ≤ |v-w| := by
      intro v w
      dsimp [ϕ]
      rw [← sub_div,abs_div,abs_of_pos (by norm_num : 0 < (2:ℝ)),div_le_iff₀ (by norm_num : 0 < (2:ℝ))]
      linarith only [hLip i v w]
    have h := absolute_rademacher_contraction n ϕ (by simp [ϕ,h0]) hϕ x hx
    have he (ε : Fin n → Bool) : scalarLinkSignSup x (ψ i) ε = 2*scalarLinkSignSup x ϕ ε := by
      let f (u : U) := signedScalarTotal (fun j => ϕ (x u j)) ε
      let g (u : U) := signedScalarTotal (fun j => ψ i (x u j)) ε
      have hg (u : U) : g u = 2*f u := by
        unfold f g signedScalarTotal ϕ
        rw [Finset.mul_sum]
        apply Finset.sum_congr rfl
        intro j _
        ring
      have hBound (u : U) : |g u| ≤ (n:ℝ)*(9/m) := signed_sum_abs_le _ (hEnv i u) ε
      have hf (u : U) : |f u| ≤ (n:ℝ)*(9/m)/2 := by
        have hh := hBound u
        rw [hg,abs_mul,abs_of_nonneg (by norm_num : 0 ≤ (2:ℝ))] at hh
        linarith only [hh]
      change envelope g = 2*envelope f
      apply le_antisymm
      · apply envelope_le
        intro u
        rw [hg,abs_mul,abs_of_nonneg (by norm_num : 0 ≤ (2:ℝ))]
        exact mul_le_mul_of_nonneg_left (le_envelope f hf u) (by norm_num)
      · have h : envelope f ≤ envelope g/2 := by
          apply envelope_le
          intro u
          have hh := le_envelope g hBound u
          rw [hg,abs_mul,abs_of_nonneg (by norm_num : 0 ≤ (2:ℝ))] at hh
          linarith only [hh]
        linarith only [h]
    rw [show scalarLinkSignSup x (ψ i) = fun ε => 2*scalarLinkSignSup x ϕ ε from funext he]
    rw [finiteMean_mul]
    change finiteMean (scalarLinkSignSup x ϕ) ≤ 2*finiteMean (scalarLinkSignSup x id) at h
    linarith only [h]
  have h := finite_sign_bounded_difference_max (fun i => scalarLinkSignSup x (ψ i))
    (show 0 ≤ 2*B by positivity) ht
    (fun i ε => envelope_nonneg _ fun u => signed_sum_abs_le _ (hEnv i u) ε)
    hMean (fun i j ε η h => scalar_link_sign_sup_diff x (ψ i) (hEnv i) j ε η h)
  refine h.trans ?_
  apply add_le_add_right
  apply (div_le_iff₀ ht).2
  have hErr : t^2*((n:ℝ)*(2*B)^2/4)/2 = (81/2)*m^2 := by
    rw [← hD2]
    unfold t B
    field_simp
    ring
  have hR : 65*D*t = 65*m^2 := by unfold t; field_simp
  rw [hErr,hR]
  linarith only [hCard,sq_nonneg m]

end
end NeuralGeneralization.Agnostic
