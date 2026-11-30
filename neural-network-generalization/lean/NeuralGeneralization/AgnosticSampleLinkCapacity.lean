import NeuralGeneralization.AgnosticSampleFeatureHull
import NeuralGeneralization.AgnosticReluUpperGrowingScale

/-! The sample classes obtained by repeated scalar Lipschitz links
and absolutely convex combinations. -/
namespace NeuralGeneralization.Agnostic
open BatchTwoActivation BatchTwoContinuous Set SquaredSampling

noncomputable section

def scalarLinkFeatures {n : ℕ} (A : Set (Fin n → ℝ)) : Set (Fin n → ℝ) :=
  insert (fun _ => 1) (range fun p : UnitLipschitzLink × A => fun i => p.1.val (p.2.val i))

def sampleLinkHull {d n : ℕ} (x : Fin n → RealInput d) : ℕ → Set (Fin n → ℝ)
  | 0 => absConvexHull ℝ (range fun j : Fin (d+1) => fun i => augmentedInput (x i) j)
  | h+1 => absConvexHull ℝ (scalarLinkFeatures (sampleLinkHull x h))

private theorem sampleLinkAtoms_nonempty {d n : ℕ} (x : Fin n → RealInput d) :
    (range fun j : Fin (d+1) => fun i => augmentedInput (x i) j).Nonempty :=
  ⟨_,0,rfl⟩

theorem sampleLinkHull_absConvex {d n : ℕ} (x : Fin n → RealInput d) (h : ℕ) :
    AbsConvex ℝ (sampleLinkHull x h) := by cases h <;> exact absConvex_absConvexHull

theorem sampleLinkHull_zero {d n : ℕ} (x : Fin n → RealInput d) (h : ℕ) :
    0 ∈ sampleLinkHull x h := by
  cases h with
  | zero => exact absConvexHull_zero (sampleLinkAtoms_nonempty x)
  | succ h => exact absConvexHull_zero ⟨_,mem_insert _ _⟩

theorem sampleLinkHull_one {d n : ℕ} (x : Fin n → RealInput d) (h : ℕ) :
    (fun _ => 1) ∈ sampleLinkHull x h := by
  cases h with
  | zero => exact subset_absConvexHull ⟨0,rfl⟩
  | succ h => exact subset_absConvexHull (mem_insert _ _)

theorem sampleLinkHull_eval_le {d n : ℕ} (x : Fin n → RealInput d)
    (hX : ∀ i j, |x i j| ≤ 1) (h : ℕ) :
    ∀ v ∈ sampleLinkHull x h, ∀ i, |v i| ≤ 1 := by
  induction h with
  | zero =>
    intro v hv i
    apply absConvexHull_sample_bound _ hv i
    rintro _ ⟨j,rfl⟩ k
    refine Fin.cases ?_ (fun t => hX k t) j
    norm_num [augmentedInput]
  | succ h ih =>
    intro v hv i
    apply absConvexHull_sample_bound _ hv i
    rintro w (rfl | ⟨⟨φ,v⟩,rfl⟩) k
    · norm_num
    · exact (unit_link_abs_le _ _).trans (ih v.val v.property k)

theorem sampleLinkHull_rademacher_sum {d n : ℕ} (hn : 0 < n) (x : Fin n → RealInput d)
    (hX : ∀ i j, |x i j| ≤ 1) (h : ℕ) :
    rawSignRadius (fun v : sampleLinkHull x h => v.val) ≤
      ((100:ℝ)*((Nat.clog 2 n:ℝ)+1))^h*(3*((d:ℝ)+1))*Real.sqrt n := by
  let k := Nat.clog 2 n
  let K := (k:ℝ)+1
  let D := Real.sqrt (n:ℝ)
  have hD : 0 < D := Real.sqrt_pos.mpr (Nat.cast_pos.mpr hn)
  have hD2 : D^2 = (n:ℝ) := Real.sq_sqrt (Nat.cast_nonneg n)
  have hD₁ : 1 ≤ D := by
    have h : (1:ℝ) ≤ n := by exact_mod_cast hn
    simpa only [Real.sqrt_one] using Real.sqrt_le_sqrt h
  have hK : 1 ≤ K := by unfold K; linarith only [Nat.cast_nonneg (α := ℝ) k]
  have hBound : ∀ i j, |augmentedInput (x i) j| ≤ 1 := fun i j =>
    Fin.cases (by norm_num [augmentedInput]) (fun t => hX i t) j
  have hnK : (n:ℝ) ≤ (2:ℝ)^k := by
    exact_mod_cast (Nat.le_pow_clog (by decide : 1 < 2) n)
  have hTail : 6*(n:ℝ)/(2:ℝ)^k ≤ 6*D := by
    have h := (div_le_one (by positivity : (0:ℝ) < (2:ℝ)^k)).2 hnK
    rw [mul_div_assoc]
    exact mul_le_mul_of_nonneg_left (h.trans hD₁) (by norm_num)
  have hConst : finiteMean (fun ε : Fin n → Bool =>
      |signedScalarTotal (fun _ => 1) ε|) ≤ 2*D := by
    have h := finite_rademacher_expected_max n (fun (_ : Unit) (_ : Fin n) => (1:ℝ)) n D⁻¹ (inv_pos.mpr hD)
      (fun _ => by simp)
    have he (ε : Fin n → Bool) : envelope (fun (_ : Unit) => signedScalarTotal (fun _ => 1) ε) =
        |signedScalarTotal (fun _ => 1) ε| := envelope_eq_of_max _ () (fun _ => le_rfl)
    change finiteMean (fun ε => envelope (fun (_ : Unit) => signedScalarTotal (fun _ => 1) ε)) ≤ _ at h
    simp_rw [he] at h
    have hLog : Real.log 2 ≤ 1 := by linarith only [Real.log_le_sub_one_of_pos (show (0:ℝ) < 2 by norm_num)]
    have he' : D⁻¹^2*(n:ℝ)/2 = 1/2 := by rw [← hD2]; field_simp
    simp only [Fintype.card_unit,Nat.cast_one,mul_one,he',div_inv_eq_mul] at h
    exact h.trans (by nlinarith only [mul_le_mul_of_nonneg_right hLog hD.le,hD.le])
  induction h with
  | zero =>
    let A := range fun j : Fin (d+1) => fun i => augmentedInput (x i) j
    letI : Nonempty A := ⟨⟨_,0,rfl⟩⟩
    have hFirst : rawSignRadius (fun v : sampleLinkHull x 0 => v.val) ≤
        rawSignRadius (fun v : A => v.val) :=
      finiteMean_mono (absConvexHull_sign_sup_le (sampleLinkAtoms_nonempty x)
        (by rintro _ ⟨j,rfl⟩ i; exact hBound i j))
    have hSub : rawSignRadius (fun v : A => v.val) ≤
        rawSignRadius (fun (j : Fin (d+1)) i => augmentedInput (x i) j) := by
      apply finiteMean_mono
      intro ε
      apply envelope_le
      rintro ⟨_,j,rfl⟩
      exact le_envelope _ (fun t => signed_sum_abs_le _ (fun i => hBound i t) ε) j
    have hFin := finite_rademacher_expected_max n (fun j i => augmentedInput (x i) j)
      n D⁻¹ (inv_pos.mpr hD) (fun j => by
        calc
          _ ≤ ∑ _ : Fin n,(1:ℝ) := Finset.sum_le_sum fun i _ => by
            simpa only [sq_abs,one_pow] using pow_le_pow_left₀ (abs_nonneg _) (hBound i j) 2
          _ = _ := by simp)
    have he' : D⁻¹^2*(n:ℝ)/2 = 1/2 := by rw [← hD2]; field_simp
    simp only [Fintype.card_fin,Nat.cast_add,Nat.cast_one,he',div_inv_eq_mul] at hFin
    have hLog := Real.log_le_sub_one_of_pos (show 0 < 2*((d:ℝ)+1) by positivity)
    simp only [pow_zero,one_mul]
    apply (hFirst.trans hSub).trans (hFin.trans ?_)
    have hd := Nat.cast_nonneg (α := ℝ) d
    nlinarith only [mul_le_mul_of_nonneg_right hLog hD.le,hnK,mul_nonneg hd hD.le,hD.le]
  | succ h ih =>
    let A := sampleLinkHull x h
    let B := scalarLinkFeatures A
    letI : Nonempty A := ⟨⟨0,sampleLinkHull_zero x h⟩⟩
    letI : Nonempty B := ⟨⟨_,mem_insert _ _⟩⟩
    have hA (v : A) (i : Fin n) : |v.val i| ≤ 1 := sampleLinkHull_eval_le x hX h v.val v.property i
    have hB : ∀ v ∈ B, ∀ i, |v i| ≤ 1 := by
      rintro _ (rfl | ⟨⟨φ,v⟩,rfl⟩) i
      · norm_num
      · exact (unit_link_abs_le _ _).trans (hA v i)
    have hFirst : rawSignRadius (fun v : sampleLinkHull x (h+1) => v.val) ≤
        rawSignRadius (fun v : B => v.val) :=
      finiteMean_mono (absConvexHull_sign_sup_le ⟨_,mem_insert _ _⟩ hB)
    have hSub : rawSignRadius (fun v : B => v.val) ≤
        finiteMean (fun ε : Fin n → Bool => |signedScalarTotal (fun _ => 1) ε|)+
        rawSignRadius (fun (v : UnitLipschitzLink × A) i => v.1.val (v.2.val i)) := by
      unfold rawSignRadius
      rw [← finiteMean_add]
      apply finiteMean_mono
      intro ε
      let F (v : UnitLipschitzLink × A) := signedScalarTotal (fun i => v.1.val (v.2.val i)) ε
      have hF (v : UnitLipschitzLink × A) : |F v| ≤ (n:ℝ)*1 :=
        signed_sum_abs_le _ (fun i => (unit_link_abs_le _ _).trans (hA v.2 i)) ε
      apply envelope_le
      rintro ⟨_,rfl | ⟨v,rfl⟩⟩
      · exact le_add_of_nonneg_right (envelope_nonneg F hF)
      · exact (le_envelope F hF v).trans (le_add_of_nonneg_left (abs_nonneg _))
    have hChain := scalar_link_rademacher_sum_bound hn (fun v : A => v.val) hA k
    have hh := (hFirst.trans hSub).trans (add_le_add hConst hChain)
    change _ ≤ 2*D+(((4:ℝ)*K)*rawSignRadius (fun v : A => v.val)+(65*K)*D+6*(n:ℝ)/(2:ℝ)^k) at hh
    have hi := mul_le_mul_of_nonneg_left ih (by positivity : 0 ≤ (4:ℝ)*K)
    let P := (100*K)^h*(3*((d:ℝ)+1))
    have hP : 1 ≤ P := by
      unfold P
      exact one_le_mul_of_one_le_of_one_le (one_le_pow₀ (by linarith only [hK]))
        (by linarith only [Nat.cast_nonneg (α := ℝ) d])
    have hPD := le_mul_of_one_le_left hD.le hP
    have hKD := le_mul_of_one_le_left hD.le hK
    have hDfac := mul_le_mul_of_nonneg_left hPD (by linarith only [hK] : 0 ≤ 96*K)
    have hDfac' := mul_le_mul_of_nonneg_right hKD (show (0:ℝ) ≤ 8 by norm_num)
    change _ ≤ (100*K)^(h+1)*(3*((d:ℝ)+1))*D
    rw [pow_succ]
    change (4*K)*rawSignRadius (fun v : A => v.val) ≤ (4*K)*(P*D) at hi
    apply hh.trans
    rw [show (100*K)^h*(100*K)*(3*((d:ℝ)+1))*D = (100*K)*(P*D) by unfold P; ring]
    nlinarith only [hi,hDfac,hDfac',hTail, mul_nonneg (by linarith only [hK] : 0 ≤ 23*K) hD.le]

end
end NeuralGeneralization.Agnostic
