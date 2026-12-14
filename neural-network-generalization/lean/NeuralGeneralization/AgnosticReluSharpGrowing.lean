import NeuralGeneralization.AgnosticReluUpperGrowingRemainder

/-! The growing-comparator corollary for both strong and actual finite Gaussian priors. -/
namespace NeuralGeneralization.Agnostic
open BatchTwoContinuous ConcreteModel Filter MeasureTheory ProbabilityTheory Set
open scoped Topology

noncomputable section

def reluGrowingRisk (d r n : ℕ) (a b : ℝ) (D : Measure (RealInput d × ℝ)) : ℝ :=
  sInf (risk D ∘ output BatchTwoActivation.relu ''
    {w : Weights d (reluGrowingComparisonWidth n a) r | boundedWeights ((n:ℝ)^b) w})

theorem relu_growing_risk_minimizer {d r n : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    {a b : ℝ} (ha : 0 ≤ a) (hb : 0 ≤ b) :
    let m := reluGrowingComparisonWidth n a
    let B := (n:ℝ)^b
    ∃ g : Weights d m r, boundedWeights B g ∧
      risk D (output BatchTwoActivation.relu g) = reluGrowingRisk d r n a b D ∧
      risk D (output BatchTwoActivation.relu g) ≤ 1 ∧
      ∀ {k : ℕ}, k ≤ m → ∀ v : Weights d k r, boundedWeights B v →
        risk D (output BatchTwoActivation.relu g) ≤ risk D (output BatchTwoActivation.relu v) := by
  intro m B
  obtain ⟨hm,hB,_,_⟩ := relu_growing_comparison_resources (d := d) (r := r) hn ha hb
  have hB₀ : 0 ≤ B := zero_le_one.trans hB
  obtain ⟨g,hg,hR,hMin⟩ := bounded_teacher_risk_minimizer BatchTwoActivation.relu D
    (hD.mono fun _ hz => hz.2) (relu_risk_continuous hd hm D hD) hB₀
  refine ⟨g,hg,?_,hR,?_⟩
  · unfold reluGrowingRisk
    let V := risk D ∘ output BatchTwoActivation.relu ''
      {w : Weights d m r | boundedWeights B w}
    have hgV : risk D (output BatchTwoActivation.relu g) ∈ V := ⟨g,hg,rfl⟩
    have hLower : BddBelow V := ⟨0,fun x hx => by
      obtain ⟨v,_,rfl⟩ := hx
      exact integral_nonneg fun _ => sq_nonneg _⟩
    apply le_antisymm (le_csInf ⟨_,hgV⟩ ?_) (csInf_le hLower hgV)
    intro R h
    change R ∈ V at h
    obtain ⟨v,hv,rfl⟩ := h
    exact hMin v hv
  · intro k hk v hv
    obtain ⟨w,hw,hEq⟩ := bounded_output_pad hk BatchTwoActivation.relu v hB₀ hv
    exact (hMin w hw).trans_eq (congrArg (risk D) (funext hEq))

theorem relu_sharp_growing_strong_uniform {d r : ℕ} (hd : 0 < d)
    {a b δ : ℝ} (ha : 0 ≤ a) (hb : 0 ≤ b) (hSub : (r+1:ℝ)*a+(r+2:ℝ)*b < 1/2)
    (hδ : 0 < δ) (hδ₁ : δ < 1) :
    ∃ C > (0:ℝ), ∀ᶠ n : ℕ in atTop,
      ∀ (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D], unitData D →
      let m := reluGrowingComparisonWidth n a
      let l := reluUpperRegularization d r n 1 δ
      let β := (1-2*((r+1:ℝ)*a+(r+2:ℝ)*b))/(r+2:ℝ)
      let R := reluGrowingRisk d r n a b D+C*(rawSampleLog n)^4*(n:ℝ)^(-β)
      ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ 1-δ ≤ (iid D n).real E ∧
        ∀ S ∈ E, ∀ N ≥ m,
          (∀ w : Weights d N r, (∀ z : Weights d N r, reluStrongObjective S l w ≤ reluStrongObjective S l z) →
            ∀ clipped : Bool,
              risk D (fun x => maybeClipped clipped (output BatchTwoActivation.relu w x)) ≤ R) ∧
          ∀ ε > 0, ∀ᶠ σ in 𝓝[>] (0:ℝ),
            let f := output (d := d) (N := N) (r := r) BatchTwoActivation.relu
            let π := gibbs (smallPrior d N r σ) (fun w => empiricalRisk S (f w)) (2*l*σ^2)
            (∫ w,risk D (f w) ∂π) ≤ R+ε ∧
            ∀ within after : Bool,
              risk D (fun x => maybeClipped after (rawMean π
                (fun w x => maybeClipped within (f w x)) x)) ≤ R+ε := by
  obtain ⟨C,hC,hRate⟩ := relu_upper_growing_remainders hd (T := 1) le_rfl hδ hδ₁.le
    ha hb hSub 0 le_rfl
  have hL : 0 < (r+2:ℝ) := by positivity
  have hL₁ : 1 ≤ (r+2:ℝ) := by linarith only [Nat.cast_nonneg (α := ℝ) r]
  refine ⟨C,hC,?_⟩
  filter_upwards [eventually_ge_atTop (2:ℕ),log_power_decay_eventually (C := C) 2
    (one_div_pos.mpr hL) ((div_le_one hL).2 hL₁) (by norm_num : (0:ℝ) < 1)] with n hn hSmall
  intro D inst hD m l β R
  have hn₀ : 0 < n := by omega
  obtain ⟨hm,hB,_,_⟩ := relu_growing_comparison_resources (d := d) (r := r) hn₀ ha hb
  obtain ⟨g,hg,hRg,hR₁,_⟩ := relu_growing_risk_minimizer (r := r) hd hn₀ D hD ha hb
  have hR₀ : 0 ≤ risk D (output BatchTwoActivation.relu g) := integral_nonneg fun _ => sq_nonneg _
  obtain ⟨hLo,hE⟩ := hRate n hn
  have hl : l ≤ 1 := (hLo.trans_lt hSmall).le
  have hErr := (hE hR₀ hR₁).1
  have hCnt : reluUpperShellCount n 1 = Nat.clog 2 n := by simp [reluUpperShellCount]
  rw [hCnt] at hErr
  obtain ⟨E,hMeas,hProb,hGood⟩ := relu_sharp_strong_upper hd hm hn D hD g (zero_le_one.trans hB) hg hδ hδ₁ hl
  refine ⟨E,hMeas,hProb,?_⟩
  intro S hS N hN
  obtain ⟨hMin,hPost⟩ := hGood S hS N hN
  refine ⟨?_,?_⟩
  · intro w hw c
    have h := hMin w hw c
    unfold R
    rw [← hRg]
    linarith only [h,hErr]
  · intro ε hε
    filter_upwards [hPost ε hε] with σ hσ
    dsimp only at hσ
    obtain ⟨hA,hMean⟩ := hσ
    refine ⟨?_,?_⟩
    · unfold R
      rw [← hRg]
      linarith only [hA,hErr]
    · intro inside outside
      have h := hMean inside outside
      unfold R
      rw [← hRg]
      linarith only [h,hErr]

theorem relu_sharp_growing_strong {d r : ℕ} (hd : 0 < d)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    {a b δ : ℝ} (ha : 0 ≤ a) (hb : 0 ≤ b) (hSub : (r+1:ℝ)*a+(r+2:ℝ)*b < 1/2)
    (hδ : 0 < δ) (hδ₁ : δ < 1) :
    ∃ C > (0:ℝ), ∀ᶠ n : ℕ in atTop,
      let m := reluGrowingComparisonWidth n a
      let l := reluUpperRegularization d r n 1 δ
      let β := (1-2*((r+1:ℝ)*a+(r+2:ℝ)*b))/(r+2:ℝ)
      let R := reluGrowingRisk d r n a b D+C*(rawSampleLog n)^4*(n:ℝ)^(-β)
      ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ 1-δ ≤ (iid D n).real E ∧
        ∀ S ∈ E, ∀ N ≥ m,
          (∀ w : Weights d N r, (∀ z : Weights d N r, reluStrongObjective S l w ≤ reluStrongObjective S l z) →
            ∀ clipped : Bool,
              risk D (fun x => maybeClipped clipped (output BatchTwoActivation.relu w x)) ≤ R) ∧
          ∀ ε > 0, ∀ᶠ σ in 𝓝[>] (0:ℝ),
            let f := output (d := d) (N := N) (r := r) BatchTwoActivation.relu
            let π := gibbs (smallPrior d N r σ) (fun w => empiricalRisk S (f w)) (2*l*σ^2)
            (∫ w,risk D (f w) ∂π) ≤ R+ε ∧
            ∀ within after : Bool,
              risk D (fun x => maybeClipped after (rawMean π
                (fun w x => maybeClipped within (f w x)) x)) ≤ R+ε := by
  obtain ⟨C,hC,h⟩ := relu_sharp_growing_strong_uniform hd ha hb hSub hδ hδ₁
  exact ⟨C,hC,h.mono fun _ hn => hn D hD⟩

theorem relu_sharp_growing_finite_uniform {d r : ℕ} (hd : 0 < d)
    {a b δ : ℝ} (ha : 0 ≤ a) (hb : 0 ≤ b) (hSub : (r+1:ℝ)*a+(r+2:ℝ)*b < 1/2)
    (hδ : 0 < δ) (hδ₁ : δ < 1) :
    ∃ C > (0:ℝ), ∀ᶠ n : ℕ in atTop,
      ∀ (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D], unitData D →
      let m := reluGrowingComparisonWidth n a
      let l := reluUpperRegularization d r n (8+2*((d:ℝ)+r+2)*Real.log 2) δ
      let β := (1-2*((r+1:ℝ)*a+(r+2:ℝ)*b))/(r+2:ℝ)
      let R := reluGrowingRisk d r n a b D+C*(rawSampleLog n)^4*(n:ℝ)^(-β)
      ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ 1-δ ≤ (iid D n).real E ∧
        ∀ S ∈ E, ∀ N ≥ m, ∀ γ : ℝ, (2 ≤ γ ∨ (r=0 ∧ 1 ≤ γ)) →
          let σ := Real.sqrt ((N:ℝ)^(-γ))
          let f := output (d := d) (N := N) (r := r) BatchTwoActivation.relu
          let π := gibbs (smallPrior d N r σ) (fun w => empiricalRisk S (f w)) (2*l*σ^2)
          (∫ w,risk D (f w) ∂π) ≤ R ∧
          ∀ within after : Bool,
            risk D (fun x => maybeClipped after (rawMean π
              (fun w x => maybeClipped within (f w x)) x)) ≤ R := by
  let D₀ := (d:ℝ)+r+2
  let T := 8+2*D₀*Real.log 2
  let M := 1+(2*D₀+4*(r+2:ℝ))^(r+2)
  have hT : 1 ≤ T := by
    unfold T
    have h : 0 ≤ 2*D₀*Real.log 2 := by unfold D₀; positivity [Real.log_nonneg (by norm_num : (1:ℝ) ≤ 2)]
    linarith only [h]
  have hM : 0 ≤ M := by unfold M D₀; positivity
  obtain ⟨C,hC,hRate⟩ := relu_upper_growing_remainders hd hT hδ hδ₁.le ha hb hSub M hM
  have hL : 0 < (r+2:ℝ) := by positivity
  have hL₁ : 1 ≤ (r+2:ℝ) := by linarith only [Nat.cast_nonneg (α := ℝ) r]
  refine ⟨C,hC,?_⟩
  filter_upwards [eventually_ge_atTop (2:ℕ),log_power_decay_eventually (C := C) 2
    (one_div_pos.mpr hL) ((div_le_one hL).2 hL₁) (by norm_num : (0:ℝ) < 1)] with n hn hSmall
  intro D inst hD m l β R
  have hn₀ : 0 < n := by omega
  obtain ⟨hm,hB,_,_⟩ := relu_growing_comparison_resources (d := d) (r := r) hn₀ ha hb
  obtain ⟨g,hg,hRg,hR₁,_⟩ := relu_growing_risk_minimizer (r := r) hd hn₀ D hD ha hb
  have hR₀ : 0 ≤ risk D (output BatchTwoActivation.relu g) := integral_nonneg fun _ => sq_nonneg _
  obtain ⟨hLo,hE⟩ := hRate n hn
  have hl : l ≤ 1 := (hLo.trans_lt hSmall).le
  have hErr := (hE hR₀ hR₁).2
  obtain ⟨E,hMeas,hProb,hGood⟩ := relu_sharp_finite_upper hd hm hn D hD g (zero_le_one.trans hB) hg hδ hδ₁ hl
  refine ⟨E,hMeas,hProb,?_⟩
  intro S hS N hN γ hγ σ f π
  obtain ⟨hA,hMean⟩ := hGood S hS N hN γ hγ
  refine ⟨?_,?_⟩
  · unfold R
    rw [← hRg]
    linarith only [hA,hErr]
  · intro inside outside
    have h := hMean inside outside
    unfold R
    rw [← hRg]
    linarith only [h,hErr]

theorem relu_sharp_growing_finite {d r : ℕ} (hd : 0 < d)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    {a b δ : ℝ} (ha : 0 ≤ a) (hb : 0 ≤ b) (hSub : (r+1:ℝ)*a+(r+2:ℝ)*b < 1/2)
    (hδ : 0 < δ) (hδ₁ : δ < 1) :
    ∃ C > (0:ℝ), ∀ᶠ n : ℕ in atTop,
      let m := reluGrowingComparisonWidth n a
      let l := reluUpperRegularization d r n (8+2*((d:ℝ)+r+2)*Real.log 2) δ
      let β := (1-2*((r+1:ℝ)*a+(r+2:ℝ)*b))/(r+2:ℝ)
      let R := reluGrowingRisk d r n a b D+C*(rawSampleLog n)^4*(n:ℝ)^(-β)
      ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ 1-δ ≤ (iid D n).real E ∧
        ∀ S ∈ E, ∀ N ≥ m, ∀ γ : ℝ, (2 ≤ γ ∨ (r=0 ∧ 1 ≤ γ)) →
          let σ := Real.sqrt ((N:ℝ)^(-γ))
          let f := output (d := d) (N := N) (r := r) BatchTwoActivation.relu
          let π := gibbs (smallPrior d N r σ) (fun w => empiricalRisk S (f w)) (2*l*σ^2)
          (∫ w,risk D (f w) ∂π) ≤ R ∧
          ∀ within after : Bool,
            risk D (fun x => maybeClipped after (rawMean π
              (fun w x => maybeClipped within (f w x)) x)) ≤ R := by
  obtain ⟨C,hC,h⟩ := relu_sharp_growing_finite_uniform hd ha hb hSub hδ hδ₁
  exact ⟨C,hC,h.mono fun _ hn => hn D hD⟩

end
end NeuralGeneralization.Agnostic
