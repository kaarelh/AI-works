import NeuralGeneralization.AgnosticPairedLossChaining
import NeuralGeneralization.AgnosticRelativeDoubleSample

/-! One-sided uniform deviations for countable bounded squared-loss
classes, with explicit sample-size and confidence factors. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set SquaredSampling
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 2800000

theorem absoluteRad_subclass_le {A C X : Type*} [Nonempty C] (f : A → X → ℝ)
    (index : C → A) {n : ℕ} (x : Fin n → X) {B : ℝ}
    (hAmp : ∀ g i, |f g (x i)| ≤ B) :
    absoluteRad (fun c => f (index c)) x ≤ absoluteRad f x := by
  unfold absoluteRad
  apply finiteMean_mono
  intro ε
  apply envelope_le
  intro c
  apply le_envelope (fun a => (∑ i, cubeCoordinateSign (ε i)*f a (x i))/(n:ℝ))
    (B := (n:ℝ)*B/|(n:ℝ)|) _ (index c)
  intro a
  rw [abs_div]
  apply div_le_div_of_nonneg_right _ (abs_nonneg _)
  apply (Finset.abs_sum_le_sum_abs _ _).trans
  calc
    _ ≤ ∑ _ : Fin n, B := Finset.sum_le_sum fun i _ => by
      have hs : |cubeCoordinateSign (ε i)| = 1 := by cases ε i <;> norm_num [cubeCoordinateSign]
      rw [abs_mul,hs,one_mul]
      exact hAmp a i
    _ = _ := by simp

universe u v

/-- Internal covers for each subclass on an arbitrary pooled sample. -/
def HasEmpiricalSquareLossCover {A : Type u} {X : Type v} (f : A → X → ℝ)
    (n : ℕ) (B κ : ℝ) : Prop :=
  ∀ {C : Type u} [Nonempty C] (index : C → A) (x : Fin (n+n) → X) k,
    k ≤ Nat.clog 2 (n+n) →
    ∃ U : Finset C, Real.log (2*(U.card:ℝ)) ≤
        1024*(κ/B)^2*(4:ℝ)^k*((Nat.clog 2 (n+n):ℝ)+1)^2 ∧
      ∀ a, ∃ v ∈ U, ∀ i, |f (index a) (x i)-f (index v) (x i)| ≤ B/(2:ℝ)^k

theorem hasEmpiricalSquareLossCover_of_absoluteRad {A X : Type*} (f : A → X → ℝ)
    {n : ℕ} (hn : 0 < n) {B κ : ℝ} (hB : 0 < B) (hκ : B ≤ κ)
    (hAmp : ∀ a x, |f a x| ≤ B)
    (hRad : ∀ m : ℕ, 0 < m → m ≤ n+n → ∀ x : Fin m → X, absoluteRad f x ≤ κ/Real.sqrt m) :
    HasEmpiricalSquareLossCover f n B κ := by
  intro C _ index x k hk
  exact empirical_dyadic_sup_cover (fun a => f (index a)) (Nat.add_pos_left hn _) x hB hκ
    (fun a => hAmp (index a)) (fun m hm hmn y =>
      (absoluteRad_subclass_le f index y (fun a i => hAmp a (y i))).trans (hRad m hm hmn y)) k hk

def squareLossComplexityRadius (n : ℕ) (κ b u : ℝ) : ℝ :=
  (4096*κ*((Nat.clog 2 (n+n):ℝ)+1)^2+128*Real.sqrt b*Real.sqrt u)/Real.sqrt n

private theorem empiricalRisk_bounds {X : Type*} {n : ℕ} (S : Fin n → X × ℝ)
    (f : X → ℝ) {b : ℝ} (hb : 0 ≤ b) (h : ∀ i, (f (S i).1-(S i).2)^2 ≤ b) :
    0 ≤ empiricalRisk S f ∧ empiricalRisk S f ≤ b := by
  constructor
  · exact div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) (Nat.cast_nonneg _)
  by_cases hn : n=0
  · simpa [empiricalRisk,hn] using hb
  unfold empiricalRisk
  apply (div_le_iff₀ (Nat.cast_pos.mpr (Nat.pos_of_ne_zero hn))).2
  calc
    _ ≤ ∑ _ : Fin n, b := Finset.sum_le_sum fun i _ => h i
    _ = _ := by simp [mul_comm]

private theorem paired_empiricalRisk_signSwap {X : Type*} [MeasurableSpace X] {n : ℕ}
    (S S' : Fin n → X × ℝ) (ε : Fin n → Bool) (f : X → ℝ) :
    let p := signSwap ε (S,S')
    empiricalRisk p.1 f+empiricalRisk p.2 f = empiricalRisk S f+empiricalRisk S' f ∧
      empiricalRisk p.2 f-empiricalRisk p.1 f =
        ∑ i, cubeCoordinateSign (ε i)*(pairedSquaredLoss S S' f i/(n:ℝ)) := by
  intro p
  constructor
  · simp only [empiricalRisk,← add_div,← Finset.sum_add_distrib]
    congr 1
    apply Finset.sum_congr rfl
    intro i _
    cases hi : ε i <;> simp [p,signSwap,hi,add_comm]
  · simp only [empiricalRisk,← sub_div,← Finset.sum_sub_distrib]
    simp_rw [← mul_div_assoc]
    rw [Finset.sum_div]
    apply Finset.sum_congr rfl
    intro i _
    cases hi : ε i <;> simp [p,signSwap,hi,cubeCoordinateSign,pairedSquaredLoss]

/-- The relative two-sample event is bounded on every fixed pooled
sample satisfying the loss envelope. -/
theorem paired_square_loss_relative_tail_of_cover {A X : Type*} [MeasurableSpace X]
    (f : A → X → ℝ) {n : ℕ} (hn : 0 < n) (S S' : Fin n → X × ℝ)
    {B κ b u : ℝ} (hB : 0 < B) (hκ : B ≤ κ) (hb : 0 < b) (hB_b : B ≤ Real.sqrt b)
    (hu : 1 ≤ u) (hAmp : ∀ a x, |f a x| ≤ B)
    (hCover : HasEmpiricalSquareLossCover f n B κ)
    (hLoss : ∀ a i, (f a (S i).1-(S i).2)^2 ≤ b)
    (hLoss' : ∀ a i, (f a (S' i).1-(S' i).2)^2 ≤ b) :
    let j := Nat.clog 2 (n+n)
    let θ := squareLossComplexityRadius n κ b u
    finiteProbability (fun ε : Fin n → Bool =>
      let p := signSwap ε (S,S')
      ∃ a, θ*Real.sqrt (empiricalRisk p.1 (f a)+empiricalRisk p.2 (f a)) <
        empiricalRisk p.2 (f a)-empiricalRisk p.1 (f a)) ≤
      ((j:ℝ)+1)^2*Real.exp (-u) := by
  classical
  intro j θ
  let r (k : ℕ) := b*(2:ℝ)^k/n
  let Q (a : A) := empiricalRisk S (f a)+empiricalRisk S' (f a)
  let T (ε : Fin n → Bool) (a : A) := ∑ i, cubeCoordinateSign (ε i)*(pairedSquaredLoss S S' (f a) i/(n:ℝ))
  let Aₖ (k : ℕ) := {a : A // Q a ≤ 2*r k}
  let G := 4096*κ*((j:ℝ)+1)^2+128*Real.sqrt b*Real.sqrt u
  let E (k : ℕ) (ε : Fin n → Bool) := ∃ a : Aₖ k, Real.sqrt (r k/(n:ℝ))*G < |T ε a|
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hG : 0 ≤ G := by unfold G; positivity [hB.le.trans hκ]
  have hr (k : ℕ) : 0 < r k := by unfold r; positivity
  have hθ : Real.sqrt (2*b/(n:ℝ)) ≤ θ := by
    have hu' : 1 ≤ Real.sqrt u := by simpa using Real.sqrt_le_sqrt hu
    have h2 : Real.sqrt 2 ≤ 128 := by
      apply (sq_le_sq₀ (by positivity) (by norm_num)).mp
      rw [Real.sq_sqrt (by norm_num)]
      norm_num
    have hG' : Real.sqrt 2*Real.sqrt b ≤ G := by
      unfold G
      nlinarith only [mul_le_mul_of_nonneg_right h2 (Real.sqrt_nonneg b),
        mul_le_mul_of_nonneg_left hu' (show 0 ≤ 128*Real.sqrt b by positivity),
        show 0 ≤ 4096*κ*((j:ℝ)+1)^2 by positivity [hB.le.trans hκ]]
    unfold θ squareLossComplexityRadius
    rw [Real.sqrt_div (by positivity : 0 ≤ 2*b),Real.sqrt_mul (by norm_num : 0 ≤ (2:ℝ))]
    exact div_le_div_of_nonneg_right hG' (Real.sqrt_nonneg _)
  have hTail (k : ℕ) : finiteProbability (E k) ≤ ((j:ℝ)+1)*Real.exp (-u) := by
    by_cases hNE : Nonempty (Aₖ k)
    · letI := hNE
      exact paired_square_loss_class_tail_of_cover (fun a : Aₖ k => f a) hn S S' hB hκ hb hB_b
        (hr k) hu (fun a => hAmp a) (hCover (fun a : Aₖ k => a.val) _)
        (fun a => a.prop) (fun a => hLoss a) (fun a => hLoss' a)
    · have hEmpty : ∀ ε, ¬ E k ε := fun _ ⟨a,_⟩ => hNE ⟨a⟩
      simp only [finiteProbability,hEmpty,if_false,finiteMean_const]
      positivity
  have hSub (ε : Fin n → Bool) : (let p := signSwap ε (S,S')
      ∃ a, θ*Real.sqrt (empiricalRisk p.1 (f a)+empiricalRisk p.2 (f a)) <
        empiricalRisk p.2 (f a)-empiricalRisk p.1 (f a)) →
        ∃ k ∈ Finset.range (j+1), E k ε := by
    let p := signSwap ε (S,S')
    rintro ⟨a,ha⟩
    have hswap := paired_empiricalRisk_signSwap S S' ε (f a)
    change θ*Real.sqrt (empiricalRisk p.1 (f a)+empiricalRisk p.2 (f a)) <
      empiricalRisk p.2 (f a)-empiricalRisk p.1 (f a) at ha
    rw [hswap.1,hswap.2] at ha
    change θ*Real.sqrt (Q a) < T ε a at ha
    have h1 := empiricalRisk_bounds S (f a) hb.le (hLoss a)
    have h2 := empiricalRisk_bounds S' (f a) hb.le (hLoss' a)
    have hQ0 : 0 ≤ Q a := add_nonneg h1.1 h2.1
    have hQb : Q a ≤ 2*b := by unfold Q; linarith only [h1.2,h2.2]
    have hSmall : 2*b/(n:ℝ) < Q a := by
      by_contra! h
      have hS := (Real.sqrt_le_sqrt h).trans hθ
      have hprod := mul_le_mul_of_nonneg_right hS (Real.sqrt_nonneg (Q a))
      rw [← sq,Real.sq_sqrt hQ0] at hprod
      have hp : T ε a ≤ Q a := by
        unfold T Q
        rw [← hswap.2,← hswap.1]
        have hp0 : 0 ≤ empiricalRisk p.1 (f a) :=
          div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) (Nat.cast_nonneg _)
        linarith only [hp0]
      exact (not_lt_of_ge (hp.trans hprod)) ha
    let q := Q a*(n:ℝ)/(2*b)
    have hq : 1 < q := (lt_div_iff₀ (by positivity)).2 (by
      have h := (div_lt_iff₀ hnR).mp hSmall
      linarith only [h])
    have hqn : q ≤ (n:ℝ) := (div_le_iff₀ (by positivity)).2 (by
      nlinarith only [mul_le_mul_of_nonneg_right hQb hnR.le])
    obtain ⟨k,hkj,hk₁,hk₂⟩ := real_dyadic_shell hq hqn
    have hk : k ∈ Finset.range (j+1) := by
      rw [Nat.ceil_natCast] at hkj
      have h := Nat.clog_mono_right 2 (Nat.le_add_right n n)
      exact Finset.mem_range.mpr (by unfold j; omega)
    have hAr : Q a ≤ 2*r k := by
      have h := (div_le_iff₀ (by positivity : 0 < 2*b)).mp hk₁
      unfold r
      rw [← mul_div_assoc]
      exact (le_div_iff₀ hnR).2 (by nlinarith only [h])
    have hAr' : r k ≤ Q a := by
      unfold r
      apply (div_le_iff₀ hnR).2
      have he : b*(2*q) = Q a*(n:ℝ) := by unfold q; field_simp
      exact (mul_le_mul_of_nonneg_left hk₂ hb.le).trans_eq he
    have hθr : Real.sqrt (r k/(n:ℝ))*G ≤ θ*Real.sqrt (Q a) := by
      unfold θ squareLossComplexityRadius
      rw [Real.sqrt_div (hr k).le]
      calc
        _ ≤ Real.sqrt (Q a)/Real.sqrt n*G := mul_le_mul_of_nonneg_right
          (div_le_div_of_nonneg_right (Real.sqrt_le_sqrt hAr') (Real.sqrt_nonneg _)) hG
        _ = _ := by unfold G; ring
    exact ⟨k,hk,⟨⟨a,hAr⟩,(hθr.trans_lt ha).trans_le (le_abs_self _)⟩⟩
  calc
    _ ≤ ∑ k ∈ Finset.range (j+1), finiteProbability (E k) :=
      (finiteProbability_mono hSub).trans (finiteProbability_finset_union _ _)
    _ ≤ ∑ _k ∈ Finset.range (j+1), ((j:ℝ)+1)*Real.exp (-u) :=
      Finset.sum_le_sum fun k _ => hTail k
    _ = _ := by simp only [Finset.sum_const,Finset.card_range,nsmul_eq_mul,Nat.cast_add,Nat.cast_one]; ring

theorem paired_square_loss_relative_tail {A X : Type*} [MeasurableSpace X]
    (f : A → X → ℝ) {n : ℕ} (hn : 0 < n) (S S' : Fin n → X × ℝ)
    {B κ b u : ℝ} (hB : 0 < B) (hκ : B ≤ κ) (hb : 0 < b) (hB_b : B ≤ Real.sqrt b)
    (hu : 1 ≤ u) (hAmp : ∀ a x, |f a x| ≤ B)
    (hRad : ∀ m : ℕ, 0 < m → m ≤ n+n → ∀ x : Fin m → X, absoluteRad f x ≤ κ/Real.sqrt m)
    (hLoss : ∀ a i, (f a (S i).1-(S i).2)^2 ≤ b)
    (hLoss' : ∀ a i, (f a (S' i).1-(S' i).2)^2 ≤ b) :
    let j := Nat.clog 2 (n+n)
    let θ := squareLossComplexityRadius n κ b u
    finiteProbability (fun ε : Fin n → Bool =>
      let p := signSwap ε (S,S')
      ∃ a, θ*Real.sqrt (empiricalRisk p.1 (f a)+empiricalRisk p.2 (f a)) <
        empiricalRisk p.2 (f a)-empiricalRisk p.1 (f a)) ≤
      ((j:ℝ)+1)^2*Real.exp (-u) :=
  paired_square_loss_relative_tail_of_cover f hn S S' hB hκ hb hB_b hu hAmp
    (hasEmpiricalSquareLossCover_of_absoluteRad f hn hB hκ hAmp hRad) hLoss hLoss'

def squareLossDeviation (n : ℕ) (κ b u : ℝ) : ℝ :=
  2*squareLossComplexityRadius n κ b u+Real.sqrt (2*b*Real.log 2/(n:ℝ))

def squareLossShellConfidence (n J : ℕ) (δ : ℝ) : ℝ :=
  1+Real.log (4*((Nat.clog 2 (n+n):ℝ)+1)^2*((J:ℝ)+1)/δ)

theorem square_loss_deviation_scale {n : ℕ} {κ v u t : ℝ} (ht : 0 ≤ t) :
    squareLossDeviation n (κ*t) (((1+v)*t)^2) u =
      t*squareLossDeviation n κ ((1+v)^2) u := by
  unfold squareLossDeviation squareLossComplexityRadius
  have he : 2*((1+v)*t)^2*Real.log 2/(n:ℝ) = t^2*(2*(1+v)^2*Real.log 2/(n:ℝ)) := by ring
  rw [he,Real.sqrt_mul (sq_nonneg t),Real.sqrt_sq ht,Real.sqrt_sq_eq_abs,Real.sqrt_sq_eq_abs,abs_mul,abs_of_nonneg ht]
  ring

theorem square_loss_shell_confidence_tail {n J : ℕ} {δ : ℝ} (hδ : 0 < δ) (hδ1 : δ ≤ 1) :
    1 ≤ squareLossShellConfidence n J δ ∧
    2*((Nat.clog 2 (n+n):ℝ)+1)^2*Real.exp (-squareLossShellConfidence n J δ) ≤ δ/(2*((J:ℝ)+1)) := by
  let P := 4*((Nat.clog 2 (n+n):ℝ)+1)^2*((J:ℝ)+1)
  have hJ : 1 ≤ (J:ℝ)+1 := by linarith only [Nat.cast_nonneg (α := ℝ) J]
  have hj : 1 ≤ ((Nat.clog 2 (n+n):ℝ)+1)^2 := by
    nlinarith only [Nat.cast_nonneg (α := ℝ) (Nat.clog 2 (n+n)),sq_nonneg (Nat.clog 2 (n+n):ℝ)]
  have hP : 4 ≤ P := by
    unfold P
    nlinarith only [mul_le_mul hj hJ (by norm_num : 0 ≤ (1:ℝ)) (sq_nonneg ((Nat.clog 2 (n+n):ℝ)+1))]
  have hRatio : 1 ≤ P/δ := (le_div_iff₀ hδ).2 (by linarith only [hP,hδ1])
  change 1 ≤ 1+Real.log (P/δ) ∧ _
  refine ⟨by linarith only [Real.log_nonneg hRatio],?_⟩
  change 2*((Nat.clog 2 (n+n):ℝ)+1)^2*Real.exp (-(1+Real.log (P/δ))) ≤ _
  have hexp : Real.exp (-(1+Real.log (P/δ))) ≤ δ/P := by
    calc
      _ ≤ Real.exp (-Real.log (P/δ)) := Real.exp_le_exp.mpr (by linarith)
      _ = _ := by
        rw [Real.exp_neg,Real.exp_log (zero_lt_one.trans_le hRatio),inv_div]
  apply (mul_le_mul_of_nonneg_left hexp (by positivity)).trans_eq
  unfold P
  have hpos : 0 < (Nat.clog 2 (n+n):ℝ)+1 := by positivity
  have hpos' : 0 < (J:ℝ)+1 := by positivity
  field_simp
  ring

/-- Uniform relative squared-loss concentration for IID draws,
with arbitrary measurable inputs and real labels. -/
theorem iid_uniform_square_loss_deviation_of_cover {A X : Type*} [Countable A] [MeasurableSpace X]
    (D : Measure (X × ℝ)) [IsProbabilityMeasure D] (f : A → X → ℝ)
    (hf : ∀ a, Measurable (f a)) {n : ℕ} (hn : 0 < n)
    {B κ b u : ℝ} (hB : 0 < B) (hκ : B ≤ κ) (hb : 0 < b) (hB_b : B ≤ Real.sqrt b)
    (hu : 1 ≤ u) (hAmp : ∀ a x, |f a x| ≤ B)
    (hCover : HasEmpiricalSquareLossCover f n B κ)
    (hLoss : ∀ a, ∀ᵐ z ∂D, (f a z.1-z.2)^2 ≤ b) :
    let j := Nat.clog 2 (n+n)
    let c := squareLossDeviation n κ b u
    (iid D n).real {S | ∃ a, empiricalRisk S (f a)+c*Real.sqrt (empiricalRisk S (f a))+2*c^2 <
      risk D (f a)} ≤ 2*((j:ℝ)+1)^2*Real.exp (-u) := by
  classical
  intro j c
  let ell (a : A) (z : X × ℝ) := (f a z.1-z.2)^2
  let θ := squareLossComplexityRadius n κ b u
  let P : Set ((Fin n → X × ℝ) × (Fin n → X × ℝ)) :=
    {p | ∃ a, θ*Real.sqrt (empiricalRisk p.1 (f a)+empiricalRisk p.2 (f a)) <
      empiricalRisk p.2 (f a)-empiricalRisk p.1 (f a)}
  have hM (a : A) : Measurable (ell a) := (((hf a).comp measurable_fst).sub measurable_snd).pow_const 2
  have hθ : 0 ≤ θ := by unfold θ squareLossComplexityRadius; positivity [hB.le.trans hκ,zero_le_one.trans hu]
  have hc : 0 ≤ c := by unfold c squareLossDeviation; positivity [hθ]
  have hP : MeasurableSet P := by
    have hF (a : A) : Measurable (averageLoss (ell a) (n := n)) := averageLoss_measurable (hM a)
    have he : P = ⋃ a : A, {p | θ*Real.sqrt (averageLoss (ell a) p.1+averageLoss (ell a) p.2) <
      averageLoss (ell a) p.2-averageLoss (ell a) p.1} := by
      ext p
      simp only [P,mem_setOf_eq,mem_iUnion]
      rfl
    rw [he]
    apply MeasurableSet.iUnion
    intro a
    exact measurableSet_lt ((Real.continuous_sqrt.measurable.comp (((hF a).comp measurable_fst).add
      ((hF a).comp measurable_snd))).const_mul _)
      (((hF a).comp measurable_snd).sub ((hF a).comp measurable_fst))
  have hSample : ∀ᵐ S ∂iid D n, ∀ a i, ell a (S i) ≤ b := by
    rw [ae_all_iff]
    intro a
    rw [ae_all_iff]
    intro i
    exact (measurePreserving_eval (fun _ : Fin n => D) i).quasiMeasurePreserving.ae (hLoss a)
  have hPair := iid_signSwap_probability_le D P hP (η := ((j:ℝ)+1)^2*Real.exp (-u)) (by
    filter_upwards [(Measure.quasiMeasurePreserving_fst (μ := iid D n) (ν := iid D n)).ae hSample,
      (Measure.quasiMeasurePreserving_snd (μ := iid D n) (ν := iid D n)).ae hSample] with p h₁ h₂
    exact paired_square_loss_relative_tail_of_cover f hn p.1 p.2 hB hκ hb hB_b hu hAmp hCover h₁ h₂)
  have hGhost := relative_loss_ghost_symmetrization D ell hM (fun _ _ => sq_nonneg _) hb hLoss hn hθ
  change (iid D n).real {S | ∃ a, empiricalRisk S (f a)+c*Real.sqrt (risk D (f a)) < risk D (f a)} ≤
    2*((iid D n).prod (iid D n)).real P at hGhost
  have hSub : {S : Fin n → X × ℝ | ∃ a, empiricalRisk S (f a)+c*Real.sqrt (empiricalRisk S (f a))+2*c^2 <
      risk D (f a)} ⊆ {S | ∃ a, empiricalRisk S (f a)+c*Real.sqrt (risk D (f a)) < risk D (f a)} := by
    intro S hS
    obtain ⟨a,ha⟩ := hS
    refine ⟨a,?_⟩
    by_contra! h
    have hR : 0 ≤ risk D (f a) := integral_nonneg fun _ => sq_nonneg _
    have hF : 0 ≤ empiricalRisk S (f a) :=
      div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) (Nat.cast_nonneg _)
    have hi := relative_square_root_deviation hR hF hc (le_refl (0:ℝ)) (by simpa only [add_zero] using h)
    exact (not_lt_of_ge (by simpa only [mul_zero,add_zero] using hi)) ha
  exact (measureReal_mono hSub).trans (hGhost.trans (by nlinarith only [hPair]))

theorem iid_uniform_square_loss_deviation {A X : Type*} [Countable A] [MeasurableSpace X]
    (D : Measure (X × ℝ)) [IsProbabilityMeasure D] (f : A → X → ℝ)
    (hf : ∀ a, Measurable (f a)) {n : ℕ} (hn : 0 < n)
    {B κ b u : ℝ} (hB : 0 < B) (hκ : B ≤ κ) (hb : 0 < b) (hB_b : B ≤ Real.sqrt b)
    (hu : 1 ≤ u) (hAmp : ∀ a x, |f a x| ≤ B)
    (hRad : ∀ m : ℕ, 0 < m → m ≤ n+n → ∀ x : Fin m → X, absoluteRad f x ≤ κ/Real.sqrt m)
    (hLoss : ∀ a, ∀ᵐ z ∂D, (f a z.1-z.2)^2 ≤ b) :
    let j := Nat.clog 2 (n+n)
    let c := squareLossDeviation n κ b u
    (iid D n).real {S | ∃ a, empiricalRisk S (f a)+c*Real.sqrt (empiricalRisk S (f a))+2*c^2 <
      risk D (f a)} ≤ 2*((j:ℝ)+1)^2*Real.exp (-u) :=
  iid_uniform_square_loss_deviation_of_cover D f hf hn hB hκ hb hB_b hu hAmp
    (hasEmpiricalSquareLossCover_of_absoluteRad f hn hB hκ hAmp hRad) hLoss

/-- Continuity of the two risks extends the countable concentration
theorem to a separable parameter class. -/
theorem iid_uniform_square_loss_deviation_separable_of_cover {A X : Type*} [TopologicalSpace A]
    [TopologicalSpace.SeparableSpace A] [MeasurableSpace X]
    (D : Measure (X × ℝ)) [IsProbabilityMeasure D] (f : A → X → ℝ)
    (hf : ∀ a, Measurable (f a)) {n : ℕ} (hn : 0 < n)
    {B κ b u : ℝ} (hB : 0 < B) (hκ : B ≤ κ) (hb : 0 < b) (hB_b : B ≤ Real.sqrt b)
    (hu : 1 ≤ u) (hAmp : ∀ a x, |f a x| ≤ B)
    (hCover : HasEmpiricalSquareLossCover f n B κ)
    (hLoss : ∀ a, ∀ᵐ z ∂D, (f a z.1-z.2)^2 ≤ b)
    (hF : ∀ S : Fin n → X × ℝ, Continuous fun a => empiricalRisk S (f a))
    (hR : Continuous fun a => risk D (f a)) :
    let j := Nat.clog 2 (n+n)
    let c := squareLossDeviation n κ b u
    let E : Set (Fin n → X × ℝ) := {S | ∃ a,
      empiricalRisk S (f a)+c*Real.sqrt (empiricalRisk S (f a))+2*c^2 < risk D (f a)}
    MeasurableSet E ∧ (iid D n).real E ≤ 2*((j:ℝ)+1)^2*Real.exp (-u) := by
  classical
  intro j c E
  obtain ⟨U,hCount,hDense⟩ := TopologicalSpace.exists_countable_dense A
  letI : Countable U := hCount.to_subtype
  let P (S : Fin n → X × ℝ) (a : A) :=
    empiricalRisk S (f a)+c*Real.sqrt (empiricalRisk S (f a))+2*c^2 < risk D (f a)
  have he : E = ⋃ a : U, {S | P S a} := by
    ext S
    simp only [E,mem_setOf_eq,mem_iUnion]
    constructor
    · rintro ⟨a,ha⟩
      have hOpen : IsOpen {a | P S a} :=
        isOpen_lt (((hF S).add ((Real.continuous_sqrt.comp (hF S)).const_mul c)).add continuous_const) hR
      obtain ⟨v,hv,hP⟩ := hDense.exists_mem_open hOpen ⟨a,ha⟩
      exact ⟨⟨v,hv⟩,hP⟩
    · rintro ⟨a,ha⟩
      exact ⟨a,ha⟩
  constructor
  · rw [he]
    apply MeasurableSet.iUnion
    intro a
    have hM : Measurable (fun z : X × ℝ => (f a z.1-z.2)^2) :=
      (((hf a).comp measurable_fst).sub measurable_snd).pow_const 2
    have hM' : Measurable fun S : Fin n → X × ℝ => empiricalRisk S (f a) :=
      averageLoss_measurable hM
    exact measurableSet_lt ((hM'.add ((Real.continuous_sqrt.measurable.comp hM').const_mul c)).add_const
      (2*c^2)) measurable_const
  by_cases hU : Nonempty U
  · letI := hU
    have h := iid_uniform_square_loss_deviation_of_cover D (fun a : U => f a) (fun a => hf a)
      hn hB hκ hb hB_b hu (fun a => hAmp a)
      (fun index => hCover (fun a => (index a).val)) (fun a => hLoss a)
    have he' : E = {S | ∃ a : U, P S a} := by
      rw [he]
      ext S
      simp
    rw [he']
    exact h
  · have hEmpty : E = ∅ := by
      rw [he]
      ext S
      simp only [mem_iUnion,mem_empty_iff_false,iff_false]
      rintro ⟨a,_⟩
      exact hU ⟨a⟩
    rw [hEmpty,measureReal_empty]
    positivity
theorem iid_uniform_square_loss_deviation_separable {A X : Type*} [TopologicalSpace A]
    [TopologicalSpace.SeparableSpace A] [MeasurableSpace X]
    (D : Measure (X × ℝ)) [IsProbabilityMeasure D] (f : A → X → ℝ)
    (hf : ∀ a, Measurable (f a)) {n : ℕ} (hn : 0 < n)
    {B κ b u : ℝ} (hB : 0 < B) (hκ : B ≤ κ) (hb : 0 < b) (hB_b : B ≤ Real.sqrt b)
    (hu : 1 ≤ u) (hAmp : ∀ a x, |f a x| ≤ B)
    (hRad : ∀ m : ℕ, 0 < m → m ≤ n+n → ∀ x : Fin m → X, absoluteRad f x ≤ κ/Real.sqrt m)
    (hLoss : ∀ a, ∀ᵐ z ∂D, (f a z.1-z.2)^2 ≤ b)
    (hF : ∀ S : Fin n → X × ℝ, Continuous fun a => empiricalRisk S (f a))
    (hR : Continuous fun a => risk D (f a)) :
    let j := Nat.clog 2 (n+n)
    let c := squareLossDeviation n κ b u
    let E : Set (Fin n → X × ℝ) := {S | ∃ a,
      empiricalRisk S (f a)+c*Real.sqrt (empiricalRisk S (f a))+2*c^2 < risk D (f a)}
    MeasurableSet E ∧ (iid D n).real E ≤ 2*((j:ℝ)+1)^2*Real.exp (-u) :=
  iid_uniform_square_loss_deviation_separable_of_cover D f hf hn hB hκ hb hB_b hu hAmp
    (hasEmpiricalSquareLossCover_of_absoluteRad f hn hB hκ hAmp hRad) hLoss hF hR



end
end NeuralGeneralization.Agnostic
