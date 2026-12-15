import NeuralGeneralization.AgnosticAdaptiveAbstract

/-! Adaptive calibration for a family of different parameter spaces.
Only the relative deviations on each energy ball need a countable
determining subclass. The common sample event involves no measure on the
index set. Each learner uses its own energy, output and parameter law. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set SquaredSampling Filter
open scoped BigOperators NNReal Topology

noncomputable section
set_option maxHeartbeats 1200000

/-- One countable subclass determines every relative deviation supremum
used for the given distribution and sample size. Equality of upper bounds
also covers an empty class. -/
def HasCountableDeviationClass {A X : Type*} [MeasurableSpace X]
    (D : Measure (X × ℝ)) (n : ℕ) (f : A → X → ℝ) : Prop :=
  ∃ U : Set A, U.Countable ∧ ∀ (S : Fin n → X × ℝ) (c : ℝ), 0 ≤ c →
    let dev (a : A) := risk D (f a) -
      (empiricalRisk S (f a) + c * Real.sqrt (empiricalRisk S (f a)))
    upperBounds (dev '' U) = upperBounds (range dev)

/-- Pointwise sequential approximation by a countable subclass suffices
on every ball where the square loss has a common almost sure bound. -/
theorem countable_deviation_of_pointwise {A X : Type*} [MeasurableSpace X]
    (D : Measure (X × ℝ)) [IsProbabilityMeasure D] (n : ℕ) (f : A → X → ℝ)
    (hf : ∀ a, Measurable (f a)) {b : ℝ}
    (hLoss : ∀ a, ∀ᵐ z ∂D, (f a z.1-z.2)^2 ≤ b)
    (U : Set A) (hU : U.Countable)
    (happrox : ∀ a, ∃ u : ℕ → U, ∀ x, Tendsto (fun j => f (u j) x) atTop (𝓝 (f a x))) :
    HasCountableDeviationClass D n f := by
  refine ⟨U,hU,?_⟩
  intro S c _ dev
  ext t
  constructor
  · intro ht v hv
    obtain ⟨a,rfl⟩ := hv
    obtain ⟨u,hu⟩ := happrox a
    have hloss (z : X × ℝ) : Tendsto (fun j => (f (u j) z.1-z.2)^2) atTop
        (𝓝 ((f a z.1-z.2)^2)) := ((hu z.1).sub tendsto_const_nhds).pow 2
    have hR : Tendsto (fun j => risk D (f (u j))) atTop (𝓝 (risk D (f a))) := by
      unfold risk
      apply tendsto_integral_of_dominated_convergence (fun _ => b)
      · exact fun j => ((((hf (u j)).comp measurable_fst).sub measurable_snd).pow_const
          2).aestronglyMeasurable
      · exact integrable_const _
      · intro j
        filter_upwards [hLoss (u j)] with z hz
        rwa [Real.norm_of_nonneg (sq_nonneg _)]
      · exact Eventually.of_forall hloss
    have hF : Tendsto (fun j => empiricalRisk S (f (u j))) atTop
        (𝓝 (empiricalRisk S (f a))) := by
      unfold empiricalRisk
      exact (tendsto_finsetSum _ (fun i _ => hloss (S i))).div_const _
    have hdev : Tendsto (fun j => dev (u j)) atTop (𝓝 (dev a)) :=
      hR.sub (hF.add (tendsto_const_nhds.mul hF.sqrt))
    exact le_of_tendsto hdev (Eventually.of_forall fun j => ht ⟨_,(u j).property,rfl⟩)
  · intro ht v hv
    obtain ⟨a,_,rfl⟩ := hv
    exact ht ⟨a,rfl⟩

/-- The empirical covers restrict to the countable subclass. The supremum
identity then extends the bound to all predictors on the same event. -/
theorem iid_uniform_square_loss_deviation_determined {A X : Type*} [MeasurableSpace X]
    (D : Measure (X × ℝ)) [IsProbabilityMeasure D] (f : A → X → ℝ)
    (hf : ∀ a, Measurable (f a)) {n : ℕ} (hn : 0 < n)
    {B κ b u : ℝ} (hB : 0 < B) (hκ : B ≤ κ) (hb : 0 < b) (hB_b : B ≤ Real.sqrt b)
    (hu : 1 ≤ u) (hAmp : ∀ a x, |f a x| ≤ B)
    (hRad : ∀ m : ℕ, 0 < m → m ≤ n+n → ∀ x : Fin m → X, absoluteRad f x ≤ κ/Real.sqrt m)
    (hLoss : ∀ a, ∀ᵐ z ∂D, (f a z.1-z.2)^2 ≤ b)
    (hDet : HasCountableDeviationClass D n f) :
    let j := Nat.clog 2 (n+n)
    let c := squareLossDeviation n κ b u
    let E : Set (Fin n → X × ℝ) := {S | ∃ a,
      empiricalRisk S (f a)+c*Real.sqrt (empiricalRisk S (f a))+2*c^2 < risk D (f a)}
    MeasurableSet E ∧ (iid D n).real E ≤ 2*((j:ℝ)+1)^2*Real.exp (-u) := by
  classical
  intro j c E
  obtain ⟨U,hCount,hDet⟩ := hDet
  letI : Countable U := hCount.to_subtype
  have hc : 0 ≤ c := by
    unfold c squareLossDeviation squareLossComplexityRadius
    positivity [hB.le.trans hκ,zero_le_one.trans hu]
  let P (S : Fin n → X × ℝ) (a : A) :=
    empiricalRisk S (f a)+c*Real.sqrt (empiricalRisk S (f a))+2*c^2 < risk D (f a)
  have he : E = {S | ∃ a : U, P S a} := by
    ext S
    constructor
    · rintro ⟨a,ha⟩
      by_contra h
      let dev (w : A) := risk D (f w) -
        (empiricalRisk S (f w) + c * Real.sqrt (empiricalRisk S (f w)))
      have hUpper : 2*c^2 ∈ upperBounds (dev '' U) := by
        rintro _ ⟨w,hw,rfl⟩
        exact sub_le_iff_le_add'.mpr (not_lt.mp (fun hbad => h ⟨⟨w,hw⟩,hbad⟩))
      have hFull : 2*c^2 ∈ upperBounds (range dev) := (hDet S c hc) ▸ hUpper
      exact ha.not_ge (sub_le_iff_le_add'.mp (hFull ⟨a,rfl⟩))
    · rintro ⟨a,ha⟩
      exact ⟨a,ha⟩
  rw [he]
  constructor
  · simp only [Set.setOf_exists]
    apply MeasurableSet.iUnion
    intro a
    have hM : Measurable (fun z : X × ℝ => (f a z.1-z.2)^2) :=
      (((hf a).comp measurable_fst).sub measurable_snd).pow_const 2
    have hM' : Measurable fun S : Fin n → X × ℝ => empiricalRisk S (f a) :=
      averageLoss_measurable hM
    exact measurableSet_lt ((hM'.add ((Real.continuous_sqrt.measurable.comp hM').const_mul c)).add_const
      (2*c^2)) measurable_const
  · have hCover : HasEmpiricalSquareLossCover f n B κ :=
      hasEmpiricalSquareLossCover_of_absoluteRad f hn hB hκ hAmp hRad
    exact iid_uniform_square_loss_deviation_of_cover D (fun a : U => f a) (fun a => hf a)
      hn hB hκ hb hB_b hu (fun a => hAmp a)
      (fun index => hCover (fun a => (index a).val)) (fun a => hLoss a)

namespace AdaptiveDetermined

private theorem adaptive_stat_one_shell {A X : Type*}
    [MeasurableSpace X] (D : Measure (X × ℝ)) [IsProbabilityMeasure D]
    (hY : ∀ᵐ z ∂D, |z.2| ≤ 1)
    (f : A → X → ℝ) (Q : A → ℝ) (hf : ∀ a, Measurable (f a)) (hQ : ∀ a, 0 ≤ Q a)
    {r n J : ℕ} (hn : 0 < n) {V κ δ q : ℝ} (hV : 1 ≤ V) (hq : 1 ≤ q)
    (hδ : 0 < δ) (hδ1 : δ ≤ 1)
    (hAmp : ∀ a x, |f a x| ≤ V*(1+Q a)^((r:ℝ)/2))
    (hRad : ∀ m : ℕ, 0 < m → m ≤ n+n → ∀ x : Fin m → X,
      absoluteRad (fun a : {a // Q a ≤ q} => f a) x ≤ κ*(1+q)^((r:ℝ)/2)/Real.sqrt m)
    (hDet : HasCountableDeviationClass D n (fun a : {a // Q a ≤ q} => f a)) :
    let c := squareLossDeviation n (max κ V) ((V+1)^2) (squareLossShellConfidence n J δ)
    ∃ E : Set (Fin n → X × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ/(2*((J:ℝ)+1)) ∧
      ∀ S ∉ E, ∀ a, Q a ≤ q → risk D (f a) ≤
        empiricalRisk S (f a)+c*(1+q)^((r:ℝ)/2)*Real.sqrt (empiricalRisk S (f a))+
          2*(c*(1+q)^((r:ℝ)/2))^2 := by
  intro c
  let W := {a : A // Q a ≤ q}
  let t := (1+q)^((r:ℝ)/2)
  let b := ((1+V)*t)^2
  let u := squareLossShellConfidence n J δ
  let c' := squareLossDeviation n (max κ V*t) b u
  have hV0 : 0 < V := zero_lt_one.trans_le hV
  have ht : 1 ≤ t := Real.one_le_rpow (by linarith only [hq]) (by positivity)
  have ht0 : 0 < t := zero_lt_one.trans_le ht
  have hb : 0 < b := by unfold b; positivity
  have he : c' = c*t := by
    unfold c' c b u
    rw [show V+1=1+V by ring,square_loss_deviation_scale ht0.le,mul_comm]
  have hOut (a : W) (x : X) : |f a x| ≤ V*t := (hAmp a x).trans
    (mul_le_mul_of_nonneg_left (Real.rpow_le_rpow (by positivity [hQ a])
      (add_le_add_right a.prop 1) (by positivity)) hV0.le)
  have hB : V*t ≤ max κ V*t := mul_le_mul_of_nonneg_right (le_max_right _ _) ht0.le
  have hBb : V*t ≤ Real.sqrt b := by
    unfold b
    rw [Real.sqrt_sq (by positivity)]
    nlinarith only [ht]
  have hLoss (a : W) : ∀ᵐ z ∂D, (f a z.1-z.2)^2 ≤ b := by
    filter_upwards [hY] with z hz
    have h := (abs_sub (f a z.1) z.2).trans (add_le_add (hOut a z.1) hz)
    have h' : |f a z.1-z.2| ≤ (1+V)*t := h.trans (by nlinarith only [ht])
    simpa only [b,sq_abs] using pow_le_pow_left₀ (abs_nonneg _) h' 2
  obtain ⟨hu,huTail⟩ := square_loss_shell_confidence_tail (n := n) (J := J) hδ hδ1
  have h := iid_uniform_square_loss_deviation_determined D (fun a : W => f a) (fun a => hf a)
    hn (mul_pos hV0 ht0) hB hb hBb hu hOut (fun m hm hmn x => (hRad m hm hmn x).trans
      (div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_right (le_max_left _ _) ht0.le) (Real.sqrt_nonneg _)))
      hLoss hDet
  let E : Set (Fin n → X × ℝ) := {S | ∃ a : W, empiricalRisk S (f a)+c'*Real.sqrt (empiricalRisk S (f a))+
    2*c'^2 < risk D (f a)}
  change MeasurableSet E ∧ _ at h
  refine ⟨E,h.1,h.2.trans huTail,?_⟩
  intro S hS a ha
  have hA := not_lt.mp (fun hh => hS ⟨⟨a,ha⟩,hh⟩ : ¬ empiricalRisk S (f a)+c'*Real.sqrt (empiricalRisk S (f a))+
    2*c'^2 < risk D (f a))
  rwa [he] at hA

/-- The deterministic capacity shells give a single event for the
adaptive posterior. The same event works for all learner indices
included in the parameter space. -/
private theorem adaptive_statistical_event {A X : Type*}
    [MeasurableSpace X] (D : Measure (X × ℝ)) [IsProbabilityMeasure D]
    (hY : ∀ᵐ z ∂D, |z.2| ≤ 1)
    (f : A → X → ℝ) (Q : A → ℝ) (hf : ∀ a, Measurable (f a)) (hQ : ∀ a, 0 ≤ Q a)
    {r n J : ℕ} (hn : 0 < n) {V κ δ : ℝ} (hV : 1 ≤ V) (hδ : 0 < δ) (hδ1 : δ ≤ 1)
    (hAmp : ∀ a x, |f a x| ≤ V*(1+Q a)^((r:ℝ)/2))
    (hRad : ∀ q : ℝ, 1 ≤ q → ∀ m : ℕ, 0 < m → m ≤ n+n → ∀ x : Fin m → X,
      absoluteRad (fun a : {a // Q a ≤ q} => f a) x ≤ κ*(1+q)^((r:ℝ)/2)/Real.sqrt m)
    (hDet : ∀ q : ℝ, 1 ≤ q → HasCountableDeviationClass D n (fun a : {a // Q a ≤ q} => f a)) :
    let aₙ := adaptiveStatDeviation r n J V κ δ
    ∃ E : Set (Fin n → X × ℝ), MeasurableSet E ∧ 1-δ ≤ (iid D n).real E ∧
      ∀ S ∈ E, ∀ a, Q a ≤ (2:ℝ)^J → risk D (f a) ≤
        empiricalRisk S (f a)+aₙ*Real.sqrt (empiricalRisk S (f a))*(1+Q a)^((r:ℝ)/2)+
          aₙ^2*(1+Q a)^r := by
  classical
  intro aₙ
  let p := (r:ℝ)/2
  let c := squareLossDeviation n (max κ V) ((V+1)^2) (squareLossShellConfidence n J δ)
  have hκ : 0 ≤ max κ V := (zero_le_one.trans hV).trans (le_max_right _ _)
  have hc : 0 ≤ c := by unfold c squareLossDeviation squareLossComplexityRadius; positivity
  have hp : 0 ≤ p := by unfold p; positivity
  have hK (j : Fin (J+1)) : 1 ≤ (2:ℝ)^(j:ℕ) := one_le_pow₀ (by norm_num)
  choose E hMe hμ hShell using fun j : Fin (J+1) =>
    adaptive_stat_one_shell (r := r) (J := J) D hY f Q hf hQ hn hV (hK j) hδ hδ1 hAmp
      (hRad _ (hK j)) (hDet _ (hK j))
  let Bad := ⋃ j, E j
  have hBad : MeasurableSet Bad := MeasurableSet.iUnion hMe
  have hBnd : (iid D n).real Bad ≤ δ/2 := by
    calc
      _ ≤ ∑ j, (iid D n).real (E j) := measureReal_iUnion_fintype_le E
      _ ≤ ∑ _j : Fin (J+1), δ/(2*((J:ℝ)+1)) := Finset.sum_le_sum (fun j _ => hμ j)
      _ = _ := by
        simp only [Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul,Nat.cast_add,Nat.cast_one]
        have hJ : 0 < (J:ℝ)+1 := by positivity
        field_simp
  refine ⟨Badᶜ,hBad.compl,?_,?_⟩
  · rw [probReal_compl_eq_one_sub hBad]
    linarith only [hδ,hBnd]
  intro S hS a ha
  have hIndex : ∃ j : Fin (J+1), Q a ≤ (2:ℝ)^(j:ℕ) ∧ 1+(2:ℝ)^(j:ℕ) ≤ 2*(1+Q a) := by
    rcases le_or_gt (Q a) 1 with h | h
    · refine ⟨⟨0,Nat.succ_pos J⟩,by simpa only [pow_zero] using h, ?_⟩
      change 1+(2:ℝ)^0 ≤ _
      linarith only [hQ a,pow_zero (2:ℝ)]
    obtain ⟨j,hj,hjQ,hj2⟩ := real_dyadic_shell h ha
    have hCeil : ⌈(2:ℝ)^J⌉₊ = 2^J := by exact_mod_cast (Nat.ceil_natCast (2^J))
    rw [hCeil,Nat.clog_pow 2 J (by decide)] at hj
    exact ⟨⟨j,by omega⟩,hjQ,by linarith only [hj2]⟩
  obtain ⟨j,hjQ,hj2⟩ := hIndex
  have hNet := hShell j S (fun hj => hS (mem_iUnion.mpr ⟨j,hj⟩)) a hjQ
  let F := empiricalRisk S (f a)
  let K := (2:ℝ)^(j:ℕ)
  have hP := Real.rpow_le_rpow (show 0 ≤ 1+K by unfold K; positivity) hj2 hp
  rw [Real.mul_rpow (by norm_num : 0 ≤ (2:ℝ)) (by positivity [hQ a])] at hP
  have hA : (2:ℝ)^p*(2*c) ≤ aₙ := le_max_right _ _
  have hC : 2*(c*(1+K)^p) ≤ aₙ*(1+Q a)^p := by
    have h₁ := mul_le_mul_of_nonneg_left hP (show 0 ≤ 2*c by positivity)
    have h₂ := mul_le_mul_of_nonneg_right hA (show 0 ≤ (1+Q a)^p by positivity [hQ a])
    nlinarith only [h₁,h₂]
  have hLin := mul_le_mul_of_nonneg_right hC (Real.sqrt_nonneg F)
  have hSq := pow_le_pow_left₀ (show 0 ≤ 2*(c*(1+K)^p) by positivity) hC 2
  rw [mul_pow (2:ℝ),mul_pow aₙ,← Real.rpow_mul_natCast (by positivity [hQ a]),
    show p*(↑(2:ℕ):ℝ) = r by unfold p; norm_num,Real.rpow_natCast] at hSq
  have h₁ : 0 ≤ c*(1+K)^p*Real.sqrt F := by positivity
  have h₂ : 0 ≤ (c*(1+K)^p)^2 := sq_nonneg _
  change risk D (f a) ≤ F+c*(1+K)^p*Real.sqrt F+2*(c*(1+K)^p)^2 at hNet
  nlinarith only [hNet,hLin,hSq,h₁,h₂]

private theorem adaptive_stat_floor {r n : ℕ} (hn : 0 < n)
    {M V D₀ κ δ : ℝ} :
    let a := adaptiveStatCoefficient r n M V D₀ κ δ
    0 < a ∧ (n:ℝ)⁻¹ ≤ a^2 := by
  intro a
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have h : (Real.sqrt (n:ℝ))⁻¹ ≤ a := le_max_left _ _
  have h₀ : 0 < (Real.sqrt (n:ℝ))⁻¹ := inv_pos.mpr (Real.sqrt_pos_of_pos hnR)
  have hp := pow_le_pow_left₀ h₀.le h 2
  rw [inv_pow,Real.sq_sqrt hnR.le] at hp
  exact ⟨h₀.trans_le h,hp⟩

/-- A simultaneous sample event for all predictors through the specified cutoff. -/
theorem adaptive_sample_event {W X : Type*}
    [MeasurableSpace X] (D : Measure (X × ℝ)) [IsProbabilityMeasure D]
    (hY : ∀ᵐ z ∂D, |z.2| ≤ 1)
    (f : W → X → ℝ) (Q : W → ℝ) (hf : ∀ w, Measurable (f w)) (hQ0 : ∀ w, 0 ≤ Q w)
    {r n : ℕ} (hn : 0 < n) {M V D₀ κ δ : ℝ} (hV : 1 ≤ V)
    (hδ : 0 < δ) (hδ1 : δ ≤ 1)
    (hAmp : ∀ w x, |f w x| ≤ V*(1+Q w)^((r:ℝ)/2))
    (hRad : ∀ q : ℝ, 1 ≤ q → ∀ m : ℕ, 0 < m → m ≤ n+n → ∀ x : Fin m → X,
      absoluteRad (fun w : {w // Q w ≤ q} => f w) x ≤ κ*(1+q)^((r:ℝ)/2)/Real.sqrt m)
    (hDet : ∀ q : ℝ, 1 ≤ q → HasCountableDeviationClass D n (fun a : {a // Q a ≤ q} => f a)) :
    let K := adaptiveTailCutoff r n V D₀
    let a := adaptiveStatCoefficient r n M V D₀ κ δ
    ∃ E : Set (Fin n → X × ℝ), MeasurableSet E ∧ 1-δ ≤ (iid D n).real E ∧
      ∀ S ∈ E, (∀ i, |(S i).2| ≤ 1) ∧
        ∀ w, Q w ≤ 2*M*(n:ℝ)+K+1 →
          risk D (f w) ≤ empiricalRisk S (f w)+a*Real.sqrt (empiricalRisk S (f w))*(1+Q w)^((r:ℝ)/2)+
            a^2*(1+Q w)^r := by
  intro K a
  let J := adaptiveStatShellCount r n M V D₀
  obtain ⟨E,hE,hP,hStat⟩ := adaptive_statistical_event (r := r) (J := J) D hY f Q hf hQ0
    hn hV hδ hδ1 hAmp hRad hDet
  let C : Set (Fin n → X × ℝ) := {S | ∀ i, |(S i).2| ≤ 1}
  have hC : MeasurableSet C := by
    have he : C = ⋂ i : Fin n, {S | |(S i).2| ≤ 1} := by ext S; simp [C]
    rw [he]
    exact MeasurableSet.iInter fun i => measurableSet_le
      (measurable_snd.comp (measurable_pi_apply i)).abs measurable_const
  have hCae : ∀ᵐ S ∂iid D n, S ∈ C := by
    change ∀ᵐ S ∂iid D n, ∀ i, |(S i).2| ≤ 1
    rw [ae_all_iff]
    exact fun i => (measurePreserving_eval (fun _ : Fin n => D) i).quasiMeasurePreserving.ae hY
  have hEq : (E ∩ C : Set (Fin n → X × ℝ)) =ᵐ[iid D n] E := by
    filter_upwards [hCae] with S hS
    change (S ∈ E ∩ C) = (S ∈ E)
    simp only [mem_inter_iff,hS,and_true]
  refine ⟨E ∩ C,hE.inter hC,?_ ,?_⟩
  · rwa [measureReal_congr hEq]
  · intro S ⟨hS,hY⟩
    refine ⟨hY,fun w hw => hStat S hS w (hw.trans ?_)⟩
    have hCeil : (⌈2*M*(n:ℝ)+K+2⌉₊:ℝ) ≤ (2:ℝ)^J := by
      exact_mod_cast (show ⌈2*M*(n:ℝ)+K+2⌉₊ ≤ 2^J from
        Nat.le_pow_clog (b := 2) (by decide) ⌈2*M*(n:ℝ)+K+2⌉₊)
    have hCap := (Nat.le_ceil (2*M*(n:ℝ)+K+2)).trans hCeil
    linarith only [hCap]

/-- The union of the energy balls across the whole learner family. An
index may have its own parameter type and its own energy function. -/
abbrev energyBall {I : Type*} {W : I → Type*}
    (Q : ∀ i, W i → ℝ) (q : ℝ) :=
  {p : (Σ i, W i) // Q p.1 p.2 ≤ q}

def ballScore {I X : Type*} {W : I → Type*}
    (f : ∀ i, W i → X → ℝ) (Q : ∀ i, W i → ℝ) (q : ℝ) (p : energyBall Q q) : X → ℝ :=
  f p.val.1 p.val.2

/-- On the union of the energy balls, a countable pointwise sequentially
dense subclass suffices. The loss envelope follows from the amplitude
bound and the label bound. -/
theorem ballScore_determined_of_pointwise {I X : Type*} {W : I → Type*} [MeasurableSpace X]
    (D : Measure (X × ℝ)) [IsProbabilityMeasure D] (hY : ∀ᵐ z ∂D, |z.2| ≤ 1)
    (n : ℕ) (f : ∀ i, W i → X → ℝ) (Q : ∀ i, W i → ℝ) (hQ0 : ∀ i w, 0 ≤ Q i w)
    (hf : ∀ i w, Measurable (f i w)) {r : ℕ} {V : ℝ} (hV : 1 ≤ V)
    (hAmp : ∀ i w x, |f i w x| ≤ V*(1+Q i w)^((r:ℝ)/2))
    (hSeq : ∀ q : ℝ, 1 ≤ q → ∃ U : Set (energyBall Q q), U.Countable ∧
       ∀ a : energyBall Q q, ∃ u : ℕ → U, ∀ x,
         Tendsto (fun j => ballScore f Q q (u j) x) atTop (𝓝 (ballScore f Q q a x))) :
    ∀ q : ℝ, 1 ≤ q → HasCountableDeviationClass D n (ballScore f Q q) := by
  intro q hq
  obtain ⟨U,hU,hu⟩ := hSeq q hq
  refine countable_deviation_of_pointwise D n (ballScore f Q q) (fun a => hf a.val.1 a.val.2)
    (b := (V*(1+q)^((r:ℝ)/2)+1)^2) ?_ U hU hu
  intro a
  filter_upwards [hY] with z hz
  have hpred : |ballScore f Q q a z.1| ≤ V*(1+q)^((r:ℝ)/2) :=
    (hAmp a.val.1 a.val.2 z.1).trans (mul_le_mul_of_nonneg_left
      (Real.rpow_le_rpow (by positivity [hQ0 a.val.1 a.val.2])
        (add_le_add_right a.property 1) (by positivity)) (zero_le_one.trans hV))
  have h := (abs_sub (ballScore f Q q a z.1) z.2).trans (add_le_add hpred hz)
  simpa only [sq_abs] using pow_le_pow_left₀ (abs_nonneg _) h 2

section
variable {I X : Type*} {W : I → Type*} [MeasurableSpace X]
variable (D : Measure (X × ℝ)) [IsProbabilityMeasure D] (hY : ∀ᵐ z ∂D, |z.2| ≤ 1)
variable (f : ∀ i, W i → X → ℝ) (Q : ∀ i, W i → ℝ) (hQ0 : ∀ i w, 0 ≤ Q i w)
variable {r n : ℕ} (hn : 0 < n) {M V D₀ κ δ : ℝ}
  (hV : 1 ≤ V) (hδ : 0 < δ) (hδ1 : δ ≤ 1)
variable (hAmp : ∀ i w x, |f i w x| ≤ V*(1+Q i w)^((r:ℝ)/2))
  (hRad : ∀ q : ℝ, 1 ≤ q → ∀ m : ℕ, 0 < m → m ≤ n+n → ∀ x : Fin m → X,
    absoluteRad (ballScore f Q q) x ≤ κ*(1+q)^((r:ℝ)/2)/Real.sqrt m)
  (hDet : ∀ q : ℝ, 1 ≤ q → HasCountableDeviationClass D n (ballScore f Q q))

include hY hQ0 hn hV hδ hδ1 hAmp hRad hDet

/-- Lemma `lem:stat-event`. One event applies to the entire family,
regardless of the cardinality of the index set. -/
theorem adaptive_family_event (hpred : ∀ i w, Measurable (f i w)) :
    let K := adaptiveTailCutoff r n V D₀
    let a := adaptiveStatCoefficient r n M V D₀ κ δ
    ∃ E : Set (Fin n → X × ℝ), MeasurableSet E ∧ 1-δ ≤ (iid D n).real E ∧
      ∀ S ∈ E, (∀ j, |(S j).2| ≤ 1) ∧ ∀ i (w : W i), Q i w ≤ 2*M*(n:ℝ)+K+1 →
        risk D (f i w) ≤ empiricalRisk S (f i w) +
          a*Real.sqrt (empiricalRisk S (f i w))*(1+Q i w)^((r:ℝ)/2) + a^2*(1+Q i w)^r := by
  intro K a
  obtain ⟨E,hE,hP,hgood⟩ := adaptive_sample_event (M := M) (D₀ := D₀)
    D hY (fun p : Σ i, W i => f p.1 p.2) (fun p => Q p.1 p.2)
    (fun p => hpred p.1 p.2) (fun p => hQ0 p.1 p.2) hn hV hδ hδ1
    (fun p => hAmp p.1 p.2) hRad hDet
  exact ⟨E,hE,hP,fun S hS => ⟨(hgood S hS).1,fun i w => (hgood S hS).2 ⟨i,w⟩⟩⟩

variable [∀ i, MeasurableSpace (W i)]
  (hf : ∀ i, Measurable fun p : W i × X => f i p.1 p.2)
  (hQ : ∀ i, Measurable (Q i)) (hD₀ : 0 ≤ D₀)
  (priors : ∀ i, AdaptiveGaussianPrior (Q i) D₀)
  (hPriorMean : ∀ i (S : BoundedRegressionSample X n),
    (∫ w, empiricalRisk S.1 (f i w) ∂(priors i).law) ≤ M)

include hf hQ hD₀ hPriorMean

/-- Adaptive calibration, Theorem `thm:deep-abstract`, with the
checked square-loss calibration and a common event for the family. -/
theorem adaptive_deep_family (hr : 2 ≤ r) :
    let K := adaptiveTailCutoff r n V D₀
    let a := adaptiveStatCoefficient r n M V D₀ κ δ
    let c := adaptiveCertificateCost D₀
    let F (i : I) (S : BoundedRegressionSample X n) (l : ℝ) :=
      freeEnergy (priors i).law (fun w => empiricalRisk S.1 (f i w)) (2*l*(priors i).scale)
    ∃ (sel : I → BoundedRegressionSample X n → ℝ) (E : Set (Fin n → X × ℝ)),
      (∀ i, Measurable (sel i)) ∧ MeasurableSet E ∧ 1-δ ≤ (iid D n).real E ∧
      (n:ℝ)⁻¹ ≤ 256*a^2*(K+1)^(r-1) ∧
      (∀ i S, 0 < sel i S ∧ 256*a^2*(K+1)^(r-1) ≤ sel i S ∧
        (sel i S)^r = 256*a^2*(2*F i S (sel i S)+(sel i S)*(K+1))^(r-1) ∧
        ∀ t > 0, t^r = 256*a^2*(2*F i S t+t*(K+1))^(r-1) → t = sel i S) ∧
      (∀ S ∈ E, (∀ j, |(S j).2| ≤ 1) ∧ ∀ i (w : W i), Q i w ≤ 2*M*(n:ℝ)+K+1 →
        risk D (f i w) ≤ empiricalRisk S (f i w) +
          a*Real.sqrt (empiricalRisk S (f i w))*(1+Q i w)^((r:ℝ)/2) + a^2*(1+Q i w)^r) ∧
      ∀ (S : BoundedRegressionSample X n), S.1 ∈ E → ∀ i,
        let l := sel i S
        let π := gibbs (priors i).law (fun w => empiricalRisk S.1 (f i w)) (2*l*(priors i).scale)
        let C := F i S l+c*l+((n:ℝ)^4)⁻¹
        (∫ w, risk D (f i w) ∂π) ≤ C ∧ risk D (rawMean π (f i)) ≤ C ∧
        ∀ u ≥ 0, ∀ A ≥ 0, F i S l ≤ u+l*A →
          let B := 2*A+K+1+c
          let C' := u+adaptiveDeepConstant r*(B*u^(1-(r:ℝ)⁻¹)*a^(2/(r:ℝ))+B^r*a^2)+((n:ℝ)^4)⁻¹
          (∫ w, risk D (f i w) ∂π) ≤ C' ∧ risk D (rawMean π (f i)) ≤ C' := by
  classical
  intro K a c F
  let L (i : I) (S : BoundedRegressionSample X n) (w : W i) := empiricalRisk S.1 (f i w)
  have hL (i : I) : Measurable fun p : BoundedRegressionSample X n × W i => L i p.1 p.2 := by
    have hinc : Measurable (fun p : BoundedRegressionSample X n × W i => (p.1.1,p.2)) :=
      (measurable_subtype_coe.comp measurable_fst).prodMk measurable_snd
    have h := (adaptive_empiricalRisk_joint_measurable (n := n) (f i) (hf i)).comp hinc
    exact h
  have hLM (i : I) (S : BoundedRegressionSample X n) : Measurable (L i S) := by
    have hz : Measurable (fun w : W i => (S,w)) := measurable_const.prodMk measurable_id
    have h := (hL i).comp hz
    exact h
  have hL0 (i : I) (S : BoundedRegressionSample X n) (w : W i) : 0 ≤ L i S w :=
    div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) (Nat.cast_nonneg _)
  have hr0 : 0 < r := by omega
  letI (i : I) : IsProbabilityMeasure (priors i).law := (priors i).probability
  have hMom (i : I) := adaptive_prior_energy_moments (priors i).law (Q i) (hQ i) (priors i).degrees r
    (priors i).scale_pos (priors i).scale_le_one (priors i).budget hr0 (priors i).energy_law
  have hPower (i : I) : Integrable (fun w => 1+(Q i w)^r) (priors i).law :=
    adaptive_prior_power_integrable (priors i).law (Q i) (hQ i) (hQ0 i) r (priors i).scale_pos (hMom i).2.2.1
  have hLI (i : I) (S : BoundedRegressionSample X n) : Integrable (L i S) (priors i).law := by
    apply ((hPower i).const_mul (adaptiveRiskBudget r V)).mono' (hLM i S).aestronglyMeasurable
    refine ae_of_all _ fun w => ?_
    rw [Real.norm_of_nonneg (hL0 i S w)]
    exact adaptive_empiricalRisk_envelope hn S.1 S.2 (f i) (Q i) (hQ0 i) hr0 (hAmp i) w
  obtain ⟨ha,haFloor⟩ := adaptive_stat_floor (r := r) hn (M := M) (V := V) (D₀ := D₀) (κ := κ) (δ := δ)
  have hK : 0 < K := adaptive_cutoff_pos hn hD₀
  choose sel hMe hRoot using fun i : I =>
    adaptive_deep_calibration (priors i).law (L i) (hL i) (hL0 i) (hLI i) hr (priors i).scale_pos ha (by positivity : 0 < K+1)
  obtain ⟨E,hE,hProb,hEvt⟩ := adaptive_family_event (M := M) (D₀ := D₀)
    D hY f Q hQ0 hn hV hδ hδ1 hAmp hRad hDet
    (fun i w => (hf i).comp (measurable_const.prodMk measurable_id))
  have hFloor : (n:ℝ)⁻¹ ≤ 256*a^2*(K+1)^(r-1) := by
    have hbase : (1:ℝ) ≤ (K+1)^(r-1) := one_le_pow₀ (by linarith only [hK])
    have hbase' := mul_le_mul_of_nonneg_left hbase (show 0 ≤ 256*a^2 by positivity)
    nlinarith only [haFloor,hbase',sq_nonneg a]
  refine ⟨sel,E,hMe,hE,hProb,hFloor,hRoot,hEvt,?_⟩
  intro S hSE i l π C
  obtain ⟨hl,hlow,hEq,_⟩ := hRoot i S
  have hln : l⁻¹ ≤ (n:ℝ) := by
    have hl' : (n:ℝ)⁻¹ ≤ l := hFloor.trans hlow
    have hp : 0 < ((n:ℝ)⁻¹) := inv_pos.mpr (Nat.cast_pos.mpr hn)
    exact (inv_anti₀ hp hl').trans_eq (inv_inv _)
  have hLog : Real.log (∫ w, Real.exp (Q i w/(4*((priors i).scale:ℝ))) ∂(priors i).law) ≤
      D₀*Real.log 2/(2*((priors i).scale:ℝ)) := by
    rw [(hMom i).2.1]
    have hs := (priors i).scale_pos
    apply (le_div_iff₀ (by positivity)).2
    nlinarith only [mul_le_mul_of_nonneg_right (priors i).budget
      (Real.log_nonneg (by norm_num : (1:ℝ) ≤ 2))]
  have hR0 (w : W i) : 0 ≤ risk D (f i w) := integral_nonneg fun _ => sq_nonneg _
  have hCert := adaptive_deep_certificate_from_event (priors i).law (L i S) (Q i) (fun w => risk D (f i w))
    (hLM i S) (hQ i) (adaptive_risk_measurable D (f i) (hf i)) (hL0 i S) (hQ0 i) hR0 (hLI i S) hr hn ha.le
    (priors i).scale_pos (priors i).scale_le_one hl hln (priors i).budget (hPriorMean i S)
    (hMom i).1 hLog (hMom i).2.2.1 (hMom i).2.2.2
    (adaptive_risk_envelope D hY (f i) (Q i) (hQ0 i) hr0 (hAmp i)) hEq ((hEvt S.1 hSE).2 i)
  letI : IsProbabilityMeasure π := gibbs_probability _ (hLM i S) (hL0 i S)
    (by positivity [(priors i).scale_pos] : 0 < 2*l*((priors i).scale:ℝ))
  have hMean := adaptive_rawMean_risk_le π D hY (f i) (hf i) (Q i) (hQ0 i) hr0 (hAmp i)
    (integrable_gibbs _ (hLM i S) (hL0 i S) (by positivity [(priors i).scale_pos]) (hPower i))
  refine ⟨hCert,hMean.trans hCert,?_⟩
  intro u hu A hA hComp B C'
  have hF₀ : 0 ≤ F i S l := freeEnergy_nonneg _ (hLM i S) (hL0 i S) (by positivity [(priors i).scale_pos])
  have hc : 0 ≤ c := by
    unfold c adaptiveCertificateCost
    positivity [Real.log_nonneg (by norm_num : (1:ℝ) ≤ 2)]
  have hC := adaptive_deep_comparison hr hl ha hF₀ (by positivity : 0 < K+1) hu hA hc hEq hComp
  have hCert' : (∫ w, risk D (f i w) ∂π) ≤ C' := hCert.trans (add_le_add hC (le_refl _))
  exact ⟨hCert',hMean.trans hCert'⟩

/-- Adaptive calibration, Theorem `thm:shallow-abstract`. Its
certificate holds for every allowed temperature on the common event. -/
theorem adaptive_shallow_family (hr : r = 1) :
    let K := adaptiveTailCutoff r n V D₀
    let a := adaptiveStatCoefficient r n M V D₀ κ δ
    let c := adaptiveCertificateCost D₀
    let F (i : I) (S : BoundedRegressionSample X n) (l : ℝ) :=
      freeEnergy (priors i).law (fun w => empiricalRisk S.1 (f i w)) (2*l*(priors i).scale)
    let H (i : I) (S : BoundedRegressionSample X n) (l : ℝ) := F i S l*(1+4*a^2/l)+c*l
    ∃ (sel : I → BoundedRegressionSample X n → ℝ) (E : Set (Fin n → X × ℝ)),
      (∀ i, Measurable (sel i)) ∧ MeasurableSet E ∧ 1-δ ≤ (iid D n).real E ∧
      (∀ i S, 16*a^2 ≤ sel i S ∧ (∀ l ≥ 16*a^2, H i S (sel i S) ≤ H i S l) ∧
        ∀ l ≥ 16*a^2, H i S l = H i S (sel i S) → sel i S ≤ l) ∧
      (∀ S ∈ E, (∀ j, |(S j).2| ≤ 1) ∧ ∀ i (w : W i), Q i w ≤ 2*M*(n:ℝ)+K+1 →
        risk D (f i w) ≤ empiricalRisk S (f i w) +
          a*Real.sqrt (empiricalRisk S (f i w))*(1+Q i w)^((r:ℝ)/2) + a^2*(1+Q i w)^r) ∧
      ∀ (S : BoundedRegressionSample X n), S.1 ∈ E → ∀ i,
        (∀ l ≥ 16*a^2,
          let π := gibbs (priors i).law (fun w => empiricalRisk S.1 (f i w)) (2*l*(priors i).scale)
          (∫ w, risk D (f i w) ∂π) ≤ H i S l+((n:ℝ)^4)⁻¹ ∧
            risk D (rawMean π (f i)) ≤ H i S l+((n:ℝ)^4)⁻¹) ∧
        ∀ u ≥ 0, ∀ A ≥ 0, (∀ l ≥ 16*a^2, F i S l ≤ u+l*A) →
          let l := sel i S
          let π := gibbs (priors i).law (fun w => empiricalRisk S.1 (f i w)) (2*l*(priors i).scale)
          let C := u+4*a*Real.sqrt ((A+c)*u)+20*a^2*(A+c)+((n:ℝ)^4)⁻¹
          (∫ w, risk D (f i w) ∂π) ≤ C ∧ risk D (rawMean π (f i)) ≤ C := by
  classical
  subst r
  intro K a c F H
  let L (i : I) (S : BoundedRegressionSample X n) (w : W i) := empiricalRisk S.1 (f i w)
  have hL (i : I) : Measurable fun p : BoundedRegressionSample X n × W i => L i p.1 p.2 := by
    have hinc : Measurable (fun p : BoundedRegressionSample X n × W i => (p.1.1,p.2)) :=
      (measurable_subtype_coe.comp measurable_fst).prodMk measurable_snd
    have h := (adaptive_empiricalRisk_joint_measurable (n := n) (f i) (hf i)).comp hinc
    exact h
  have hLM (i : I) (S : BoundedRegressionSample X n) : Measurable (L i S) := by
    have hz : Measurable (fun w : W i => (S,w)) := measurable_const.prodMk measurable_id
    have h := (hL i).comp hz
    exact h
  have hL0 (i : I) (S : BoundedRegressionSample X n) (w : W i) : 0 ≤ L i S w :=
    div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) (Nat.cast_nonneg _)
  have hr0 : 0 < (1:ℕ) := by decide
  letI (i : I) : IsProbabilityMeasure (priors i).law := (priors i).probability
  have hMom (i : I) := adaptive_prior_energy_moments (priors i).law (Q i) (hQ i) (priors i).degrees
    1 (priors i).scale_pos (priors i).scale_le_one (priors i).budget hr0 (priors i).energy_law
  have hPower (i : I) : Integrable (fun w => 1+(Q i w)^1) (priors i).law :=
    adaptive_prior_power_integrable (priors i).law (Q i) (hQ i) (hQ0 i) 1 (priors i).scale_pos (hMom i).2.2.1
  have hLI (i : I) (S : BoundedRegressionSample X n) : Integrable (L i S) (priors i).law := by
    apply ((hPower i).const_mul (adaptiveRiskBudget 1 V)).mono' (hLM i S).aestronglyMeasurable
    refine ae_of_all _ fun w => ?_
    rw [Real.norm_of_nonneg (hL0 i S w)]
    exact adaptive_empiricalRisk_envelope hn S.1 S.2 (f i) (Q i) (hQ0 i) hr0 (hAmp i) w
  obtain ⟨ha,haFloor⟩ := adaptive_stat_floor (r := 1) hn (M := M) (V := V) (D₀ := D₀) (κ := κ) (δ := δ)
  have hc : 0 < c := by
    unfold c adaptiveCertificateCost
    positivity [Real.log_nonneg (by norm_num : (1:ℝ) ≤ 2)]
  let x₀ := (Classical.choice (nonempty_of_isProbabilityMeasure D)).1
  let hS₀ : BoundedRegressionSample X n := ⟨fun _ => (x₀,0), fun _ => by norm_num⟩
  choose sel hMe hRoot using fun i : I =>
    adaptive_shallow_calibration (priors i).law (L i) (hL i) (hL0 i) (hLI i)
      (priors i).scale_pos ha hc (show 0 ≤ M from (integral_nonneg (hL0 i hS₀)).trans (hPriorMean i hS₀))
      (hPriorMean i)
  obtain ⟨E,hE,hProb,hEvt⟩ := adaptive_family_event (M := M) (D₀ := D₀)
    D hY f Q hQ0 hn hV hδ hδ1 hAmp hRad hDet
    (fun i w => (hf i).comp (measurable_const.prodMk measurable_id))
  refine ⟨sel,E,hMe,hE,hProb,hRoot,hEvt,?_⟩
  intro S hSE i
  have hLog : Real.log (∫ w, Real.exp (Q i w/(4*((priors i).scale:ℝ))) ∂(priors i).law) ≤
      D₀*Real.log 2/(2*((priors i).scale:ℝ)) := by
    rw [(hMom i).2.1]
    have hs := (priors i).scale_pos
    apply (le_div_iff₀ (by positivity)).2
    nlinarith only [mul_le_mul_of_nonneg_right (priors i).budget
      (Real.log_nonneg (by norm_num : (1:ℝ) ≤ 2))]
  have hR0 (w : W i) : 0 ≤ risk D (f i w) := integral_nonneg fun _ => sq_nonneg _
  have hSL (l : ℝ) (hlow : 16*a^2 ≤ l) : 0 < l := (show 0 < 16*a^2 by positivity).trans_le hlow
  have hAll (l : ℝ) (hlow : 16*a^2 ≤ l) :
      let π := gibbs (priors i).law (L i S) (2*l*(priors i).scale)
      (∫ w, risk D (f i w) ∂π) ≤ H i S l+((n:ℝ)^4)⁻¹ ∧
        risk D (rawMean π (f i)) ≤ H i S l+((n:ℝ)^4)⁻¹ := by
    intro π
    have hl := hSL l hlow
    have hln : l⁻¹ ≤ (n:ℝ) := by
      have hl' : (n:ℝ)⁻¹ ≤ l := by nlinarith only [haFloor,hlow,sq_nonneg a]
      have hp : 0 < ((n:ℝ)⁻¹) := inv_pos.mpr (Nat.cast_pos.mpr hn)
      exact (inv_anti₀ hp hl').trans_eq (inv_inv _)
    have hLocal (w : W i) (hw : Q i w ≤ 2*M*(n:ℝ)+adaptiveTailCutoff 1 n V D₀+1) :
        risk D (f i w) ≤ L i S w+a*Real.sqrt (L i S w)*Real.sqrt (1+Q i w)+a^2*(1+Q i w) := by
      have h := (hEvt S.1 hSE).2 i w hw
      simpa only [Nat.cast_one,pow_one,← Real.sqrt_eq_rpow] using h
    have hCert := adaptive_shallow_certificate_from_event (priors i).law (L i S) (Q i) (fun w => risk D (f i w))
      (hLM i S) (hQ i) (adaptive_risk_measurable D (f i) (hf i)) (hL0 i S) (hQ0 i) hR0 (hLI i S) hn
      (priors i).scale_pos (priors i).scale_le_one hl hln hlow (priors i).budget (hPriorMean i S)
      (hMom i).1 hLog (hMom i).2.2.1 (hMom i).2.2.2
      (adaptive_risk_envelope D hY (f i) (Q i) (hQ0 i) hr0 (hAmp i)) hLocal
    have ht : 0 < 2*l*((priors i).scale:ℝ) := by positivity [(priors i).scale_pos]
    letI : IsProbabilityMeasure π := gibbs_probability _ (hLM i S) (hL0 i S) ht
    have hMean := adaptive_rawMean_risk_le π D hY (f i) (hf i) (Q i) (hQ0 i) hr0 (hAmp i)
      (integrable_gibbs _ (hLM i S) (hL0 i S) ht (hPower i))
    exact ⟨hCert,hMean.trans hCert⟩
  refine ⟨hAll,?_⟩
  intro u hu A hA hComparison l π C
  obtain ⟨t,ht,hcT⟩ := shallow_certificate_comparison ha hu hA hc
  have hBound := mul_le_mul_of_nonneg_right (hComparison t ht)
    (show 0 ≤ 1+4*a^2/t by positivity [hSL t ht])
  have hHBound : H i S l ≤ u+4*a*Real.sqrt ((A+c)*u)+20*a^2*(A+c) := by
    apply ((hRoot i S).2.1 t ht).trans
    change F i S t*(1+4*a^2/t)+c*t ≤ u+4*a*Real.sqrt ((A+c)*u)+20*a^2*(A+c)
    linarith only [hBound,hcT]
  have h := hAll l (hRoot i S).1
  exact ⟨h.1.trans (add_le_add hHBound (le_refl _)),h.2.trans (add_le_add hHBound (le_refl _))⟩

end
end AdaptiveDetermined
end
end NeuralGeneralization.Agnostic
