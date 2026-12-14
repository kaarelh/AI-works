import NeuralGeneralization.AgnosticIndependentQuantized
import NeuralGeneralization.AgnosticIndependentEntropy

/-! An arbitrary analog prefix and a digital suffix with a signed margin.
Only the prefix depth enters its propagation precision. Digital layers
restore the requested bit accuracy independently of the suffix depth. -/
namespace NeuralGeneralization.Agnostic
open ConcreteModel CountingGate BatchTwoContinuous MeasureTheory ProbabilityTheory InformationTheory Set
open scoped ENNReal BigOperators
noncomputable section
set_option backward.isDefEq.respectTransparency false

private theorem affine_error {d r : ℕ} (T : SharedRawMarkerTeacher d r) (s : Fin r)
    (i : Fin (T.width s.succ)) (f g : Fin (T.width s.castSucc) → ℝ)
    {u η : ℝ} (h : ∀ j, |f j-g j| ≤ u) :
    |(T.layerAffine s f i+η)-T.layerAffine s g i| ≤ (∑ j, |T.hidden s (i,j)|)*u+|η| := by
  have he : T.layerAffine s f i+η-T.layerAffine s g i = (∑ j,T.hidden s (i,j)*(f j-g j))+η := by
    unfold SharedRawMarkerTeacher.layerAffine
    simp only [mul_sub,Finset.sum_sub_distrib]
    ring
  rw [he,Finset.sum_mul]
  apply (abs_add_le _ _).trans
  apply add_le_add _ le_rfl
  exact (Finset.abs_sum_le_sum_abs _ _).trans (Finset.sum_le_sum (fun j _ => by
    rw [abs_mul]; exact mul_le_mul_of_nonneg_left (h j) (abs_nonneg _)))

/-- Margin after replacing exact input bits by their analog prefix outputs.
Unused prefix features can be assigned arbitrary values. -/
theorem independent_bit_interface_margin {m : ℕ} (a x b : Fin m → ℝ) (v : ℝ) (sign : Bool)
    {G δ : ℝ} (hG : 0 ≤ G) (hδ : (m:ℝ)*δ ≤ 1/8)
    (hNear : ∀ j, a j ≠ 0 → |x j-b j| ≤ δ) (ha : ∀ j, |a j| ≤ G)
    (hMargin : G ≤ labelReal sign*(v+∑ j,a j*b j)) (hδ₀ : 0 ≤ δ) :
    7*G/8 ≤ labelReal sign*(v+∑ j,a j*x j) := by
  have hd j : |a j*(x j-b j)| ≤ G*δ := by
    by_cases hz : a j = 0
    · simp [hz,mul_nonneg hG hδ₀]
    · rw [abs_mul]; exact mul_le_mul (ha j) (hNear j hz) (abs_nonneg _) hG
  have hh := (Finset.abs_sum_le_sum_abs (fun j => a j*(x j-b j)) Finset.univ).trans
    (Finset.sum_le_sum (fun j _ => hd j))
  simp only [Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul] at hh
  have hsg := neg_le_abs (labelReal sign*(∑ j,a j*(x j-b j)))
  rw [abs_mul,abs_labelReal,one_mul] at hsg
  simp only [mul_sub,Finset.sum_sub_distrib] at hh hsg
  nlinarith only [hMargin,hsg,hh,mul_le_mul_of_nonneg_left hδ hG]

theorem independent_prefix_bit_comparison {c p θ : ℝ} (hc : 0 < c) (hp : 2 < p) (hθ : 0 < θ) :
    ∃ k g q : ℝ, 0 < k ∧ 0 < g ∧ 0 < q ∧ ∀ {d r N m J : ℕ}, 0 < N → 0 < J →
      ∀ (T : SharedRawMarkerTeacher d r), (∀ s, T.width s ≤ m) → ∀
      (e : ∀ s, Fin (T.width s) ↪ Fin N) {A G M δ : ℝ}, 0 ≤ A → 0 < G →
      1 ≤ M → 0 < δ → δ ≤ 1 → (m:ℝ)*δ ≤ 1/8 → 2*Real.exp (-G) ≤ δ →
      |T.readoutBias|+readoutVariation T.readout ≤ 4*M →
      (∀ s : Fin r, ∀ i, (∑ j, |T.hidden s (i,j)|) ≤ if s.val+1 < J then A else (m:ℝ)*G) →
      let v := δ/(1+A)^J
      let budget := fun s : Fin (r+1) => if s.val < J then v else G/8
      let ε := fun s => independentPrecision d m (budget s)
      let er := independentPrecision 0 m δ
      let μ := independentNetworkPrior (independentFanIn d N r) N c p θ
      ∃ law : Measure (IndependentDenseLatents d N r), IsProbabilityMeasure law ∧
        klDiv law μ ≤ ENNReal.ofReal (independentDenseEntropy k g q c p θ T e ε er) ∧
        ∀ᵐ w ∂law, independentReadoutEnvelope w ≤ 6*M ∧
          ∀ (D : Measure (RawInputCube d)) [IsProbabilityMeasure D] (target : RawInputCube d → ℝ),
          Measurable target → (∀ x, |target x| ≤ 4*M) →
          ∀ (E : Set (RawInputCube d)) {ξ : ℝ}, MeasurableSet E → D.real Eᶜ ≤ ξ →
          (∀ x ∈ E, ∃ h : ∀ s, Fin (T.width s) → ℝ,
            (∀ i, h 0 i = Real.tanh (T.firstAffine x.val i)) ∧
            (∀ s : Fin r, ∀ i, if s.val+1 < J then h s.succ i = Real.tanh (T.layerAffine s (h s.castSucc) i)
              else ∃ b : Bool, h s.succ i = labelReal b ∧ 7*G/8 ≤ labelReal b*T.layerAffine s (h s.castSucc) i) ∧
            target x = T.readoutBias+∑ j,T.readout j*h (Fin.last r) j) →
          (∫ x, (independentDenseOutput w x.val-target x)^2 ∂D) ≤ (5*M*δ)^2+(10*M)^2*ξ := by
  obtain ⟨k,g,q,hk,hg,hq,hComp⟩ := independent_dense_teacher_comparison hc hp hθ
  refine ⟨k,g,q,hk,hg,hq,?_⟩
  intro d r N m J hN hJ T hm e A G M δ hA hG hM hδ hδ₁ hSmall hSat hV hRows v budget ε er μ
  have hbase : 1 ≤ 1+A := by linarith only [hA]
  have hv : 0 < v := div_pos hδ (pow_pos (zero_lt_one.trans_le hbase) _)
  have hbud s : 0 < budget s := by unfold budget; split <;> positivity
  obtain ⟨hε,hFirst,hLayer⟩ := independent_compiler_precision T e hm budget hbud
  have her := (independent_precision_bounds 0 m hδ).1
  obtain ⟨law,hl,hKL,hW⟩ := hComp hN T e ε hε er her
  rw [independent_dense_entropy_eq hN hk hg hq hc hθ T e (fun s => (hε s).1) her.1] at hKL
  refine ⟨law,hl,hKL,?_⟩
  have hEr := independent_output_precision T e (hm _) hδ
  filter_upwards [hW] with w hw
  have hCap : independentReadoutEnvelope w ≤ 6*M := by linarith only [hw.2.1,hEr,hV,hδ₁,hM]
  refine ⟨hCap,?_⟩
  intro D _ target ht hTarget E ξ hE hMass hIdeal
  have hz : Measurable (fun x : RawInputCube d => independentDenseOutput w x.val) :=
    independent_dense_output_measurable.comp (measurable_const.prodMk measurable_subtype_coe)
  apply (square_integral_of_bounded_good_set D _ (hz.sub ht) E hE (fun x => (abs_sub _ _).trans
    ((add_le_add ((independent_dense_output_bound w x.val).trans hCap) (hTarget x)).trans_eq (by ring))) ?_ hMass).2
  intro x hx
  obtain ⟨h,hInit,hNext,hTar⟩ := hIdeal x hx
  obtain ⟨η₀,η,hη₀,hη,hf₀,hf⟩ := hw.1 x
  let f := fun s (i : Fin (T.width s)) => independentDenseTrace w x.val s (e s i)
  change ∀ i, f 0 i = _ at hf₀
  change ∀ s i, f s.succ i = Real.tanh (T.layerAffine s (f s.castSucc) i+η s i) at hf
  let tol (s : Fin (r+1)) := if s.val < J then v*(1+A)^s.val else δ
  have htol (s) : tol s ≤ δ := by
    unfold tol
    split
    next hs =>
      unfold v
      rw [div_mul_eq_mul_div]
      apply (div_le_iff₀ (pow_pos (zero_lt_one.trans_le hbase) _)).mpr
      exact mul_le_mul_of_nonneg_left (pow_le_pow_right₀ hbase hs.le) hδ.le
    next => exact le_rfl
  have hErr (s : Fin (r+1)) : ∀ i, |f s i-h s i| ≤ tol s := by
    induction s using Fin.induction with
    | zero =>
      intro i
      rw [hInit]
      rw [hf₀]
      have hh := tanh_lipschitzWith.dist_le_mul (T.firstAffine x.val i+η₀ i) (T.firstAffine x.val i)
      simp only [Real.dist_eq,NNReal.coe_one,one_mul,add_sub_cancel_left] at hh
      exact hh.trans ((hη₀ i).trans ((hFirst i).trans_eq (by simp [budget,tol,hJ])))
    | succ s ih =>
      intro i
      have hη' := (hη s i).trans (hLayer s i)
      have herr := affine_error T s i (f s.castSucc) (h s.castSucc) (η := η s i) ih
      have htt : 0 ≤ tol s.castSucc := by unfold tol; split <;> positivity
      have hs := hNext s i
      rw [hf]
      by_cases hsJ : s.val+1 < J
      · rw [if_pos hsJ] at hs
        rw [hs]
        have hs₀ : s.val < J := by omega
        have hN' : |η s i| ≤ v := by simpa only [budget,Fin.val_succ,if_pos hsJ] using hη'
        have hW' := (hRows s i).trans_eq (if_pos hsJ)
        have hErr := herr.trans (add_le_add (mul_le_mul_of_nonneg_right hW' htt) hN')
        have hh := tanh_lipschitzWith.dist_le_mul (T.layerAffine s (f s.castSucc) i+η s i) (T.layerAffine s (h s.castSucc) i)
        simp only [Real.dist_eq,NNReal.coe_one,one_mul] at hh
        apply hh.trans (hErr.trans ?_)
        simp only [tol,Fin.val_castSucc,Fin.val_succ,if_pos hs₀,if_pos hsJ,pow_succ]
        nlinarith only [le_mul_of_one_le_right hv.le (one_le_pow₀ (n := s.val) hbase)]
      · rw [if_neg hsJ] at hs
        obtain ⟨b,hb,hMargin⟩ := hs
        rw [hb]
        have hNoise : |η s i| ≤ G/8 := by simpa only [budget,Fin.val_succ,if_neg hsJ] using hη'
        have hW' := (hRows s i).trans_eq (if_neg hsJ)
        have hDiff := herr.trans (add_le_add (mul_le_mul hW' (htol _) htt (by positivity)) hNoise)
        have hNeg := neg_le_abs (labelReal b*((T.layerAffine s (f s.castSucc) i+η s i)-T.layerAffine s (h s.castSucc) i))
        rw [abs_mul,abs_labelReal,one_mul] at hNeg
        have hmarg : G/2 ≤ labelReal b*(T.layerAffine s (f s.castSucc) i+η s i) := by
          nlinarith only [hMargin,hDiff,hNeg,mul_le_mul_of_nonneg_right hSmall hG.le,hG]
        have hbnd := tanh_bit_error_of_margin b hmarg
        rw [show -2*(G/2) = -G by ring] at hbnd
        simpa only [tol,Fin.val_succ,if_neg hsJ] using hbnd.trans hSat
  change |independentDenseOutput w x.val-target x| ≤ _
  rw [hTar]
  have hOut := hw.2.2 x.val (h (Fin.last r)) δ (fun j => (hErr _ j).trans (htol _))
  have hVar := (le_add_of_nonneg_left (abs_nonneg T.readoutBias)).trans hV
  linarith only [hOut,hEr,mul_le_mul_of_nonneg_right hVar hδ.le,mul_le_mul_of_nonneg_right hM hδ.le]

end
end NeuralGeneralization.Agnostic
