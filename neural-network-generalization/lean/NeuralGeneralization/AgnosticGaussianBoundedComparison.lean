import NeuralGeneralization.AgnosticGaussianBoundedClone
import NeuralGeneralization.AgnosticGaussianBoundedPerturbation
import NeuralGeneralization.AgnosticGaussianJointEnergyTail
import NeuralGeneralization.AgnosticReluEmpiricalComparison

/-! The all-width Gaussian cloned comparison pays the manuscript's
quadratic teacher resource and retains a posterior energy penalty. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory BatchTwoContinuous ConcreteModel Set
open scoped BigOperators NNReal ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 5300000

def gaussianBoundedCloneBase {d k : ℕ} (n : ℕ) (w : Weights d k 0) (L : ℝ) : ℝ :=
  Real.exp 1*((n:ℝ)+1)*(shallowReadoutVariation w+1)*(Real.sqrt L+1)

def gaussianBoundedCloneResource {d k : ℕ} (n : ℕ) (w : Weights d k 0) (L : ℝ) : ℝ :=
  1+gaussianBoundedCloneEnergy w+((d:ℝ)+2)*Real.log (gaussianBoundedCloneBase n w L)

def gaussianBoundedCloneConstant (A : ℝ≥0) (K : ℝ) : ℝ :=
  70+2*Real.log (2*(A:ℝ)+K+1)

theorem gaussian_bounded_prior_energy_integrable {d N : ℕ} (hd : 0 < d) (hN : 0 < N)
    {σ : ℝ} (hσ : 0 < σ) :
    Integrable (weightedSquaredNorm (d := d) (N := N) (r := 0)) (smallPrior d N 0 σ) := by
  obtain ⟨hE,_⟩ := smallPrior_quarter_log_mgf (r := 0) hd hN hσ
  apply (hE.const_mul (4*σ^2)).mono' continuous_weightedEnergy.measurable.aestronglyMeasurable
  exact ae_of_all _ fun w => by
    rw [Real.norm_of_nonneg (weightedSquaredNorm_nonneg _)]
    have h := mul_le_mul_of_nonneg_left (Real.add_one_le_exp (weightedSquaredNorm w/(4*σ^2)))
      (show 0 ≤ 4*σ^2 by positivity)
    have he : 4*σ^2*(weightedSquaredNorm w/(4*σ^2)+1) = weightedSquaredNorm w+4*σ^2 := by field_simp
    rw [he] at h
    linarith only [h,sq_nonneg σ]

theorem gaussian_bounded_empirical_integrable {d n N : ℕ}
    {φ : ℝ → ℝ} (hφ : Continuous φ) {K : ℝ} (hK : 0 ≤ K) (hB : ∀ s, |φ s| ≤ K)
    (S : Fin n → RealInput d × ℝ) (π : Measure (Weights d N 0)) [IsProbabilityMeasure π]
    (hQ : Integrable weightedSquaredNorm π) :
    Integrable (fun w => empiricalRisk S (output φ w)) π := by
  unfold empiricalRisk
  apply Integrable.div_const
  apply integrable_finsetSum
  intro i _
  have hD := (hQ.const_mul (2*K^2)).add (integrable_const (2*(S i).2^2))
  apply hD.mono' (((continuous_output_weights hφ (S i).1).measurable.sub_const _).pow_const 2).aestronglyMeasurable
  exact ae_of_all _ fun w => by
    rw [Real.norm_of_nonneg (sq_nonneg _)]
    change (output φ w (S i).1-(S i).2)^2 ≤ 2*K^2*weightedSquaredNorm w+2*(S i).2^2
    have h := shallow_bounded_output_sq_le_energy hK hB w (S i).1
    nlinarith only [h,sq_nonneg (output φ w (S i).1+(S i).2)]

theorem gaussian_bounded_cloned_comparison {d N k n : ℕ} (hd : 0 < d) (hn : 0 < n)
    (hk : 0 < k) (hkN : k ≤ N)
    {φ : ℝ → ℝ} {A : ℝ≥0} (hφ : LipschitzWith A φ) {K : ℝ} (hK : 0 ≤ K)
    (hB : ∀ s, |φ s| ≤ K) (w : Weights d k 0)
    {σ l L : ℝ} (hσ : 0 < σ) (hScale : (N:ℝ)*σ^2 ≤ 1) (hl : 0 < l) (hL : 1 ≤ L)
    (S : Fin n → RealInput d × ℝ) (hx : ∀ i j, |(S i).1 j| ≤ 1)
    (hfit : empiricalRisk S (output φ w) ≤ L) :
    let f := output (N := N) (r := 0) (d := d) φ
    let F (v : Weights d N 0) := empiricalRisk S (f v)
    let π := gibbs (smallPrior d N 0 σ) F (2*l*σ^2)
    (∫ v,F v ∂π)-empiricalRisk S (output φ w)+(l/2)*(∫ v,weightedSquaredNorm v ∂π) ≤
      l*gaussianBoundedCloneConstant A K*gaussianBoundedCloneResource n w L+3/((n:ℝ)+1)^30 := by
  intro f F π
  have hN : 0 < N := hk.trans_le hkN
  obtain ⟨v,hOut,hVar,hEnergy⟩ := gaussian_bounded_clone_parameters hk hkN φ w
  let V := shallowReadoutVariation w
  let C := 2*(A:ℝ)+K+1
  let U := gaussianBoundedCloneBase n w L
  let h := (1/(C*U^34)).toNNReal
  let P : Fin 1 → Finset (Fin N) := fun _ => Finset.univ
  let ρ := selectiveNetworkComparison v σ h P
  let μ := smallPrior d N 0 σ
  have hV : 0 ≤ V := shallow_readout_variation_nonneg w
  have hN' : 1 ≤ (n:ℝ)+1 := by linarith only [Nat.cast_nonneg (α := ℝ) n]
  have hS : 1 ≤ Real.sqrt L+1 := by linarith only [Real.sqrt_nonneg L]
  have hE₁ : 1 ≤ Real.exp 1 := Real.one_le_exp zero_le_one
  have hV₁ : 1 ≤ V+1 := by linarith only [hV]
  have hU₀ : Real.exp 1 ≤ U := by
    unfold U gaussianBoundedCloneBase
    exact (((le_mul_of_one_le_right (by positivity) hN').trans
      (le_mul_of_one_le_right (by positivity) hV₁)).trans
        (le_mul_of_one_le_right (by positivity) hS))
  have hU₁ : 1 ≤ U := hE₁.trans hU₀
  have hUp : 0 < U := (Real.exp_pos _).trans_le hU₀
  have hLog : 1 ≤ Real.log U := by
    simpa only [Real.log_exp] using Real.log_le_log (Real.exp_pos _) hU₀
  have hUN : (n:ℝ)+1 ≤ U := by
    have h := le_mul_of_one_le_left (by positivity : 0 ≤ (n:ℝ)+1) hE₁
    exact h.trans ((le_mul_of_one_le_right (by positivity) hV₁).trans
      (le_mul_of_one_le_right (by positivity) hS))
  have hUV : V+1 ≤ U := by
    have h := one_le_mul_of_one_le_of_one_le hE₁ hN'
    exact (le_mul_of_one_le_left (show 0 ≤ V+1 by positivity) h).trans
      (le_mul_of_one_le_right (by positivity) hS)
  have hUL : Real.sqrt L+1 ≤ U := by
    have h := one_le_mul_of_one_le_of_one_le (one_le_mul_of_one_le_of_one_le hE₁ hN') hV₁
    exact le_mul_of_one_le_left (show 0 ≤ Real.sqrt L+1 by positivity) h
  have hC : 1 ≤ C := by unfold C; linarith only [NNReal.coe_nonneg A,hK]
  have hCP : 0 < C := zero_lt_one.trans_le hC
  have hh : (h:ℝ) = 1/(C*U^34) := Real.coe_toNNReal _ (by positivity)
  have hh₀ : 0 < (h:ℝ) := by rw [hh]; positivity
  have hh₁ : (h:ℝ) ≤ 1 := by
    rw [hh]
    exact (div_le_one (by positivity)).2 (one_le_mul_of_one_le_of_one_le hC (one_le_pow₀ hU₁))
  have hLogh : Real.log ((h:ℝ)⁻¹) ≤ (34+Real.log C)*Real.log U := by
    rw [hh,one_div,inv_inv,Real.log_mul hCP.ne' (pow_ne_zero _ hUp.ne'),Real.log_pow]
    have h := le_mul_of_one_le_right (Real.log_nonneg hC) hLog
    norm_num only [Nat.cast_ofNat]
    nlinarith only [h]
  obtain ⟨hFin,hCost⟩ := selectiveNetworkComparison_kl hd hN v hσ hScale hh₀ hh₁ P
  norm_num only [Finset.univ_eq_empty,Finset.sum_empty,add_zero] at hCost
  have hComp (i : Fin n) := gaussian_bounded_shallow_perturbation hd hN hB hφ v hσ hScale h (S i).1 (hx i)
  have hApprox (i : Fin n) : Real.sqrt (∫ u,(f u (S i).1-output φ w (S i).1)^2 ∂ρ) ≤ 1/U^33 := by
    have hLocal := (hComp i).2
    change Real.sqrt (∫ u,(f u (S i).1-output φ v (S i).1)^2 ∂ρ) ≤
      (2*(A:ℝ)*shallowReadoutVariation v+K)*(h:ℝ) at hLocal
    rw [hOut,hVar] at hLocal
    apply hLocal.trans
    have hCoef : 2*(A:ℝ)*V+K ≤ C*U := by
      apply le_trans _ (mul_le_mul_of_nonneg_left hUV hCP.le)
      unfold C
      nlinarith only [hK,hV,NNReal.coe_nonneg A,mul_nonneg hK hV]
    change _ * (h:ℝ) ≤ _
    exact (mul_le_mul_of_nonneg_right hCoef hh₀.le).trans_eq (by
      rw [hh,show (34:ℕ) = 33+1 by decide,pow_add,pow_one]
      field_simp)
  have hAbs (i : Fin n) : |output φ w (S i).1-(S i).2| ≤ U^2 := by
    have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
    have hs : |output φ w (S i).1-(S i).2| ≤ Real.sqrt ((n:ℝ)*L) := by
      apply (Real.le_sqrt (abs_nonneg _) (by positivity : 0 ≤ (n:ℝ)*L)).2
      rw [sq_abs]
      exact (Finset.single_le_sum (fun j _ => sq_nonneg (output φ w (S j).1-(S j).2))
        (Finset.mem_univ i)).trans (by
          have h : (∑ j,(output φ w (S j).1-(S j).2)^2)/(n:ℝ) ≤ L := hfit
          exact ((div_le_iff₀ hnR).1 h).trans_eq (mul_comm _ _))
    have hSU : Real.sqrt n ≤ U := by
      apply (Real.sqrt_le_iff).2
      refine ⟨hUp.le,?_⟩
      have := le_mul_of_one_le_right hUp.le hU₁
      rw [← sq] at this
      linarith only [hUN,this]
    rw [Real.sqrt_mul (Nat.cast_nonneg n)] at hs
    rw [sq]
    exact hs.trans (mul_le_mul hSU (by linarith only [hUL]) (Real.sqrt_nonneg _) hUp.le)
  have hρI (i : Fin n) : Integrable (fun u => (f u (S i).1-output φ w (S i).1)^2) ρ := by
    rw [← hOut]
    exact (hComp i).1
  obtain ⟨hI,hRisk⟩ := empirical_perturbation_comparison ρ hn S f (output φ w)
    (fun i => (continuous_output_weights hφ.continuous (S i).1).measurable) hρI hApprox hAbs
  have he : 2*U^2*(1/U^33)+(1/U^33)^2 ≤ 3/((n:ℝ)+1)^30 := by
    have h₁ : U^2*(1/U^33) = 1/U^31 := by
      rw [show (33:ℕ) = 2+31 by decide,pow_add]
      field_simp
    rw [mul_assoc,h₁,div_pow,← pow_mul]
    norm_num only [one_pow,Nat.reduceMul]
    have hA := pow_le_pow_left₀ (show 0 ≤ (n:ℝ)+1 by positivity) hUN 30
    have hB := hA.trans (pow_le_pow_right₀ hU₁ (by decide : 30 ≤ 31))
    have hC := hA.trans (pow_le_pow_right₀ hU₁ (by decide : 30 ≤ 66))
    have hI := div_le_div_of_nonneg_left (by norm_num : 0 ≤ (2:ℝ)) (by positivity : 0 < ((n:ℝ)+1)^30) hB
    have hJ := div_le_div_of_nonneg_left (by norm_num : 0 ≤ (1:ℝ)) (by positivity : 0 < ((n:ℝ)+1)^30) hC
    rw [mul_one_div]
    exact (add_le_add hI hJ).trans_eq (by ring)
  have hF : Measurable F := (Finset.measurable_sum _ (fun i _ =>
    (((continuous_output_weights hφ.continuous (S i).1).measurable.sub_const (S i).2).pow_const 2))).div_const _
  have hF₀ (u : Weights d N 0) : 0 ≤ F u :=
    div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (Nat.cast_nonneg _)
  have hQ := gaussian_bounded_prior_energy_integrable hd hN hσ
  have hFI := gaussian_bounded_empirical_integrable hφ.continuous hK hB S μ hQ
  obtain ⟨hExp,hMGF⟩ := smallPrior_quarter_log_mgf (r := 0) hd hN hσ
  let s := 1/(4*σ^2)
  have hExp' : Integrable (fun u : Weights d N 0 => Real.exp (s*weightedSquaredNorm u)) μ := by
    simpa only [s,one_div_mul_eq_div] using hExp
  have hM : Real.log (∫ u : Weights d N 0,Real.exp (s*weightedSquaredNorm u) ∂μ) ≤
      (Fintype.card (WeightIndex d N 0):ℝ)*Real.log 2/2 := by
    simpa only [s,one_div_mul_eq_div] using hMGF.le
  have hComp := posterior_energy_comparison μ ρ hF hF₀ hFI hQ (by positivity : 0 < 2*l*σ^2) hExp' hM hFin hI
  have hs : 2*l*σ^2*s = l/2 := by unfold s; field_simp; ring
  rw [hs] at hComp
  have hCount : (Fintype.card (WeightIndex d N 0):ℝ) = (N:ℝ)*((d:ℝ)+2) := by simp [WeightIndex]; ring
  have hC₁ : 1 ≤ gaussianBoundedCloneConstant A K := by
    unfold gaussianBoundedCloneConstant
    have : 0 ≤ Real.log C := Real.log_nonneg hC
    change _ ≤ 70+2*Real.log C
    linarith only [this]
  have hLog2 : Real.log 2 ≤ 1 := by linarith only [Real.log_le_sub_one_of_pos (by norm_num : 0 < (2:ℝ))]
  have hQTerm : 2*l*σ^2*((Fintype.card (WeightIndex d N 0):ℝ)*Real.log 2/2) ≤ l*((d:ℝ)+2)*Real.log U := by
    rw [hCount]
    have hLog₀ : 0 ≤ Real.log 2 := Real.log_nonneg (by norm_num)
    have h := mul_le_mul hScale (hLog2.trans hLog) hLog₀ zero_le_one
    exact (mul_le_mul_of_nonneg_left h (show 0 ≤ l*((d:ℝ)+2) by positivity)).trans_eq' (by ring)
      |>.trans_eq (by ring)
  have hKLTerm : 2*l*σ^2*(klDiv ρ μ).toReal ≤
      l*(2*gaussianBoundedCloneEnergy w+2*((d:ℝ)+2)*((34+Real.log C)*Real.log U)) := by
    have h := hCost.trans (add_le_add hEnergy
      (mul_le_mul_of_nonneg_left hLogh (by positivity : 0 ≤ 2*((d:ℝ)+2))))
    exact (mul_le_mul_of_nonneg_left h hl.le).trans_eq' (by ring)
  have hRsrc : l*(2*gaussianBoundedCloneEnergy w+2*((d:ℝ)+2)*((34+Real.log C)*Real.log U))+
      l*((d:ℝ)+2)*Real.log U ≤ l*gaussianBoundedCloneConstant A K*gaussianBoundedCloneResource n w L := by
    have hE := (sq_nonneg (shallowReadoutVariation w)).trans (gaussian_bounded_clone_energy_ge_variation w)
    have hLogC : 0 ≤ Real.log C := Real.log_nonneg hC
    unfold gaussianBoundedCloneConstant gaussianBoundedCloneResource
    change _ ≤ l*(70+2*Real.log C)*(1+gaussianBoundedCloneEnergy w+((d:ℝ)+2)*Real.log U)
    have hL₀ : 0 ≤ Real.log U := zero_le_one.trans hLog
    nlinarith only [mul_nonneg hl.le hE,mul_nonneg hl.le hLogC,
      mul_nonneg hl.le (mul_nonneg hLogC hE),
      mul_nonneg (show 0 ≤ l*((d:ℝ)+2) by positivity) hL₀,hl.le]
  have hRisk' : (∫ u,F u ∂ρ) ≤ empiricalRisk S (output φ w)+3/((n:ℝ)+1)^30 := by
    linarith only [hRisk,he]
  change (∫ u,F u ∂π)+(l/2)*(∫ u,weightedSquaredNorm u ∂π) ≤ _ at hComp
  linarith only [hComp,hRisk',hQTerm,hKLTerm,hRsrc]

end
end NeuralGeneralization.Agnostic
