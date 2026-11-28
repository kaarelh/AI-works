import NeuralGeneralization.AgnosticAdaptiveCertificate

/-! Measurable selection of the adaptive observation temperature. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set

noncomputable section
set_option maxHeartbeats 2100000

theorem freeEnergy_sample_measurable {S W : Type*} [MeasurableSpace S] [MeasurableSpace W]
    (μ : Measure W) [IsProbabilityMeasure μ] (L : S → W → ℝ)
    (hL : Measurable fun p : S × W => L p.1 p.2) (t : ℝ) :
    Measurable fun S => freeEnergy μ (L S) t := by
  have h : Measurable (fun p : S × W => lossWeight (L p.1) t p.2) :=
    Real.measurable_exp.comp (hL.neg.div_const t)
  exact (Real.measurable_log.comp h.stronglyMeasurable.integral_prod_right'.measurable).const_mul _

theorem adaptive_freeEnergy_continuousOn {W : Type*} [MeasurableSpace W]
    (μ : Measure W) [IsProbabilityMeasure μ] (L : W → ℝ)
    (hL : Measurable L) (hL0 : ∀ w, 0 ≤ L w) {s : ℝ} (hs : 0 < s) :
    ContinuousOn (fun l => freeEnergy μ L (2*l*s)) (Ioi 0) := by
  have ht : Continuous (fun l : ℝ => 2*l*s) := (continuous_const.mul continuous_id).mul continuous_const
  have hP := (partition_continuousOn μ hL hL0).comp ht.continuousOn
    (fun l (hl : 0 < l) => show 0 < 2*l*s by positivity)
  exact ht.neg.continuousOn.mul (hP.log fun l (hl : 0 < l) =>
    (partition_pos μ hL hL0 (by positivity : 0 < 2*l*s)).ne')

private theorem adaptive_freeEnergy_ratio_antitoneOn {W : Type*} [MeasurableSpace W]
    (μ : Measure W) [IsProbabilityMeasure μ] (L : W → ℝ)
    (hL : Measurable L) (hL0 : ∀ w, 0 ≤ L w) {s : ℝ} (hs : 0 < s) :
    AntitoneOn (fun l => freeEnergy μ L (2*l*s)/l) (Ioi 0) := by
  intro a (ha : 0 < a) b (hb : 0 < b) hab
  have h := Real.log_le_log (partition_pos μ hL hL0 (by positivity : 0 < 2*a*s))
    (partition_mono μ hL hL0 (show 2*a*s ∈ Ioi 0 by exact mul_pos (mul_pos two_pos ha) hs)
      (show 2*b*s ∈ Ioi 0 by exact mul_pos (mul_pos two_pos hb) hs)
      (by nlinarith only [mul_le_mul_of_nonneg_right hab hs.le] : 2*a*s ≤ 2*b*s))
  have he (l : ℝ) (hl : 0 < l) :
      freeEnergy μ L (2*l*s)/l = -(2*s)*Real.log (partition μ L (2*l*s)) := by
    unfold freeEnergy
    field_simp
  change freeEnergy μ L (2*b*s)/b ≤ freeEnergy μ L (2*a*s)/a
  rw [he _ ha,he _ hb]
  exact mul_le_mul_of_nonpos_left h (by linarith only [hs])

/-- The deep implicit calibration selects one measurable positive
temperature, with the root equation and its deterministic lower bound. -/
theorem adaptive_deep_calibration {S W : Type*} [MeasurableSpace S] [MeasurableSpace W]
    (μ : Measure W) [IsProbabilityMeasure μ] (L : S → W → ℝ)
    (hL : Measurable fun p : S × W => L p.1 p.2)
    (hL0 : ∀ S w, 0 ≤ L S w) (hLI : ∀ S, Integrable (L S) μ)
    {r : ℕ} (hr : 2 ≤ r) {s a K : ℝ} (hs : 0 < s) (ha : 0 < a) (hK : 0 < K+1) :
    let F (S : S) (l : ℝ) := freeEnergy μ (L S) (2*l*s)
    ∃ sel : S → ℝ, Measurable sel ∧ ∀ S,
      0 < sel S ∧ 256*a^2*(K+1)^(r-1) ≤ sel S ∧
      (sel S)^r = 256*a^2*(2*F S (sel S)+(sel S)*(K+1))^(r-1) ∧
      ∀ t > 0, t^r = 256*a^2*(2*F S t+t*(K+1))^(r-1) → t = sel S := by
  classical
  intro F
  have hMe (z : S) : Measurable (L z) := hL.comp (measurable_const.prodMk measurable_id)
  have hF0 (z : S) (l : ℝ) (hl : 0 < l) : 0 ≤ F z l := freeEnergy_nonneg μ (hMe z) (hL0 z) (by positivity)
  have hθ : 0 < 256*a^2 := by positivity
  have hCast : (1:ℝ)+(↑(r-1):ℝ) = r := by rw [Nat.cast_sub (by omega)]; push_cast; ring
  have hRoot (z : S) : ∃! l : ℝ, 0 < l ∧ l^r = 256*a^2*(2*F z l+l*(K+1))^(r-1) := by
    have h := calibration_existsUnique (F z) hK (by norm_num : 0 < (1:ℝ))
      (Nat.cast_nonneg (α := ℝ) (r-1)) hθ (integral_nonneg (hL0 z)) (fun l (hl : 0 < l) =>
        ⟨hF0 z l hl,freeEnergy_le_prior μ (hMe z) (hL0 z) (hLI z) (by positivity : 0 < 2*l*s)⟩)
      (adaptive_freeEnergy_continuousOn μ (L z) (hMe z) (hL0 z) hs)
      (adaptive_freeEnergy_ratio_antitoneOn μ (L z) (hMe z) (hL0 z) hs)
    simpa only [hCast,Real.rpow_natCast] using h
  let sel (z : S) : ℝ := Classical.choose (hRoot z).exists
  have hsel (z : S) : 0 < sel z ∧ (sel z)^r = 256*a^2*(2*F z (sel z)+(sel z)*(K+1))^(r-1) :=
    Classical.choose_spec (hRoot z).exists
  refine ⟨sel,?_,?_⟩
  · apply calibration_measurable F sel hK (by norm_num : 0 < (1:ℝ))
      (Nat.cast_nonneg (α := ℝ) (r-1)) hF0
      (fun z => adaptive_freeEnergy_ratio_antitoneOn μ (L z) (hMe z) (hL0 z) hs)
      (fun l _ => freeEnergy_sample_measurable μ L hL (2*l*s))
    intro z
    rw [hCast]
    simpa only [Real.rpow_natCast] using hsel z
  intro z
  obtain ⟨hl,hEq⟩ := hsel z
  refine ⟨hl,?_,hEq,fun t ht he => (hRoot z).unique ⟨ht,he⟩ ⟨hl,hEq⟩⟩
  have hMono := mul_le_mul_of_nonneg_left
    (pow_le_pow_left₀ (show 0 ≤ (sel z)*(K+1) by positivity)
      (show (sel z)*(K+1) ≤ 2*F z (sel z)+(sel z)*(K+1) by linarith only [hF0 z (sel z) hl])
      (r-1)) hθ.le
  rw [← hEq,mul_pow] at hMono
  have he : (sel z)^r = (sel z)^(r-1)*(sel z) := by
    nth_rw 1 [← show r-1+1 = r by omega]
    rw [pow_succ]
  rw [he] at hMono
  apply le_of_mul_le_mul_left _ (pow_pos hl (r-1))
  nlinarith only [hMono]

private theorem measurable_compact_minimum {S : Type*} [MeasurableSpace S]
    (H : S → ℝ → ℝ) {K : Set ℝ} (hK : IsCompact K) (hne : K.Nonempty)
    (hC : ∀ S, ContinuousOn (H S) K) (hM : ∀ t ∈ K, Measurable fun S => H S t) :
    Measurable fun S => sInf (H S '' K) := by
  letI : SecondCountableTopology K := TopologicalSpace.Subtype.secondCountableTopology K
  obtain ⟨U,hCount,hDense⟩ := TopologicalSpace.exists_countable_dense K
  letI : Countable U := hCount.to_subtype
  have hUN : Nonempty U := by
    obtain ⟨k,hk⟩ := hne
    obtain ⟨u,hu,_⟩ := hDense.exists_mem_open isOpen_univ ⟨⟨k,hk⟩,mem_univ _⟩
    exact ⟨⟨u,hu⟩⟩
  letI := hUN
  have he : (fun S => sInf (H S '' K)) = fun S => ⨅ u : U, H S u.1.1 := by
    funext z
    obtain ⟨t,ht,hMin⟩ := hK.exists_isMinOn hne (hC z)
    have hIs : IsLeast (H z '' K) (H z t) := ⟨⟨t,ht,rfl⟩,by rintro y ⟨v,hv,rfl⟩; exact hMin hv⟩
    rw [hIs.csInf_eq]
    have hB : BddBelow (range (fun u : U => H z u.1.1)) := ⟨H z t,by
      rintro _ ⟨u,rfl⟩
      exact hMin u.1.prop⟩
    refine le_antisymm (le_ciInf fun u => hMin u.1.prop) ?_
    let C : Set K := {x | (⨅ u : U, H z u.1.1) ≤ H z x.1}
    have hClosed : IsClosed C := isClosed_le continuous_const (continuousOn_iff_continuous_restrict.mp (hC z))
    have hUC : U ⊆ C := fun u hu => ciInf_le hB ⟨u,hu⟩
    exact (closure_minimal hUC hClosed) (hDense ⟨t,ht⟩)
  rw [he]
  exact Measurable.iInf fun u => hM u.1.1 u.1.prop

/-- The smallest minimum on a fixed compact interval is measurable in
the sample, starting from separate continuity and measurability. -/
theorem measurable_leftmost_minimum {S : Type*} [MeasurableSpace S]
    (H : S → ℝ → ℝ) {a b : ℝ} (hab : a ≤ b)
    (hC : ∀ z, ContinuousOn (H z) (Icc a b))
    (hM : ∀ t ∈ Icc a b, Measurable fun z => H z t) :
    ∃ sel : S → ℝ, Measurable sel ∧ ∀ z,
      sel z ∈ Icc a b ∧ IsMinOn (H z) (Icc a b) (sel z) ∧
      ∀ t ∈ Icc a b, IsMinOn (H z) (Icc a b) t → sel z ≤ t := by
  classical
  let K := Icc a b
  let m (z : S) := sInf (H z '' K)
  have ha : a ∈ K := ⟨le_rfl,hab⟩
  have hExt (z : S) : ∃ t ∈ K, H z t = m z ∧ IsMinOn (H z) K t := by
    obtain ⟨t,ht,hMin⟩ := isCompact_Icc.exists_isMinOn ⟨a,ha⟩ (hC z)
    have hIs : IsLeast (H z '' K) (H z t) := ⟨⟨t,ht,rfl⟩,by rintro y ⟨u,hu,rfl⟩; exact hMin hu⟩
    exact ⟨t,ht,hIs.csInf_eq.symm,hMin⟩
  let T (z : S) : Set ℝ := {t ∈ K | H z t = m z}
  have hLeast (z : S) : ∃ t, IsLeast (T z) t := by
    obtain ⟨t,ht,he,_⟩ := hExt z
    have hclamp (t : ℝ) : max a (min b t) ∈ K :=
      ⟨le_max_left _ _,max_le hab (min_le_left _ _)⟩
    have hCont : Continuous (fun t => H z (max a (min b t))) :=
      (hC z).comp_continuous (continuous_const.max (continuous_const.min continuous_id)) hclamp
    have heq : T z = K ∩ {t | H z (max a (min b t)) = m z} := by
      ext t
      constructor
      · rintro ⟨ht',hE⟩
        refine ⟨ht',?_⟩
        change H z (max a (min b t)) = m z
        rwa [min_eq_right ht'.2,max_eq_right ht'.1]
      · rintro ⟨ht',hE⟩
        refine ⟨ht',?_⟩
        change H z (max a (min b t)) = m z at hE
        rwa [min_eq_right ht'.2,max_eq_right ht'.1] at hE
    have hComp : IsCompact (T z) := by
      rw [heq]
      exact isCompact_Icc.inter_right (isClosed_eq hCont continuous_const)
    exact hComp.exists_isLeast ⟨t,ht,he⟩
  let sel (z : S) := Classical.choose (hLeast z)
  have hsel (z : S) : IsLeast (T z) (sel z) := Classical.choose_spec (hLeast z)
  have hselM (z : S) : sel z ∈ K ∧ H z (sel z) = m z ∧ IsMinOn (H z) K (sel z) := by
    obtain ⟨_,_,he,hMin⟩ := hExt z
    exact ⟨(hsel z).1.1,(hsel z).1.2,fun v hv => by
      rw [(hsel z).1.2,← he]
      exact hMin hv⟩
  refine ⟨sel,?_,fun z => ⟨(hselM z).1,(hselM z).2.2,fun t ht hMin =>
    (hsel z).2 ⟨ht,le_antisymm (by rw [← (hselM z).2.1]; exact hMin (hselM z).1)
      (by rw [← (hselM z).2.1]; exact (hselM z).2.2 ht)⟩⟩⟩
  apply measurable_of_Iic
  intro t
  by_cases ht : a ≤ t
  · let K' := Icc a (min b t)
    have hSub : K' ⊆ K := fun u hu => ⟨hu.1,hu.2.trans (min_le_left _ _)⟩
    have hCN : K'.Nonempty := ⟨a,le_rfl,le_min hab ht⟩
    let m' (z : S) := sInf (H z '' K')
    have hm : Measurable m := measurable_compact_minimum H isCompact_Icc ⟨a,ha⟩ hC hM
    have hm' : Measurable m' := measurable_compact_minimum H isCompact_Icc hCN
      (fun z => (hC z).mono hSub) (fun u hu => hM u (hSub hu))
    have he : sel ⁻¹' Iic t = {z | m' z = m z} := by
      ext z
      obtain ⟨v,hv,hMin⟩ := isCompact_Icc.exists_isMinOn hCN ((hC z).mono hSub)
      have hv' : H z v = m' z := (show IsLeast (H z '' K') (H z v) from
        ⟨⟨v,hv,rfl⟩,by rintro y ⟨w,hw,rfl⟩; exact hMin hw⟩).csInf_eq.symm
      change sel z ≤ t ↔ m' z = m z
      constructor
      · intro h
        have hz : sel z ∈ K' := ⟨(hselM z).1.1,le_min (hselM z).1.2 h⟩
        rw [← hv',← (hselM z).2.1]
        exact le_antisymm (hMin hz) ((hselM z).2.2 (hSub hv))
      · intro h
        exact ((hsel z).2 ⟨hSub hv,hv'.trans h⟩).trans (hv.2.trans (min_le_right _ _))
    rw [he]
    exact measurableSet_eq_fun hm' hm
  · have he : sel ⁻¹' Iic t = ∅ := by
      ext z
      simp only [mem_preimage,mem_Iic,mem_empty_iff_false,iff_false]
      exact fun h => ht ((hselM z).1.1.trans h)
    rw [he]
    exact MeasurableSet.empty

/-- The shallow calibration minimizes its observable certificate on a
fixed compact interval and selects the smallest global minimizer. -/
theorem adaptive_shallow_calibration {S W : Type*} [MeasurableSpace S] [MeasurableSpace W]
    (μ : Measure W) [IsProbabilityMeasure μ] (L : S → W → ℝ)
    (hL : Measurable fun p : S × W => L p.1 p.2)
    (hL0 : ∀ S w, 0 ≤ L S w) (hLI : ∀ S, Integrable (L S) μ)
    {s a c M : ℝ} (hs : 0 < s) (ha : 0 < a) (hc : 0 < c)
    (hM : 0 ≤ M) (hLM : ∀ S, (∫ w, L S w ∂μ) ≤ M) :
    let a₀ := 16*a^2
    let H (S : S) (l : ℝ) := freeEnergy μ (L S) (2*l*s)*(1+4*a^2/l)+c*l
    ∃ sel : S → ℝ, Measurable sel ∧ ∀ S,
      a₀ ≤ sel S ∧ (∀ l ≥ a₀, H S (sel S) ≤ H S l) ∧
      ∀ l ≥ a₀, H S l = H S (sel S) → sel S ≤ l := by
  intro a₀ H
  let b₀ := a₀+5*M/(4*c)
  have ha₀ : 0 < a₀ := by unfold a₀; positivity
  have hab : a₀ ≤ b₀ := le_add_of_nonneg_right (by positivity)
  have hMe (z : S) : Measurable (L z) := hL.comp (measurable_const.prodMk measurable_id)
  have hC (z : S) : ContinuousOn (H z) (Icc a₀ b₀) := by
    unfold H
    apply ContinuousOn.add _ (continuousOn_const.mul continuousOn_id)
    apply ContinuousOn.mul
    · exact (adaptive_freeEnergy_continuousOn μ (L z) (hMe z) (hL0 z) hs).mono
        fun _ hl => ha₀.trans_le hl.1
    exact continuousOn_const.add (continuousOn_const.div continuousOn_id
      (fun l hl => (ha₀.trans_le hl.1).ne'))
  have hm (l) : Measurable (fun z => H z l) := by
    unfold H
    exact ((freeEnergy_sample_measurable μ L hL (2*l*s)).mul_const _).add_const _
  obtain ⟨sel,hsel,hMin⟩ := measurable_leftmost_minimum H hab hC (fun l _ => hm l)
  refine ⟨sel,hsel,fun z => ⟨(hMin z).1.1,?_,?_⟩⟩
  · intro l hl
    rcases le_or_gt l b₀ with h | h
    · exact (hMin z).2.1 ⟨hl,h⟩
    have hl0 := ha₀.trans_le hl
    have hF := freeEnergy_nonneg μ (hMe z) (hL0 z) (by positivity : 0 < 2*l*s)
    have hH₀ : H z a₀ ≤ 5*M/4+c*a₀ := by
      have hF₀ := (freeEnergy_le_prior μ (hMe z) (hL0 z) (hLI z) (by positivity : 0 < 2*a₀*s)).trans (hLM z)
      have he : 1+4*a^2/a₀ = (5:ℝ)/4 := by unfold a₀; field_simp; norm_num
      unfold H
      rw [he]
      linarith only [hF₀]
    have hH : c*l ≤ H z l := by
      unfold H
      linarith only [mul_nonneg hF (show 0 ≤ 1+4*a^2/l by positivity)]
    have hb : c*b₀ = 5*M/4+c*a₀ := by unfold b₀; field_simp; ring
    have hStrict : c*b₀ < c*l := mul_lt_mul_of_pos_left h hc
    exact ((hMin z).2.1 ⟨le_rfl,hab⟩).trans (hH₀.trans (hb ▸ hStrict.le.trans hH))
  · intro l hl hEq
    rcases le_or_gt l b₀ with h | h
    · exact (hMin z).2.2 l ⟨hl,h⟩ (fun t ht => hEq.trans_le ((hMin z).2.1 ht))
    exact (hMin z).1.2.trans h.le

end
end NeuralGeneralization.Agnostic
