import NeuralGeneralization.AgnosticFiniteBoundedDifferences
import NeuralGeneralization.FiniteProcessMax
import NeuralGeneralization.BatchTwoOnlineIIDMeasure

/-! Expected maxima of nonlinear functions of the signs,
using a uniform coordinate difference bound. -/
namespace NeuralGeneralization.Agnostic
open BatchTwoOnline CompressionSampling MeasureTheory ProbabilityTheory SquaredSampling
open scoped ENNReal NNReal

noncomputable section

theorem finite_sign_bounded_difference_max {I : Type*} [Fintype I] [Nonempty I] {n : ℕ}
    (F : I → (Fin n → Bool) → ℝ) {c m t : ℝ} (hc : 0 ≤ c) (ht : 0 < t)
    (hF₀ : ∀ i x, 0 ≤ F i x)
    (hMean : ∀ i, finiteMean (F i) ≤ m)
    (hDiff : ∀ (i : I) (j : Fin n) x y, (∀ k, k ≠ j → x k = y k) → |F i x-F i y| ≤ c) :
    finiteMean (fun x => envelope (fun i => F i x)) ≤
      m+(Real.log (Fintype.card I)+t^2*((n:ℝ)*c^2/4)/2)/t := by
  let μ := uniformLaw (Fin n → Bool)
  have hμ : iidSamples (uniformLaw Bool) n = μ := by
    unfold iidSamples μ
    apply Measure.ext_of_singleton
    intro ε
    rw [Measure.pi_singleton]
    simp only [uniformLaw_singleton,Finset.prod_const,Finset.card_univ,Fintype.card_fun,
      Nat.cast_pow,ENNReal.inv_pow]
  have hExp (i : I) :
      finiteMean (fun x => Real.exp (t*F i x)) ≤ Real.exp (t*m+t^2*((n:ℝ)*c^2/4)/2) := by
    have hSub := iid_finite_bounded_differences (n := n) (uniformLaw Bool) (F i) hc (hDiff i)
    rw [hμ] at hSub
    have h := hSub.mgf_le t
    unfold mgf at h
    change (∫ ε,Real.exp (t*(F i ε-(∫ x,F i x ∂μ))) ∂μ) ≤ _ at h
    simp only [μ,uniformLaw_integral,Real.coe_toNNReal _ (by positivity : 0 ≤ (n:ℝ)*c^2/4)] at h
    let M := finiteMean (F i)
    have he (x : Fin n → Bool) : Real.exp (t*F i x) = Real.exp (t*M)*Real.exp (t*(F i x-M)) := by
      rw [← Real.exp_add]
      congr 1
      ring
    simp_rw [he]
    rw [finiteMean_mul]
    have hh := mul_le_mul_of_nonneg_left h (Real.exp_pos (t*M)).le
    apply hh.trans
    rw [← Real.exp_add]
    exact Real.exp_le_exp.mpr (by linarith only [mul_le_mul_of_nonneg_left (hMean i) ht.le])
  have hE (x : Fin n → Bool) : Real.exp (t*envelope (fun i => F i x)) ≤
      ∑ i,Real.exp (t*F i x) := by
    obtain ⟨i,hi⟩ := Finite.exists_max (fun i => F i x)
    rw [envelope_eq_of_max (fun i => F i x) i
      (fun j => by simpa only [abs_of_nonneg (hF₀ j x),abs_of_nonneg (hF₀ i x)] using hi j),
      abs_of_nonneg (hF₀ i x)]
    exact Finset.single_le_sum (fun j _ => (Real.exp_pos (t*F j x)).le) (Finset.mem_univ i)
  have hJ := exp_finiteMean_le (fun x => t*envelope (fun i => F i x))
  rw [finiteMean_mul] at hJ
  have hE' := finiteMean_mono hE
  rw [finiteMean_sum] at hE'
  have hh := hJ.trans (hE'.trans (Finset.sum_le_sum (fun i _ => hExp i)))
  have hCard : 0 < (Fintype.card I:ℝ) := Nat.cast_pos.mpr Fintype.card_pos
  rw [Finset.sum_const,Finset.card_univ,nsmul_eq_mul] at hh
  have he : (Fintype.card I:ℝ)*Real.exp (t*m+t^2*((n:ℝ)*c^2/4)/2) =
      Real.exp (Real.log (Fintype.card I)+(t*m+t^2*((n:ℝ)*c^2/4)/2)) := by
    rw [Real.exp_add (Real.log (Fintype.card I)),Real.exp_log hCard]
  rw [he,Real.exp_le_exp] at hh
  have hB := (le_div_iff₀' ht).2 (show t*(finiteMean (fun x => envelope (fun i => F i x))-m) ≤
    Real.log (Fintype.card I)+t^2*((n:ℝ)*c^2/4)/2 by linarith only [hh])
  linarith only [hB]

end
end NeuralGeneralization.Agnostic
