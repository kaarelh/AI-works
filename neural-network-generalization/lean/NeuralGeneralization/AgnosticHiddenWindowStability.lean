import NeuralGeneralization.AgnosticHiddenMarkerWindows
import NeuralGeneralization.AgnosticCountingGate

/-! A selected hidden row differs from its ideal affine input by a
width-independent error. Digital rows restore signed bits at each step. -/

namespace NeuralGeneralization.Agnostic
open BatchTwoContinuous ConcreteModel Function Set
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 3900000
set_option backward.isDefEq.respectTransparency false

private theorem sum_split_slots {m N : ℕ} (e : Fin m ↪ Fin N) (f : Fin N → ℝ) :
    ∑ i, f i = (∑ j, f (e j)) + ∑ i : {i // i ∉ selectedSlots e}, f i.val := by
  classical
  have he : ∀ i : Fin N, i ∈ (selectedSlots e)ᶜ ↔ i ∉ selectedSlots e :=
    fun i => Finset.mem_compl
  have h := Finset.sum_add_sum_compl (selectedSlots e) f
  rw [Finset.sum_subtype _ he] at h
  rw [show (∑ j ∈ selectedSlots e, f j) = ∑ j, f (e j) from Finset.sum_map _ e f] at h
  exact h.symm

def internalHiddenErrorCap (m q : ℕ) (B K : ℝ) : ℝ := 1+((m:ℝ)*(B+2))+K*(q:ℝ)

theorem initial_hidden_affine_error {d N m : ℕ} (e : Fin m ↪ Fin N)
    (b : Fin m × Fin (d+1) → ℝ) {ε : ℝ} (w : Fin N × Fin (d+1) → ℝ)
    (hw : w ∈ initialHiddenWindow e b ε) (x : RealInput d) (hx : ∀ j, |x j| ≤ 1)
    (i : Fin m) :
    |(∑ j, w (e i,j)*augmentedInput x j)-(∑ j, b (i,j)*augmentedInput x j)| ≤ ((d:ℝ)+1)*ε := by
  have hX (j : Fin (d+1)) : |augmentedInput x j| ≤ 1 := by
    refine Fin.cases ?_ (fun j => ?_) j
    · simp [augmentedInput]
    · exact hx j
  rw [← Finset.sum_sub_distrib]
  apply (Finset.abs_sum_le_sum_abs _ _).trans
  calc
    _ ≤ ∑ _j : Fin (d+1), ε := Finset.sum_le_sum fun j _ => by
      have h := hw (i,j)
      change b (i,j)-ε ≤ w (e i,j) ∧ w (e i,j) ≤ b (i,j)+ε at h
      rw [← sub_mul,abs_mul]
      apply (mul_le_of_le_one_right (abs_nonneg _) (hX j)).trans
      exact abs_le.mpr ⟨by linarith only [h.1],by linarith only [h.2]⟩
    _ = _ := by simp [nsmul_eq_mul]

theorem internal_hidden_affine_error {m q N : ℕ} (e : Fin m ↪ Fin N) (o : Fin q ↪ Fin N)
    (b : Fin q → ℝ) (A : Fin q × Fin m → ℝ) {B K ε : ℝ} (hε₁ : ε ≤ 1)
    (hA : ∀ p, |A p| ≤ B) {w : RawLayerLatents N} (hw : w ∈ internalHiddenWindow e o b A K ε)
    (x : Fin N → ℝ) (hx : ∀ i, |x i| ≤ 1) (i : Fin q) :
    |(w.1 (o i)+∑ j, w.2.2 j*w.2.1 (o i,j)*x j)-(b i+∑ j, A (i,j)*x (e j))| ≤
      internalHiddenErrorCap m q B K*ε := by
  classical
  let I := {j : Fin N // j ∉ selectedSlots e}
  let f (j : Fin N) := w.2.2 j*w.2.1 (o i,j)*x j
  have hNonneg (j : Fin N) : 0 ≤ w.2.2 j := hw.1.2 j
  have hBias : |w.1 (o i)-b i| ≤ ε := by
    have h := hw.2.1 i
    exact abs_le.mpr ⟨by linarith only [h.1],by linarith only [h.2]⟩
  have hSelected (j : Fin m) : |w.2.2 (e j)*w.2.1 (o i,e j)-A (i,j)| ≤ (B+2)*ε := by
    let g := w.2.2 (e j)
    let u := w.2.1 (o i,e j)
    let a := A (i,j)
    have hg₀ : 0 ≤ g := hNonneg _
    have hG := hw.1.1.1 (e j) ((selectedSlots_mem e _).mpr ⟨j,rfl⟩)
    change 1-ε ≤ g ∧ g ≤ 1+ε at hG
    have hg : |g-1| ≤ ε := abs_le.mpr ⟨by linarith only [hG.1],by linarith only [hG.2]⟩
    have hg₂ : g ≤ 2 := by have h := hG.2; change g ≤ 1+ε at h; linarith only [h,hε₁]
    have hu := hw.2.2.1 (i,j)
    change a-ε ≤ u ∧ u ≤ a+ε at hu
    have hU : |u-a| ≤ ε := abs_le.mpr ⟨by linarith only [hu.1],by linarith only [hu.2]⟩
    change |g*u-a| ≤ _
    rw [show g*u-a = g*(u-a)+a*(g-1) by ring]
    apply (abs_add_le _ _).trans
    rw [abs_mul g,abs_of_nonneg hg₀,abs_mul a]
    have h₁ := mul_le_mul hg₂ hU (abs_nonneg _) (by norm_num : (0:ℝ) ≤ 2)
    have h₂ := mul_le_mul (hA (i,j)) hg (abs_nonneg _) ((abs_nonneg _).trans (hA (i,j)))
    exact (add_le_add h₁ h₂).trans_eq (by ring)
  have hSelectedSum : |∑ j, (w.2.2 (e j)*w.2.1 (o i,e j)-A (i,j))*x (e j)| ≤ (m:ℝ)*((B+2)*ε) := by
    apply (Finset.abs_sum_le_sum_abs _ _).trans
    calc
      _ ≤ ∑ _j : Fin m, (B+2)*ε := Finset.sum_le_sum fun j _ => by
        rw [abs_mul]
        exact (mul_le_of_le_one_right (abs_nonneg _) (hx (e j))).trans (hSelected j)
      _ = _ := by simp [nsmul_eq_mul]
  have hInactive : |∑ j : I, f j.val| ≤ K*(q:ℝ)*ε := by
    have hBig := hw.2.2.2
    unfold inactiveStudentContribution at hBig
    rw [Fintype.sum_prod_type] at hBig
    apply (Finset.abs_sum_le_sum_abs _ _).trans
    have hL : (∑ j : I, |f j.val|) ≤ ∑ j : I, w.2.2 j.val*|w.2.1 (o i,j.val)| := by
      apply Finset.sum_le_sum
      intro j _
      unfold f
      rw [abs_mul,abs_mul,abs_of_nonneg (hNonneg j.val)]
      exact mul_le_of_le_one_right (mul_nonneg (hNonneg _) (abs_nonneg _)) (hx _)
    apply hL.trans
    exact (Finset.single_le_sum (fun i' _ => Finset.sum_nonneg (fun j _ => mul_nonneg (hNonneg _) (abs_nonneg _)))
      (Finset.mem_univ i)).trans hBig.le
  change |w.1 (o i)+(∑ j, f j)-(b i+∑ j, A (i,j)*x (e j))| ≤ _
  rw [sum_split_slots e]
  have he : w.1 (o i)+((∑ j, f (e j))+(∑ j : I, f j.val))-(b i+∑ j, A (i,j)*x (e j)) =
      (w.1 (o i)-b i)+(∑ j, (w.2.2 (e j)*w.2.1 (o i,e j)-A (i,j))*x (e j))+(∑ j : I, f j.val) := by
    simp_rw [sub_mul,Finset.sum_sub_distrib]
    unfold f
    ring
  rw [he]
  apply (abs_add_le _ _).trans
  apply (add_le_add (abs_add_le _ _) le_rfl).trans
  exact (add_le_add (add_le_add hBias hSelectedSum) hInactive).trans_eq (by
    unfold internalHiddenErrorCap
    ring)

theorem internal_hidden_counting_restores {m q N : ℕ} (e : Fin m ↪ Fin N) (o : Fin q ↪ Fin N)
    (g : Fin q → CountingGate (Fin m)) {gain B K ε δ : ℝ}
    (hGain : 0 ≤ gain) (hε₁ : ε ≤ 1)
    (hB : ∀ i j, |gain*(g i).coefficient j| ≤ B)
    (hNoise : internalHiddenErrorCap m q B K*ε ≤ gain/8)
    (hExp : 2*Real.exp (-(3/2)*gain) ≤ δ)
    (hFan : ∀ i, ((g i).fanIn:ℝ)*δ ≤ 1/8)
    {w : RawLayerLatents N}
    (hw : w ∈ internalHiddenWindow e o (fun i => -gain*(g i).offset)
      (fun p => gain*(g p.1).coefficient p.2) K ε)
    (x : Fin N → ℝ) (hx : ∀ i, |x i| ≤ 1) (bits : Fin m → Bool)
    (hBits : ∀ j, |x (e j)-labelReal (bits j)| ≤ δ) (i : Fin q) :
    |sharedRawLayerOutput x w (o i)-labelReal ((g i).eval bits)| ≤ δ := by
  let z := fun j => x (e j)
  let S := w.1 (o i)+∑ j, w.2.2 j*w.2.1 (o i,j)*x j
  let η := S-gain*(g i).signedAffine z
  have hη : |η| ≤ gain/8 := by
    have h := internal_hidden_affine_error e o _ _ hε₁ (fun p => hB p.1 p.2) hw x hx i
    have he : η = S-(-gain*(g i).offset+∑ j, (gain*(g i).coefficient j)*x (e j)) := by
      unfold η CountingGate.signedAffine z
      rw [mul_sub,Finset.mul_sum]
      simp_rw [mul_assoc]
      ring
    rw [he]
    exact h.trans hNoise
  rw [sharedRawLayerOutput_eq]
  change |Real.tanh S-labelReal ((g i).eval bits)| ≤ δ
  rw [show S = gain*(g i).signedAffine z+η by unfold η; ring]
  exact (g i).tanh_gate_restores_with_error bits z hGain hBits (hFan i) hη hExp

def firstCountingCoefficients {d m : ℕ} (g : Fin m → CountingGate (Fin d)) (gain : ℝ)
    (p : Fin m × Fin (d+1)) : ℝ :=
  Fin.cases (-gain*(g p.1).offset) (fun j => gain*(g p.1).coefficient j) p.2

theorem initial_hidden_counting_restores {d N m : ℕ} (e : Fin m ↪ Fin N)
    (g : Fin m → CountingGate (Fin d)) {gain ε δ : ℝ}
    (hGain : 0 ≤ gain) (hNoise : ((d:ℝ)+1)*ε ≤ gain/8)
    (hExp : 2*Real.exp (-(3/2)*gain) ≤ δ)
    (hFan : ∀ i, ((g i).fanIn:ℝ)*δ ≤ 1/8)
    {w : Fin N × Fin (d+1) → ℝ} (hw : w ∈ initialHiddenWindow e (firstCountingCoefficients g gain) ε)
    (bits : Cube d) (i : Fin m) :
    |sharedRawFirstOutput w (fun j => labelReal (bits j)) (e i)-labelReal ((g i).eval bits)| ≤ δ := by
  let x := fun j => labelReal (bits j)
  let S := ∑ j, w (e i,j)*augmentedInput x j
  let η := S-gain*(g i).signedAffine x
  have hx (j : Fin d) : |x j| ≤ 1 := (abs_labelReal _).le
  have hη : |η| ≤ gain/8 := by
    have h := initial_hidden_affine_error e _ w hw x hx i
    have he : gain*(g i).signedAffine x = ∑ j, firstCountingCoefficients g gain (i,j)*augmentedInput x j := by
      rw [Fin.sum_univ_succ]
      simp only [firstCountingCoefficients,augmentedInput,Fin.cases_zero,Fin.cases_succ,mul_one,
        CountingGate.signedAffine,mul_sub,Finset.mul_sum,mul_assoc]
      ring
    unfold η S
    rw [he]
    exact h.trans hNoise
  rw [sharedRawFirstOutput_eq]
  change |Real.tanh S-labelReal ((g i).eval bits)| ≤ δ
  rw [show S = gain*(g i).signedAffine x+η by unfold η; ring]
  have hδ : 0 ≤ δ := (by positivity : 0 ≤ 2*Real.exp (-(3/2)*gain)).trans hExp
  exact (g i).tanh_gate_restores_with_error bits x hGain (fun _ => by simpa only [x,sub_self,abs_zero] using hδ)
    (hFan i) hη hExp

end
end NeuralGeneralization.Agnostic
