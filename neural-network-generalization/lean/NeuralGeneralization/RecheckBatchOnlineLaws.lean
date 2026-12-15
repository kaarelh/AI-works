import NeuralGeneralization.BatchTwoOnlineFiniteLossCover
import NeuralGeneralization.BatchTwoOnlineActualIIDDraws
import NeuralGeneralization.BatchTwoOnlineMain

/-! Finite-class cumulative bounds for history-dependent predictors. The law on
hypotheses can be any law on the surviving members of a fixed small class.
This includes deterministic choices and arbitrary mixtures. For posterior
sampling we use independent fresh draws conditional on the input stream. -/

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 1500000
open MeasureTheory ProbabilityTheory Filter
open scoped BigOperators ENNReal Topology
open Classical
attribute [local instance] Classical.propDecidable
namespace NeuralGeneralization.BatchTwoOnlineRaw
open BatchTwoOnline SquaredSampling

variable {H : Type*} [Fintype H] [DecidableEq H]
variable {m : ℕ}

def passes (good : H → Fin m → Prop) (S : Finset (Fin m)) (g : H) : Prop :=
  ∀ x ∈ S, good g x

/-- The MAP predicate can be checked before normalizing since a surviving
target of positive weight makes the normalizer strictly positive. -/
theorem functionMAP_iff (good : H → Fin m → Prop) (S : Finset (Fin m)) (w : H → ℝ)
    (hw : ∀ g, 0 ≤ w g) (f : H) (hf : ∀ x, good f x) (hpos : 0 < w f) (g : H) :
    (∀ j, posterior w (passes good S) j ≤ posterior w (passes good S) g) ↔
    (passes good S g ∧ ∀ j, passes good S j → w j ≤ w g) := by
  have hf' : passes good S f := fun x _ => hf x
  have hZ := normalizer_pos w (passes good S) hw f hf' hpos
  constructor
  · intro hp
    have hg : passes good S g := by
      by_contra hn
      have h := hp f
      rw [posterior_of_not_kept _ _ g hn, posterior, if_pos hf'] at h
      exact (not_lt_of_ge h) (div_pos hpos hZ)
    refine ⟨hg,?_⟩
    intro j hj
    have h := hp j
    simp only [posterior, if_pos hj, if_pos hg] at h
    exact (div_le_div_iff_of_pos_right hZ).mp h
  · rintro ⟨hg,hmax⟩ j
    by_cases hj : passes good S j
    · simp only [posterior, if_pos hj, if_pos hg]
      exact div_le_div_of_nonneg_right (hmax j hj) hZ.le
    · rw [posterior_of_not_kept _ _ j hj]
      exact posterior_nonneg w (passes good S) hw f hf' hpos g

theorem sufficient_weight_mem (A : Finset H) (w : H → ℝ) (hw : ∀ g, 0 ≤ w g)
    (f : H) (htail : (∑ g ∈ Finset.univ \ A, w g) < w f)
    (g : H) (hg : w f ≤ w g) : g ∈ A := by
  by_contra hga
  have hle : w g ≤ ∑ j ∈ Finset.univ \ A, w j :=
    Finset.single_le_sum (fun j _ => hw j) (Finset.mem_sdiff.mpr ⟨Finset.mem_univ g,hga⟩)
  exact (not_lt_of_ge hg) (hle.trans_lt htail)

theorem positive_cluster_mem (A : Finset H)
    (good : H → Fin m → Prop) (w : ℝ → H → ℝ) (hw : ∀ σ g, 0 ≤ w σ g)
    (f : H) (hf : ∀ x, good f x)
    (hpos : ∀ σ, 0 < σ → 0 < w σ f)
    (htail : Tendsto (fun σ => (∑ g ∈ Finset.univ \ A, w σ g) / w σ f)
      (𝓝[>] (0 : ℝ)) (𝓝 0))
    (S : Finset (Fin m)) (σ : ℕ → ℝ) (hσ : Tendsto σ atTop (𝓝[>] (0 : ℝ)))
    (g : H) {q : ℝ} (hq : Tendsto (fun n => posterior (w (σ n)) (passes good S) g)
      atTop (𝓝 q)) (hn : q ≠ 0) (hq0 : 0 ≤ q) :
    g ∈ A ∧ passes good S g := by
  have hkeep : passes good S g := by
    by_contra hb
    have hz : ∀ n, posterior (w (σ n)) (passes good S) g = 0 := fun _ =>
      posterior_of_not_kept _ _ g hb
    exact hn (tendsto_nhds_unique hq (by simpa only [hz] using tendsto_const_nhds))
  refine ⟨?_,hkeep⟩
  by_contra hga
  have hle : q ≤ 0 := by
    apply le_of_tendsto_of_tendsto hq (htail.comp hσ)
    filter_upwards [hσ.eventually self_mem_nhdsWithin] with n hn'
    apply (posterior_le_weight_ratio _ _ (hw (σ n)) f (fun x _ => hf x)
      (hpos (σ n) hn') g).trans
    exact div_le_div_of_nonneg_right (Finset.single_le_sum (fun j _ => hw (σ n) j)
      (Finset.mem_sdiff.mpr ⟨Finset.mem_univ g,hga⟩)) (hpos (σ n) hn').le
  exact hn (le_antisymm hle hq0)

variable [MeasurableSpace H] [MeasurableSingletonClass H]

def lawRisk (Q : Finset (Fin m) → Measure H) (good : H → Fin m → Prop)
    (S : Finset (Fin m)) (x : Fin m) : ℝ :=
  (Q S).real {g | ¬ good g x}

variable [NeZero m]

/-- Both confidence statements are separate probability bounds. -/
def setLawBounds (Q : Finset (Fin m) → Measure H) (good : H → Fin m → Prop) (h : ℝ) : Prop :=
  let R := lawRisk Q good
  let err := fun g x => ¬ good g x
  let E := expectationBudget m h 0
  finiteMean (setPermutationRisk R) ≤ E ∧
  (∫⁻ s, streamTotal R s ∂iidQueryLaw (Fin m)) ≤ ENNReal.ofReal E ∧
  (∀ π : Equiv.Perm (Fin m), (∫ draw, actualErrorCount err π draw
    ∂Measure.pi (fun i => Q (permutationSeen π i))) = setPermutationRisk R π) ∧
  (∀ s, (∫⁻ draw, actualStreamTotal err s draw ∂setDrawLaw Q s) = streamTotal R s) ∧
  ∀ δ : ℝ, 0 < δ → δ < 1 →
    let U := highProbabilityBudget m h 0 δ
    finiteEvent (fun π => U < setPermutationRisk R π) ≤ δ ∧
    finiteMean (fun π : Equiv.Perm (Fin m) =>
      (Measure.pi (fun i => Q (permutationSeen π i))).real
        {draw | U < actualErrorCount err π draw}) ≤ δ ∧
    iidQueryLaw (Fin m) {s | ENNReal.ofReal U < streamTotal R s} ≤ ENNReal.ofReal δ ∧
    (∫⁻ s, setDrawLaw Q s {draw | ENNReal.ofReal U < actualStreamTotal err s draw}
      ∂iidQueryLaw (Fin m)) ≤ ENNReal.ofReal δ

omit [NeZero m] in
theorem expected_set_draw_count (Q : Fin m → Measure H) [∀ i, IsProbabilityMeasure (Q i)]
    (err : H → Fin m → Prop) (π : Equiv.Perm (Fin m)) :
    (∫ draw, actualErrorCount err π draw ∂Measure.pi Q) =
      ∑ i, (Q i).real {g | err g (π i)} := by
  let E (i : Fin m) := {g : H | err g (π i)}
  let B (i : Fin m) := (Function.eval i : (Fin m → H) → H) ⁻¹' E i
  have he (i : Fin m) : MeasurableSet (E i) := (Set.toFinite _).measurableSet
  have hb (i : Fin m) : MeasurableSet (B i) := (he i).preimage (measurable_pi_apply i)
  have hint (i : Fin m) : Integrable ((B i).indicator (fun _ => (1:ℝ))) (Measure.pi Q) :=
    (integrable_const _).indicator (hb i)
  have hcount (draw : Fin m → H) : actualErrorCount err π draw =
      ∑ i, (B i).indicator (fun _ => (1:ℝ)) draw := by
    simp [actualErrorCount, Set.indicator, B, E]
  simp_rw [hcount]
  rw [integral_finsetSum _ (fun i _ => hint i)]
  apply Finset.sum_congr rfl
  intro i _
  calc
    _ = (Measure.pi Q).real (B i) := integral_indicator_one (hb i)
    _ = (Q i).real (E i) := by
      unfold Measure.real B
      rw [(measurePreserving_eval Q i).measure_preimage (he i).nullMeasurableSet]

/-- A tie law may depend on the entire ordered history of revealed
examples. Swapping two positions in the unseen suffix leaves it unchanged. -/
def adaptedLaw (P : Fin m → Equiv.Perm (Fin m) → Measure H) : Prop :=
  ∀ i k j π, i.val ≤ k.val → k.val ≤ j.val → P i (π * Equiv.swap k j) = P i π

def adaptedLawBounds (P : Fin m → Equiv.Perm (Fin m) → Measure H)
    (good : H → Fin m → Prop) (h : ℝ) : Prop :=
  let err := fun g x => ¬ good g x
  let R := fun π : Equiv.Perm (Fin m) => ∑ i, (P i π).real {g | err g (π i)}
  finiteMean R ≤ expectationBudget m h 0 ∧
  (∀ π : Equiv.Perm (Fin m), (∫ draw, actualErrorCount err π draw
    ∂Measure.pi (fun i => P i π)) = R π) ∧
  ∀ δ : ℝ, 0 < δ → δ < 1 →
    let U := highProbabilityBudget m h 0 δ
    finiteEvent (fun π => U < R π) ≤ δ ∧
    finiteMean (fun π : Equiv.Perm (Fin m) => (Measure.pi (fun i => P i π)).real
      {draw | U < actualErrorCount err π draw}) ≤ δ

theorem adaptedLawBounds_of_consistent (hm : 2 ≤ m) (A : Finset H)
    (good : H → Fin m → Prop) (P : Fin m → Equiv.Perm (Fin m) → Measure H)
    (hP : ∀ i π, IsProbabilityMeasure (P i π)) (hp : adaptedLaw P)
    (h : ℝ) (hh : 0 ≤ h) (hcard : (A.card : ℝ) ≤ Real.exp h)
    (hQ : ∀ i π, ∀ᵐ g ∂P i π, g ∈ A ∧ passes good (permutationSeen π i) g) :
    adaptedLawBounds P good h := by
  let err : H → Fin m → Prop := fun g x => ¬ good g x
  have herr (x : Fin m) : MeasurableSet {g | err g x} := (Set.toFinite _).measurableSet
  have hcov (i : Fin m) (π : Equiv.Perm (Fin m)) (_hi : 0 < i.val) :
      ∃ E : Set H, MeasurableSet E ∧ (P i π).real E ≤ 0 ∧
        ∀ᵐ g ∂P i π, g ∉ E → ∃ a ∈ A,
          prefixKeep (lossGood (pointLoss good)) π i.val a ∧ ∀ x, err g x → 1 ≤ pointLoss good a x := by
    refine ⟨∅,MeasurableSet.empty,by simp,?_⟩
    filter_upwards [hQ i π] with g hg
    intro _
    refine ⟨g,hg.1,?_,?_⟩
    · intro j hj
      have hx := hg.2 (π j) ((mem_permutationSeen π i (π j)).mpr (by simpa using hj))
      simp [lossGood, pointLoss, hx]
    · intro x hx
      have hx' : ¬ good g x := hx
      simp [pointLoss, hx']
  let C := finiteLossProcess A (pointLoss good) P hP hp err herr 0 hcov
  refine ⟨expected_total_general (by omega) C h hh le_rfl hcard,?_,?_⟩
  · intro π
    letI : ∀ i, IsProbabilityMeasure (P i π) := fun i => hP i π
    exact expected_set_draw_count (fun i => P i π) err π
  · intro δ hδ hδ1
    exact ⟨total_high_probability_general (by omega) C h δ hh le_rfl hδ hδ1 hcard,
      actual_posterior_draw_tail (by omega) C P hP err herr (fun _ _ => rfl)
        h δ hh le_rfl hδ hδ1 hcard⟩

omit [NeZero m] in
theorem permutationSeen_unchanged (i k j : Fin m) (π : Equiv.Perm (Fin m))
    (hik : i.val ≤ k.val) (hkj : k.val ≤ j.val) :
    permutationSeen (π * Equiv.swap k j) i = permutationSeen π i := by
  unfold permutationSeen
  apply Finset.image_congr
  intro x hx
  have hx' := (Finset.mem_filter.mp hx).2
  have hs : Equiv.swap k j x = x := by
    apply Equiv.swap_apply_of_ne_of_ne <;> intro he <;> subst x <;> omega
  rw [Equiv.Perm.mul_apply, hs]

/-- Selection among surviving hypotheses can depend on the set of labels
already revealed, independently of the next query. No lower bound on the
probability of any individual hypothesis is needed. -/
theorem setLawBounds_of_consistent (hm : 2 ≤ m) (A : Finset H)
    (good : H → Fin m → Prop) (Q : Finset (Fin m) → Measure H)
    [∀ S, IsProbabilityMeasure (Q S)] (h : ℝ) (hh : 0 ≤ h)
    (hcard : (A.card : ℝ) ≤ Real.exp h)
    (hQ : ∀ S, ∀ᵐ g ∂Q S, g ∈ A ∧ passes good S g) :
    setLawBounds Q good h := by
  let err : H → Fin m → Prop := fun g x => ¬ good g x
  let R := lawRisk Q good
  let P := fun (i : Fin m) (π : Equiv.Perm (Fin m)) => Q (permutationSeen π i)
  have hP (i π) : IsProbabilityMeasure (P i π) := by unfold P; infer_instance
  have hp (i k j : Fin m) (π : Equiv.Perm (Fin m)) (hik : i.val ≤ k.val) (hkj : k.val ≤ j.val) :
      P i (π * Equiv.swap k j) = P i π := congrArg Q (permutationSeen_unchanged i k j π hik hkj)
  have herr (x : Fin m) : MeasurableSet {g | err g x} := (Set.toFinite _).measurableSet
  have hperf := adaptedLawBounds_of_consistent hm A good P hP hp h hh hcard
    (fun i π => hQ (permutationSeen π i))
  have he : finiteMean (setPermutationRisk R) ≤ expectationBudget m h 0 := hperf.1
  have hR (S x) : 0 ≤ R S x := measureReal_nonneg
  have hrepeated (S x) (hx : x ∈ S) : R S x = 0 := by
    apply (measureReal_eq_zero_iff (measure_ne_top _ _)).mpr
    apply ae_iff.mp
    exact (hQ S).mono fun g hg => hg.2 x hx
  refine ⟨he,(iid_expected_streamTotal (by omega) R hR hrepeated).trans
    (ENNReal.ofReal_le_ofReal he), hperf.2.1, actual_stream_expectation Q err herr,?_⟩
  intro δ hδ hδ1
  let U := highProbabilityBudget m h 0 δ
  have hU : 0 ≤ U := highProbabilityBudget_nonneg hm h 0 δ hh le_rfl hδ hδ1
  have ht : finiteEvent (fun π => U < setPermutationRisk R π) ≤ δ :=
    (hperf.2.2 δ hδ hδ1).1
  have hs := (hperf.2.2 δ hδ hδ1).2
  refine ⟨ht,hs,(iid_streamTotal_tail (by omega) R hR hrepeated U hU).trans
    (ENNReal.ofReal_le_ofReal ht),?_⟩
  apply (actual_iid_tail_le_permutation Q err herr (by omega) hrepeated U hU).trans
  apply ENNReal.ofReal_le_ofReal
  have htail (π : Equiv.Perm (Fin m)) :
      (Measure.pi (fun i => P i π)).real {draw | U < actualErrorCount err π draw} =
        setPermutationSampledTail R U π := by
    letI : ∀ i, IsProbabilityMeasure (P i π) := fun i => hP i π
    exact actual_draw_tail_identity (fun i => P i π) err herr π U
  change finiteMean (fun π => (Measure.pi (fun i => P i π)).real
    {draw | U < actualErrorCount err π draw}) ≤ δ at hs
  simp_rw [htail] at hs
  exact hs

/-- Every function-MAP winner lies in the retained class if the entire
outside mass is strictly below the surviving target's weight. -/
theorem adaptedLawBounds_of_functionMAP (hm : 2 ≤ m) (A : Finset H)
    (good : H → Fin m → Prop) (P : Fin m → Equiv.Perm (Fin m) → Measure H)
    (hP : ∀ i π, IsProbabilityMeasure (P i π)) (hp : adaptedLaw P) (h : ℝ) (hh : 0 ≤ h)
    (hcard : (A.card : ℝ) ≤ Real.exp h)
    (w : H → ℝ) (hw : ∀ g, 0 ≤ w g) (f : H) (hf : ∀ x, good f x)
    (htail : (∑ g ∈ Finset.univ \ A, w g) < w f)
    (hMAP : ∀ i π, ∀ᵐ g ∂P i π, ∀ j, posterior w (passes good (permutationSeen π i)) j ≤
      posterior w (passes good (permutationSeen π i)) g) :
    adaptedLawBounds P good h := by
  apply adaptedLawBounds_of_consistent hm A good P hP hp h hh hcard
  intro i π
  filter_upwards [hMAP i π] with g hg
  have hpos : 0 < w f := lt_of_le_of_lt (Finset.sum_nonneg fun j _ => hw j) htail
  have hm' := (functionMAP_iff good (permutationSeen π i) w hw f hf hpos g).mp hg
  exact ⟨sufficient_weight_mem A w hw f htail g (hm'.2 f (fun x _ => hf x)),hm'.1⟩

theorem setLawBounds_of_functionMAP (hm : 2 ≤ m) (A : Finset H)
    (good : H → Fin m → Prop) (Q : Finset (Fin m) → Measure H)
    [∀ S, IsProbabilityMeasure (Q S)] (h : ℝ) (hh : 0 ≤ h)
    (hcard : (A.card : ℝ) ≤ Real.exp h)
    (w : H → ℝ) (hw : ∀ g, 0 ≤ w g) (f : H) (hf : ∀ x, good f x)
    (htail : (∑ g ∈ Finset.univ \ A, w g) < w f)
    (hMAP : ∀ S, ∀ᵐ g ∂Q S, ∀ j, posterior w (passes good S) j ≤ posterior w (passes good S) g) :
    setLawBounds Q good h := by
  apply setLawBounds_of_consistent hm A good Q h hh hcard
  intro S
  filter_upwards [hMAP S] with g hg
  have hpos : 0 < w f := lt_of_le_of_lt (Finset.sum_nonneg fun j _ => hw j) htail
  have hm' := (functionMAP_iff good S w hw f hf hpos g).mp hg
  exact ⟨sufficient_weight_mem A w hw f htail g (hm'.2 f (fun x _ => hf x)),hm'.1⟩

/-- Any coordinatewise cluster law of the actual normalized posteriors
concentrates on surviving hypotheses in A. The sequence can vary with S. -/
theorem setLawBounds_of_cluster (hm : 2 ≤ m) (A : Finset H)
    (good : H → Fin m → Prop) (Q : Finset (Fin m) → Measure H)
    [∀ S, IsProbabilityMeasure (Q S)] (h : ℝ) (hh : 0 ≤ h)
    (hcard : (A.card : ℝ) ≤ Real.exp h)
    (w : ℝ → H → ℝ) (hw : ∀ σ g, 0 ≤ w σ g) (f : H) (hf : ∀ x, good f x)
    (hpos : ∀ σ, 0 < σ → 0 < w σ f)
    (htail : Tendsto (fun σ => (∑ g ∈ Finset.univ \ A, w σ g) / w σ f)
      (𝓝[>] (0 : ℝ)) (𝓝 0))
    (hlim : ∀ S, ∃ σ : ℕ → ℝ, Tendsto σ atTop (𝓝[>] (0 : ℝ)) ∧
      ∀ g, Tendsto (fun n => posterior (w (σ n)) (passes good S) g)
        atTop (𝓝 ((Q S).real {g}))) :
    setLawBounds Q good h := by
  apply setLawBounds_of_consistent hm A good Q h hh hcard
  intro S
  obtain ⟨σ,hσ,hq⟩ := hlim S
  apply ae_iff_of_countable.mpr
  intro g hg
  have hn : (Q S).real {g} ≠ 0 := mt (measureReal_eq_zero_iff (measure_ne_top _ _)).mp hg
  exact positive_cluster_mem A good w hw f hf hpos htail S σ hσ g (hq g) hn measureReal_nonneg

#print axioms adaptedLawBounds_of_functionMAP
#print axioms setLawBounds_of_functionMAP
#print axioms setLawBounds_of_cluster
end NeuralGeneralization.BatchTwoOnlineRaw
