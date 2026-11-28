import NeuralGeneralization.AgnosticGaussianMonotoneMultiplier
import NeuralGeneralization.AgnosticGaussianMultiplierExponential

/-! Exponential multiplier concentration for bounded residuals, with
variance in the square-root term and the envelope in the linear term. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set SquaredSampling BoundedDual
open BatchTwoContinuous BatchTwoShallow
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6200000

theorem bounded_square_exponential_moment {X : Type*} [MeasurableSpace X]
    (D : Measure X) [IsProbabilityMeasure D] {m : X → ℝ} (hm : Measurable m)
    (hI : Integrable (fun z => (m z)^2) D)
    {U M a : ℝ} (hBound : ∀ᵐ z ∂D, |m z| ≤ U) (hMom : (∫ z,(m z)^2 ∂D) ≤ M)
    (ha : 0 ≤ a) (haU : a*U^2 ≤ 1/2) :
    Integrable (fun z => Real.exp (a*(m z)^2)) D ∧
      (∫ z,Real.exp (a*(m z)^2) ∂D) ≤ Real.exp (2*a*M) := by
  have hSum : Integrable (fun z => 1+2*a*(m z)^2) D := (integrable_const _).add (hI.const_mul _)
  have hPt : ∀ᵐ z ∂D, Real.exp (a*(m z)^2) ≤ 1+2*a*(m z)^2 := hBound.mono fun z hz => by
    have he := pow_le_pow_left₀ (abs_nonneg _) hz 2
    rw [sq_abs] at he
    exact (exp_le_one_add_twice (mul_nonneg ha (sq_nonneg _))
      ((mul_le_mul_of_nonneg_left he ha).trans haU)).trans_eq (by ring)
  have hExp : Integrable (fun z => Real.exp (a*(m z)^2)) D := hSum.mono'
    (Real.measurable_exp.comp ((hm.pow_const 2).const_mul _)).aestronglyMeasurable
    (hPt.mono fun z hz => by rw [Real.norm_of_nonneg (Real.exp_nonneg _)]; exact hz)
  refine ⟨hExp,(integral_mono_ae hExp hSum hPt).trans ?_⟩
  rw [integral_add (integrable_const _) (hI.const_mul _),integral_const,probReal_univ,one_smul,integral_const_mul]
  exact (add_le_add_right (mul_le_mul_of_nonneg_left hMom (by positivity)) _).trans
    (by linarith only [Real.add_one_le_exp (2*a*M)])

def gaussianMonotonePatternCount (d n : ℕ) : ℝ := 2*((n:ℝ)+1)^(d+1)

private theorem monotone_signed_exponential_bound {d n J : ℕ} (x : Fin n → RealInput d) (m : Fin n → ℝ)
    {φ : ℝ → ℝ} (hφ : Monotone φ) {K : ℝ} (hK : 0 < K) (hB : ∀ s, |φ s| ≤ K)
    (b : Fin J → Fin (d+1) → ℝ) {t : ℝ} (ht : 0 ≤ t) :
    finiteMean (fun ε : Fin n → Bool => Real.exp (t*‖fun j : Fin J =>
        ∑ i,cubeCoordinateSign (ε i)*m i*φ (BatchTwoShallow.dot (b j) (augmentedInput (x i)))‖)) ≤
      gaussianMonotonePatternCount d n*Real.exp (t^2*K^2*(∑ i,(m i)^2)/2) := by
  let I := sampledHalfspace x
  letI : Nonempty I := ⟨sampledMonotoneRidgePattern x hφ 0 K 0⟩
  let V := ∑ i,(m i)^2
  let w (p : I) (i : Fin n) := m i*sampledHalfspaceValue p i
  let X₀ (ε : Fin n → Bool) (p : I) := ∑ i,cubeCoordinateSign (ε i)*w p i
  let Q := Real.exp (t^2*K^2*V/2)
  have hSigned (ε : Fin n → Bool) :
      ‖fun j : Fin J => ∑ i,cubeCoordinateSign (ε i)*m i*φ (BatchTwoShallow.dot (b j) (augmentedInput (x i)))‖ ≤
        K*envelope (X₀ ε) := by
    have hZ : 0 ≤ envelope (X₀ ε) :=
      (abs_nonneg _).trans (le_envelope_finite _ (Classical.choice ‹Nonempty I›))
    apply (pi_norm_le_iff_of_nonneg (mul_nonneg hK.le hZ)).2
    intro j
    rw [Real.norm_eq_abs]
    have h := sampled_monotone_weighted_sign_bound x hφ hK hB (b j)
      (fun i => cubeCoordinateSign (ε i)*m i)
    simpa only [X₀,w,mul_assoc] using h
  have hW (p : I) : (∑ i,(w p i)^2) = V := by
    simp only [w,mul_pow,← sq_abs (sampledHalfspaceValue p _),sampledHalfspaceValue_abs,one_pow,mul_one,V]
  have hTerm (p : I) :
      finiteMean (fun ε : Fin n → Bool => Real.exp ((t*K)*X₀ ε p)+Real.exp (-(t*K)*X₀ ε p)) ≤ 2*Q := by
    rw [finiteMean_add]
    have hp := finite_rademacher_mgf_le n (w p) (t*K)
    have hq := finite_rademacher_mgf_le n (w p) (-(t*K))
    rw [hW,mul_pow] at hp
    rw [hW,neg_sq,mul_pow] at hq
    exact (add_le_add hp hq).trans_eq (by unfold Q; ring)
  have hCompare (ε : Fin n → Bool) : Real.exp (t*‖fun j : Fin J =>
      ∑ i,cubeCoordinateSign (ε i)*m i*φ (BatchTwoShallow.dot (b j) (augmentedInput (x i)))‖) ≤
        Real.exp ((t*K)*envelope (X₀ ε)) :=
    Real.exp_le_exp.mpr ((mul_le_mul_of_nonneg_left (hSigned ε) ht).trans_eq (by ring))
  apply (finiteMean_mono hCompare).trans
  have hL := finiteMean_mono (fun ε : Fin n → Bool => exp_envelope_le_sum (X₀ ε) (t*K))
  rw [finiteMean_sum] at hL
  apply (hL.trans (Finset.sum_le_sum fun p _ => hTerm p)).trans
  rw [Finset.sum_const,Finset.card_univ,nsmul_eq_mul]
  have hCard : (Fintype.card I:ℝ) ≤ ((n:ℝ)+1)^(d+1) := by
    exact_mod_cast sampled_halfspace_card x
  have h := mul_le_mul_of_nonneg_right hCard (show 0 ≤ 2*Q by unfold Q; positivity)
  exact h.trans_eq (by unfold Q V gaussianMonotonePatternCount; ring)

private theorem monotone_multiplier_exponential_deviation {d n J : ℕ}
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    {m : RealInput d × ℝ → ℝ} (hm : Measurable m) (hI : Integrable (fun z => (m z)^2) D)
    {φ : ℝ → ℝ} (hφ : Monotone φ) (hφC : Continuous φ)
    {K U M t : ℝ} (hK : 0 < K) (hB : ∀ s, |φ s| ≤ K) (hU : 0 ≤ U)
    (hBound : ∀ᵐ z ∂D, |m z| ≤ U) (hMom : (∫ z,(m z)^2 ∂D) ≤ M)
    (ht : 0 ≤ t) (htU : 2*t^2*K^2*U^2 ≤ 1/2)
    (b : Fin J → Fin (d+1) → ℝ) :
    let F (z : RealInput d × ℝ) : Fin J → ℝ :=
      fun j => m z * φ (BatchTwoShallow.dot (b j) (augmentedInput z.1))
    let W (S : Fin n → RealInput d × ℝ) :=
      Real.exp (t*‖sampleSum F S-(n:ℝ) • ∫ z,F z ∂D‖)
    Integrable F D ∧ Integrable W (iid D n) ∧
      (∫ S,W S ∂iid D n) ≤ gaussianMonotonePatternCount d n*Real.exp (4*t^2*K^2*(n:ℝ)*M) := by
  intro F W
  let μ := iid D n
  let a := 2*t^2*K^2
  let P (z : RealInput d × ℝ) := Real.exp (a*(m z)^2)
  let A (S : Fin n → RealInput d × ℝ) := ∑ i,(m (S i))^2
  let H := gaussianMonotonePatternCount d n
  let G (S : Fin n → RealInput d × ℝ) := H*Real.exp (a*A S)
  have hF : Measurable F := measurable_pi_lambda _ fun j => by
    have h : Continuous (fun x : RealInput d => φ (BatchTwoShallow.dot (b j) (augmentedInput x))) := by
      apply hφC.comp
      exact continuous_finsetSum _ fun i _ => (continuous_augmentedInput i).const_mul _
    exact hm.mul (h.measurable.comp measurable_fst)
  have hFB : ∀ᵐ z ∂D, ‖F z‖ ≤ K*U := hBound.mono fun z hz => by
    apply (pi_norm_le_iff_of_nonneg (mul_nonneg hK.le hU)).2
    intro j
    rw [show F z j = m z * φ (BatchTwoShallow.dot (b j) (augmentedInput z.1)) from rfl,Real.norm_eq_abs,abs_mul]
    exact (mul_le_mul hz (hB _) (abs_nonneg _) hU).trans_eq (mul_comm _ _)
  have hFI := (integrable_const (K*U)).mono' hF.aestronglyMeasurable hFB
  obtain ⟨hWI,hSym⟩ := exponential_rademacher_symmetrization D hFI hFB ht n
  refine ⟨hFI,hWI,hSym.trans ?_⟩
  obtain ⟨hPI,hPD⟩ := bounded_square_exponential_moment D hm hI hBound hMom (show 0 ≤ a by positivity) htU
  have hG (S : Fin n → RealInput d × ℝ) : G S = H*(∏ i,P (S i)) := by
    unfold G P A
    rw [Finset.mul_sum,Real.exp_sum]
  have hGI : Integrable G μ := by
    rw [show G = (fun S => H*(∏ i,P (S i))) from funext hG]
    exact (Integrable.fintype_prod (f := fun _ : Fin n => P) (fun _ => hPI)).const_mul H
  let T (S : Fin n → RealInput d × ℝ) := finiteMean (fun ε : Fin n → Bool => Real.exp (2*t*‖signedSum F ε S‖))
  have hPt (S : Fin n → RealInput d × ℝ) : T S ≤ G S := by
    have he (ε : Fin n → Bool) : signedSum F ε S = fun j =>
        ∑ i,cubeCoordinateSign (ε i)*m (S i)*φ (BatchTwoShallow.dot (b j) (augmentedInput (S i).1)) := by
      funext j
      simp only [signedSum,F,Finset.sum_apply,Pi.smul_apply,smul_eq_mul,mul_assoc]
    have h := monotone_signed_exponential_bound (fun i => (S i).1) (fun i => m (S i)) hφ hK hB b
      (show 0 ≤ 2*t by positivity)
    simp_rw [T,he]
    refine h.trans_eq ?_
    unfold G a A H
    congr 2
    ring
  have hT : Measurable T := by
    unfold T finiteMean
    apply Measurable.div_const
    apply Finset.measurable_sum
    intro ε _
    apply Real.measurable_exp.comp
    apply Measurable.const_mul
    apply Measurable.norm
    unfold signedSum
    exact Finset.measurable_sum _ fun i _ =>
      (show Measurable (fun S : Fin n → RealInput d × ℝ => F (S i)) from
        hF.comp (measurable_pi_apply i)).const_smul (cubeCoordinateSign (ε i))
  have hT₀ (S : Fin n → RealInput d × ℝ) : 0 ≤ T S := by unfold T finiteMean; positivity
  have hTI : Integrable T μ := hGI.mono' hT.aestronglyMeasurable
    (ae_of_all _ fun S => by rw [Real.norm_of_nonneg (hT₀ S)]; exact hPt S)
  apply (integral_mono hTI hGI hPt).trans
  simp_rw [hG]
  rw [integral_const_mul,show μ = Measure.pi (fun _ : Fin n => D) from rfl,
    integral_fintype_prod_eq_pow,Fintype.card_fin]
  have hH : 0 ≤ H := by unfold H gaussianMonotonePatternCount; positivity
  apply (mul_le_mul_of_nonneg_left (pow_le_pow_left₀ (integral_nonneg fun _ => Real.exp_nonneg _) hPD n) hH).trans_eq
  rw [← Real.exp_nat_mul]
  congr 2
  unfold a
  ring

def gaussianMonotoneBernsteinLog (d n : ℕ) (δ : ℝ) : ℝ :=
  Real.log (gaussianMonotonePatternCount d n/δ)

def gaussianMonotoneBernsteinRadius (d n : ℕ) (K U M δ : ℝ) : ℝ :=
  4*K*(Real.sqrt (M*gaussianMonotoneBernsteinLog d n δ/(n:ℝ))+
    U*gaussianMonotoneBernsteinLog d n δ/(n:ℝ))

private theorem monotone_multiplier_bounded_family {d n J : ℕ} (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    {m : RealInput d × ℝ → ℝ} (hm : Measurable m) (hI : Integrable (fun z => (m z)^2) D)
    {φ : ℝ → ℝ} (hφ : Monotone φ) (hφC : Continuous φ)
    {K U M δ : ℝ} (hK : 0 < K) (hB : ∀ s, |φ s| ≤ K)
    (hU : 0 < U) (hBound : ∀ᵐ z ∂D, |m z| ≤ U) (hM : 0 ≤ M)
    (hMom : (∫ z,(m z)^2 ∂D) ≤ M) (hδ : 0 < δ) (hδ₁ : δ ≤ 1)
    (b : Fin J → Fin (d+1) → ℝ) :
    let Z := gaussianMonotoneBernsteinRadius d n K U M δ
    let F (j : Fin J) (z : RealInput d × ℝ) := m z*φ (BatchTwoShallow.dot (b j) (augmentedInput z.1))
    (iid D n).real {S | ∃ j, Z <
      |(∑ i,F j (S i))/(n:ℝ)-(∫ z,F j z ∂D)|} ≤ δ := by
  intro Z F
  let A (z : RealInput d × ℝ) : Fin J → ℝ := fun j => F j z
  let H := gaussianMonotonePatternCount d n
  let u := gaussianMonotoneBernsteinLog d n δ
  let q := Real.sqrt (4*K^2*(n:ℝ)*M/u)
  let r := q+2*K*U
  let t := r⁻¹
  let μ := iid D n
  let dev := empiricalDeviation D n A
  let E := {S | Z < dev S}
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hH : (2:ℝ) ≤ H := by
    unfold H gaussianMonotonePatternCount
    exact le_mul_of_one_le_right (by norm_num) (one_le_pow₀ (by linarith only [hnR]))
  have hu : 0 < u := Real.log_pos (by
    apply (lt_div_iff₀ hδ).2
    linarith only [hH,hδ₁])
  have hq : 0 ≤ q := Real.sqrt_nonneg _
  have hr : 0 < r := by unfold r; positivity
  have ht : 0 < t := inv_pos.mpr hr
  have hq₂ : q^2 = 4*K^2*(n:ℝ)*M/u := Real.sq_sqrt (by positivity)
  have htr : t*r = 1 := inv_mul_cancel₀ hr.ne'
  have hL : t*(2*K*U) ≤ 1 := by
    rw [← htr]
    exact mul_le_mul_of_nonneg_left (le_add_of_nonneg_left hq) ht.le
  have hT : t*q ≤ 1 := by
    rw [← htr]
    exact mul_le_mul_of_nonneg_left (le_add_of_nonneg_right (by positivity)) ht.le
  have hL₂ := pow_le_pow_left₀ (by positivity : 0 ≤ t*(2*K*U)) hL 2
  have hT₂ := pow_le_pow_left₀ (by positivity : 0 ≤ t*q) hT 2
  rw [mul_pow,hq₂] at hT₂
  have hT₁ : 4*t^2*K^2*(n:ℝ)*M ≤ u := by
    apply (div_le_one₀ hu).mp
    convert hT₂ using 1
    · ring
    · norm_num
  have hL₁ : 2*t^2*K^2*U^2 ≤ 1/2 := by nlinarith only [hL₂]
  obtain ⟨hA,hI',hInt⟩ := monotone_multiplier_exponential_deviation (n := n) D hm hI hφ hφC
    hK hB hU.le hBound hMom ht.le hL₁ b
  let G := sampleSum (n := n) A
  let c := (n:ℝ) • ∫ z,A z ∂D
  have hSum : Measurable G := by
    unfold G sampleSum
    have hAm : Measurable A := measurable_pi_lambda _ fun j => by
      have hj : Continuous (fun x : RealInput d => φ (BatchTwoShallow.dot (b j) (augmentedInput x))) := by
        apply hφC.comp
        exact continuous_finsetSum _ fun i _ => (continuous_augmentedInput i).const_mul _
      exact hm.mul (hj.measurable.comp measurable_fst)
    exact Finset.measurable_sum _ fun i _ => hAm.comp (measurable_pi_apply i)
  have hE : MeasurableSet E := measurableSet_lt measurable_const
    ((hSum.const_smul ((n:ℝ)⁻¹)).sub measurable_const).norm
  have hqEq : u*q/(n:ℝ) = 2*K*Real.sqrt (M*u/n) := by
    apply (sq_eq_sq₀ (by positivity) (by positivity)).mp
    rw [div_pow,mul_pow,hq₂,mul_pow,mul_pow,Real.sq_sqrt (by positivity)]
    field_simp
    ring
  have hZ : Z = (2*u*r)/(n:ℝ) := by
    unfold Z gaussianMonotoneBernsteinRadius r
    change 4*K*(Real.sqrt (M*u/n)+U*u/n) = _
    rw [show 2*u*(q+2*K*U)/(n:ℝ) = 2*(u*q/n)+4*K*(U*u/n) by ring,hqEq]
    ring
  have hEvent : μ.real E ≤ δ := by
    have hPt (S : Fin n → RealInput d × ℝ) (hS : S ∈ E) :
        Real.exp (2*u) ≤ Real.exp (t*‖G S-c‖) := by
      have h : Z < ‖G S-c‖/(n:ℝ) := by
        change Z < dev S at hS
        rwa [show dev S = empiricalDeviation D n A S from rfl,empiricalDeviation_eq_div D hn] at hS
      have h' := mul_le_mul_of_nonneg_left ((lt_div_iff₀ hnR).mp h).le ht.le
      rw [hZ,div_mul_cancel₀ _ hnR.ne',show t*(2*u*r) = 2*u*(t*r) by ring,htr,mul_one] at h'
      exact Real.exp_le_exp.mpr h'
    have h := markov_real_event μ hI' (ae_of_all _ fun _ => Real.exp_nonneg _) hE (Real.exp_pos _) hPt
    apply h.trans
    apply (div_le_iff₀ (Real.exp_pos _)).mpr
    have hH₀ : 0 < H := by linarith only [hH]
    have hLarge := hInt.trans (mul_le_mul_of_nonneg_left (Real.exp_le_exp.mpr hT₁) hH₀.le)
    have he : H*Real.exp u = δ*Real.exp (2*u) := by
      rw [show 2*u = u+u by ring,Real.exp_add]
      have hU : Real.exp u = H/δ := Real.exp_log (by positivity)
      rw [hU]
      field_simp
    exact hLarge.trans_eq he
  apply (measureReal_mono (s₂ := E) ?_).trans hEvent
  rintro S ⟨j,hj⟩
  have hEval : |(∑ i,F j (S i))/(n:ℝ)-(∫ z,F j z ∂D)| ≤ dev S := by
    have h := norm_le_pi_norm (fun j : Fin J => (((n:ℝ)⁻¹ • sampleSum A S)-(∫ z,A z ∂D)) j) j
    have hInt := ((ContinuousLinearMap.proj (R := ℝ) (φ := fun _ : Fin J => ℝ) j).integral_comp_comm hA).symm
    change (∫ z,A z ∂D) j = (∫ z,A z j ∂D) at hInt
    change ‖(((n:ℝ)⁻¹ • sampleSum A S)-(∫ z,A z ∂D)) j‖ ≤ dev S at h
    simpa only [Real.norm_eq_abs,sampleSum,Pi.sub_apply,Pi.smul_apply,
      smul_eq_mul,Finset.sum_apply,hInt,A,div_eq_inv_mul] using h
  exact hj.trans_le hEval

theorem gaussian_monotone_bounded_multiplier_event {d n : ℕ} (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    {m : RealInput d × ℝ → ℝ} (hm : Measurable m) (hI : Integrable (fun z => (m z)^2) D)
    {φ : ℝ → ℝ} (hφ : Monotone φ) (hφC : Continuous φ)
    {K U M δ : ℝ} (hK : 0 < K) (hB : ∀ s, |φ s| ≤ K)
    (hU : 0 < U) (hBound : ∀ᵐ z ∂D, |m z| ≤ U) (hM : 0 ≤ M)
    (hMom : (∫ z,(m z)^2 ∂D) ≤ M) (hδ : 0 < δ) (hδ₁ : δ ≤ 1) :
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, ∀ {k : ℕ} (b : Fin k → Fin (d+1) → ℝ) (c : Fin k → ℝ),
        let f := boundedRidgeSum φ b c
        |(∑ i,m (S i)*f (S i).1)/(n:ℝ)-(∫ z,m z*f z.1 ∂D)| ≤
          (∑ j,|c j|)*gaussianMonotoneBernsteinRadius d n K U M δ := by
  exact monotone_multiplier_event_of_finite_families D hm hI hφC hB hδ
    (fun b => monotone_multiplier_bounded_family hn D hm hI hφ hφC hK hB hU hBound hM hMom hδ hδ₁ b)

theorem bounded_empirical_square_event {X : Type*} [MeasurableSpace X] {n : ℕ}
    (hn : 0 < n) (D : Measure X) [IsProbabilityMeasure D] {m : X → ℝ} (hm : Measurable m)
    (hI : Integrable (fun z => (m z)^2) D)
    {U M δ : ℝ} (hU : 0 < U) (hBound : ∀ᵐ z ∂D, |m z| ≤ U) (hMom : (∫ z,(m z)^2 ∂D) ≤ M)
    (hδ : 0 < δ) :
    let L := 2*M+2*U^2*Real.log (1/δ)/(n:ℝ)
    ∃ E : Set (Fin n → X), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, (∑ i,(m (S i))^2)/(n:ℝ) ≤ L := by
  intro L
  let a := (2*U^2)⁻¹
  let P (z : X) := Real.exp (a*(m z)^2)
  let H (S : Fin n → X) := ∑ i,(m (S i))^2
  let E := {S | L < H S/(n:ℝ)}
  let μ := iid D n
  have ha : 0 < a := by unfold a; positivity
  have hU₂ : a*U^2 = 1/2 := by unfold a; field_simp
  obtain ⟨hPI,hPD⟩ := bounded_square_exponential_moment D hm hI hBound hMom ha.le hU₂.le
  have hE : MeasurableSet E := measurableSet_lt measurable_const
    ((Finset.measurable_sum _ (fun i _ => ((hm.comp (measurable_pi_apply i)).pow_const 2))).div_const _)
  have hProd : Integrable (fun S : Fin n → X => ∏ i,P (S i)) μ :=
    Integrable.fintype_prod (fun _ => hPI)
  have hPoint (S : Fin n → X) : (∏ i,P (S i)) = Real.exp (a*H S) := by
    unfold H P
    rw [Finset.mul_sum,Real.exp_sum]
  have hAvg : (∫ S : Fin n → X, (∏ i,P (S i)) ∂μ) ≤ Real.exp (2*a*(n:ℝ)*M) := by
    rw [show μ = Measure.pi (fun _ : Fin n => D) from rfl,integral_fintype_prod_eq_pow,Fintype.card_fin]
    refine (pow_le_pow_left₀ (integral_nonneg fun _ => Real.exp_nonneg _) hPD n).trans_eq ?_
    rw [← Real.exp_nat_mul]
    congr 1
    ring
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  refine ⟨E,hE,?_ ,fun S hS => le_of_not_gt hS⟩
  have h := markov_real_event μ hProd
    (ae_of_all _ fun S => by change 0 ≤ ∏ i,P (S i); rw [hPoint]; exact Real.exp_nonneg _) hE
    (Real.exp_pos (a*(n:ℝ)*L)) (fun S hS => by
      rw [hPoint]
      apply Real.exp_le_exp.mpr
      exact mul_le_mul_of_nonneg_left
        ((show L*(n:ℝ) ≤ H S from ((lt_div_iff₀ hnR).mp (show L < H S/(n:ℝ) from hS)).le).trans_eq'
          (mul_comm _ _)) ha.le |>.trans_eq' (by ring))
  apply h.trans
  apply (div_le_iff₀ (Real.exp_pos _)).2
  apply hAvg.trans_eq
  have hT : a*(n:ℝ)*L = 2*a*(n:ℝ)*M+Real.log (1/δ) := by
    unfold L a
    field_simp
  rw [hT,Real.exp_add,Real.exp_log (by positivity)]
  field_simp


end
end NeuralGeneralization.Agnostic
