import NeuralGeneralization.AgnosticAdaptiveTanhTeacherOracle

/-! The deep and shallow tanh cases of the canonical adaptive oracle. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set SquaredSampling ConcreteModel BatchTwoContinuous
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 4800000

private theorem adaptive_common_half_confidence {Ω : Type*} [MeasurableSpace Ω]
    (μ : Measure Ω) [IsProbabilityMeasure μ] {A B : Set Ω}
    (hA : MeasurableSet A) (hB : MeasurableSet B) {δ : ℝ}
    (ha : 1-δ/2 ≤ μ.real A) (hb : 1-δ/2 ≤ μ.real B) :
    1-δ ≤ μ.real (A ∩ B) := by
  have he := probReal_compl_eq_one_sub (μ := μ) (hA.inter hB)
  rw [compl_inter] at he
  have h₁ := probReal_compl_eq_one_sub (μ := μ) hA
  have h₂ := probReal_compl_eq_one_sub (μ := μ) hB
  have h := measureReal_union_le (μ := μ) Aᶜ Bᶜ
  linarith only [he,h₁,h₂,h,ha,hb]

private theorem adaptive_oracle_cap_inf {N : ℕ} (hN : 0 < N) (O : ℕ × ℕ → ℝ) {x y ε : ℝ}
    (h : ∀ p : ℕ × ℕ, p.1+1 ≤ N → x ≤ O p+ε ∧ y ≤ O p+ε) :
    let G := sInf (O '' {p : ℕ × ℕ | p.1+1 ≤ N})+ε
    x ≤ G ∧ y ≤ G := by
  let T := O '' {p : ℕ × ℕ | p.1+1 ≤ N}
  have hT : T.Nonempty := ⟨O (0,0),⟨(0,0),hN,rfl⟩⟩
  have hx : x-ε ≤ sInf T := by
    apply le_csInf hT
    rintro _ ⟨p,hp,rfl⟩
    linarith only [(h p hp).1]
  have hy : y-ε ≤ sInf T := by
    apply le_csInf hT
    rintro _ ⟨p,hp,rfl⟩
    linarith only [(h p hp).2]
  exact ⟨by linarith only [hx],by linarith only [hy]⟩

private theorem adaptive_stat_floor_nonneg {r n : ℕ} (hn : 0 < n) {D₀ κ δ : ℝ} :
    let a := adaptiveStatCoefficient (r+1) n 2 1 D₀ κ δ
    0 ≤ a ∧ (n:ℝ)⁻¹ ≤ a^2 := by
  intro a
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have h₀ : 0 ≤ (Real.sqrt (n:ℝ))⁻¹ := by positivity
  have hA : (Real.sqrt (n:ℝ))⁻¹ ≤ a := le_max_left _ _
  have h := pow_le_pow_left₀ h₀ hA 2
  rw [inv_pow,Real.sq_sqrt hnR.le] at h
  exact ⟨h₀.trans hA,h⟩

/-- The canonical adaptive population oracle for tanh networks of
at least two hidden layers, with the exact common teacher infimum. -/
theorem adaptive_tanh_deep_network_main {d r n : ℕ} (hd : 0 < d) (hr : 0 < r) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    {δ : ℝ} (hδ : 0 < δ) (hδ1 : δ ≤ 1) :
    let D₀ := (d:ℝ)+r+2
    let a := adaptiveStatCoefficient (r+1) n 2 1 D₀ (tanhCapacity d r (n+n)) (δ/2)
    let K := adaptiveTailCutoff (r+1) n 1 D₀
    let C := 8+17*adaptiveDeepConstant (r+1)
    ∃ (sel : AdaptiveReluIndex r → BoundedRegressionSample (RealInput d) n → ℝ)
      (g : ∀ p : ℕ × ℕ, Weights d (p.1+1) r) (E : Set (Fin n → RealInput d × ℝ)),
      (∀ i, Measurable (sel i)) ∧
      (∀ p, boundedWeights ((p.2:ℝ)+1) (g p) ∧ risk D (output Real.tanh (g p)) ≤ 1 ∧
        ∀ w : Weights d (p.1+1) r, boundedWeights ((p.2:ℝ)+1) w →
          risk D (output Real.tanh (g p)) ≤ risk D (output Real.tanh w)) ∧
      MeasurableSet E ∧ 1-δ ≤ (iid D n).real E ∧
      (∀ S ∈ E, (∀ j, |(S j).2| ≤ 1) ∧ (∀ j k, |(S j).1 k| ≤ 1)) ∧
      ∀ S : BoundedRegressionSample (RealInput d) n, S.val ∈ E → ∀ i : AdaptiveReluIndex r,
        let l := sel i S
        let f := adaptiveTanhPhysicalScore (d := d) i
        let F := adaptiveTanhFreeEnergy i S.val l
        let π := adaptiveTanhPosterior i S.val l
        let O (p : ℕ × ℕ) :=
          let R := risk D (output Real.tanh (g p))
          let B := adaptiveTanhPopulationResource d (p.1+1) r n (p.2+1) δ
          R+C*(B*R^(1-((r+1:ℕ):ℝ)⁻¹)*a^(2/((r+1:ℕ):ℝ))+B^(r+1)*a^2)
        let G := sInf (O '' {p : ℕ × ℕ | p.1+1 ≤ i.1.val})+((n:ℝ)^4)⁻¹
        0 < l ∧ (n:ℝ)⁻¹ ≤ l ∧ l^(r+1) = 256*a^2*(2*F+l*(K+1))^r ∧
          (∫ w, risk D (f w) ∂π) ≤ G ∧ risk D (rawMean π f) ≤ G := by
  intro D₀ a K C
  obtain ⟨sel,Ea,hSel,hEa,hPa,hData,hCert⟩ := adaptive_tanh_deep_certificate hd hr hn D hD
    (show 0 < δ/2 by positivity) (by linarith only [hδ1])
  obtain ⟨g,Eb,hg,hEb,hPb,hTeacher⟩ := tanh_simultaneous_teacher_event (r := r) hn D hD hδ hδ1
  refine ⟨sel,g,Ea ∩ Eb,hSel,hg,hEa.inter hEb,adaptive_common_half_confidence _ hEa hEb hPa hPb,
    fun S hS => hData S hS.1,?_⟩
  intro S hS i l f F π O G
  obtain ⟨hl,hln,hRoot,_,_,hEmpirical⟩ := hCert S hS.1 i
  have ha : 0 ≤ a ∧ (n:ℝ)⁻¹ ≤ a^2 := adaptive_stat_floor_nonneg hn
  refine ⟨hl,hln,hRoot,adaptive_oracle_cap_inf i.1.prop O ?_⟩
  intro p hp
  let u := empiricalRisk S.val (output Real.tanh (g p))
  let R := risk D (output Real.tanh (g p))
  let A := adaptiveTanhComparisonCost d (p.1+1) r n ((p.2+1:ℕ):ℝ)
  let B₀ := 2*A+K+1+adaptiveCertificateCost D₀
  let B := adaptiveTanhPopulationResource d (p.1+1) r n (p.2+1) δ
  have hu : 0 ≤ u := div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (Nat.cast_nonneg _)
  have hR : 0 ≤ R := integral_nonneg fun _ => sq_nonneg _
  have hF : F ≤ u+l*A := by
    simpa only [A,Nat.cast_succ] using adaptive_tanh_teacher_free_energy hd
      (Nat.succ_pos p.1) hn i hp (g p) (by positivity) (hg p).1 S (hData S.val hS.1).2 l hln
  have hT := hTeacher S.val hS.2 p
  simp only [← Nat.cast_succ] at hT
  obtain ⟨hA,hB₀,hB,_,hTrain⟩ := tanh_teacher_bernstein_with_resource (d := d) (r := r)
    (Nat.succ_pos p.1) (Nat.succ_pos p.2) hn hδ hδ1 hR ha.2 hT
  change 0 ≤ A at hA
  change 0 ≤ B₀ at hB₀
  change B₀ ≤ B at hB
  change u ≤ R+Real.sqrt (8*R*(a^2*B^(r+1)))+8*(a^2*B^(r+1))/3 at hTrain
  obtain ⟨hRisk,hMean⟩ := hEmpirical u hu A hA hF
  have hRest := adaptive_deep_population_resources (show 2 ≤ r+1 by omega)
    hR hu ha.1 hB₀ hB (show 0 ≤ adaptiveDeepConstant (r+1) by unfold adaptiveDeepConstant; positivity) hTrain
  have hO : _ ≤ O p := hRest
  exact ⟨hRisk.trans (add_le_add hO (le_refl _)),hMean.trans (add_le_add hO (le_refl _))⟩

/-- The canonical shallow tanh population oracle, including the
coefficient 32 in the manuscript and the smallest selector. -/
theorem adaptive_tanh_shallow_network_main {d n : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    {δ : ℝ} (hδ : 0 < δ) (hδ1 : δ ≤ 1) :
    let D₀ := (d:ℝ)+(0:ℕ)+2
    let a := adaptiveStatCoefficient 1 n 2 1 D₀ (tanhCapacity d 0 (n+n)) (δ/2)
    let c := adaptiveCertificateCost D₀
    let H (i : AdaptiveReluIndex 0) (S : Fin n → RealInput d × ℝ) (l : ℝ) :=
      adaptiveTanhFreeEnergy i S l*(1+4*a^2/l)+c*l
    ∃ (sel : AdaptiveReluIndex 0 → BoundedRegressionSample (RealInput d) n → ℝ)
      (g : ∀ p : ℕ × ℕ, Weights d (p.1+1) 0) (E : Set (Fin n → RealInput d × ℝ)),
      (∀ i, Measurable (sel i)) ∧
      (∀ p, boundedWeights ((p.2:ℝ)+1) (g p) ∧ risk D (output Real.tanh (g p)) ≤ 1 ∧
        ∀ w : Weights d (p.1+1) 0, boundedWeights ((p.2:ℝ)+1) w →
          risk D (output Real.tanh (g p)) ≤ risk D (output Real.tanh w)) ∧
      MeasurableSet E ∧ 1-δ ≤ (iid D n).real E ∧
      (∀ S ∈ E, (∀ j, |(S j).2| ≤ 1) ∧ (∀ j k, |(S j).1 k| ≤ 1)) ∧
      (∀ i S, 16*a^2 ≤ sel i S ∧
        (∀ l ≥ 16*a^2, H i S.val (sel i S) ≤ H i S.val l) ∧
        ∀ l ≥ 16*a^2, H i S.val l = H i S.val (sel i S) → sel i S ≤ l) ∧
      ∀ S : BoundedRegressionSample (RealInput d) n, S.val ∈ E → ∀ i : AdaptiveReluIndex 0,
        let f := adaptiveTanhPhysicalScore (d := d) i
        let π := adaptiveTanhPosterior i S.val (sel i S)
        let O (p : ℕ × ℕ) :=
          let R := risk D (output Real.tanh (g p))
          let B := adaptiveTanhPopulationResource d (p.1+1) 0 n (p.2+1) δ
          R+32*(a*Real.sqrt (B*R)+a^2*B)
        let G := sInf (O '' {p : ℕ × ℕ | p.1+1 ≤ i.1.val})+((n:ℝ)^4)⁻¹
        (∫ w, risk D (f w) ∂π) ≤ G ∧ risk D (rawMean π f) ≤ G := by
  intro D₀ a c H
  obtain ⟨sel,Ea,hSel,hEa,hPa,hData,hOpt,hCert⟩ := adaptive_tanh_shallow_certificate hd hn D hD
    (show 0 < δ/2 by positivity) (by linarith only [hδ1])
  obtain ⟨g,Eb,hg,hEb,hPb,hTeacher⟩ := tanh_simultaneous_teacher_event (r := 0) hn D hD hδ hδ1
  refine ⟨sel,g,Ea ∩ Eb,hSel,hg,hEa.inter hEb,adaptive_common_half_confidence _ hEa hEb hPa hPb,
    (fun S hS => hData S hS.1),hOpt,?_⟩
  intro S hS i f π O G
  have hEmpirical := (hCert S hS.1 i).2
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have ha : 0 ≤ a ∧ (n:ℝ)⁻¹ ≤ a^2 := adaptive_stat_floor_nonneg (r := 0) hn
  apply adaptive_oracle_cap_inf i.1.prop O
  intro p hp
  let u := empiricalRisk S.val (output Real.tanh (g p))
  let R := risk D (output Real.tanh (g p))
  let A := adaptiveTanhComparisonCost d (p.1+1) 0 n ((p.2+1:ℕ):ℝ)
  let B := adaptiveTanhPopulationResource d (p.1+1) 0 n (p.2+1) δ
  let Δ := a^2*B
  have hu : 0 ≤ u := div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (Nat.cast_nonneg _)
  have hR : 0 ≤ R := integral_nonneg fun _ => sq_nonneg _
  have hF (l : ℝ) (hl : 16*a^2 ≤ l) : adaptiveTanhFreeEnergy i S.val l ≤ u+l*A := by
    have hln : (n:ℝ)⁻¹ ≤ l := by nlinarith only [hl,ha.2,sq_nonneg a]
    simpa only [A,Nat.cast_succ] using adaptive_tanh_teacher_free_energy hd
      (Nat.succ_pos p.1) hn i hp (g p) (by positivity) (hg p).1 S (hData S.val hS.1).2 l hln
  have hT := hTeacher S.val hS.2 p
  simp only [← Nat.cast_succ] at hT
  obtain ⟨hA,hB₀,hB,hAc,hTrain⟩ := tanh_teacher_bernstein_with_resource (d := d) (r := 0)
    (Nat.succ_pos p.1) (Nat.succ_pos p.2) hn hδ hδ1 hR ha.2 hT
  change 0 ≤ A at hA
  change A+c ≤ B at hAc
  have hB0 : 0 ≤ B := hB₀.trans hB
  have hΔ : 0 ≤ Δ := mul_nonneg (sq_nonneg a) hB0
  simp only [Nat.zero_add,pow_one] at hTrain
  change u ≤ R+Real.sqrt (8*R*Δ)+8*Δ/3 at hTrain
  obtain ⟨hRisk,hMean⟩ := hEmpirical u hu A hA hF
  have hSe := adaptive_shallow_population_compare hR hu hΔ hTrain
  have hSqrt : a*Real.sqrt ((A+c)*u) ≤ Real.sqrt (Δ*u) := by
    have h := Real.sqrt_le_sqrt (mul_le_mul_of_nonneg_right hAc hu)
    rw [show Δ*u = a^2*(B*u) by unfold Δ; ring,Real.sqrt_mul (sq_nonneg _),Real.sqrt_sq ha.1]
    exact mul_le_mul_of_nonneg_left h ha.1
  have hCost : a^2*(A+c) ≤ Δ := mul_le_mul_of_nonneg_left hAc (sq_nonneg a)
  have hErr : u+4*a*Real.sqrt ((A+c)*u)+20*a^2*(A+c) ≤ u+4*Real.sqrt (Δ*u)+20*Δ := by
    nlinarith only [hSqrt,hCost]
  have hO : R+32*(Real.sqrt (Δ*R)+Δ) = O p := by
    unfold O Δ
    rw [mul_assoc,Real.sqrt_mul (sq_nonneg _),Real.sqrt_sq ha.1]
  have hFinal := hErr.trans (hSe.trans_eq hO)
  exact ⟨hRisk.trans (add_le_add hFinal (le_refl _)),hMean.trans (add_le_add hFinal (le_refl _))⟩

end
end NeuralGeneralization.Agnostic
