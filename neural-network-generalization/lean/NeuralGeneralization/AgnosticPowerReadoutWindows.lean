import NeuralGeneralization.AgnosticPowerReadout
import NeuralGeneralization.AgnosticPowerReadoutBackground
import NeuralGeneralization.AgnosticBiasedReadoutWindows

/-! Product small-ball bounds for the actual normalized power readout. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Function Set
open scoped ENNReal

noncomputable section
set_option maxHeartbeats 4700000
set_option backward.isDefEq.respectTransparency false

theorem power_readout_box_mass {J : Type*} [Fintype J] {p q : ℝ} [IsProbabilityMeasure (powerReadoutLaw p)] (hq : 0 < q)
    (hWindow : ∀ (v ε : ℝ), ε ∈ Ioc (0:ℝ) 1 →
      q*ε*Real.exp (-(2:ℝ)^p*|v|^p) ≤ (powerReadoutLaw p).real (Icc (v-ε) (v+ε))) (b : J → ℝ) (ε : ℝ) (hε : ε ∈ Ioc (0:ℝ) 1) :
    (q*ε)^Fintype.card J*Real.exp (∑ j, -(2:ℝ)^p*|b j|^p) ≤
      (Measure.pi fun _ : J => powerReadoutLaw p).real (Set.pi univ fun j => Icc (b j-ε) (b j+ε)) := by
  have hP := Finset.prod_le_prod
    (s := (Finset.univ : Finset J))
    (f := fun j => (q*ε)*Real.exp (-(2:ℝ)^p*|b j|^p))
    (g := fun j => (powerReadoutLaw p).real (Icc (b j-ε) (b j+ε)))
    (fun _ _ => by positivity [hε.1])
    (fun j _ => hWindow (b j) ε hε)
  rw [Finset.prod_mul_distrib,Finset.prod_const,Finset.card_univ,← Real.exp_sum] at hP
  unfold Measure.real
  rw [Measure.pi_pi,ENNReal.toReal_prod]
  exact hP

def powerReadoutPairWindow {N m : ℕ} (e : Fin m ↪ Fin N) (v c : Fin m → ℝ) (α K ε : ℝ) :
    Set ((Fin N → ℝ) × (Fin N → ℝ)) := by
  classical
  exact {p | ((∑ i : {i // i ∉ range e}, p.1 i.val) ≤ ε^(α⁻¹) ∧
      (∑ i : {i // i ∉ range e}, positivePartPower α (p.1 i.val)*|p.2 i.val|) < K*ε) ∧
    (∀ j, p.1 (e j) ∈ Icc (variationGateCenter v j-ε) (variationGateCenter v j+ε)) ∧
    (∀ j, p.2 (e j) ∈ Icc (c j-ε) (c j+ε))}

theorem powerReadoutPairWindow_measurable {N m : ℕ} {α : ℝ} (hα : 0 ≤ α) (e : Fin m ↪ Fin N) (v c : Fin m → ℝ) (K ε : ℝ) :
    MeasurableSet (powerReadoutPairWindow e v c α K ε) := by
  classical
  unfold powerReadoutPairWindow
  have h₁ : Measurable (fun p : (Fin N → ℝ) × (Fin N → ℝ) =>
      ∑ i : {i // i ∉ range e}, p.1 i.val) := Finset.measurable_sum _ (fun _ _ => by fun_prop)
  have h₂ : Measurable (fun p : (Fin N → ℝ) × (Fin N → ℝ) =>
      ∑ i : {i // i ∉ range e}, positivePartPower α (p.1 i.val)*|p.2 i.val|) :=
    Finset.measurable_sum _ (fun i _ => ((positivePartPower_measurable hα).comp
        ((measurable_pi_apply i.val).comp measurable_fst)).mul
      ((measurable_pi_apply i.val).comp measurable_snd).abs)
  refine ((measurableSet_le h₁ measurable_const).inter (measurableSet_lt h₂ measurable_const)).inter ?_
  let A : Set (Fin m → ℝ) := Set.pi univ (fun j => Icc (variationGateCenter v j-ε) (variationGateCenter v j+ε))
  let B : Set (Fin m → ℝ) := Set.pi univ
    (fun j => Icc (c j-ε) (c j+ε))
  let f := fun p : (Fin N → ℝ) × (Fin N → ℝ) => fun j : Fin m => p.1 (e j)
  let g := fun p : (Fin N → ℝ) × (Fin N → ℝ) => fun j : Fin m => p.2 (e j)
  have hA : MeasurableSet A := MeasurableSet.univ_pi fun _ => measurableSet_Icc
  have hB : MeasurableSet B := MeasurableSet.univ_pi fun _ => measurableSet_Icc
  have hf : Measurable f := by unfold f; exact measurable_pi_lambda _ (fun _ => by fun_prop)
  have hg : Measurable g := by unfold g; exact measurable_pi_lambda _ (fun _ => by fun_prop)
  convert (hA.preimage hf).inter (hB.preimage hg) using 1
  ext p
  simp only [mem_inter_iff,mem_preimage,A,B,Set.mem_pi,mem_univ,true_implies,f,g]
  rfl

theorem power_readout_pair_window_mass {θ p α : ℝ} (hθ : 0 < θ) (hθ₁ : θ ≤ 1)
    (hp : 1 ≤ p) (hα : 0 < α) {q : ℝ} (hq : 0 < q)
    (hWindow : ∀ (v ε : ℝ), ε ∈ Ioc (0:ℝ) 1 →
      q*ε*Real.exp (-(2:ℝ)^p*|v|^p) ≤ (powerReadoutLaw p).real (Icc (v-ε) (v+ε))) :
    ∃ K c k : ℝ, 0 < K ∧ 0 < c ∧ 0 < k ∧ ∀ {N m : ℕ}, 0 < m →
      ∀ (e : Fin m ↪ Fin N) (v g : Fin m → ℝ) (ε : ℝ), 0 < ε → ε ≤ 1/(4*(m:ℝ)) →
      let μ := (Measure.pi fun _ : Fin N => gammaMeasure (θ/(N:ℝ)) 1).prod
        (Measure.pi fun _ : Fin N => powerReadoutLaw p)
      ((3/4:ℝ)*(c/(m+1:ℝ)*(ε^(α⁻¹)/2)^θ))*(k*ε/(N:ℝ))^m*
          ((q*ε)^m*Real.exp (∑ i, -(2:ℝ)^p*|g i|^p)) ≤
        μ.real (powerReadoutPairWindow e v g α K ε) := by
  letI : IsProbabilityMeasure (powerReadoutLaw p) := powerReadoutLaw_probability hp
  obtain ⟨K,c,hK,hc,hInactive⟩ := gamma_factor_power_inactive_mass hθ hθ₁ hα
    (powerReadoutLaw p) (powerReadoutLaw_absolute_moment hp)
  obtain ⟨k,hk,hMarker⟩ := gamma_readout_marker_near_center hθ hθ₁
  refine ⟨K,c,k,hK,hc,hk,?_⟩
  intro N m hm e v g ε hε hεm μ
  classical
  have hmN : m ≤ N := by simpa only [Fintype.card_fin] using Fintype.card_le_of_injective e e.injective
  have hN : 0 < N := hm.trans_le hmN
  let I := {i : Fin N // i ∉ range e}
  let γ := gammaMeasure (θ/(N:ℝ)) 1
  let G := powerReadoutLaw p
  let R := {p : (I → ℝ) × (I → ℝ) | (∑ i, p.1 i) ≤ ε^(α⁻¹) ∧
    (∑ i, positivePartPower α (p.1 i)*|p.2 i|) < K*ε}
  let A : Set (Fin m → ℝ) := Set.pi univ (fun j => Icc (variationGateCenter v j-ε) (variationGateCenter v j+ε))
  let B : Set (Fin m → ℝ) := Set.pi univ
    (fun j => Icc (g j-ε) (g j+ε))
  letI : IsProbabilityMeasure γ := isProbabilityMeasure_gammaMeasure (div_pos hθ (Nat.cast_pos.mpr hN)) (by norm_num)
  have hA : MeasurableSet A := MeasurableSet.univ_pi (fun _ => measurableSet_Icc)
  have hB : MeasurableSet B := MeasurableSet.univ_pi (fun _ => measurableSet_Icc)
  have hR : MeasurableSet R := by
    have h₁ : Measurable (fun p : (I → ℝ) × (I → ℝ) => ∑ i, p.1 i) :=
      Finset.measurable_sum _ (fun _ _ => by fun_prop)
    have h₂ : Measurable (fun p : (I → ℝ) × (I → ℝ) => ∑ i, positivePartPower α (p.1 i)*|p.2 i|) :=
      Finset.measurable_sum _ (fun i _ => ((positivePartPower_measurable hα.le).comp
        ((measurable_pi_apply i).comp measurable_fst)).mul
      ((measurable_pi_apply i).comp measurable_snd).abs)
    exact (measurableSet_le h₁ measurable_const).inter (measurableSet_lt h₂ measurable_const)
  have hMass := independent_coordinate_cylinders_real γ G e A B hA hB R hR
  have he : powerReadoutPairWindow e v g α K ε =
      {z : (Fin N → ℝ) × (Fin N → ℝ) |
        ((fun i => z.1 i.val), (fun i => z.2 i.val)) ∈ R ∧ (z.1 ∘ e) ∈ A ∧ (z.2 ∘ e) ∈ B} := by
    ext z
    unfold powerReadoutPairWindow A B
    simp only [mem_setOf_eq,Set.mem_pi,mem_univ,true_implies,Function.comp_apply,R]
    rfl
  rw [he,hMass]
  have hε₁ : ε ≤ 1 := hεm.trans ((div_le_one (by positivity : 0 < 4*(m:ℝ))).mpr (by
    have hmR : (1:ℝ) ≤ m := by exact_mod_cast hm
    linarith only [hmR]))
  have hεI : ε ∈ Ioc (0:ℝ) 1 := ⟨hε,hε₁⟩
  have hFirst := hInactive I N m hN hmN (complement_placement_card e) ε hεI
  have hSecond : (k*ε/(N:ℝ))^m ≤ (Measure.pi fun _ : Fin m => γ).real A := by
    unfold A Measure.real
    rw [Measure.pi_pi,ENNReal.toReal_prod]
    calc
      _ = ∏ _i : Fin m, k*ε/(N:ℝ) := by simp only [Finset.prod_const,Finset.card_univ,Fintype.card_fin]
      _ ≤ _ := Finset.prod_le_prod (fun _ _ => by positivity) (fun i _ => by
        have hCenter := variationGateCenter_lower hm v i
        have hε' : ε ≤ variationGateCenter v i/2 := by
          have he : 1/(4*(m:ℝ)) = (1/(2*(m:ℝ)))/2 := by ring
          rw [he] at hεm
          linarith only [hεm,hCenter]
        exact hMarker hN _ ⟨variationGateCenter_pos hm v i,variationGateCenter_le_one hm v i⟩ ε ⟨hε,hε'⟩)
  have hThird := power_readout_box_mass hq hWindow g ε hεI
  rw [Fintype.card_fin] at hThird
  exact mul_le_mul (mul_le_mul hFirst hSecond (by positivity) measureReal_nonneg) hThird
    (by positivity) (mul_nonneg measureReal_nonneg measureReal_nonneg)

def powerReadoutPrior (N : ℕ) (θ p : ℝ) : Measure ((Fin N → ℝ) × (Fin (N+1) → ℝ)) :=
  (Measure.pi fun _ : Fin N => gammaMeasure (θ/(N:ℝ)) 1).prod
    (Measure.pi fun _ : Fin (N+1) => powerReadoutLaw p)

theorem powerReadoutPrior_probability {N : ℕ} (hN : 0 < N) {θ p : ℝ} (hθ : 0 < θ) (hp : 1 ≤ p) :
    IsProbabilityMeasure (powerReadoutPrior N θ p) := by
  letI : IsProbabilityMeasure (gammaMeasure (θ/(N:ℝ)) 1) :=
    isProbabilityMeasure_gammaMeasure (div_pos hθ (Nat.cast_pos.mpr hN)) (by norm_num)
  letI : IsProbabilityMeasure (powerReadoutLaw p) := powerReadoutLaw_probability hp
  unfold powerReadoutPrior
  infer_instance

def biasedPowerReadoutWindow {N m : ℕ} (e : Fin m ↪ Fin N) (v g : Fin m → ℝ) (b α K ε : ℝ) :
    Set ((Fin N → ℝ) × (Fin (N+1) → ℝ)) :=
  {p | (p.1, fun i : Fin N => p.2 i.succ) ∈ powerReadoutPairWindow e v g α K ε ∧
    p.2 0 ∈ Icc (b-ε) (b+ε) ∧ ∀ i, 0 ≤ p.1 i}

theorem biasedPowerReadoutWindow_measurable {N m : ℕ} {α : ℝ} (hα : 0 ≤ α) (e : Fin m ↪ Fin N) (v g : Fin m → ℝ) (b K ε : ℝ) :
    MeasurableSet (biasedPowerReadoutWindow e v g b α K ε) := by
  let f := fun p : (Fin N → ℝ) × (Fin (N+1) → ℝ) => (p.1,fun i : Fin N => p.2 i.succ)
  let bias := fun p : (Fin N → ℝ) × (Fin (N+1) → ℝ) => p.2 0
  have hf : Measurable f := by
    unfold f
    exact measurable_fst.prodMk (measurable_pi_lambda _ (fun i => (measurable_pi_apply i.succ).comp measurable_snd))
  have hg : Measurable bias := (measurable_pi_apply 0).comp measurable_snd
  have h₀ : MeasurableSet {p : (Fin N → ℝ) × (Fin (N+1) → ℝ) | ∀ i, 0 ≤ p.1 i} := by
    have hM (i : Fin N) : Measurable (fun p : (Fin N → ℝ) × (Fin (N+1) → ℝ) => p.1 i) :=
      (measurable_pi_apply i).comp measurable_fst
    have h := MeasurableSet.iInter fun i => (measurableSet_Ici (a := (0:ℝ))).preimage (hM i)
    convert h using 1
    ext p
    simp only [mem_iInter,mem_preimage,mem_Ici]
    rfl
  exact ((powerReadoutPairWindow_measurable hα e v g K ε).preimage hf).inter
    ((measurableSet_Icc.preimage hg).inter h₀)

theorem independent_readout_bias_split {N : ℕ} (μ : Measure (Fin N → ℝ)) [IsFiniteMeasure μ]
    (G : Measure ℝ) [IsProbabilityMeasure G] :
    MeasurePreserving
      (fun p : (Fin N → ℝ) × (Fin (N+1) → ℝ) => ((p.1, fun i : Fin N => p.2 i.succ),p.2 0))
      (μ.prod (Measure.pi fun _ : Fin (N+1) => G))
      ((μ.prod (Measure.pi fun _ : Fin N => G)).prod G) := by
  let ν := Measure.pi fun _ : Fin N => G
  have hA := (MeasurePreserving.id μ).prod (measurePreserving_piFinSuccAbove (fun _ : Fin (N+1) => G) 0)
  have hB := (MeasurePreserving.id μ).prod (Measure.measurePreserving_swap (μ := G) (ν := ν))
  have hC := (measurePreserving_prodAssoc μ ν G).symm MeasurableEquiv.prodAssoc
  exact hC.comp (hB.comp hA)

theorem biased_power_readout_window_mass {θ p α : ℝ} (hθ : 0 < θ) (hθ₁ : θ ≤ 1)
    (hp : 1 ≤ p) (hα : 0 < α) :
    ∃ K c k q : ℝ, 0 < K ∧ 0 < c ∧ 0 < k ∧ 0 < q ∧ ∀ {N m : ℕ}, 0 < m →
      ∀ (e : Fin m ↪ Fin N) (v g : Fin m → ℝ) (b ε : ℝ), 0 < ε → ε ≤ 1/(4*(m:ℝ)) →
        (k*ε/(N:ℝ))^m * ((3/4:ℝ)*(c/(m+1:ℝ)*(ε^(α⁻¹)/2)^θ)*
          (q*ε)^(m+1)*Real.exp ((∑ i, -(2:ℝ)^p*|g i|^p)-(2:ℝ)^p*|b|^p)) ≤
          (powerReadoutPrior N θ p).real (biasedPowerReadoutWindow e v g b α K ε) := by
  obtain ⟨q,hq,hWindow⟩ := powerReadoutLaw_window hp
  obtain ⟨K,c,k,hK,hc,hk,hMass⟩ := power_readout_pair_window_mass hθ hθ₁ hp hα hq hWindow
  refine ⟨K,c,k,q,hK,hc,hk,hq,?_⟩
  intro N m hm e v g b ε hε hεm
  classical
  have hmN : m ≤ N := by simpa only [Fintype.card_fin] using Fintype.card_le_of_injective e e.injective
  have hN := hm.trans_le hmN
  let a := θ/(N:ℝ)
  let γ := Measure.pi fun _ : Fin N => gammaMeasure a 1
  let μ := powerReadoutPrior N θ p
  let G := powerReadoutLaw p
  letI : IsProbabilityMeasure G := powerReadoutLaw_probability hp
  let G' := Measure.pi fun _ : Fin N => G
  let H := powerReadoutPairWindow e v g α K ε
  let J := Icc (b-ε) (b+ε)
  let E := biasedPowerReadoutWindow e v g b α K ε
  let f := fun p : (Fin N → ℝ) × (Fin (N+1) → ℝ) => ((p.1, fun i : Fin N => p.2 i.succ),p.2 0)
  have ha : 0 < a := div_pos hθ (Nat.cast_pos.mpr hN)
  letI : IsProbabilityMeasure (gammaMeasure a 1) := isProbabilityMeasure_gammaMeasure ha (by norm_num)
  letI : IsProbabilityMeasure γ := inferInstanceAs (IsProbabilityMeasure (Measure.pi _))
  have hF : MeasurePreserving f μ ((γ.prod G').prod G) := independent_readout_bias_split γ G
  have hAe : E =ᵐ[μ] f ⁻¹' (H ×ˢ J) := by
    have hPos := (measurePreserving_fst (μ := γ)
      (ν := Measure.pi fun _ : Fin (N+1) => G)).quasiMeasurePreserving.ae (gamma_gate_positive_ae N ha)
    filter_upwards [hPos] with p hp
    apply propext
    change ((f p).1 ∈ H ∧ (f p).2 ∈ J ∧ ∀ i, 0 ≤ p.1 i) ↔ (f p).1 ∈ H ∧ (f p).2 ∈ J
    simp only [fun i => (hp i).le,implies_true,and_true]
  have hEq : μ.real E = (γ.prod G').real H * G.real J := by
    rw [measureReal_congr hAe]
    unfold Measure.real
    rw [← Measure.map_apply hF.measurable
      ((powerReadoutPairWindow_measurable hα.le e v g K ε).prod measurableSet_Icc),hF.map_eq,
      Measure.prod_prod,ENNReal.toReal_mul]
  have hε₀ : ε ≤ 1 := hεm.trans ((div_le_one (by positivity : 0 < 4*(m:ℝ))).mpr (by
    have h : (1:ℝ) ≤ m := by exact_mod_cast hm
    linarith only [h]))
  have hp := hMass hm e v g ε hε hεm
  have hb := hWindow b ε ⟨hε,hε₀⟩
  change _ ≤ (γ.prod G').real H at hp
  change _ ≤ G.real J at hb
  change _ ≤ μ.real E
  rw [hEq]
  apply le_trans _ (mul_le_mul hp hb (by positivity) measureReal_nonneg)
  apply le_of_eq
  rw [pow_succ]
  have he : (∑ i, -(2:ℝ)^p*|g i|^p)-(2:ℝ)^p*|b|^p =
      (∑ i, -(2:ℝ)^p*|g i|^p)+(-(2:ℝ)^p*|b|^p) := by ring
  rw [he,Real.exp_add]
  ring

end
end NeuralGeneralization.Agnostic
