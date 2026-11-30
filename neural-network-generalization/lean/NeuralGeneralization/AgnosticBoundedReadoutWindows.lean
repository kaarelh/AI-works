import NeuralGeneralization.AgnosticBoundedReadoutPrior
import NeuralGeneralization.AgnosticPowerReadoutWindows

/-! Width-independent candidate readout windows for the uniform factors. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Function Set
open scoped ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6100000

def uniformReadoutPrior (N : ℕ) (θ : ℝ) : Measure ((Fin N → ℝ) × (Fin (N+1) → ℝ)) :=
  (Measure.pi fun _ : Fin N => gammaMeasure (θ/(N:ℝ)) 1).prod
    (Measure.pi fun _ : Fin (N+1) => rawUniformCoordinate)

def boundedReadoutGateCenter {m : ℕ} (v : Fin m → ℝ) (j : Fin m) : ℝ :=
  v j+(1-∑ i, v i)/(m:ℝ)

def boundedReadoutFactorCenter {m : ℕ} (v : Fin m → ℝ) (j : Fin m) : ℝ :=
  v j/boundedReadoutGateCenter v j

theorem bounded_readout_centers {m : ℕ} (hm : 0 < m)
    (v : Fin m → ℝ) (hV : ∀ j, 0 ≤ v j) (hL : (∑ j,v j) < 1) :
    let g := boundedReadoutGateCenter v
    let u := boundedReadoutFactorCenter v
    let gap := (1-∑ j,v j)/(m:ℝ)
    0 < gap ∧ (∑ j,g j) = 1 ∧
    (∀ j, gap ≤ g j ∧ g j ≤ 1) ∧ (∀ j, 0 ≤ u j ∧ u j ≤ 1-gap ∧ g j*u j = v j) := by
  intro g u gap
  have hm₀ : 0 < (m:ℝ) := Nat.cast_pos.mpr hm
  have hgap : 0 < gap := div_pos (sub_pos.mpr hL) hm₀
  have hG₀ (j : Fin m) : gap ≤ g j := le_add_of_nonneg_left (hV j)
  have hsum : (∑ j,g j) = 1 := by
    unfold g boundedReadoutGateCenter
    rw [Finset.sum_add_distrib,Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul]
    field_simp
    ring
  have hG₁ (j : Fin m) : g j ≤ 1 := by
    rw [← hsum]
    exact Finset.single_le_sum (fun i _ => hgap.le.trans (hG₀ i)) (Finset.mem_univ j)
  refine ⟨hgap,hsum,fun j => ⟨hG₀ j,hG₁ j⟩,?_⟩
  intro j
  have hg := hgap.trans_le (hG₀ j)
  refine ⟨div_nonneg (hV j) hg.le,?_,?_⟩
  · apply (div_le_iff₀ hg).2
    have he : g j = v j+gap := rfl
    have h := mul_le_of_le_one_right hgap.le (hG₁ j)
    nlinarith only [he,h]
  · change g j*(v j/g j) = v j
    field_simp

def boundedReadoutPairWindow {N m : ℕ} (e : Fin m ↪ Fin N) (v : Fin m → ℝ) (ε : ℝ) :
    Set ((Fin N → ℝ) × (Fin N → ℝ)) := by
  classical
  exact {z | (∑ i : {i : Fin N // i ∉ range e},z.1 i.val) ≤ ε ∧
    (∀ j, z.1 (e j) ∈ Icc (boundedReadoutGateCenter v j-ε) (boundedReadoutGateCenter v j+ε)) ∧
    (∀ j, z.2 (e j) ∈ Icc (boundedReadoutFactorCenter v j-ε) (boundedReadoutFactorCenter v j+ε))}

def boundedReadoutWindow {N m : ℕ} (e : Fin m ↪ Fin N) (v : Fin m → ℝ) (b ε : ℝ) :
    Set ((Fin N → ℝ) × (Fin (N+1) → ℝ)) :=
  {z | (z.1,fun j => z.2 j.succ) ∈ boundedReadoutPairWindow e v ε ∧
    z.2 0 ∈ Icc (b-ε) (b+ε) ∧ (∀ j, 0 ≤ z.1 j) ∧ (∀ j, |z.2 j| ≤ 1)}

theorem boundedReadoutPairWindow_measurable {N m : ℕ} (e : Fin m ↪ Fin N) (v : Fin m → ℝ) (ε : ℝ) :
    MeasurableSet (boundedReadoutPairWindow e v ε) := by
  classical
  have hs : Measurable (fun z : (Fin N → ℝ) × (Fin N → ℝ) =>
      ∑ i : {i : Fin N // i ∉ range e},z.1 i.val) :=
    Finset.measurable_sum _ (fun _ _ => by fun_prop)
  have hl : MeasurableSet {z : (Fin N → ℝ) × (Fin N → ℝ) |
      ∀ j, z.1 (e j) ∈ Icc (boundedReadoutGateCenter v j-ε) (boundedReadoutGateCenter v j+ε)} := by
    have h := (MeasurableSet.univ_pi (fun j : Fin m => measurableSet_Icc
      (a := boundedReadoutGateCenter v j-ε) (b := boundedReadoutGateCenter v j+ε))).preimage
      (measurable_pi_lambda _ (fun j => (show Measurable (fun z : (Fin N → ℝ) × (Fin N → ℝ) =>
        z.1 (e j)) from (measurable_pi_apply (e j)).comp measurable_fst)))
    simpa only [preimage,Set.mem_pi,mem_univ,true_implies] using h
  have hr : MeasurableSet {z : (Fin N → ℝ) × (Fin N → ℝ) |
      ∀ j, z.2 (e j) ∈ Icc (boundedReadoutFactorCenter v j-ε) (boundedReadoutFactorCenter v j+ε)} := by
    have h := (MeasurableSet.univ_pi (fun j : Fin m => measurableSet_Icc
      (a := boundedReadoutFactorCenter v j-ε) (b := boundedReadoutFactorCenter v j+ε))).preimage
      (measurable_pi_lambda _ (fun j => (show Measurable (fun z : (Fin N → ℝ) × (Fin N → ℝ) =>
        z.2 (e j)) from (measurable_pi_apply (e j)).comp measurable_snd)))
    simpa only [preimage,Set.mem_pi,mem_univ,true_implies] using h
  exact (measurableSet_le hs measurable_const).inter (hl.inter hr)

theorem boundedReadoutWindow_measurable {N m : ℕ} (e : Fin m ↪ Fin N) (v : Fin m → ℝ) (b ε : ℝ) :
    MeasurableSet (boundedReadoutWindow e v b ε) := by
  let T : Set (Fin N → ℝ) := Set.pi univ (fun _ => Ici 0)
  let U : Set (Fin (N+1) → ℝ) := Set.pi univ (fun _ => Icc (-1:ℝ) 1)
  have hT := (MeasurableSet.univ_pi (fun _ : Fin N => measurableSet_Ici (a := (0:ℝ)))).preimage
    (measurable_fst : Measurable (Prod.fst : (Fin N → ℝ) × (Fin (N+1) → ℝ) → _))
  have hU := (MeasurableSet.univ_pi (fun _ : Fin (N+1) => measurableSet_Icc (a := (-1:ℝ)) (b := 1))).preimage
    (measurable_snd : Measurable (Prod.snd : (Fin N → ℝ) × (Fin (N+1) → ℝ) → _))
  have hPair : Measurable (fun z : (Fin N → ℝ) × (Fin (N+1) → ℝ) => (z.1,fun j : Fin N => z.2 j.succ)) :=
    measurable_fst.prodMk (measurable_pi_lambda _ (fun _ => by fun_prop))
  have hBias : MeasurableSet ((fun z : (Fin N → ℝ) × (Fin (N+1) → ℝ) => z.2 0) ⁻¹' Icc (b-ε) (b+ε)) :=
    measurableSet_Icc.preimage ((measurable_pi_apply 0).comp measurable_snd)
  have he : boundedReadoutWindow e v b ε =
      ((fun z : (Fin N → ℝ) × (Fin (N+1) → ℝ) => (z.1,fun j : Fin N => z.2 j.succ)) ⁻¹'
        boundedReadoutPairWindow e v ε) ∩ (((fun z => z.2 0) ⁻¹' Icc (b-ε) (b+ε)) ∩
        (Prod.fst ⁻¹' T ∩ Prod.snd ⁻¹' U)) := by
    ext z
    simp only [boundedReadoutWindow,mem_setOf_eq,mem_inter_iff,mem_preimage,T,U,Set.mem_pi,mem_univ,true_implies,
      mem_Ici,mem_Icc,abs_le]
  rw [he]
  exact ((boundedReadoutPairWindow_measurable e v ε).preimage hPair).inter (hBias.inter (hT.inter hU))

theorem rawUniformCoordinate_interval_exact {c ε : ℝ} (he : 0 < ε) (h : |c|+ε ≤ 1) :
    rawUniformCoordinate.real (Icc (c-ε) (c+ε)) = ε := by
  have hs : Icc (c-ε) (c+ε) ⊆ Icc (-1:ℝ) 1 := by
    intro x hx
    exact ⟨by linarith only [hx.1,neg_le_abs c,h],by linarith only [hx.2,le_abs_self c,h]⟩
  rw [Measure.real,rawUniformCoordinate,Measure.smul_apply,smul_eq_mul,
    Measure.restrict_apply measurableSet_Icc,inter_eq_left.mpr hs,Real.volume_Icc,
    ENNReal.toReal_mul,ENNReal.toReal_inv,ENNReal.toReal_ofReal (by linarith only [he])]
  norm_num
  ring

theorem bounded_readout_window_mass {θ : ℝ} (hθ : 0 < θ) (hθ₁ : θ ≤ 1) :
    ∃ c k : ℝ, 0 < c ∧ 0 < k ∧ ∀ {N m : ℕ}, 0 < m →
    ∀ (e : Fin m ↪ Fin N) (v : Fin m → ℝ) (b ε : ℝ),
    (∀ j, 0 ≤ v j) → (∑ j,v j) < 1 → |b|+ε ≤ 1 →
    0 < ε → ε ≤ (1-∑ j,v j)/(2*(m:ℝ)) → ε ≤ 1 →
    (k*ε/(N:ℝ))^m*(c/(m+1:ℝ)*(ε/2)^θ)*ε^(m+1) ≤
      (uniformReadoutPrior N θ).real (boundedReadoutWindow e v b ε) := by
  obtain ⟨c,hc,hIna⟩ := gamma_inactive_sum_small hθ
  obtain ⟨k,hk,hMark⟩ := gamma_readout_marker_near_center hθ hθ₁
  refine ⟨c,k,hc,hk,?_⟩
  intro N m hm e v b ε hV hL hb hε hGap hε₁
  classical
  have hmN : m ≤ N := by simpa only [Fintype.card_fin] using Fintype.card_le_of_injective e e.injective
  have hN : 0 < N := hm.trans_le hmN
  let a := θ/(N:ℝ)
  have ha : 0 < a := div_pos hθ (Nat.cast_pos.mpr hN)
  let γ := gammaMeasure a 1
  let G := rawUniformCoordinate
  letI : IsProbabilityMeasure γ := isProbabilityMeasure_gammaMeasure ha (by norm_num)
  letI : IsProbabilityMeasure G := rawUniformCoordinate_probability
  let J := {i : Fin N // i ∉ range e}
  let A := Set.pi univ (fun j => Icc (boundedReadoutGateCenter v j-ε) (boundedReadoutGateCenter v j+ε))
  let B := Set.pi univ (fun j => Icc (boundedReadoutFactorCenter v j-ε) (boundedReadoutFactorCenter v j+ε))
  let I := {t : J → ℝ | (∑ j,t j) ≤ ε}
  let R := I ×ˢ (univ : Set (J → ℝ))
  let P := boundedReadoutPairWindow e v ε
  let E := boundedReadoutWindow e v b ε
  let μ := uniformReadoutPrior N θ
  have hA : MeasurableSet A := MeasurableSet.univ_pi fun _ => measurableSet_Icc
  have hB : MeasurableSet B := MeasurableSet.univ_pi fun _ => measurableSet_Icc
  have hI : MeasurableSet I := measurableSet_le (Finset.measurable_sum _ (fun _ _ => by fun_prop)) measurable_const
  have hR : MeasurableSet R := hI.prod MeasurableSet.univ
  have hEq := independent_coordinate_cylinders_real γ G e A B hA hB R hR
  have hPE : P = {z : (Fin N → ℝ) × (Fin N → ℝ) |
      ((fun i : J => z.1 i.val),(fun i : J => z.2 i.val)) ∈ R ∧ (z.1 ∘ e) ∈ A ∧ (z.2 ∘ e) ∈ B} := by
    ext z
    simp only [P,boundedReadoutPairWindow,mem_setOf_eq,R,I,mem_prod,mem_univ,and_true,
      A,B,Set.mem_pi,true_implies,Function.comp_apply]
    rfl
  dsimp only at hEq
  rw [← hPE] at hEq
  have hJ : ((Measure.pi fun _ : J => γ).prod (Measure.pi fun _ : J => G)).real R =
      (Measure.pi fun _ : J => γ).real I := by
    unfold R Measure.real
    rw [Measure.prod_prod,measure_univ,mul_one]
  rw [hJ] at hEq
  have hRmass := hIna J N m hN hmN (complement_placement_card e) ε ⟨hε,hε₁⟩
  obtain ⟨hGap₀,hSum,hCenter,hFactor⟩ := bounded_readout_centers hm v hV hL
  have hPrec : ε ≤ ((1-∑ j,v j)/(m:ℝ))/2 := by
    apply hGap.trans_eq
    ring
  have hAmass : (k*ε/(N:ℝ))^m ≤ (Measure.pi fun _ : Fin m => γ).real A := by
    unfold A Measure.real
    rw [Measure.pi_pi,ENNReal.toReal_prod]
    have hprod : (k*ε/(N:ℝ))^m = ∏ _j : Fin m,k*ε/(N:ℝ) := by simp only [Finset.prod_const,Finset.card_univ,Fintype.card_fin]
    rw [hprod]
    apply Finset.prod_le_prod (fun _ _ => by positivity)
    intro j _
    obtain ⟨hl,hu⟩ := hCenter j
    exact hMark hN _ ⟨hGap₀.trans_le hl,hu⟩ ε ⟨hε,hPrec.trans (div_le_div_of_nonneg_right hl (by norm_num))⟩
  have hBmass : (Measure.pi fun _ : Fin m => G).real B = ε^m := by
    unfold B Measure.real
    rw [Measure.pi_pi,ENNReal.toReal_prod]
    have hEq' (j : Fin m) : G.real (Icc (boundedReadoutFactorCenter v j-ε) (boundedReadoutFactorCenter v j+ε)) = ε := by
      obtain ⟨hF₀,hF₁,_⟩ := hFactor j
      apply rawUniformCoordinate_interval_exact hε
      rw [abs_of_nonneg hF₀]
      linarith only [hF₁,hPrec,hGap₀]
    change (∏ j,(G.real (Icc (boundedReadoutFactorCenter v j-ε) (boundedReadoutFactorCenter v j+ε)))) = _
    simp only [hEq',Finset.prod_const,Finset.card_univ,Fintype.card_fin]
  let f := fun z : (Fin N → ℝ) × (Fin (N+1) → ℝ) => ((z.1,fun j : Fin N => z.2 j.succ),z.2 0)
  have hf : MeasurePreserving f μ
      (((Measure.pi fun _ : Fin N => γ).prod (Measure.pi fun _ : Fin N => G)).prod G) :=
    independent_readout_bias_split (Measure.pi fun _ : Fin N => γ) G
  have hg : ∀ᵐ z ∂μ, ∀ j, 0 ≤ z.1 j :=
    Measure.quasiMeasurePreserving_fst.ae ((gamma_gate_positive_ae N ha).mono (fun _ h j => (h j).le))
  have hU : ∀ᵐ z ∂μ, ∀ j, |z.2 j| ≤ 1 := by
    have hAll : ∀ᵐ u ∂Measure.pi (fun _ : Fin (N+1) => G), ∀ j, |u j| ≤ 1 := by
      rw [ae_all_iff]
      intro j
      have h : ∀ᵐ t ∂G, |t| ≤ 1 := rawUniformCoordinate_ae_supported.mono (fun _ h => abs_le.mpr h)
      exact (measurePreserving_eval (fun _ : Fin (N+1) => G) j).quasiMeasurePreserving.ae h
    exact Measure.quasiMeasurePreserving_snd.ae hAll
  have hAe : E =ᵐ[μ] f ⁻¹' (P ×ˢ Icc (b-ε) (b+ε)) := by
    filter_upwards [hg,hU] with z hz hu
    apply propext
    change (_ ∧ _ ∧ (∀ j, 0 ≤ z.1 j) ∧ (∀ j, |z.2 j| ≤ 1)) ↔ (f z).1 ∈ P ∧ (f z).2 ∈ Icc (b-ε) (b+ε)
    simp only [hz,hu,implies_true,and_true,f,P]
  have hmass : μ.real E = ((Measure.pi fun _ : Fin N => γ).prod (Measure.pi fun _ : Fin N => G)).real P*ε := by
    rw [measureReal_congr hAe]
    unfold Measure.real
    rw [← Measure.map_apply hf.measurable ((boundedReadoutPairWindow_measurable e v ε).prod measurableSet_Icc),
      hf.map_eq,Measure.prod_prod,ENNReal.toReal_mul]
    exact congrArg (fun r => _*r) (rawUniformCoordinate_interval_exact hε hb)
  change _ ≤ μ.real E
  rw [hmass,hEq,hBmass,pow_succ]
  change _ ≤ (Measure.pi fun _ : J => γ).real I at hRmass
  have h := mul_le_mul hRmass hAmass (by positivity) measureReal_nonneg
  have h₀ : 0 ≤ ε^m*ε := by positivity
  calc
    _ = _ := by
      change (k*ε/(N:ℝ))^m*(c/(m+1:ℝ)*(ε/2)^θ)*(ε^m*ε) =
        (c/(m+1:ℝ)*(ε/2)^θ)*(k*ε/(N:ℝ))^m*(ε^m*ε)
      rw [mul_comm ((k*ε/(N:ℝ))^m)]
    _ ≤ _ := (mul_le_mul_of_nonneg_right h h₀).trans_eq (by ring)

end
end NeuralGeneralization.Agnostic
