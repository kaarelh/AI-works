import NeuralGeneralization.AgnosticTrainingVectorCompression
import NeuralGeneralization.AgnosticGaussianShallowTeacher

/-!
# Joint Borel choice of a compressed shallow ReLU training vector

We select feasible finite weights measurably from closed sets. At each
scale choose the first ball from a countable cover meeting the fiber and
sufficiently close to the previous center. Compact balls make the hit tests
closed. The centers converge to a measurable point of the fiber.
-/

noncomputable section
namespace NeuralGeneralization.Agnostic
open Set Filter Topology Metric BatchTwoContinuous ConcreteModel

section Selection

variable {X Y : Type*} [TopologicalSpace X] [MetricSpace Y] [ProperSpace Y]

private lemma isClosed_fiber_hits_ball (R : X → Y → Prop)
    (hR : IsClosed {p : X × Y | R p.1 p.2}) (c : Y) (r : ℝ) :
    IsClosed {x : X | ∃ y : Y, R x y ∧ dist y c ≤ r} := by
  let K := closedBall c r
  letI : CompactSpace K := isCompact_iff_compactSpace.mp (isCompact_closedBall c r)
  let S := {p : X × K | R p.1 p.2.val}
  have hS : IsClosed S := hR.preimage
    (show Continuous (fun p : X × K => (p.1, p.2.val)) from
      continuous_fst.prodMk (continuous_subtype_val.comp continuous_snd))
  have he : {x : X | ∃ y : Y, R x y ∧ dist y c ≤ r} = Prod.fst '' S := by
    ext x
    constructor
    · rintro ⟨y, hy, hc⟩
      exact ⟨(x, ⟨y, hc⟩), hy, rfl⟩
    · rintro ⟨⟨z, y⟩, hzy, rfl⟩
      exact ⟨y.val, hzy, y.property⟩
  rw [he]
  exact isClosedMap_fst_of_compactSpace _ hS

variable [MeasurableSpace X] [OpensMeasurableSpace X] [SecondCountableTopology Y]
  [MeasurableSpace Y] [BorelSpace Y] [Nonempty Y]

/-- A closed relation with nonempty fibers in a proper separable metric
space has a Borel choice. No compactness of the whole fiber is required. -/
theorem measurable_choice_of_closed_relation (R : X → Y → Prop)
    (hR : IsClosed {p : X × Y | R p.1 p.2}) (hex : ∀ x : X, ∃ y : Y, R x y) :
    ∃ f : X → Y, Measurable f ∧ ∀ x, R x (f x) := by
  classical
  obtain ⟨v, hv⟩ := TopologicalSpace.exists_dense_seq Y
  have hdense := Metric.denseRange_iff.mp hv
  let q := fun n : ℕ => ((1:ℝ)/2)^n
  have hq (n : ℕ) : 0 < q n := by unfold q; positivity
  let hit := fun (n : ℕ) (x : X) (c : Y) => ∃ y, R x y ∧ dist y c ≤ q n
  have hm (n i : ℕ) : MeasurableSet {x | hit n x (v i)} :=
    (isClosed_fiber_hits_ball R hR (v i) (q n)).measurableSet
  let F := fun n : ℕ => {f : X → Y // Measurable f ∧ ∀ x, hit n x (f x)}
  have init : Nonempty (F 0) := by
    have h (x : X) : ∃ i, hit 0 x (v i) := by
      obtain ⟨y, hy⟩ := hex x
      obtain ⟨i, hi⟩ := hdense y _ (hq 0)
      exact ⟨i, y, hy, hi.le⟩
    refine ⟨⟨fun x => v (Nat.find (h x)), ?_, fun x => Nat.find_spec (h x)⟩⟩
    exact Measurable.find (f:=fun i _ => v i) (p:=fun i x => hit 0 x (v i))
      (fun _ => measurable_const) (hm 0) h
  have step (n : ℕ) (f : F n) :
      ∃ g : F (n+1), ∀ x, dist (f.val x) (g.val x) ≤ 2*q n := by
    let p := fun (i : ℕ) (x : X) => hit (n+1) x (v i) ∧ dist (f.val x) (v i) ≤ 2*q n
    have hp (i : ℕ) : MeasurableSet {x | p i x} :=
      (hm (n+1) i).inter (measurableSet_le (f.property.1.dist measurable_const) measurable_const)
    have h (x : X) : ∃ i, p i x := by
      obtain ⟨y, hy, hyf⟩ := f.property.2 x
      obtain ⟨i, hi⟩ := hdense y _ (hq (n+1))
      refine ⟨i, ⟨y, hy, hi.le⟩, ?_⟩
      have hq' : q (n+1) = q n / 2 := by unfold q; rw [pow_succ]; ring
      rw [dist_comm] at hyf
      linarith [dist_triangle (f.val x) y (v i), hq n]
    have hg : Measurable (fun x => v (Nat.find (h x))) :=
      Measurable.find (f:=fun i _ => v i) (p:=p) (fun _ => measurable_const) hp h
    exact ⟨⟨fun x => v (Nat.find (h x)), hg, fun x => (Nat.find_spec (h x)).1⟩,
      fun x => (Nat.find_spec (h x)).2⟩
  let f : (n : ℕ) → F n := Nat.rec (motive:=F) (Classical.choice init)
    (fun n g => (step n g).choose)
  have hlim (x : X) : ∃ y : Y, Tendsto (fun n => (f n).val x) atTop (𝓝 y) := by
    apply cauchySeq_tendsto_of_complete
    apply cauchySeq_of_le_geometric (1/2) 2 (by norm_num)
    intro n
    exact (step n (f n)).choose_spec x
  choose g hg using hlim
  refine ⟨g, measurable_of_tendsto_metrizable (f:=fun n => (f n).val)
    (fun n => (f n).property.1) (tendsto_pi_nhds.mpr hg), ?_⟩
  intro x
  choose y hy using (fun n => (f n).property.2 x)
  have hzero : Tendsto q atTop (𝓝 0) :=
    tendsto_pow_atTop_nhds_zero_of_lt_one (by norm_num) (by norm_num)
  have hxy : Tendsto y atTop (𝓝 (g x)) := by
    apply (hg x).congr_dist
    exact tendsto_of_tendsto_of_tendsto_of_le_of_le tendsto_const_nhds hzero
      (fun _ => dist_nonneg) (fun n => (dist_comm _ _).trans_le (hy n).2)
  exact hR.mem_of_tendsto (tendsto_const_nhds.prodMk_nhds hxy)
    (Eventually.of_forall (fun n => (hy n).1))

end Selection

section Compression

variable {d N K n m : ℕ}

/-- Original weights of both networks, followed by all sample inputs. -/
abbrev ShallowPairSample (d N K n : ℕ) :=
  Weights d N 0 × Weights d K 0 × (Fin n → RealInput d)

private def MidpointFeasible (p : ShallowPairSample d N K n) (w : Weights d m 0) : Prop :=
  shallowPathMass w ≤ (shallowPathMass p.1 + shallowPathMass p.2.1)/2 ∧
  weightedSquaredNorm w ≤ shallowPathMass p.1 + shallowPathMass p.2.1 ∧
  ∀ i, output BatchTwoActivation.relu w (p.2.2 i) =
    (output BatchTwoActivation.relu p.1 (p.2.2 i) +
      output BatchTwoActivation.relu p.2.1 (p.2.2 i))/2

private lemma midpoint_feasible (hd : 0 < d) (hm : n ≤ m)
    (p : ShallowPairSample d N K n) : ∃ w : Weights d m 0, MidpointFeasible p w := by
  by_cases hm0 : m = 0
  · subst m
    have hn : n = 0 := by omega
    subst n
    have hsum := add_nonneg (shallowPathMass_nonneg p.1) (shallowPathMass_nonneg p.2.1)
    refine ⟨0, ?_, ?_, fun i => Fin.elim0 i⟩
    · rw [show shallowPathMass (0 : Weights d 0 0) = 0 by simp [shallowPathMass]]
      exact div_nonneg hsum (by norm_num)
    · rw [show weightedSquaredNorm (0 : Weights d 0 0) = 0 by simp [weightedSquaredNorm]]
      exact hsum
  have hm' := Nat.pos_of_ne_zero hm0
  obtain ⟨θ, c, hθ, hc, hout⟩ := shallow_relu_path_representation hd p.2.1
  obtain ⟨s, ψ, a, hs, hψ, hmassa, hvec⟩ := shallow_relu_sparse_midpoint hd p.1 p.2.2 θ hθ c
  obtain ⟨w, hw, _, hnorm⟩ := shallow_relu_exact_path_balance hd hm' (hs.trans hm) ψ hψ a
  rw [hc] at hmassa
  have hbalance := shallowPathMass_le_energy hd hm' w
  refine ⟨w, by linarith only [hmassa, hnorm, hbalance],
    by linarith only [hmassa, hnorm], ?_⟩
  intro i
  rw [hw, hvec i, hout]

private lemma midpoint_graph_closed :
    IsClosed {p : ShallowPairSample d N K n × Weights d m 0 | MidpointFeasible p.1 p.2} := by
  have hP : Continuous (fun p : ShallowPairSample d N K n × Weights d m 0 => shallowPathMass p.1.1 + shallowPathMass p.1.2.1) :=
    (continuous_shallowPathMass.comp continuous_fst.fst).add
      (continuous_shallowPathMass.comp continuous_fst.snd.fst)
  have hQ : Continuous (fun p : ShallowPairSample d N K n × Weights d m 0 => weightedSquaredNorm p.2) := by
    unfold weightedSquaredNorm
    fun_prop
  have hrelu : Continuous BatchTwoActivation.relu := continuous_const.max continuous_id
  have hx (i : Fin n) : Continuous (fun p : ShallowPairSample d N K n × Weights d m 0 => p.1.2.2 i) :=
    (continuous_apply i).comp continuous_fst.snd.snd
  have hval : IsClosed {p : ShallowPairSample d N K n × Weights d m 0 |
      ∀ i, output BatchTwoActivation.relu p.2 (p.1.2.2 i) =
        (output BatchTwoActivation.relu p.1.1 (p.1.2.2 i) +
          output BatchTwoActivation.relu p.1.2.1 (p.1.2.2 i))/2} := by
    rw [setOf_forall]
    apply isClosed_iInter
    intro i
    apply isClosed_eq
    · exact (continuous_output_joint hrelu).comp (continuous_snd.prodMk (hx i))
    · exact (((continuous_output_joint hrelu).comp (continuous_fst.fst.prodMk (hx i))).add
        ((continuous_output_joint hrelu).comp (continuous_fst.snd.fst.prodMk (hx i)))).div_const _
  exact IsClosed.inter (isClosed_le (continuous_shallowPathMass.comp continuous_snd)
    (hP.div_const _)) (IsClosed.inter (isClosed_le hQ hP) hval)

/-- Jointly Borel implementation in the original network coordinates, at
any width at least the sample size. The path mass and Gaussian quadratic
energy are bounded simultaneously, including on samples with repetitions. -/
theorem shallow_relu_borel_midpoint_at_width (hd : 0 < d) (hm : n ≤ m) :
    ∃ f : ShallowPairSample d N K n → Weights d m 0, Measurable f ∧
      ∀ p, shallowPathMass (f p) ≤ (shallowPathMass p.1 + shallowPathMass p.2.1)/2 ∧
        weightedSquaredNorm (f p) ≤ shallowPathMass p.1 + shallowPathMass p.2.1 ∧
        ∀ i, output BatchTwoActivation.relu (f p) (p.2.2 i) =
          (output BatchTwoActivation.relu p.1 (p.2.2 i) +
            output BatchTwoActivation.relu p.2.1 (p.2.2 i))/2 :=
  measurable_choice_of_closed_relation MidpointFeasible midpoint_graph_closed
    (midpoint_feasible hd hm)

/-- Compression uses at most n units by taking the output width exactly n.
Both original weight vectors and the sample are variables of one Borel map. -/
theorem shallow_relu_sparse_midpoint_borel (hd : 0 < d) :
    ∃ f : ShallowPairSample d N K n → Weights d n 0, Measurable f ∧
      ∀ (w : Weights d N 0) (v : Weights d K 0) (x : Fin n → RealInput d),
        shallowPathMass (f (w, v, x)) ≤ (shallowPathMass w + shallowPathMass v)/2 ∧
        ∀ i, output BatchTwoActivation.relu (f (w, v, x)) (x i) =
          (output BatchTwoActivation.relu w (x i) + output BatchTwoActivation.relu v (x i))/2 := by
  obtain ⟨f, hf, h⟩ := shallow_relu_borel_midpoint_at_width (N:=N) (K:=K) hd (le_refl n)
  exact ⟨f, hf, fun w v x => ⟨(h (w, v, x)).1, (h (w, v, x)).2.2⟩⟩

/-- The univariate path variation is the normalized path mass at d = 1. -/
theorem shallow_relu_univariate_sparse_midpoint_borel :
    ∃ f : ShallowPairSample 1 N K n → Weights 1 n 0, Measurable f ∧
      ∀ (w : Weights 1 N 0) (v : Weights 1 K 0) (x : Fin n → RealInput 1),
        shallowPathMass (f (w, v, x)) ≤ (shallowPathMass w + shallowPathMass v)/2 ∧
        ∀ i, output BatchTwoActivation.relu (f (w, v, x)) (x i) =
          (output BatchTwoActivation.relu w (x i) + output BatchTwoActivation.relu v (x i))/2 :=
  shallow_relu_sparse_midpoint_borel (by decide : 0 < 1)

#print axioms measurable_choice_of_closed_relation
#print axioms shallow_relu_borel_midpoint_at_width
#print axioms shallow_relu_sparse_midpoint_borel
#print axioms shallow_relu_univariate_sparse_midpoint_borel

end Compression

end NeuralGeneralization.Agnostic
