import NeuralGeneralization.AgnosticGaussianProgramParameters
import NeuralGeneralization.AgnosticGaussianParameterGrid
import Mathlib.Data.Sigma.Basic

/-! A single finite cover of the bounded-parameter feature programs,
common to all input measures, source widths, and Gaussian prior scales. -/

namespace NeuralGeneralization.Agnostic
open RobustCompressionSampling
open scoped BigOperators NNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 5000000

abbrev GaussianProgramParameter (H : ℕ) (m v : ℕ → ℕ) :=
  (Σ l : Fin H, GaussianLayerParameter (m l.val) (m (l.val+1)) (v l.val)) ⊕ Fin (m H)

instance gaussianProgramParameter_decidableEq (H : ℕ) (m v : ℕ → ℕ) :
    DecidableEq (GaussianProgramParameter H m v) := by
  unfold GaussianProgramParameter
  letI (l : Fin H) : DecidableEq (GaussianLayerParameter (m l.val) (m (l.val+1)) (v l.val)) :=
    inferInstance
  infer_instance

theorem gaussian_program_parameter_count (H : ℕ) (m v : ℕ → ℕ) :
    Fintype.card (GaussianProgramParameter H m v) =
      (∑ l : Fin H, ((m (l.val+1)+3*v l.val)*m l.val+v l.val+1))+m H := by
  simp only [GaussianProgramParameter,Fintype.card_sum,Fintype.card_sigma,Fintype.card_fin,
    Fintype.card_prod,Fintype.card_unit]
  congr 1
  apply Finset.sum_congr rfl
  intro l _
  ring

def gaussianProgramLayerParameters {H : ℕ} {m v : ℕ → ℕ}
    (a : GaussianProgramParameter H m v → ℝ) (l : ℕ)
    (j : GaussianLayerParameter (m l) (m (l+1)) (v l)) : ℝ :=
  if h : l < H then a (.inl ⟨⟨l,h⟩,j⟩) else 0

def gaussianProgramStates {H : ℕ} {m v : ℕ → ℕ}
    (a : GaussianProgramParameter H m v → ℝ) (x : Fin (m 0) → ℝ) :
    (l : ℕ) → (Fin (m l) → ℝ) × ℝ
  | 0 => (x,0)
  | l+1 =>
    let s := gaussianProgramStates a x l
    let b := gaussianProgramLayerParameters a l
    (gaussianProgramLayerFactor b s.1 s.2,gaussianProgramLayerVariance b s.1 s.2)

def gaussianProgramOutput {H : ℕ} {m v : ℕ → ℕ} (R : ℝ)
    (a : GaussianProgramParameter H m v → ℝ) (x : Fin (m 0) → ℝ) : ℝ :=
  gaussianProgramClip (-R) R
    (populationMean (fun i => a (.inr i)*(gaussianProgramStates a x H).1 i))

theorem gaussian_program_output_bound {H : ℕ} {m v : ℕ → ℕ} {R : ℝ} (hR : 0 ≤ R)
    (a : GaussianProgramParameter H m v → ℝ) (x : Fin (m 0) → ℝ) :
    |gaussianProgramOutput R a x| ≤ R :=
  abs_le.mpr (gaussian_program_clip_range (neg_le_self hR) _)

theorem gaussian_program_states_range {H : ℕ} {m v : ℕ → ℕ}
    (a : GaussianProgramParameter H m v → ℝ) (x : Fin (m 0) → ℝ) (hx : ∀ j, |x j| ≤ 1) (l : ℕ) :
    (∀ j, |(gaussianProgramStates a x l).1 j| ≤ 1) ∧ |(gaussianProgramStates a x l).2| ≤ 1 := by
  cases l with
  | zero => exact ⟨hx,by simp [gaussianProgramStates]⟩
  | succ l =>
    have h := gaussian_program_layer_range (gaussianProgramLayerParameters a l)
      (gaussianProgramStates a x l).1 (gaussianProgramStates a x l).2
    exact ⟨h.1,(abs_of_nonneg h.2.1).trans_le h.2.2⟩

theorem gaussian_program_states_continuous {W : Type*} [TopologicalSpace W] {H : ℕ}
    {m v : ℕ → ℕ} (a : W → GaussianProgramParameter H m v → ℝ) (x : W → Fin (m 0) → ℝ)
    (ha : ∀ j, Continuous (fun w => a w j)) (hx : ∀ j, Continuous (fun w => x w j)) (l : ℕ) :
      (∀ j, Continuous (fun w => (gaussianProgramStates (a w) (x w) l).1 j)) ∧
      Continuous (fun w => (gaussianProgramStates (a w) (x w) l).2) := by
  induction l with
  | zero => exact ⟨hx,continuous_const⟩
  | succ l ih =>
    have hpar (j : GaussianLayerParameter (m l) (m (l+1)) (v l)) :
        Continuous (fun w => gaussianProgramLayerParameters (a w) l j) := by
      unfold gaussianProgramLayerParameters
      split_ifs with hl
      · exact ha _
      · exact continuous_const
    exact gaussian_program_layer_continuous (fun w => gaussianProgramLayerParameters (a w) l)
      (fun w => (gaussianProgramStates (a w) (x w) l).1)
      (fun w => (gaussianProgramStates (a w) (x w) l).2) hpar ih.1 ih.2

theorem gaussian_program_output_continuous {W : Type*} [TopologicalSpace W] {H : ℕ}
    {m v : ℕ → ℕ} (a : W → GaussianProgramParameter H m v → ℝ) (x : W → Fin (m 0) → ℝ)
    (ha : ∀ j, Continuous (fun w => a w j)) (hx : ∀ j, Continuous (fun w => x w j)) (R : ℝ) :
    Continuous (fun w => gaussianProgramOutput R (a w) (x w)) := by
  have h := gaussian_program_states_continuous a x ha hx H
  apply (gaussian_program_clip_lipschitz (-R) R).continuous.comp
  exact (continuous_finsetSum _ (fun i _ => (ha _).mul (h.1 i))).div_const _

theorem gaussian_program_compact_family {H : ℕ} {m v : ℕ → ℕ}
    (B R : ℝ) {X : Type*} [TopologicalSpace X] (x : X → Fin (m 0) → ℝ)
    (hx : ∀ i, Continuous (fun u => x u i)) :
    IsCompact ((fun a : GaussianProgramParameter H m v → ℝ =>
      (⟨fun u => gaussianProgramOutput R a (x u),
        gaussian_program_output_continuous (fun _ => a) x (fun _ => continuous_const) hx R⟩ : C(X,ℝ))) ''
      Set.pi Set.univ (fun _ => Set.Icc (-B) B)) := by
  apply (isCompact_univ_pi (fun _ : GaussianProgramParameter H m v => isCompact_Icc)).image
  apply ContinuousMap.continuous_of_continuous_uncurry
  exact gaussian_program_output_continuous Prod.fst (fun z => x z.2)
    (fun i => (continuous_apply i).comp continuous_fst)
    (fun i => (hx i).comp continuous_snd) R

def gaussianProgramLipschitz (H : ℕ) (D B : ℝ) : ℝ :=
  2*(B+1)*(40*(D+1)*(B+1)^2)^H

theorem gaussian_program_parameter_perturbation {H : ℕ} {m v : ℕ → ℕ} {D B ε : ℝ}
    (hD : 0 ≤ D) (hB : 1 ≤ B) (hε : 0 ≤ ε) (hM : ∀ l < H, (m l:ℝ) ≤ D)
    (a b : GaussianProgramParameter H m v → ℝ)
    (hb : ∀ j, |b j| ≤ B) (hab : ∀ j, |a j-b j| ≤ ε)
    (x : Fin (m 0) → ℝ) (hx : ∀ j, |x j| ≤ 1) (R : ℝ) :
    |gaussianProgramOutput R a x-gaussianProgramOutput R b x| ≤ gaussianProgramLipschitz H D B*ε := by
  let L := 40*(D+1)*(B+1)^2
  let e (l : ℕ) := L^l*ε
  have hL : 1 ≤ L := by
    unfold L
    have h1 : 1 ≤ D+1 := by linarith only [hD]
    have h2 : 1 ≤ (B+1)^2 := one_le_pow₀ (by linarith only [hB])
    apply one_le_mul_of_one_le_of_one_le _ h2
    exact one_le_mul_of_one_le_of_one_le (by norm_num) h1
  have hE (l : ℕ) : 0 ≤ e l := mul_nonneg (pow_nonneg (zero_le_one.trans hL) _) hε
  have he (l : ℕ) : ε ≤ e l :=
    le_mul_of_one_le_left hε (one_le_pow₀ hL)
  have hS (l : ℕ) (hl : l ≤ H) :
      (∀ j, |(gaussianProgramStates a x l).1 j-(gaussianProgramStates b x l).1 j| ≤ e l) ∧
      |(gaussianProgramStates a x l).2-(gaussianProgramStates b x l).2| ≤ e l := by
    induction l with
    | zero => exact ⟨fun j => by simpa only [gaussianProgramStates,sub_self,abs_zero] using hE 0,
        by simpa only [gaussianProgramStates,sub_self,abs_zero] using hE 0⟩
    | succ l ih =>
      have hn : l < H := Nat.lt_of_succ_le hl
      have hPrev := ih hn.le
      let A := gaussianProgramLayerParameters a l
      let C := gaussianProgramLayerParameters b l
      have hCB (j : GaussianLayerParameter (m l) (m (l+1)) (v l)) : |C j| ≤ B := by
        unfold C gaussianProgramLayerParameters
        rw [dif_pos hn]
        exact hb _
      have hac (j : GaussianLayerParameter (m l) (m (l+1)) (v l)) : |A j-C j| ≤ ε := by
        unfold A C gaussianProgramLayerParameters
        rw [dif_pos hn,dif_pos hn]
        exact hab _
      have hRange := gaussian_program_states_range a x hx l
      have hErr := gaussian_program_layer_parameter_error A C
        (gaussianProgramStates a x l).1 (gaussianProgramStates b x l).1
        (gaussianProgramStates a x l).2 (gaussianProgramStates b x l).2
        hB hε (hE l) hCB hRange.1 hRange.2 hac hPrev.1 hPrev.2
      have hRec : 20*((m l:ℝ)+1)*(B+1)^2*(ε+e l) ≤ e (l+1) := by
        have hK : 20*((m l:ℝ)+1)*(B+1)^2 ≤ L/2 := by
          unfold L
          have h := mul_le_mul_of_nonneg_right
            (mul_le_mul_of_nonneg_left (add_le_add_right (hM l hn) 1) (by norm_num : (0:ℝ) ≤ 20))
            (sq_nonneg (B+1))
          linarith only [h]
        have h2 : ε+e l ≤ 2*e l := by linarith only [he l]
        apply (mul_le_mul hK h2 (add_nonneg hε (hE l)) (by positivity)).trans_eq
        unfold e
        rw [pow_succ]
        ring
      exact ⟨fun j => (hErr.1 j).trans hRec,hErr.2.trans hRec⟩
  let f (i : Fin (m H)) := a (.inr i)*(gaussianProgramStates a x H).1 i
  let g (i : Fin (m H)) := b (.inr i)*(gaussianProgramStates b x H).1 i
  have hR := (gaussian_program_states_range a x hx H).1
  have hPt (i : Fin (m H)) : |f i-g i| ≤ ε+B*e H := by
    let y := (gaussianProgramStates a x H).1 i
    let z := (gaussianProgramStates b x H).1 i
    change |a (.inr i)*y-b (.inr i)*z| ≤ _
    rw [show a (.inr i)*y-b (.inr i)*z = (a (.inr i)-b (.inr i))*y+b (.inr i)*(y-z) by ring]
    apply (abs_add_le _ _).trans
    simp only [abs_mul]
    exact add_le_add ((mul_le_of_le_one_right (abs_nonneg _) (hR i)).trans (hab _))
      (mul_le_mul (hb _) ((hS H le_rfl).1 i) (abs_nonneg _) (zero_le_one.trans hB))
  have hClip := (gaussian_program_clip_lipschitz (-R) R).dist_le_mul (populationMean f) (populationMean g)
  simp only [Real.dist_eq,NNReal.coe_one,one_mul] at hClip
  apply hClip.trans
  apply (gaussian_program_mean_abs_error f g (by positivity) hPt).trans
  unfold gaussianProgramLipschitz
  change ε+B*e H ≤ 2*(B+1)*L^H*ε
  have hd : ε+B*e H ≤ (B+1)*e H := by linarith only [he H]
  exact hd.trans ((le_mul_of_one_le_left (by positivity : 0 ≤ (B+1)*e H)
    (by norm_num : (1:ℝ) ≤ 2)).trans_eq (by unfold e; ring))

theorem gaussian_program_uniform_cover {H : ℕ} {m v : ℕ → ℕ} {D B u : ℝ}
    (hD : 0 ≤ D) (hB : 1 ≤ B) (hu : 0 < u) (huB : u ≤ B)
    (hM : ∀ l < H, (m l:ℝ) ≤ D) (R : ℝ) :
    let L := gaussianProgramLipschitz H D B
    let Codes := GaussianParameterCodes (GaussianProgramParameter H m v) B (u/L)
    (∀ a : GaussianProgramParameter H m v → ℝ, (∀ j, |a j| ≤ B) →
      ∃ c : Codes, ∀ x : Fin (m 0) → ℝ, (∀ j, |x j| ≤ 1) →
        |gaussianProgramOutput R a x-gaussianProgramOutput R (gaussianParameterGrid c) x| ≤ u) ∧
    Real.log (Fintype.card Codes) ≤
      ((Fintype.card (GaussianProgramParameter H m v)):ℝ)*Real.log (4*B*L/u) := by
  intro L Codes
  have hL : 1 ≤ L := by
    unfold L gaussianProgramLipschitz
    have hBD : 1 ≤ (B+1)^2 := one_le_pow₀ (by linarith only [hB])
    have hQ : 1 ≤ 40*(D+1)*(B+1)^2 :=
      one_le_mul_of_one_le_of_one_le
        (one_le_mul_of_one_le_of_one_le (by norm_num) (by linarith only [hD])) hBD
    exact one_le_mul_of_one_le_of_one_le (by linarith only [hB]) (one_le_pow₀ hQ)
  have hL₀ : 0 < L := zero_lt_one.trans_le hL
  have hB₀ : 0 < B := zero_lt_one.trans_le hB
  have hE : 0 < u/L := div_pos hu hL₀
  constructor
  · intro a ha
    obtain ⟨c,hc⟩ := gaussian_parameter_grid_covers hB₀ hE a ha
    refine ⟨c,fun x hx => ?_⟩
    exact (gaussian_program_parameter_perturbation hD hB hE.le hM a
      (gaussianParameterGrid c) (gaussian_parameter_grid_bound hB₀ hE c) hc x hx R).trans_eq
      (mul_div_cancel₀ _ hL₀.ne')
  · have hEB : u/L ≤ B := (div_le_self hu.le hL).trans huB
    have he : 4*B/(u/L) = 4*B*L/u := by field_simp
    simpa only [he] using gaussian_parameter_grid_log_card (J := GaussianProgramParameter H m v) hB₀ hE hEB

end
end NeuralGeneralization.Agnostic
