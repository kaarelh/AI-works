import NeuralGeneralization.AgnosticBoundedUpdate
import NeuralGeneralization.AgnosticRelativeConcentration

/-! The actual all-data expected-risk comparison for the bounded auxiliary
prior in the raw-width manuscript's finite-variance argument. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory InformationTheory Filter Set
open scoped BigOperators ENNReal

noncomputable section

set_option maxHeartbeats 1000000


variable {W X : Type*} [MeasurableSpace W] [MeasurableSpace X]

theorem measurable_gibbs_integral {A : Type*} [MeasurableSpace A]
    (μ : Measure W) [IsProbabilityMeasure μ] {L F : W × A → ℝ}
    (hL : Measurable L) (h0 : ∀ p, 0 ≤ L p) (hF : Measurable F) {t : ℝ} (ht : 0 < t) :
    Measurable (fun a => ∫ w, F (w,a) ∂gibbs μ (fun w => L (w,a)) t) := by
  let H := fun p : W × A => lossWeight L t p
  have hH : Measurable H := Real.measurable_exp.comp (hL.neg.div_const t)
  have he (a : A) : (∫ w, F (w,a) ∂gibbs μ (fun w => L (w,a)) t) =
      (∫ w, H (w,a)*F (w,a) ∂μ)/(∫ w, H (w,a) ∂μ) :=
    integral_gibbs μ (hL.comp (measurable_id.prodMk measurable_const)) (fun w => h0 (w,a)) ht _
  simp_rw [he]
  exact ((hH.mul hF).stronglyMeasurable.integral_prod_left'.measurable).div
    hH.stronglyMeasurable.integral_prod_left'.measurable

private theorem gibbs_add_loss (μ : Measure W) [IsProbabilityMeasure μ]
    {L G : W → ℝ} (hL : Measurable L) (h0 : ∀ w, 0 ≤ L w)
    {t : ℝ} (ht : 0 < t) : gibbs (gibbs μ L t) G t = gibbs μ (fun w => L w+G w) t := by
  simp only [gibbs_eq_tilted]
  rw [tilted_tilted (lossWeight_integrable μ hL h0 ht)]
  congr 1
  funext w
  change -L w/t+-G w/t = -(L w+G w)/t
  ring

/-- The total Gaussian negative log likelihood before division by temperature. -/
def rawSampleLoss (f : W → X → ℝ) {n : ℕ} (S : Fin n → X × ℝ) (w : W) : ℝ :=
  ∑ i, (f w (S i).1-(S i).2)^2

theorem measurable_rawSampleLoss {f : W → X → ℝ}
    (hf : Measurable (fun p : W × X => f p.1 p.2)) (n : ℕ) :
    Measurable (fun p : W × (Fin n → X × ℝ) => rawSampleLoss f p.2 p.1) := by
  unfold rawSampleLoss
  apply Finset.measurable_sum
  intro i _
  have h := (measurable_pi_apply i).comp
    (measurable_snd : Measurable (Prod.snd : W × (Fin n → X × ℝ) → _))
  exact ((hf.comp (measurable_fst.prodMk (measurable_fst.comp h))).sub
    (measurable_snd.comp h)).pow_const 2

/-- Leave-one-out comparison from an integrated one-observation update
inequality. The same proof applies to bounded labels and conditional noise. -/
theorem bounded_prior_leave_one_out_integrated (μ ρ : Measure W) [IsProbabilityMeasure μ]
    [IsProbabilityMeasure ρ] (D : Measure (X × ℝ)) [IsProbabilityMeasure D]
    (f : W → X → ℝ) (hf : Measurable (fun p : W × X => f p.1 p.2))
    {M T : ℝ} (_hM : 0 ≤ M) (hT' : 0 < T) (hB : ∀ᵐ w ∂μ, ∀ x, |f w x| ≤ M)
    (hY : Integrable (fun z : X × ℝ => z.2^2) D) (hKL : klDiv ρ μ ≠ ∞)
    (E : X × ℝ → ℝ) (hEint : Integrable E D)
    (hUpdate : ∀ Q : Measure W, ∀ [IsProbabilityMeasure Q],
      (∀ᵐ w ∂Q, ∀ x, |f w x| ≤ M) →
      (∫ z,((∫ w,f w z.1 ∂Q)-z.2)^2 ∂D) ≤
      ∫ z,(∫ w,(f w z.1-z.2)^2 ∂gibbs Q (fun w => (f w z.1-z.2)^2) T)+E z ∂D)
    (n : ℕ) :
    (∫ S,risk D (rawMean (gibbs μ (rawSampleLoss f S) T) f) ∂iid D n) ≤
      (∫ w,risk D (f w) ∂ρ)+T/(n+1)*(klDiv ρ μ).toReal+∫ z,E z ∂D := by
  let Z := X × ℝ
  let L := fun (w : W) (z : Z) => (f w z.1-z.2)^2
  let B := fun z : Z => 2*(M^2+z.2^2)
  have hLB {u : ℝ} (hu : |u| ≤ M) (z : Z) : 0 ≤ (u-z.2)^2 ∧ (u-z.2)^2 ≤ B z := by
    refine ⟨sq_nonneg _, ?_⟩
    have hsq : u^2 ≤ M^2 := (sq_le_sq).mpr (hu.trans (le_abs_self _))
    dsimp [B]
    nlinarith only [hsq, sq_nonneg (u+z.2)]
  have hL : Measurable (fun p : W × Z => L p.1 p.2) :=
    ((hf.comp (measurable_fst.prodMk (measurable_fst.comp measurable_snd))).sub
      (measurable_snd.comp measurable_snd)).pow_const 2
  have hBint : Integrable B D := ((integrable_const (M^2)).add hY).const_mul 2
  let P (k : ℕ) (S : Fin k → Z) := gibbs μ (rawSampleLoss f S) T
  have hLS (k : ℕ) (S : Fin k → Z) : Measurable (rawSampleLoss f S) :=
    (measurable_rawSampleLoss hf k).comp (measurable_id.prodMk measurable_const)
  have hLS0 (k : ℕ) (S : Fin k → Z) (w : W) : 0 ≤ rawSampleLoss f S w :=
    Finset.sum_nonneg fun _ _ => sq_nonneg _
  letI (k : ℕ) (S : Fin k → Z) : IsProbabilityMeasure (P k S) :=
    gibbs_probability μ (hLS k S) (hLS0 k S) hT'
  have hBρ : ∀ᵐ w ∂ρ, ∀ x, |f w x| ≤ M := (klDiv_ne_top_iff.mp hKL).1.ae_le hB
  have hBP (k : ℕ) (S : Fin k → Z) : ∀ᵐ w ∂P k S, ∀ x, |f w x| ≤ M :=
    (withDensity_absolutelyContinuous (μ := μ) _).ae_le hB
  let m (S : Fin n → Z) (z : Z) := rawMean (P n S) f z.1
  have hmBound (S : Fin n → Z) (z : Z) : |m S z| ≤ M := by
    have h := norm_integral_le_of_norm_le_const (μ := P n S) (f := fun w => f w z.1)
      (C := M) ((hBP n S).mono fun w hw => by simpa [Real.norm_eq_abs] using hw z.1)
    simpa [m, rawMean, Real.norm_eq_abs] using h
  have hMjoint : Measurable (fun p : Z × (Fin n → Z) => m p.2 p.1) := by
    refine measurable_gibbs_integral μ (L := fun (q : W × (Z × (Fin n → Z))) => rawSampleLoss f q.2.2 q.1)
      (F := fun q => f q.1 q.2.1.1) ?_ ?_ ?_ hT'
    · exact (measurable_rawSampleLoss hf n).comp (measurable_fst.prodMk (measurable_snd.comp measurable_snd))
    · exact fun q => hLS0 n q.2.2 q.1
    · exact hf.comp (measurable_fst.prodMk (measurable_fst.comp (measurable_fst.comp measurable_snd)))
  let A := fun p : Z × (Fin n → Z) => (m p.2 p.1-p.1.2)^2
  have hAi : Integrable A (D.prod (iid D n)) := by
    apply (hBint.comp_fst (ν := iid D n)).mono'
      ((hMjoint.sub (measurable_snd.comp measurable_fst)).pow_const 2).aestronglyMeasurable
    exact Eventually.of_forall fun p => by
      change ‖(m p.2 p.1-p.1.2)^2‖ ≤ B p.1
      rw [Real.norm_eq_abs, abs_of_nonneg (sq_nonneg _)]
      exact (hLB (hmBound p.2 p.1) p.1).2
  let G (i : Fin (n+1)) (S : Fin (n+1) → Z) := ∫ w, L w (S i) ∂P (n+1) S
  have hGm (i : Fin (n+1)) : Measurable (G i) := by
    refine measurable_gibbs_integral μ (F := fun q : W × (Fin (n+1) → Z) => L q.1 (q.2 i))
      (measurable_rawSampleLoss hf (n+1)) ?_ ?_ hT'
    · exact fun q => hLS0 (n+1) q.2 q.1
    · exact hL.comp (measurable_fst.prodMk ((measurable_pi_apply i).comp measurable_snd))
  have hGbound (i : Fin (n+1)) (S : Fin (n+1) → Z) : |G i S| ≤ B (S i) := by
    have h := norm_integral_le_of_norm_le_const (μ := P (n+1) S) (f := fun w => L w (S i))
      (C := B (S i)) ((hBP (n+1) S).mono fun w hw => by
        rw [Real.norm_eq_abs, abs_of_nonneg (hLB (hw (S i).1) (S i)).1]
        exact (hLB (hw (S i).1) (S i)).2)
    simpa [G, Real.norm_eq_abs] using h
  have hGi (i : Fin (n+1)) : Integrable (G i) (iid D (n+1)) :=
    ((measurePreserving_eval (fun _ : Fin (n+1) => D) i).integrable_comp_of_integrable hBint).mono'
      (hGm i).aestronglyMeasurable (Eventually.of_forall fun S => by
        simpa [Real.norm_eq_abs] using hGbound i S)
  let r₀ := ∫ S, risk D (rawMean (P n S) f) ∂iid D n
  let e₀ := ∫ z, E z ∂D
  have hx (i : Fin (n+1)) : r₀ ≤ (∫ S, G i S ∂iid D (n+1))+e₀ := by
    let e := MeasurableEquiv.piFinSuccAbove (fun _ : Fin (n+1) => Z) i
    have he : MeasurePreserving e (iid D (n+1)) (D.prod (iid D n)) :=
      measurePreserving_piFinSuccAbove (fun _ : Fin (n+1) => D) i
    have hpoint (p : Z × (Fin n → Z)) :
        G i (e.symm p) = ∫ w,L w p.1 ∂gibbs (P n p.2) (fun w => L w p.1) T := by
      let S := e.symm p
      have hs : e S = p := e.apply_symm_apply p
      have hfirst : S i = p.1 := congrArg Prod.fst hs
      have hrest (j : Fin n) : S (i.succAbove j) = p.2 j := congrFun (congrArg Prod.snd hs) j
      have hadd : rawSampleLoss f S = fun w => rawSampleLoss f p.2 w+L w p.1 := by
        funext w
        unfold rawSampleLoss
        rw [i.sum_univ_succAbove]
        simp only [hfirst, hrest, L, add_comm]
      have hpost : P (n+1) S = gibbs (P n p.2) (fun w => L w p.1) T := by
        dsimp only [P]
        rw [gibbs_add_loss μ (hLS _ _) (hLS0 _ _) hT', hadd]
      change (∫ w,L w (S i) ∂P (n+1) S) = _
      rw [hfirst,hpost]
    let B' (p : Z × (Fin n → Z)) := G i (e.symm p)+E p.1
    have hGI : Integrable (fun p => G i (e.symm p)) (D.prod (iid D n)) :=
      (he.symm e).integrable_comp_of_integrable (hGi i)
    have hBI : Integrable B' (D.prod (iid D n)) := hGI.add (hEint.comp_fst (ν := iid D n))
    have hInner (S : Fin n → Z) : (∫ z,A (z,S) ∂D) ≤ ∫ z,B' (z,S) ∂D := by
      have h := hUpdate (P n S) (hBP n S)
      have hEq (z : Z) : B' (z,S) = (∫ w,L w z ∂gibbs (P n S) (fun w => L w z) T)+E z := by
        unfold B'
        rw [hpoint (z,S)]
      simp_rw [hEq]
      exact h
    have h : (∫ p,A p ∂D.prod (iid D n)) ≤ ∫ p,B' p ∂D.prod (iid D n) := by
      rw [integral_prod_symm A hAi,integral_prod_symm B' hBI]
      exact integral_mono hAi.integral_prod_right hBI.integral_prod_right hInner
    change (∫ p,A p ∂D.prod (iid D n)) ≤ ∫ p,G i (e.symm p)+E p.1 ∂D.prod (iid D n) at h
    rw [integral_add hGI (hEint.comp_fst (ν := iid D n)),(he.symm e).integral_comp',
      integral_fun_fst,integral_prod_symm A hAi,probReal_univ,one_smul] at h
    exact h
  have hsum (ν : Measure W) [IsProbabilityMeasure ν] (hν : ∀ᵐ w ∂ν, ∀ x, |f w x| ≤ M)
      {k : ℕ} (S : Fin k → Z) :
      Integrable (rawSampleLoss f S) ν ∧
        (∫ w, rawSampleLoss f S w ∂ν) = ∑ i, ∫ w, L w (S i) ∂ν := by
    have hI (i : Fin k) : Integrable (fun w => L w (S i)) ν := by
      apply (integrable_const (B (S i))).mono'
        (hL.comp (measurable_id.prodMk measurable_const)).aestronglyMeasurable
      filter_upwards [hν] with w hw
      change ‖(f w (S i).1-(S i).2)^2‖ ≤ B (S i)
      rw [Real.norm_eq_abs, abs_of_nonneg (hLB (hw (S i).1) (S i)).1]
      exact (hLB (hw (S i).1) (S i)).2
    exact ⟨integrable_finsetSum _ fun i _ => hI i, integral_finsetSum _ fun i _ => hI i⟩
  let g := fun z : Z => ∫ w, L w z ∂ρ
  have hgm : Measurable g := hL.stronglyMeasurable.integral_prod_left'.measurable
  have hgi : Integrable g D := hBint.mono' hgm.aestronglyMeasurable (Eventually.of_forall fun z => by
    have h := norm_integral_le_of_norm_le_const (μ := ρ) (hBρ.mono fun w hw => by
      rw [Real.norm_eq_abs, abs_of_nonneg (hLB (hw z.1) z).1]
      exact (hLB (hw z.1) z).2)
    simpa [g] using h)
  have hSumG (i : Fin (n+1)) : Integrable (fun S : Fin (n+1) → Z => g (S i)) (iid D (n+1)) :=
    (measurePreserving_eval (fun _ : Fin (n+1) => D) i).integrable_comp_of_integrable hgi
  have hvar (S : Fin (n+1) → Z) : (∑ i, G i S) ≤ (∑ i, g (S i))+T*(klDiv ρ μ).toReal := by
    have h := (freeEnergy_eq_gibbs μ (hLS _ _) (hLS0 _ _) (hsum μ hB S).1 hT').2
    have h' := freeEnergy_le_comparison μ ρ (hLS _ _) (hLS0 _ _) hT' hKL (hsum ρ hBρ S).1
    rw [(hsum ρ hBρ S).2] at h'
    rw [h] at h'
    change (∫ w, rawSampleLoss f S w ∂P _ S)+T*(klDiv (P _ S) μ).toReal ≤ _ at h'
    rw [(hsum (P _ S) (hBP _ S) S).2] at h'
    have hn := mul_nonneg hT'.le (ENNReal.toReal_nonneg (a := klDiv (P _ S) μ))
    change (∑ i, G i S)+T*(klDiv (P _ S) μ).toReal ≤ (∑ i, g (S i))+_ at h'
    linarith only [h',hn]
  have hEV : (∫ S, ∑ i, G i S ∂iid D (n+1)) ≤
      ∫ S, (∑ i, g (S i))+T*(klDiv ρ μ).toReal ∂iid D (n+1) :=
    integral_mono (integrable_finsetSum _ (fun i _ => hGi i))
      ((integrable_finsetSum _ (fun i _ => hSumG i)).add (integrable_const (T*(klDiv ρ μ).toReal))) hvar
  rw [integral_add (integrable_finsetSum _ (fun i _ => hSumG i)) (integrable_const _),
    integral_finsetSum _ (fun i _ => hGi i), integral_finsetSum _ (fun i _ => hSumG i),
    integral_const, probReal_univ, one_smul] at hEV
  have hgEval (i : Fin (n+1)) : (∫ S, g (S i) ∂iid D (n+1)) = ∫ z, g z ∂D :=
    integral_comp_eval (μ := fun _ : Fin (n+1) => D) (i := i) hgi.aestronglyMeasurable
  have hgSum : (∑ i : Fin (n+1), ∫ S, g (S i) ∂iid D (n+1)) =
      ((n:ℝ)+1)*(∫ z, g z ∂D) := by
    simp [hgEval, nsmul_eq_mul]
  rw [hgSum] at hEV
  have hsum' := Finset.sum_le_sum (s := Finset.univ) (fun i (_ : i ∈ Finset.univ) => hx i)
  rw [Finset.sum_add_distrib] at hsum'
  simp only [Finset.sum_const, Finset.card_univ, Fintype.card_fin, nsmul_eq_mul] at hsum'
  have hgRisk : (∫ z, g z ∂D) = ∫ w, risk D (f w) ∂ρ := by
    exact integral_integral_swap (μ := D) (ν := ρ)
      ((hBint.comp_snd (μ := ρ)).mono' hL.stronglyMeasurable.aestronglyMeasurable
        ((Measure.quasiMeasurePreserving_fst (μ := ρ) (ν := D)).ae hBρ |>.mono fun p hp => by
          rw [Real.norm_eq_abs, abs_of_nonneg (hLB (hp p.2.1) p.2).1]
          exact (hLB (hp p.2.1) p.2).2)).swap
  have hk : 0 < (n:ℝ)+1 := by positivity
  have hfinal : r₀ ≤ (∫ z, g z ∂D)+T/(n+1)*(klDiv ρ μ).toReal+e₀ := by
    have h := hsum'.trans (add_le_add_left hEV _)
    push_cast at h
    apply (mul_le_mul_iff_right₀ hk).mp
    have heq : (T/((n:ℝ)+1))*(klDiv ρ μ).toReal*((n:ℝ)+1) = T*(klDiv ρ μ).toReal := by
      field_simp
    nlinarith only [h, heq]
  rw [hgRisk] at hfinal
  exact hfinal


/-- The finite-variance version pays the explicit large-label tail. -/
theorem bounded_prior_leave_one_out (μ ρ : Measure W) [IsProbabilityMeasure μ]
    [IsProbabilityMeasure ρ] (D : Measure (X × ℝ)) [IsProbabilityMeasure D]
    (f : W → X → ℝ) (hf : Measurable (fun p : W × X => f p.1 p.2))
    {M T : ℝ} (hM : 1 ≤ M) (hT : 256*M^2 ≤ T) (hB : ∀ᵐ w ∂μ, ∀ x, |f w x| ≤ M)
    (hY : Integrable (fun z : X × ℝ => z.2^2) D) (hKL : klDiv ρ μ ≠ ∞) (n : ℕ) :
    (∫ S, risk D (rawMean (gibbs μ (rawSampleLoss f S) T) f) ∂iid D n) ≤
      (∫ w, risk D (f w) ∂ρ) + T/(n+1)*(klDiv ρ μ).toReal +
      4*(∫ z, if M < |z.2| then z.2^2 else 0 ∂D) := by
  let E (z : X × ℝ) := if M < |z.2| then 4*z.2^2 else 0
  have hEmeas : Measurable E := ((measurable_snd.pow_const 2).const_mul 4).piecewise
    (measurableSet_lt measurable_const (continuous_abs.measurable.comp measurable_snd)) measurable_const
  have hEint : Integrable E D := (hY.const_mul 4).mono' hEmeas.aestronglyMeasurable
    (Eventually.of_forall fun z => by
      unfold E
      split_ifs <;> simp [sq_nonneg z.2])
  have hT₀ : 0 < T := (by positivity : 0 < 256*M^2).trans_le hT
  have hB₀ (z : X × ℝ) (w : W) (hw : |f w z.1| ≤ M) :
      (f w z.1-z.2)^2 ≤ 2*(M^2+z.2^2) := by
    have h := pow_le_pow_left₀ (abs_nonneg _) hw 2
    rw [sq_abs] at h
    nlinarith only [h,sq_nonneg (f w z.1+z.2)]
  have hUpdate (Q : Measure W) [IsProbabilityMeasure Q]
      (hQ : ∀ᵐ w ∂Q, ∀ x, |f w x| ≤ M) :
      (∫ z,((∫ w,f w z.1 ∂Q)-z.2)^2 ∂D) ≤
      ∫ z,(∫ w,(f w z.1-z.2)^2 ∂gibbs Q (fun w => (f w z.1-z.2)^2) T)+E z ∂D := by
    let L (wz : W × (X × ℝ)) := (f wz.1 wz.2.1-wz.2.2)^2
    have hL : Measurable L := ((hf.comp (measurable_fst.prodMk
      (measurable_fst.comp measurable_snd))).sub (measurable_snd.comp measurable_snd)).pow_const 2
    have hm : Measurable (fun z : X × ℝ => ∫ w,f w z.1 ∂Q) :=
      (hf.comp (measurable_fst.prodMk (measurable_fst.comp measurable_snd))).stronglyMeasurable.integral_prod_left'.measurable
    let F (z : X × ℝ) := ∫ w,L (w,z) ∂gibbs Q (fun w => L (w,z)) T
    have hF : Measurable F := measurable_gibbs_integral Q hL (fun _ => sq_nonneg _) hL hT₀
    have hV : Integrable (fun z : X × ℝ => 2*(M^2+z.2^2)) D :=
      ((integrable_const (M^2)).add hY).const_mul 2
    have hmB (z : X × ℝ) : |(∫ w,f w z.1 ∂Q)| ≤ M := by
      have hh : ∀ᵐ w ∂Q, ‖f w z.1‖ ≤ M := hQ.mono (fun w hw => by
        simpa only [Real.norm_eq_abs] using hw z.1)
      simpa only [Real.norm_eq_abs,probReal_univ,mul_one] using norm_integral_le_of_norm_le_const hh
    have hAI : Integrable (fun z : X × ℝ => ((∫ w,f w z.1 ∂Q)-z.2)^2) D :=
      hV.mono' ((hm.sub measurable_snd).pow_const 2).aestronglyMeasurable (ae_of_all _ fun z => by
        rw [Real.norm_of_nonneg (sq_nonneg _)]
        have h := pow_le_pow_left₀ (abs_nonneg _) (hmB z) 2
        rw [sq_abs] at h
        nlinarith only [h,sq_nonneg ((∫ w,f w z.1 ∂Q)+z.2)])
    have hFI : Integrable F D := hV.mono' hF.aestronglyMeasurable (ae_of_all _ fun z => by
      let Q' := gibbs Q (fun w => L (w,z)) T
      letI : IsProbabilityMeasure Q' := gibbs_probability Q
        (hL.comp (measurable_id.prodMk measurable_const)) (fun _ => sq_nonneg _) hT₀
      have hA : Q' ≪ Q := withDensity_absolutelyContinuous _ _
      have hQA : ∀ᵐ w ∂Q', ∀ x, |f w x| ≤ M := hA.ae_le hQ
      have hh : ∀ᵐ w ∂Q', ‖L (w,z)‖ ≤ 2*(M^2+z.2^2) := hQA.mono (fun w hw => by
        change ‖(f w z.1-z.2)^2‖ ≤ _
        rw [Real.norm_of_nonneg (sq_nonneg _)]
        exact hB₀ z w (hw z.1))
      change ‖∫ w,L (w,z) ∂Q'‖ ≤ 2*(M^2+z.2^2)
      simpa only [probReal_univ,mul_one] using norm_integral_le_of_norm_le_const hh)
    apply integral_mono hAI (hFI.add hEint)
    intro z
    exact bounded_prediction_gibbs_update Q _ (hf.comp (measurable_id.prodMk measurable_const)) hM hT
      (hQ.mono (fun w hw => hw z.1)) z.2
  have h := bounded_prior_leave_one_out_integrated μ ρ D f hf (zero_le_one.trans hM) hT₀ hB hY hKL E hEint hUpdate n
  have he : (∫ z,E z ∂D) = 4*(∫ z,if M < |z.2| then z.2^2 else 0 ∂D) := by
    rw [← integral_const_mul]
    apply integral_congr_ae
    exact ae_of_all _ (fun z => by by_cases hh : M < |z.2| <;> simp [E,hh])
  rwa [he] at h

end
end NeuralGeneralization.Agnostic
