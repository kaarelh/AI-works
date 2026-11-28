import NeuralGeneralization.AgnosticFatShatteringCapacity
import Mathlib.Algebra.Order.Floor.Semiring

/-! A finite uniform cover of an empirical prediction class from a
Rademacher bound, using the counted separated packing. -/

namespace NeuralGeneralization.Agnostic
open SquaredSampling
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 2600000

private theorem floor_sub_le {x y ε : ℝ} (hy : 0 ≤ y) (hε : 0 < ε)
    (h : ⌊x/ε⌋₊ ≤ ⌊y/ε⌋₊+1) : x-y < 2*ε := by
  have h₁ := Nat.lt_floor_add_one (x/ε)
  have h₂ := Nat.floor_le (div_nonneg hy hε.le)
  have hN : (⌊x/ε⌋₊:ℝ) ≤ (⌊y/ε⌋₊:ℝ)+1 := by exact_mod_cast h
  have h₃ : x/ε < y/ε+2 := by linarith only [h₁,h₂,hN]
  rw [show y/ε+2 = (y+2*ε)/ε by field_simp] at h₃
  have h₄ := (div_lt_div_iff_of_pos_right hε).mp h₃
  linarith only [h₄]

/-- The real functions on the observed inputs admit internal
supremum-norm representatives at twice the grid spacing. The
cardinality is explicit in the worst-case Rademacher constant. -/
theorem empirical_sup_cover_from_absoluteRad {Γ X : Type*} [Nonempty Γ] (f : Γ → X → ℝ)
    {n : ℕ} (hn : 0 < n) (S : Fin n → X) {B κ ε : ℝ} (hε : 0 < ε)
    (hF : ∀ g x, |f g x| ≤ B) (hRad : ∀ m : ℕ, 0 < m → m ≤ n →
      ∀ x : Fin m → X, absoluteRad f x ≤ κ/Real.sqrt m) :
    let K := ⌊2*B/ε⌋₊+1
    let A := n*K
    let d := ⌊(κ/(ε/2))^2⌋₊
    let C := ∑ j ∈ Finset.range (d+1), A.choose j
    ∃ U : Finset Γ, U.card < (2*A+1)^(Nat.clog 2 C+1) ∧
      ∀ g : Γ, ∃ v ∈ U, ∀ i : Fin n, |f g (S i)-f v (S i)| ≤ 2*ε := by
  classical
  intro K A d C
  have hK : 0 < K := by unfold K; omega
  let code (g : Γ) : IntegerTable (Fin n) K := fun i =>
    ⟨⌊(f g (S i)+B)/ε⌋₊, by
      have h := (abs_le.mp (hF g (S i))).2
      have h1 : (f g (S i)+B)/ε ≤ 2*B/ε := div_le_div_of_nonneg_right (by linarith only [h]) hε.le
      have h2 := Nat.floor_mono h1
      unfold K
      omega⟩
  let V : Finset (IntegerTable (Fin n) K) := (Set.toFinite (Set.range code)).toFinset
  have hV (x : IntegerTable (Fin n) K) : x ∈ V ↔ ∃ g, code g = x := by
    simp [V]
  obtain ⟨P,hPV,hSep,hP⟩ := integer_separated_internal_cover V
  have hDim (p : Fin n → Option (Fin K)) (hp : p ∈ integerShatteredPatterns P) :
      (Finset.univ.filter (fun i => (p i).isSome)).card ≤ d := by
    let Q := Finset.univ.filter (fun i => (p i).isSome)
    let m := Fintype.card (↑Q : Set (Fin n))
    have hM : m = Q.card := Fintype.card_coe _
    by_cases hm0 : m = 0
    · change Q.card ≤ d
      omega
    have hm : 0 < m := Nat.pos_of_ne_zero hm0
    have hmn : m ≤ n := by
      rw [hM]
      exact (Finset.card_le_univ Q).trans_eq (Fintype.card_fin n)
    let e : Fin m ≃ (↑Q : Set (Fin n)) := (Fintype.equivFin _).symm
    let t (j : Fin m) : Fin K := (p (e j).1).getD ⟨0,hK⟩
    let w (j : Fin m) : ℝ := ε*((t j:ℕ)+3/2)-B
    have hpat (i : ↑Q) : p i.1 = some ((p i.1).getD ⟨0,hK⟩) := by
      have ha : (p i.1).isSome := (Finset.mem_filter.mp i.2).2
      cases he : p i.1 with
      | none => simp [he] at ha
      | some j => rfl
    have hmarg (b : Fin m → Bool) : ∃ g : Γ, ∀ j, ε/2 ≤
        cubeCoordinateSign (b j)*(f g (S (e j).1)-w j) := by
      let z (i : Fin n) : Bool := if hi : i ∈ Q then b (e.symm ⟨i,hi⟩) else false
      have hz (j : Fin m) : z (e j).1 = b j := by
        unfold z
        have hj : (e j).1 ∈ Q := (e j).2
        rw [dif_pos hj]
        exact congrArg b (e.symm_apply_apply j)
      have hSh : IntegerPatternShattered P p :=
        (Finset.mem_filter.mp hp).2
      obtain ⟨u,hu,hU⟩ := hSh z
      obtain ⟨g,hg⟩ := (hV u).mp (hPV hu)
      refine ⟨g,?_⟩
      intro j
      have hpj : p (e j).1 = some (t j) := hpat (e j)
      have hSide := hU (e j).1 (t j) hpj
      rw [hz,← hg] at hSide
      let a := f g (S (e j).1)+B
      have ha : 0 ≤ a := by
        have hh := (abs_le.mp (hF g (S (e j).1))).1
        unfold a
        linarith only [hh]
      cases hb : b j
      · have hLo : ⌊a/ε⌋₊ ≤ (t j).val := by simp [hb] at hSide; exact hSide
        have hNat : (⌊a/ε⌋₊:ℝ) ≤ ((t j).val:ℝ) := Nat.cast_le.mpr hLo
        have hN := Nat.lt_floor_add_one (a/ε)
        have hLT : a/ε < ((t j).val:ℝ)+1 := by linarith only [hNat,hN]
        have hReal := (div_lt_iff₀ hε).1 hLT
        unfold w
        change ε/2 ≤ cubeCoordinateSign false*(f g (S (e j).1)-(ε*(((t j).val:ℝ)+3/2)-B))
        norm_num [cubeCoordinateSign]
        unfold a at hReal
        nlinarith only [hReal]
      · have hHi : (t j).val+2 ≤ ⌊a/ε⌋₊ := by simp [hb] at hSide; exact hSide
        have hNat : ((t j).val:ℝ)+2 ≤ (⌊a/ε⌋₊:ℝ) := by exact_mod_cast hHi
        have hN := Nat.floor_le (div_nonneg ha hε.le)
        have hLE : ((t j).val:ℝ)+2 ≤ a/ε := hNat.trans hN
        have hReal := (le_div_iff₀ hε).1 hLE
        unfold w
        change ε/2 ≤ cubeCoordinateSign true*(f g (S (e j).1)-(ε*(((t j).val:ℝ)+3/2)-B))
        norm_num [cubeCoordinateSign]
        unfold a at hReal
        nlinarith only [hReal]
    have hR := margin_shatters_card_le f hm (fun j => S (e j).1) w
      (show 0 < ε/2 by positivity) (fun g j => hF g (S (e j).1)) hmarg
      (hRad m hm hmn _)
    change Q.card ≤ d
    rw [← hM]
    exact Nat.le_floor hR
  have hA : Fintype.card (IntegerThreshold (Fin n) K) = A := by
    simp [IntegerThreshold,A]
  have hApos : 0 < Fintype.card (IntegerThreshold (Fin n) K) := by
    rw [hA]
    exact Nat.mul_pos hn hK
  have hCard : P.card < (2*A+1)^(Nat.clog 2 C+1) := by
    have h := integer_packing_card_bound hSep hApos hDim
    dsimp only at h
    rwa [hA] at h
  have hRep (u : ↑P) : ∃ g, code g = u.1 := (hV u.1).1 (hPV u.2)
  choose rep hrep using hRep
  let U : Finset Γ := Finset.univ.image rep
  refine ⟨U, (Finset.card_image_le.trans_eq (by simp)).trans_lt hCard,?_⟩
  intro g
  obtain ⟨u,hu,hU⟩ := hP (code g) ((hV _).2 ⟨g,rfl⟩)
  let v := rep ⟨u,hu⟩
  have hv : code v = u := hrep ⟨u,hu⟩
  refine ⟨v,Finset.mem_image.mpr ⟨⟨u,hu⟩,Finset.mem_univ _,rfl⟩,?_⟩
  intro i
  rw [← hv] at hU
  have h1 : 0 ≤ f g (S i)+B := by linarith only [(abs_le.mp (hF g (S i))).1]
  have h2 : 0 ≤ f v (S i)+B := by linarith only [(abs_le.mp (hF v (S i))).1]
  have hh₁ := floor_sub_le h2 hε (hU i).1
  have hh₂ := floor_sub_le h1 hε (hU i).2
  exact abs_le.mpr ⟨by linarith only [hh₂],by linarith only [hh₁]⟩

end
end NeuralGeneralization.Agnostic
