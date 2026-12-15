import NeuralGeneralization.AgnosticReluUniformShells
import NeuralGeneralization.AgnosticReluStrongOracleReduction
import NeuralGeneralization.AgnosticComparatorConcentration

/-! The two positive main theorems for the sharp ReLU manuscript.
The quantitative calibration uses the checked relative square-loss bound. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set Filter SquaredSampling
open ConcreteModel BatchTwoContinuous
open scoped Topology BigOperators

noncomputable section
set_option maxHeartbeats 3200000

def reluTeacherEnergy (d m r : ℕ) (B : ℝ) : ℝ :=
  (r+2:ℝ)*((d:ℝ)*((d:ℝ)+1))^((r+2:ℝ)⁻¹)*(m:ℝ)^((2*(r+1:ℝ))/(r+2:ℝ))*B^2

def reluTeacherAmplitude (d m r : ℕ) (B : ℝ) : ℝ :=
  ((d:ℝ)+1)*(m:ℝ)^(r+1)*B^(r+2)

def reluTeacherDeviation (n : ℕ) (δ R U : ℝ) : ℝ :=
  (U+1)*Real.sqrt (2*R*Real.log (2/δ)/(n:ℝ)) + 2*(U+1)^2*Real.log (2/δ)/(3*(n:ℝ))

def reluUpperShellCount (n : ℕ) (T : ℝ) : ℕ := Nat.clog 2 ⌈T*(n:ℝ)⌉₊

def reluUpperRegularization (d r n : ℕ) (T δ : ℝ) : ℝ :=
  let p := reluDepthPower r
  let A := reluShellDeviation d r n (reluUpperShellCount n T) δ
  max (n:ℝ)⁻¹ ((4*((2:ℝ)^p*A)*T^(p-1/2))^p⁻¹)

private theorem reluUpperRegularization_bounds {d r n : ℕ} (hd : 0 < d) (hn : 0 < n)
    {T δ : ℝ} (hT : 0 < T) :
    let p := reluDepthPower r
    let A := reluShellDeviation d r n (reluUpperShellCount n T) δ
    let l := reluUpperRegularization d r n T δ
    0 < l ∧ l⁻¹ ≤ n ∧ 4*((2:ℝ)^p*A)*T^(p-1/2) ≤ l^p := by
  intro p A l
  have hp : 0 < p := by unfold p reluDepthPower; positivity
  have hA : 0 ≤ A := reluShellDeviation_nonneg hd
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  let q := 4*((2:ℝ)^p*A)*T^(p-1/2)
  have hq : 0 ≤ q := by unfold q; positivity
  have hl₀ : (n:ℝ)⁻¹ ≤ l := le_max_left _ _
  have hl : 0 < l := (inv_pos.mpr hnR).trans_le hl₀
  refine ⟨hl, ?_, ?_⟩
  · exact (inv_anti₀ (inv_pos.mpr hnR) hl₀).trans_eq (inv_inv _)
  have h := Real.rpow_le_rpow (Real.rpow_nonneg hq _) (show q^p⁻¹ ≤ l from le_max_right _ _) hp.le
  rwa [← Real.rpow_mul hq,inv_mul_cancel₀ hp.ne',Real.rpow_one] at h

theorem bounded_teacher_upper_event {X : Type*} [MeasurableSpace X] {n : ℕ} (hn : 0 < n)
    (D : Measure (X × ℝ)) [IsProbabilityMeasure D] (f : X → ℝ) (hf : Measurable f)
    {U δ : ℝ} (hU : 0 ≤ U) (hData : ∀ᵐ z ∂D, |f z.1| ≤ U ∧ |z.2| ≤ 1)
    (hδ : 0 < δ) (hδ1 : δ ≤ 1) :
    let R := risk D (f)
    let b := reluTeacherDeviation n δ R U
    let E : Set (Fin n → X × ℝ) :=
      {S | R+b < empiricalRisk S (f)}
    MeasurableSet E ∧ (iid D n).real E ≤ δ/2 := by
  intro R b E
  let t := Real.log (2/δ)
  let ell (z : X × ℝ) := (f z.1-z.2)^2
  have hM : Measurable ell := ((hf.comp measurable_fst).sub measurable_snd).pow_const 2
  have hBnd : ∀ᵐ z ∂D, ell z ≤ (U+1)^2 := by
    filter_upwards [hData] with z hz
    have hs := (abs_sub (f z.1) z.2).trans (add_le_add hz.1 hz.2)
    simpa only [ell,sq_abs] using pow_le_pow_left₀ (abs_nonneg _) hs 2
  have htRatio : 1 < 2/δ := (lt_div_iff₀ hδ).2 (by linarith only [hδ1])
  have ht : 0 < t := Real.log_pos htRatio
  have hTail := iid_upper_loss_tail D ell hM (fun _ => sq_nonneg _) hn (by positivity) ht hBnd
  have hF : Measurable (fun S : Fin n → X × ℝ => empiricalRisk S f) := averageLoss_measurable hM
  refine ⟨measurableSet_lt measurable_const hF,?_⟩
  have hExp : Real.exp (-t) = δ/2 := by
    unfold t
    rw [Real.exp_neg,Real.exp_log (zero_lt_one.trans htRatio),inv_div]
  rw [← hExp]
  apply le_trans (measureReal_mono (s₂ := {S | R+Real.sqrt (2*(U+1)^2*R*t/(n:ℝ))+
    (U+1)^2*t/(3*(n:ℝ)) < averageLoss ell S}) ?_) hTail
  intro S hS
  have he : Real.sqrt (2*(U+1)^2*R*t/(n:ℝ)) = (U+1)*Real.sqrt (2*R*t/(n:ℝ)) := by
    rw [show 2*(U+1)^2*R*t/(n:ℝ) = (U+1)^2*(2*R*t/(n:ℝ)) by ring,
      Real.sqrt_mul (sq_nonneg _),Real.sqrt_sq (by positivity)]
  change _ < empiricalRisk S f
  change R+b < empiricalRisk S f at hS
  rw [he]
  have hLin : 0 ≤ (U+1)^2*t/(3*(n:ℝ)) := by positivity
  change R+(U+1)*Real.sqrt (2*R*t/(n:ℝ))+ (U+1)^2*t/(3*(n:ℝ)) < empiricalRisk S f
  change R+((U+1)*Real.sqrt (2*R*t/(n:ℝ))+2*(U+1)^2*t/(3*(n:ℝ))) < empiricalRisk S f at hS
  have hLinear : (U+1)^2*t/(3*(n:ℝ)) ≤ 2*(U+1)^2*t/(3*(n:ℝ)) := by
    rw [show 2*(U+1)^2*t/(3*(n:ℝ)) = 2*((U+1)^2*t/(3*(n:ℝ))) by ring]
    linarith only [hLin]
  exact (by
    linarith only [hLinear] : R+(U+1)*Real.sqrt (2*R*t/(n:ℝ))+(U+1)^2*t/(3*(n:ℝ)) ≤
      R+((U+1)*Real.sqrt (2*R*t/(n:ℝ))+2*(U+1)^2*t/(3*(n:ℝ)))).trans_lt hS

theorem relu_teacher_upper_event {d m r n : ℕ} (hd : 0 < d) (hm : 0 < m) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    (g : Weights d m r) {B δ : ℝ} (hB : 0 ≤ B) (hg : boundedWeights B g)
    (hδ : 0 < δ) (hδ1 : δ ≤ 1) :
    let R := risk D (output BatchTwoActivation.relu g)
    let U := reluTeacherAmplitude d m r B
    let b := reluTeacherDeviation n δ R U
    let E : Set (Fin n → RealInput d × ℝ) :=
      {S | R+b < empiricalRisk S (output BatchTwoActivation.relu g)}
    MeasurableSet E ∧ (iid D n).real E ≤ δ/2 := by
  apply bounded_teacher_upper_event hn D (output BatchTwoActivation.relu g)
    (continuous_output_input (continuous_const.max continuous_id) g).measurable
    (by unfold reluTeacherAmplitude; positivity) ?_ hδ hδ1
  filter_upwards [hD] with z hz
  exact ⟨relu_teacher_amplitude hd hm hB g hg z.1 hz.1,hz.2⟩

private theorem relu_oracle_sample_event {d m r n J : ℕ} (hd : 0 < d) (hm : 0 < m) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    (g : Weights d m r) {B δ : ℝ} (hB : 0 ≤ B) (hg : boundedWeights B g)
    (hδ : 0 < δ) (hδ1 : δ ≤ 1) :
    let A := reluShellDeviation d r n J δ
    let p := reluDepthPower r
    let Rg := risk D (output BatchTwoActivation.relu g)
    let b := reluTeacherDeviation n δ Rg (reluTeacherAmplitude d m r B)
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ 1-δ ≤ (iid D n).real E ∧
      ∀ S ∈ E, (∀ i j, |(S i).1 j| ≤ 1) ∧ (∀ i, |(S i).2| ≤ 1) ∧
        empiricalRisk S (output BatchTwoActivation.relu g) ≤ Rg+b ∧
        ∀ (j : ℕ), j ≤ J → ∀ {N : ℕ}, 0 < N → ∀ w : Weights d N r,
          weightedSquaredNorm w ≤ (2:ℝ)^j →
          let R := risk D (output BatchTwoActivation.relu w)
          let F := empiricalRisk S (output BatchTwoActivation.relu w)
          R ≤ F+Real.sqrt F*A*((2:ℝ)^j)^p+A^2*((2:ℝ)^j)^(2*p) := by
  intro A p Rg b
  let C : Set (RealInput d × ℝ) := {z | (∀ j, |z.1 j| ≤ 1) ∧ |z.2| ≤ 1}
  let G : Set (Fin n → RealInput d × ℝ) := {S | ∀ i, S i ∈ C}
  let Eb : Set (Fin n → RealInput d × ℝ) := {S | Rg+b < empiricalRisk S (output BatchTwoActivation.relu g)}
  have hC : MeasurableSet C := by
    have hX : MeasurableSet (⋂ j : Fin d, {z : RealInput d × ℝ | |z.1 j| ≤ 1}) :=
      MeasurableSet.iInter fun j => measurableSet_le ((measurable_pi_apply j).comp measurable_fst).abs measurable_const
    have hY : MeasurableSet {z : RealInput d × ℝ | |z.2| ≤ 1} :=
      measurableSet_le measurable_snd.abs measurable_const
    convert hX.inter hY using 1
    ext z
    simp [C]
  have hG : MeasurableSet G := by
    have he : G = ⋂ i : Fin n, (fun S : Fin n → RealInput d × ℝ => S i) ⁻¹' C := by
      ext S
      simp [G]
    rw [he]
    exact MeasurableSet.iInter fun i => measurable_pi_apply i hC
  have hGae : ∀ᵐ S ∂iid D n, S ∈ G := by
    have hCae : ∀ᵐ z ∂D, z ∈ C := hD
    change ∀ᵐ S ∂iid D n, ∀ i, S i ∈ C
    rw [ae_all_iff]
    exact fun i => (measurePreserving_eval (fun _ : Fin n => D) i).quasiMeasurePreserving.ae hCae
  have hGzero : (iid D n).real Gᶜ = 0 := by
    rw [measureReal_eq_zero_iff (by finiteness)]
    exact ae_iff.mp hGae
  obtain ⟨Es,hEs,hEsμ,hShell⟩ := relu_uniform_dyadic_shells (r := r) (J := J) hd hn D hD hδ hδ1
  have hTeach := relu_teacher_upper_event hd hm hn D hD g hB hg hδ hδ1
  change MeasurableSet Eb ∧ _ at hTeach
  let E := (Gᶜ ∪ (Es ∪ Eb))ᶜ
  have hE : MeasurableSet E := (hG.compl.union (hEs.union hTeach.1)).compl
  have hProb : 1-δ ≤ (iid D n).real E := by
    unfold E
    rw [probReal_compl_eq_one_sub (hG.compl.union (hEs.union hTeach.1))]
    have h₁ := measureReal_union_le (μ := iid D n) Gᶜ (Es ∪ Eb)
    have h₂ := measureReal_union_le (μ := iid D n) Es Eb
    linarith only [h₁,h₂,hGzero,hEsμ,hTeach.2]
  refine ⟨E,hE,hProb,?_⟩
  intro S hS
  have hx : ∀ i j, |(S i).1 j| ≤ 1 := fun i => (show S ∈ G from by
    by_contra h
    exact hS (Or.inl h)) i |>.1
  have hy : ∀ i, |(S i).2| ≤ 1 := fun i => (show S ∈ G from by
    by_contra h
    exact hS (Or.inl h)) i |>.2
  refine ⟨hx,hy,le_of_not_gt (fun hb => hS (Or.inr (Or.inr hb))),?_⟩
  exact hShell S (fun hs => hS (Or.inr (Or.inl hs))) hx

private theorem relu_clipped_weight_risk_le {d N r : ℕ} (hd : 0 < d) (hN : 0 < N)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    (w : Weights d N r) (clipped : Bool) :
    risk D (fun x => maybeClipped clipped (output BatchTwoActivation.relu w x)) ≤
      risk D (output BatchTwoActivation.relu w) := by
  cases clipped
  · exact le_rfl
  let f := output BatchTwoActivation.relu w
  let K := weightedSquaredNorm w+1
  have hK : 0 < K := by unfold K; positivity [weightedSquaredNorm_nonneg w]
  have hf : Continuous f := continuous_output_input (continuous_const.max continuous_id) w
  have hInt : Integrable (fun z : RealInput d × ℝ => (f z.1-z.2)^2) D := by
    apply (integrable_const (4*K^(r+2)+2)).mono'
      (((hf.measurable.comp measurable_fst).sub measurable_snd).pow_const 2).aestronglyMeasurable
    filter_upwards [hD] with z hz
    rw [Real.norm_of_nonneg (sq_nonneg _)]
    exact relu_loss_le hd hN w z hz.1 hz.2 hK (by unfold K; linarith)
  have hComp : ∀ᵐ z : RealInput d × ℝ ∂D, (clip 1 (f z.1)-z.2)^2 ≤ (f z.1-z.2)^2 := by
    filter_upwards [hD] with z hz
    have h := clipped_sq_le 1 (f z.1) z.2 (by norm_num)
    simpa only [max_eq_left (sub_nonpos.mpr hz.2),zero_pow (by decide : 2 ≠ 0),add_zero] using h
  exact integral_mono_of_nonneg (ae_of_all _ (fun _ => sq_nonneg _)) hInt hComp

/-- Sharp ReLU manuscript, Theorem `thm:upper`. A single sample event
works for every learner width and supplies both fixed-width posterior limits. -/
theorem relu_sharp_strong_upper_including_draws {d m r n : ℕ} (hd : 0 < d) (hm : 0 < m) (hn : 2 ≤ n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    (g : Weights d m r) {B δ : ℝ} (hB : 0 ≤ B) (hg : boundedWeights B g)
    (hδ : 0 < δ) (hδ1 : δ < 1) :
    let A := reluShellDeviation d r n (Nat.clog 2 n) δ
    let l := reluUpperRegularization d r n 1 δ
    let Rg := risk D (output BatchTwoActivation.relu g)
    let C := Rg+l*reluTeacherEnergy d m r B+(A+A^2)+
      reluTeacherDeviation n δ Rg (reluTeacherAmplitude d m r B)
    l ≤ 1 →
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ 1-δ ≤ (iid D n).real E ∧
      ∀ S ∈ E, ∀ N ≥ m,
        (∀ w : Weights d N r,
          (∀ z : Weights d N r, reluStrongObjective S l w ≤ reluStrongObjective S l z) →
          ∀ clipped : Bool,
            risk D (fun x => maybeClipped clipped (output BatchTwoActivation.relu w x)) ≤ C) ∧
        ∀ ε > 0, ∀ᶠ σ in 𝓝[>] (0:ℝ),
          let L := fun w : Weights d N r => empiricalRisk S (output BatchTwoActivation.relu w)
          let π := gibbs (smallPrior d N r σ) L (2*l*σ^2)
          (∫ w, risk D (output BatchTwoActivation.relu w) ∂π) ≤ C+ε ∧
          (∀ clipped : Bool, (∫ w, risk D (fun x => maybeClipped clipped
              (output BatchTwoActivation.relu w x)) ∂π) ≤ C+ε) ∧
          ∀ within after : Bool,
            risk D (fun x => maybeClipped after (rawMean π
              (fun w x => maybeClipped within (output BatchTwoActivation.relu w x)) x)) ≤ C+ε := by
  intro A l Rg C _hl1
  have hn' : 0 < n := by omega
  obtain ⟨E,hE,hP,hS⟩ := relu_oracle_sample_event (J := Nat.clog 2 n) hd hm hn' D hD g hB hg hδ hδ1.le
  have hA : 0 ≤ A := reluShellDeviation_nonneg hd
  obtain ⟨hl,hln,hCal⟩ := reluUpperRegularization_bounds (r := r) hd hn' (δ := δ) (T := 1) (by norm_num)
  have hCount : reluUpperShellCount n 1 = Nat.clog 2 n := by simp [reluUpperShellCount]
  simp only [hCount,Real.one_rpow,mul_one] at hCal
  refine ⟨E,hE,hP,?_⟩
  intro S hSE N hNm
  have hN : 0 < N := hm.trans_le hNm
  obtain ⟨hx,hy,hTeacher,hShell⟩ := hS S hSE
  obtain ⟨v,hv,hvE,_⟩ := relu_teacher_balanced_layers hd hm hNm hB g hg
  have he : output BatchTwoActivation.relu v = output BatchTwoActivation.relu g := funext hv
  have hTeacher' : empiricalRisk S (output BatchTwoActivation.relu v) ≤
      risk D (output BatchTwoActivation.relu v)+reluTeacherDeviation n δ Rg (reluTeacherAmplitude d m r B) := by
    rwa [he]
  have h := relu_strong_oracle_from_shells hd hN hn' D hD S hx hy v hA hl hln
    (show weightedSquaredNorm v ≤ reluTeacherEnergy d m r B from hvE) hTeacher' hCal
    (fun j w hj hw => hShell j hj hN w hw)
  simp only [he] at h
  refine ⟨fun w hw clipped => (relu_clipped_weight_risk_le hd hN D hD w clipped).trans (h.1 w hw),?_⟩
  intro ε hε
  have hPos : ∀ᶠ σ : ℝ in 𝓝[>] (0:ℝ), 0 < σ := self_mem_nhdsWithin
  have hScale : ∀ᶠ σ : ℝ in 𝓝[>] (0:ℝ), (N:ℝ)*σ^2 ≤ 1 := by
    have hc : ContinuousAt (fun σ : ℝ => (N:ℝ)*σ^2) 0 :=
      (continuous_const.mul (continuous_id.pow 2)).continuousAt
    have hb : ∀ᶠ σ : ℝ in 𝓝 (0:ℝ), (N:ℝ)*σ^2 < 1 :=
      hc.eventually (gt_mem_nhds (by simp : (N:ℝ)*(0:ℝ)^2 < 1))
    exact (hb.filter_mono nhdsWithin_le_nhds).mono (fun _ h => h.le)
  filter_upwards [h.2 ε hε,hPos,hScale] with σ hs hσ hscale
  exact ⟨hs.1, fun clipped =>
    (relu_gibbs_risk_comparisons (r := r) hd hN D hD hσ hscale hl S hx clipped false).1.trans hs.1,
    hs.2⟩

/-- Sharp ReLU manuscript, Theorem `thm:finite-upper-relu`. The
statistical event is simultaneous in width and the allowed scale exponent. -/
theorem relu_sharp_finite_upper_including_draws {d m r n : ℕ} (hd : 0 < d) (hm : 0 < m) (hn : 2 ≤ n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    (g : Weights d m r) {B δ : ℝ} (hB : 0 ≤ B) (hg : boundedWeights B g)
    (hδ : 0 < δ) (hδ1 : δ < 1) :
    let D₀ := (d:ℝ)+r+2
    let T := 8+2*D₀*Real.log 2
    let A := reluShellDeviation d r n (reluUpperShellCount n T) δ
    let l := reluUpperRegularization d r n T δ
    let E := reluTeacherEnergy d m r B
    let U := reluTeacherAmplitude d m r B
    let Rg := risk D (output BatchTwoActivation.relu g)
    let K := Real.sqrt 2*(r+2:ℝ)*(Real.sqrt (E/(r+2:ℝ))+1)^(r+1)
    let G := E+1+D₀*Real.log 2+2*D₀*Real.log (4*K*(U+1)/l)
    let M := 1+(2*D₀+4*(r+2:ℝ))^(r+2)
    let C := Rg+l*G+(Real.sqrt T*A+A^2)+reluTeacherDeviation n δ Rg U+2*M*Real.exp (-1/l)
    l ≤ 1 →
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ 1-δ ≤ (iid D n).real E ∧
      ∀ S ∈ E, ∀ N ≥ m, ∀ γ : ℝ, (2 ≤ γ ∨ (r=0 ∧ 1 ≤ γ)) →
        let σ := Real.sqrt ((N:ℝ)^(-γ))
        let L := fun w : Weights d N r => empiricalRisk S (output BatchTwoActivation.relu w)
        let π := gibbs (smallPrior d N r σ) L (2*l*σ^2)
        (∫ w, risk D (output BatchTwoActivation.relu w) ∂π) ≤ C ∧
        (∀ clipped : Bool, (∫ w, risk D (fun x => maybeClipped clipped
            (output BatchTwoActivation.relu w x)) ∂π) ≤ C) ∧
        ∀ within after : Bool,
          risk D (fun x => maybeClipped after (rawMean π
            (fun w x => maybeClipped within (output BatchTwoActivation.relu w x)) x)) ≤ C := by
  intro D₀ T A l E U Rg K G M C hl1
  have hn' : 0 < n := by omega
  have hT : 0 < T := by unfold T D₀; positivity [Real.log_nonneg (by norm_num : (1:ℝ) ≤ 2)]
  have hA : 0 ≤ A := reluShellDeviation_nonneg hd
  have hE : 0 ≤ E := by unfold E reluTeacherEnergy; positivity
  have hU : 0 ≤ U := by unfold U reluTeacherAmplitude; positivity
  obtain ⟨hl,hln,hCal⟩ := reluUpperRegularization_bounds (r := r) hd hn' (δ := δ) hT
  obtain ⟨Es,hEs,hP,hS⟩ := relu_oracle_sample_event (J := reluUpperShellCount n T) hd hm hn' D hD g hB hg hδ hδ1.le
  refine ⟨Es,hEs,hP,?_⟩
  intro S hSE N hNm γ hγ σ L π
  have hN : 0 < N := hm.trans_le hNm
  obtain ⟨hx,hy,hTeacher,hShell⟩ := hS S hSE
  obtain ⟨hσ,hScale,hBudget⟩ := relu_finite_scale_budget (d := d) hN hγ
  obtain ⟨v,hv,hvE,hvLayer⟩ := relu_teacher_balanced_layers hd hm hNm hB g hg
  have he : output BatchTwoActivation.relu v = output BatchTwoActivation.relu g := funext hv
  have hLayer (k) : BatchTwoActivation.weightedLayerEnergy v k ≤ E/(r+2:ℝ) := by
    have hpos : 0 < (r+2:ℝ) := by positivity
    apply (le_div_iff₀ hpos).2
    unfold E reluTeacherEnergy
    nlinarith only [mul_le_mul_of_nonneg_right (hvLayer k) hpos.le]
  have hAmplitude (i) : |output BatchTwoActivation.relu v (S i).1| ≤ U := by
    rw [he]
    exact relu_teacher_amplitude hd hm hB g hg (S i).1 (hx i)
  have hTeacher' : empiricalRisk S (output BatchTwoActivation.relu v) ≤
      risk D (output BatchTwoActivation.relu v)+reluTeacherDeviation n δ Rg U := by
    rwa [he]
  have h := relu_finite_oracle_from_shells (l := l) (D₀ := D₀) hd hN hn' D hD S hx hy v
    hE hU hLayer hvE hAmplitude hσ hScale hl hl1 hln hBudget hA hTeacher' hCal
    (fun j w hj hw => hShell j hj hN w hw)
  simp only [he] at h
  exact ⟨h,fun clipped =>
    (relu_gibbs_risk_comparisons (r := r) hd hN D hD hσ hScale hl S hx clipped false).1.trans h,
    fun within after => (relu_gibbs_prediction_risk_le hd hN D hD hσ hScale hl S hx within after).trans h⟩

/-- Projection retaining the original raw-risk and posterior-mean interface. -/
theorem relu_sharp_strong_upper {d m r n : ℕ} (hd : 0 < d) (hm : 0 < m) (hn : 2 ≤ n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    (g : Weights d m r) {B δ : ℝ} (hB : 0 ≤ B) (hg : boundedWeights B g)
    (hδ : 0 < δ) (hδ1 : δ < 1) :
    let A := reluShellDeviation d r n (Nat.clog 2 n) δ
    let l := reluUpperRegularization d r n 1 δ
    let Rg := risk D (output BatchTwoActivation.relu g)
    let C := Rg+l*reluTeacherEnergy d m r B+(A+A^2)+
      reluTeacherDeviation n δ Rg (reluTeacherAmplitude d m r B)
    l ≤ 1 →
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ 1-δ ≤ (iid D n).real E ∧
      ∀ S ∈ E, ∀ N ≥ m,
        (∀ w : Weights d N r,
          (∀ z : Weights d N r, reluStrongObjective S l w ≤ reluStrongObjective S l z) →
          ∀ clipped : Bool,
            risk D (fun x => maybeClipped clipped (output BatchTwoActivation.relu w x)) ≤ C) ∧
        ∀ ε > 0, ∀ᶠ σ in 𝓝[>] (0:ℝ),
          let L := fun w : Weights d N r => empiricalRisk S (output BatchTwoActivation.relu w)
          let π := gibbs (smallPrior d N r σ) L (2*l*σ^2)
          (∫ w, risk D (output BatchTwoActivation.relu w) ∂π) ≤ C+ε ∧
          ∀ within after : Bool,
            risk D (fun x => maybeClipped after (rawMean π
              (fun w x => maybeClipped within (output BatchTwoActivation.relu w x)) x)) ≤ C+ε := by
  intro A l Rg C hl1
  obtain ⟨X,hX,hP,hGood⟩ := relu_sharp_strong_upper_including_draws hd hm hn D hD g hB hg hδ hδ1 hl1
  refine ⟨X,hX,hP,?_⟩
  intro S hS N hN
  obtain ⟨hmn,hgibbs⟩ := hGood S hS N hN
  refine ⟨hmn,?_⟩
  intro ε hε
  filter_upwards [hgibbs ε hε] with σ hs
  exact ⟨hs.1, hs.2.2⟩

/-- Projection retaining the original raw-risk and posterior-mean interface. -/
theorem relu_sharp_finite_upper {d m r n : ℕ} (hd : 0 < d) (hm : 0 < m) (hn : 2 ≤ n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    (g : Weights d m r) {B δ : ℝ} (hB : 0 ≤ B) (hg : boundedWeights B g)
    (hδ : 0 < δ) (hδ1 : δ < 1) :
    let D₀ := (d:ℝ)+r+2
    let T := 8+2*D₀*Real.log 2
    let A := reluShellDeviation d r n (reluUpperShellCount n T) δ
    let l := reluUpperRegularization d r n T δ
    let E := reluTeacherEnergy d m r B
    let U := reluTeacherAmplitude d m r B
    let Rg := risk D (output BatchTwoActivation.relu g)
    let K := Real.sqrt 2*(r+2:ℝ)*(Real.sqrt (E/(r+2:ℝ))+1)^(r+1)
    let G := E+1+D₀*Real.log 2+2*D₀*Real.log (4*K*(U+1)/l)
    let M := 1+(2*D₀+4*(r+2:ℝ))^(r+2)
    let C := Rg+l*G+(Real.sqrt T*A+A^2)+reluTeacherDeviation n δ Rg U+2*M*Real.exp (-1/l)
    l ≤ 1 →
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ 1-δ ≤ (iid D n).real E ∧
      ∀ S ∈ E, ∀ N ≥ m, ∀ γ : ℝ, (2 ≤ γ ∨ (r=0 ∧ 1 ≤ γ)) →
        let σ := Real.sqrt ((N:ℝ)^(-γ))
        let L := fun w : Weights d N r => empiricalRisk S (output BatchTwoActivation.relu w)
        let π := gibbs (smallPrior d N r σ) L (2*l*σ^2)
        (∫ w, risk D (output BatchTwoActivation.relu w) ∂π) ≤ C ∧
        ∀ within after : Bool,
          risk D (fun x => maybeClipped after (rawMean π
            (fun w x => maybeClipped within (output BatchTwoActivation.relu w x)) x)) ≤ C := by
  intro D₀ T A l E U Rg K G M C hl1
  obtain ⟨X,hX,hP,hGood⟩ := relu_sharp_finite_upper_including_draws hd hm hn D hD g hB hg hδ hδ1 hl1
  refine ⟨X,hX,hP,?_⟩
  intro S hS N hN γ hγ
  have h := hGood S hS N hN γ hγ
  exact ⟨h.1, h.2.2⟩

end
end NeuralGeneralization.Agnostic
