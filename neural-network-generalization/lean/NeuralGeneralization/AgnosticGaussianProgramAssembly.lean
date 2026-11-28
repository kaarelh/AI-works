import NeuralGeneralization.AgnosticGaussianProgramInitial
import NeuralGeneralization.AgnosticGaussianProgramInternal
import NeuralGeneralization.AgnosticGaussianProgramReadout
import NeuralGeneralization.AgnosticGaussianProgramPrefix

/-! Assemble the sampled factors and variances into one deterministic
program while keeping every scalar parameter inside the common box. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ConcreteModel BatchTwoContinuous RobustCompressionSampling
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 8000000

def gaussianProgramWidths (d : ℕ) (M : ℕ → ℕ) : ℕ → ℕ
  | 0 => d+1
  | l+1 => M l

def gaussianProgramResidualBudget (N : ℕ) (τ η K : ℝ) : ℝ :=
  20*(τ/Real.sqrt N+Real.sqrt (η*(K+1)))

def gaussianProgramDiagonalBudget (N : ℕ) (τ η K : ℝ) : ℝ :=
  20*(τ/Real.sqrt N+Real.sqrt (η*K))

theorem gaussian_program_assembly {d N r : ℕ} [NeZero N] (hr : 0 < r)
    (ξ : Measure (RealInput d)) [IsProbabilityMeasure ξ] (w : Weights d N r)
    (L : Fin r → GaussianNativeLayerData N) {τ K C B : ℝ}
    (hτ : 0 ≤ τ) (hτ₁ : τ ≤ 1) (hK : allScaleOperatorNormSq w ≤ K)
    (η : Fin r → ℝ) (hClaims : ∀ s, gaussianNativeLayerClaims ξ w s τ K (η s) (L s))
    (M : ℕ → ℕ) (hM : ∀ l ≤ r, 0 < M l)
    (hC : 0 < C) (hB : 1 ≤ B) (hBudget : ∀ l ≤ r, 2*(M l:ℝ)*C ≤ B^2)
    (hCost0 : 2*K+((L ⟨0,hr⟩).columns.card:ℝ) ≤ C)
    (hCostMid : ∀ (s : Fin r) (hs : s.val+1 < r),
      2*populationMean (fun i => squareEnergy ((L s).latent τ i))+
        ((L ⟨s.val+1,hs⟩).columns.card:ℝ) ≤ C)
    (hCostLast : ∀ (s : Fin r), s.val+1 = r →
      populationMean (fun i => squareEnergy ((L s).latent τ i))+K ≤ C)
    (eF eV : ℕ → ℝ)
    (hInitF : 2*(((L ⟨0,hr⟩).columns.card:ℝ)+1)/(M 0:ℝ) ≤ eF 0)
    (hInitV : 8*(((L ⟨0,hr⟩).columns.card:ℝ)+1)/(M 0:ℝ) ≤ eV 0)
    (hStep : ∀ (s : Fin r) (hs : s.val+1 < r),
      let S := gaussianProgramResidualBudget N τ (η s) K
      let T := gaussianProgramDiagonalBudget N τ (η s) K
      let q := ((L ⟨s.val+1,hs⟩).columns.card:ℝ)
      let D := K*eF s.val+eV s.val
      2*q*S^2+8*D+8*(q+1)/(M (s.val+1):ℝ) ≤ eF (s.val+1) ∧
      2*(2*T^2+8*q*S^2)+128*D+32*(q+1)/(M (s.val+1):ℝ) ≤ eV (s.val+1)) :
    let m := gaussianProgramWidths d M
    let s : Fin r := ⟨r-1,by omega⟩
    let S := gaussianProgramResidualBudget N τ (η s) K
    ∃ p : GaussianProgramParameter (r+1) m M → ℝ,
      (∀ j, |p j| ≤ B^2) ∧
      (∫ x, (BatchTwoContinuous.output Real.tanh w x-
        gaussianProgramOutput (Real.sqrt K) p (augmentedInput x))^2 ∂ξ) ≤
        2*K*S^2+8*K*(K*eF s.val+eV s.val)+8*K/(M r:ℝ) := by
  intro m sLast S
  let P := GaussianProgramParameter (r+1) m M
  have hB₀ : 0 ≤ B := zero_le_one.trans hB
  have hB₂ : 1 ≤ B^2 := one_le_pow₀ hB
  have hBsq : B ≤ B^2 := (le_mul_of_one_le_right hB₀ hB).trans_eq (by ring)
  have hK₀ : 0 ≤ K := (by norm_num : (0:ℝ) ≤ 128).trans ((allScaleOperatorNormSq_lower w).trans hK)
  have hE (l : ℕ) (hl : l ≤ r) : Real.sqrt (2*(M l:ℝ)*C) ≤ B :=
    (Real.sqrt_le_sqrt (hBudget l hl)).trans_eq (Real.sqrt_sq hB₀)
  have hBox (l : ℕ) (hl : l ≤ r) :
      max 1 (max (Real.sqrt (2*(M l:ℝ)*C)*B) (Real.sqrt (2*(M l:ℝ)*C))) ≤ B^2 := by
    apply max_le hB₂
    exact max_le ((mul_le_mul_of_nonneg_right (hE l hl) hB₀).trans_eq (by ring))
      ((hE l hl).trans hBsq)
  let u (p : P → ℝ) (l : ℕ) (x : RealInput d) := (gaussianProgramStates p (augmentedInput x) (l+1)).1
  let v (p : P → ℝ) (l : ℕ) (x : RealInput d) := (gaussianProgramStates p (augmentedInput x) (l+1)).2
  have hu (p : P → ℝ) (l : ℕ) (j : Fin (M l)) : Continuous (fun x => u p l x j) :=
    (gaussian_program_states_continuous (fun _ : RealInput d => p) augmentedInput
      (fun _ => continuous_const) continuous_augmentedInput (l+1)).1 j
  have hv (p : P → ℝ) (l : ℕ) : Continuous (v p l) :=
    (gaussian_program_states_continuous (fun _ : RealInput d => p) augmentedInput
      (fun _ => continuous_const) continuous_augmentedInput (l+1)).2
  have hRange (p : P → ℝ) (l : ℕ) (x : RealInput d) :
      (∀ j, |u p l x j| ≤ 1) ∧ v p l x ∈ Set.Icc (0:ℝ) 1 :=
    gaussian_program_layer_range (gaussianProgramLayerParameters p l)
      (gaussianProgramStates p (augmentedInput x) l).1 (gaussianProgramStates p (augmentedInput x) l).2
  have hFit (l : ℕ) (hl : l < r) :
      ∃ (p : P → ℝ) (W : Fin (M l) → (L ⟨l,hl⟩).columns → ℝ),
        (∀ j, |p j| ≤ B^2) ∧ (∀ i, squareEnergy (W i) ≤ B^2) ∧
        (∫ x, squareEnergy (fun j => (L ⟨l,hl⟩).factor w l x j-
            ∑ i, W i j*u p l x i) ∂ξ) ≤ eF l ∧
        (∫ x, ((L ⟨l,hl⟩).variance w l x-v p l x)^2 ∂ξ) ≤ eV l := by
    induction l with
    | zero =>
      have hM₀ := hM 0 (Nat.zero_le r)
      obtain ⟨p,W,hp,hW,hF,hV⟩ := gaussian_program_initial_step hM₀ hM₀ ξ w (L ⟨0,hr⟩) hK hC hCost0
      let p₀ : P → ℝ := fun _ => 0
      let k : Fin (r+1) := ⟨0,by omega⟩
      let q := gaussianProgramReplaceLayer p₀ k p
      have hQ : ∀ j, |q j| ≤ B^2 := gaussian_program_replace_layer_bound p₀ k p
        (fun _ => by simp only [p₀,abs_zero]; exact zero_le_one.trans hB₂) (fun j => by
          have h := hp j
          rw [max_self] at h
          exact h.trans (max_le hB₂ ((hE 0 (Nat.zero_le r)).trans hBsq)))
      have hu₀ (x : RealInput d) : u q 0 x = gaussianProgramLayerFactor p (augmentedInput x) 0 :=
        congrArg Prod.fst (gaussian_program_replace_layer_eval p₀ k p (augmentedInput x))
      have hv₀ (x : RealInput d) : v q 0 x = gaussianProgramLayerVariance p (augmentedInput x) 0 :=
        congrArg Prod.snd (gaussian_program_replace_layer_eval p₀ k p (augmentedInput x))
      refine ⟨q,W,hQ,fun i => ?_,?_,?_⟩
      · exact (hW i).trans (by rw [max_self,Real.sq_sqrt (by positivity)]; exact hBudget 0 (Nat.zero_le r))
      · simp_rw [hu₀]
        exact hF.trans hInitF
      · simp_rw [hv₀]
        exact hV.trans hInitV
    | succ l ih =>
      let s : Fin r := ⟨l,by omega⟩
      let k : Fin (r+1) := ⟨l+1,by omega⟩
      let L₀ := L s
      let L₁ := L ⟨l+1,hl⟩
      obtain ⟨p,W,hp,hW,hF,hV⟩ := ih s.isLt
      have hM₁ := hM (l+1) hl.le
      obtain ⟨q,W',hq,hW',hF',hV'⟩ := gaussian_program_internal_step hM₁ hM₁ ξ w s L₀ L₁
        hτ hτ₁ (hClaims s) W (u p l) (v p l) (hu p l) (fun x => (hRange p l x).1)
        (hv p l) (fun x => (hRange p l x).2) hC hB₀ hW (hCostMid s hl)
      let p' := gaussianProgramReplaceLayer p k q
      have hQ : ∀ j, |p' j| ≤ B^2 :=
        gaussian_program_replace_layer_bound p k q hp (fun j => by
          have h := hq j
          rw [max_self] at h
          exact h.trans (hBox (l+1) hl.le))
      have hu' (x : RealInput d) :
          u p' (l+1) x = gaussianProgramLayerFactor q (u p l x) (v p l x) :=
        congrArg Prod.fst (gaussian_program_replace_layer_eval p k q (augmentedInput x))
      have hv' (x : RealInput d) :
          v p' (l+1) x = gaussianProgramLayerVariance q (u p l x) (v p l x) :=
        congrArg Prod.snd (gaussian_program_replace_layer_eval p k q (augmentedInput x))
      have hD := add_le_add (mul_le_mul_of_nonneg_left hF hK₀) hV
      have hS := hStep s hl
      refine ⟨p',W',hQ,fun i => ?_,?_,?_⟩
      · exact (hW' i).trans (by rw [max_self,Real.sq_sqrt (by positivity)]; exact hBudget (l+1) hl.le)
      · simp_rw [hu']
        exact (hF'.trans (add_le_add_left (add_le_add_right
          (mul_le_mul_of_nonneg_left hD (by norm_num : (0:ℝ) ≤ 8)) _ ) _)).trans hS.1
      · simp_rw [hv']
        exact (hV'.trans (add_le_add_left (add_le_add_right
          (mul_le_mul_of_nonneg_left hD (by norm_num : (0:ℝ) ≤ 128)) _) _)).trans hS.2
  obtain ⟨p,W,hp,hW,hF,hV⟩ := hFit sLast.val sLast.isLt
  have hLast : sLast.val+1 = r := by change r-1+1 = r; omega
  let k : Fin (r+1) := ⟨sLast.val+1,by omega⟩
  have hM' : 0 < M (sLast.val+1) := hM _ (by omega)
  obtain ⟨q,c,hq,hc,hErr⟩ := gaussian_program_readout_step (V := M (sLast.val+1)) hM' ξ w sLast hLast
    (L sLast) hτ hτ₁ hK (hClaims sLast) W (u p sLast.val) (v p sLast.val) (hu p sLast.val)
    (fun x => (hRange p sLast.val x).1) (hv p sLast.val) (fun x => (hRange p sLast.val x).2)
    hC hB₀ hW (hCostLast sLast hLast)
  let a := gaussianProgramReplaceLayer p k q
  let c' (i : Fin (m (r+1))) := c (Fin.cast (congrArg M hLast.symm) i)
  let a' := gaussianProgramReplaceReadout a c'
  have hQ : ∀ j, |a j| ≤ B^2 := gaussian_program_replace_layer_bound p k q hp
    (fun j => (hq j).trans (max_le hB₂
      ((mul_le_mul_of_nonneg_right (hE (sLast.val+1) (by omega)) hB₀).trans_eq (by ring))))
  have hA' : ∀ j, |a' j| ≤ B^2 := by
    rintro (j | i)
    · change |a (Sum.inl j)| ≤ B^2
      exact hQ _
    · change |c (Fin.cast (congrArg M hLast.symm) i)| ≤ B^2
      exact (hc (Fin.cast (congrArg M hLast.symm) i)).trans
        ((hE (sLast.val+1) (by omega)).trans hBsq)
  refine ⟨a',hA',?_⟩
  have hU (x : RealInput d) :
      (gaussianProgramStates a (augmentedInput x) (sLast.val+2)).1 =
      gaussianProgramLayerFactor q (u p sLast.val x) (v p sLast.val x) :=
    congrArg Prod.fst (gaussian_program_replace_layer_eval p k q (augmentedInput x))
  have hOut (x : RealInput d) : gaussianProgramOutput (Real.sqrt K) a' (augmentedInput x) =
      gaussianProgramClip (-Real.sqrt K) (Real.sqrt K)
        (populationMean (fun i => c i*gaussianProgramLayerFactor q (u p sLast.val x) (v p sLast.val x) i)) := by
    unfold gaussianProgramOutput a'
    rw [gaussian_program_replace_readout_states]
    have he : sLast.val+2 = r+1 := by omega
    have hCast (l l' : ℕ) (hl : l = l') (i : Fin (m l)) :
        (gaussianProgramStates a (augmentedInput x) l').1 (Fin.cast (congrArg m hl) i) =
          (gaussianProgramStates a (augmentedInput x) l).1 i := by subst l'; rfl
    apply congrArg (gaussianProgramClip (-Real.sqrt K) (Real.sqrt K))
    unfold populationMean c'
    refine congrArg₂ (fun a b : ℝ => a/b) ?_ ?_
    · let e : Fin (M (sLast.val+1)) ≃ Fin (m (r+1)) := finCongr (congrArg M hLast)
      have hA (i : Fin (M (sLast.val+1))) :
          (gaussianProgramStates a (augmentedInput x) (r+1)).1 (e i) =
            gaussianProgramLayerFactor q (u p sLast.val x) (v p sLast.val x) i := by
        exact (hCast _ _ he i).trans (congrFun (hU x) i)
      refine (e.sum_comp (fun i : Fin (m (r+1)) => _)).symm.trans ?_
      apply Finset.sum_congr rfl
      intro i _
      rw [hA]
      change c (Fin.cast (congrArg M hLast.symm) (e i))*_ = _
      simp only [e,finCongr_apply,Fin.cast_cast,Fin.cast_eq_self]
    · change (M r:ℝ) = (M (sLast.val+1):ℝ)
      rw [hLast]
  simp_rw [hOut]
  have hD := add_le_add (mul_le_mul_of_nonneg_left hF hK₀) hV
  have he := add_le_add_left (add_le_add_right
    (mul_le_mul_of_nonneg_left hD (show 0 ≤ 8*K by positivity)) (2*K*S^2)) (8*K/(M (sLast.val+1):ℝ))
  exact hErr.trans (he.trans_eq (by rw [hLast]))

end
end NeuralGeneralization.Agnostic
