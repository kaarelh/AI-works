import NeuralGeneralization.AgnosticGaussianBoxIndicators
import NeuralGeneralization.AgnosticRawQuantizerStrips

/-! The dyadic rounding grid, viewed as a partition by boxes. A point
belongs to at most two expanded intervals per coordinate. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set ConcreteModel BatchTwoContinuous
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 7100000

abbrev GaussianDyadicBox (d J : ℕ) := Fin d → Fin (2^J)

def gaussianDyadicBoundary (J : ℕ) (i : ℝ) : ℝ := -2+4*i/(2:ℝ)^J

def gaussianDyadicBoxLo {d J : ℕ} (i : GaussianDyadicBox d J) (j : Fin d) : ℝ :=
  gaussianDyadicBoundary J ((i j).val:ℝ)

def gaussianDyadicBoxHi {d J : ℕ} (i : GaussianDyadicBox d J) (j : Fin d) : ℝ :=
  gaussianDyadicBoundary J (((i j).val:ℝ)+1)

theorem gaussian_dyadic_boundary_mono (J : ℕ) : Monotone (gaussianDyadicBoundary J) := by
  intro i j hij
  exact add_le_add_right (div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_left hij (by norm_num))
    (by positivity)) _

theorem gaussian_dyadic_boundary_amplitude {J : ℕ} {i : ℝ} (hi : 0 ≤ i) (hI : i ≤ (2:ℝ)^J) :
    |gaussianDyadicBoundary J i| ≤ 2 := by
  have h₀ := gaussian_dyadic_boundary_mono J hi
  have h₁ := gaussian_dyadic_boundary_mono J hI
  have hEq : gaussianDyadicBoundary J ((2:ℝ)^J) = 2 := by
    unfold gaussianDyadicBoundary
    rw [mul_div_cancel_right₀ _ (by positivity)]
    norm_num
  rw [hEq] at h₁
  unfold gaussianDyadicBoundary at h₀
  simp only [mul_zero,zero_div,add_zero] at h₀
  exact abs_le.mpr ⟨h₀,h₁⟩

theorem gaussian_dyadic_box_endpoint_bounds {d J : ℕ} (b : GaussianDyadicBox d J) (i : Fin d) :
    |gaussianDyadicBoxLo b i| ≤ 2 ∧ |gaussianDyadicBoxHi b i| ≤ 2 := by
  have h : (((b i).val:ℝ)+1) ≤ (2:ℝ)^J := by
    exact_mod_cast Nat.succ_le_of_lt (b i).isLt
  exact ⟨gaussian_dyadic_boundary_amplitude (by positivity) (by linarith only [h]),
    gaussian_dyadic_boundary_amplitude (by positivity) h⟩

def gaussianDyadicHomeBox {d : ℕ} (J : ℕ) (x : RawInputCube d) : GaussianDyadicBox d J := fun i =>
  let y := rawQuantizerInput 0 x.val i
  let j := rawDyadicIndex y J
  ⟨j.toNat,by
    have hy := rawQuantizerInput_mem 0 (fun _ => by norm_num) x i
    have hlt : j < ((2^J:ℕ):ℤ) := by
      apply Int.floor_lt.mpr
      push_cast
      simpa only [mul_one] using mul_lt_mul_of_pos_left hy.2 (by positivity : 0 < (2:ℝ)^J)
    have h₀ : 0 ≤ j := Int.floor_nonneg.mpr (by positivity [hy.1])
    omega⟩

theorem gaussian_dyadic_home_box_rounding {d : ℕ} (J : ℕ) (x : RawInputCube d) :
    gaussianDyadicBoxLo (gaussianDyadicHomeBox J x) = rawDyadicRounding J 0 x.val := by
  funext i
  have hy₀ := (rawQuantizerInput_mem 0 (fun _ => by norm_num) x i).1
  have h : 0 ≤ rawDyadicIndex (rawQuantizerInput 0 x.val i) J :=
    Int.floor_nonneg.mpr (mul_nonneg (by positivity) hy₀)
  have he : (↑(rawDyadicIndex (rawQuantizerInput 0 x.val i) J).toNat:ℝ) =
      ((rawDyadicIndex (rawQuantizerInput 0 x.val i) J:ℤ):ℝ) := by exact_mod_cast Int.toNat_of_nonneg h
  unfold gaussianDyadicBoxLo gaussianDyadicHomeBox gaussianDyadicBoundary rawDyadicRounding
  simp only [Pi.zero_apply,zero_sub,sub_zero]
  rw [he]
  simp only [rawQuantizerInput,Pi.zero_apply,sub_zero]

theorem gaussian_dyadic_home_box_contains {d : ℕ} (J : ℕ) (x : RawInputCube d) (i : Fin d) :
    gaussianDyadicBoxLo (gaussianDyadicHomeBox J x) i ≤ x.val i ∧
      x.val i ≤ gaussianDyadicBoxHi (gaussianDyadicHomeBox J x) i := by
  let y := rawQuantizerInput 0 x.val i
  let j := rawDyadicIndex y J
  have h₀ : 0 ≤ j := Int.floor_nonneg.mpr (mul_nonneg (by positivity)
    (rawQuantizerInput_mem 0 (fun _ => by norm_num) x i).1)
  have he : (((gaussianDyadicHomeBox J x i).val:ℕ):ℝ) = (j:ℝ) := by
    exact_mod_cast Int.toNat_of_nonneg h₀
  have hF := Int.floor_le ((2:ℝ)^J*y)
  have hC := Int.lt_floor_add_one ((2:ℝ)^J*y)
  change (j:ℝ) ≤ (2:ℝ)^J*y at hF
  change (2:ℝ)^J*y < (j:ℝ)+1 at hC
  have hQ : 0 < (2:ℝ)^J := by positivity
  have hL : (j:ℝ)/(2:ℝ)^J ≤ y := (div_le_iff₀ hQ).2 (by rwa [mul_comm])
  have hU : y ≤ ((j:ℝ)+1)/(2:ℝ)^J := (le_div_iff₀ hQ).2 (by rw [mul_comm]; exact hC.le)
  change gaussianDyadicBoundary J _ ≤ _ ∧ _ ≤ gaussianDyadicBoundary J _
  rw [he]
  unfold gaussianDyadicBoundary
  unfold y rawQuantizerInput at hL hU
  simp only [Pi.zero_apply,sub_zero] at hL hU
  constructor <;> rw [mul_div_assoc] <;> linarith only [hL,hU]

theorem gaussian_dyadic_good_set_margins {d J : ℕ} {w : ℝ} (x : RawInputCube d)
    (hx : x ∈ rawQuantizerGoodSet J (0 : RealInput d) (w/4)) :
    let b := gaussianDyadicHomeBox J x
    (∀ j, w ≤ gaussianBoxMargin (gaussianDyadicBoxLo b) (gaussianDyadicBoxHi b) x.val j) ∧
      ∀ a ≠ b, ∃ j, gaussianBoxMargin (gaussianDyadicBoxLo a) (gaussianDyadicBoxHi a) x.val j ≤ -w := by
  classical
  intro b
  have hBound (i : Fin d) (j : ℤ) : w ≤ |x.val i-gaussianDyadicBoundary J (j:ℝ)| := by
    have h := (hx i j)
    change w/4 ≤ |rawQuantizerInput 0 x.val i-(j:ℝ)/(2:ℝ)^J| at h
    have he : x.val i-gaussianDyadicBoundary J (j:ℝ) =
        4*(rawQuantizerInput 0 x.val i-(j:ℝ)/(2:ℝ)^J) := by
      unfold gaussianDyadicBoundary rawQuantizerInput
      simp only [Pi.zero_apply,sub_zero]
      ring
    rw [he,abs_mul,abs_of_nonneg (by norm_num : (0:ℝ) ≤ 4)]
    linarith only [h]
  have hIn (i : Fin d) : w ≤ x.val i-gaussianDyadicBoxLo b i ∧ w ≤ gaussianDyadicBoxHi b i-x.val i := by
    obtain ⟨hlo,hhi⟩ := gaussian_dyadic_home_box_contains J x i
    change gaussianDyadicBoxLo b i ≤ x.val i at hlo
    change x.val i ≤ gaussianDyadicBoxHi b i at hhi
    have h₀ := hBound i ((b i).val:ℤ)
    have h₁ := hBound i (((b i).val:ℤ)+1)
    push_cast at h₀ h₁
    change w ≤ |x.val i-gaussianDyadicBoxLo b i| at h₀
    change w ≤ |x.val i-gaussianDyadicBoxHi b i| at h₁
    rw [abs_of_nonneg (sub_nonneg.mpr hlo)] at h₀
    rw [abs_of_nonpos (sub_nonpos.mpr hhi),neg_sub] at h₁
    exact ⟨h₀,h₁⟩
  constructor
  · rintro ⟨j,t⟩
    cases t <;> simp only [gaussianBoxMargin,if_false,if_true,Bool.false_eq_true]
    exacts [(hIn j).2,(hIn j).1]
  · intro a ha
    have h : ∃ i, a i ≠ b i := by
      by_contra! h
      exact ha (funext h)
    obtain ⟨i,hi⟩ := h
    have hh : (a i).val ≠ (b i).val := fun h => hi (Fin.ext h)
    rcases lt_or_gt_of_ne hh with hl | hr
    · refine ⟨(i,false),?_⟩
      have hh : gaussianDyadicBoxHi a i ≤ gaussianDyadicBoxLo b i :=
        gaussian_dyadic_boundary_mono _ (by exact_mod_cast Nat.succ_le_of_lt hl)
      simp only [gaussianBoxMargin,if_false,Bool.false_eq_true]
      linarith only [hh,(hIn i).1]
    · refine ⟨(i,true),?_⟩
      have hh : gaussianDyadicBoxHi b i ≤ gaussianDyadicBoxLo a i :=
        gaussian_dyadic_boundary_mono _ (by exact_mod_cast Nat.succ_le_of_lt hr)
      simp only [gaussianBoxMargin,if_true]
      linarith only [hh,(hIn i).2]

private theorem gaussian_dyadic_axis_overlap {J : ℕ} {w x : ℝ} (hw : w ≤ 1/(2:ℝ)^J) :
    Fintype.card {j : Fin (2^J) // gaussianDyadicBoundary J (j.val:ℝ)-w ≤ x ∧
      x ≤ gaussianDyadicBoundary J ((j.val:ℝ)+1)+w} ≤ 2 := by
  classical
  let S := (Finset.univ : Finset (Fin (2^J))).filter (fun j =>
    gaussianDyadicBoundary J (j.val:ℝ)-w ≤ x ∧ x ≤ gaussianDyadicBoundary J ((j.val:ℝ)+1)+w)
  rw [Fintype.card_subtype]
  change S.card ≤ 2
  by_cases hNE : S.Nonempty
  · let j := S.min' hNE
    have hj : j ∈ S := S.min'_mem hNE
    have hLow : x ≤ gaussianDyadicBoundary J ((j.val:ℝ)+1)+w := (Finset.mem_filter.mp hj).2.2
    have hSub : S.image Fin.val ⊆ {j.val,j.val+1} := by
      intro z hz
      obtain ⟨i,hi,rfl⟩ := Finset.mem_image.mp hz
      have hjI : j.val ≤ i.val := S.min'_le i hi
      have hHigh := (Finset.mem_filter.mp hi).2.1
      have hI : i.val ≤ j.val+1 := by
        by_contra! h
        have h' : (j.val:ℝ)+2 ≤ (i.val:ℝ) := by exact_mod_cast (show j.val+2 ≤ i.val by omega)
        have hD := gaussian_dyadic_boundary_mono J h'
        have hh : gaussianDyadicBoundary J ((j.val:ℝ)+2) =
            gaussianDyadicBoundary J ((j.val:ℝ)+1)+4*(1/(2:ℝ)^J) := by
          unfold gaussianDyadicBoundary
          ring
        rw [hh] at hD
        linarith only [hD,hLow,hHigh,hw,show 0 < 1/(2:ℝ)^J by positivity]
      simp only [Finset.mem_insert,Finset.mem_singleton]
      omega
    exact (Finset.card_image_of_injective S Fin.val_injective).symm.le.trans
      ((Finset.card_le_card hSub).trans Finset.card_le_two)
  · rw [Finset.not_nonempty_iff_eq_empty.mp hNE,Finset.card_empty]
    norm_num

theorem gaussian_dyadic_box_overlap {d J : ℕ} {w : ℝ} (hw : w ≤ 1/(2:ℝ)^J) (x : RealInput d) :
    gaussianBoxOverlap w (gaussianDyadicBoxLo (d := d) (J := J)) gaussianDyadicBoxHi x ≤ 2^d := by
  classical
  let P (i : GaussianDyadicBox d J) := gaussianBoxExpansion w (gaussianDyadicBoxLo i) (gaussianDyadicBoxHi i) x
  let A (j : Fin d) := {i : Fin (2^J) // gaussianDyadicBoundary J (i.val:ℝ)-w ≤ x j ∧
    x j ≤ gaussianDyadicBoundary J ((i.val:ℝ)+1)+w}
  let f (b : {i // P i}) (j : Fin d) : A j := ⟨b.val j,by
    have h₁ := b.prop (j,true)
    have h₂ := b.prop (j,false)
    simp only [gaussianBoxMargin,if_false,if_true,Bool.false_eq_true] at h₁ h₂
    change gaussianDyadicBoxLo b.val j-w ≤ x j ∧ x j ≤ gaussianDyadicBoxHi b.val j+w
    constructor <;> linarith only [h₁,h₂]⟩
  have hf : Function.Injective f := by
    intro a b h
    apply Subtype.ext
    funext j
    exact congrArg Subtype.val (congrFun h j)
  have hCard := Fintype.card_le_of_injective f hf
  rw [Fintype.card_subtype,Fintype.card_pi] at hCard
  apply hCard.trans
  have hh := Finset.prod_le_prod' (s := Finset.univ)
    (fun j (_ : j ∈ Finset.univ) => gaussian_dyadic_axis_overlap (x := x j) hw)
  exact hh.trans_eq (by simp)

end
end NeuralGeneralization.Agnostic
