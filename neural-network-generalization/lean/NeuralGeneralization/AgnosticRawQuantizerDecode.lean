import NeuralGeneralization.AgnosticRawDyadicDigits
import NeuralGeneralization.AgnosticAffineReluTeacher
import Mathlib.Logic.Equiv.Fin.Basic
import Mathlib.MeasureTheory.Function.Floor

/-! Rounding is represented by the exact affine decoding of dyadic
digits. Precomposition changes only the first layer of the teacher. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous BatchTwoActivation Set MeasureTheory
open scoped BigOperators
noncomputable section
set_option maxHeartbeats 2900000
set_option backward.isDefEq.respectTransparency false

def AffineReluTeacher.precomposeAffine {d e m r : ℕ} (g : AffineReluTeacher d m r)
    (a : RealInput d) (A : Fin d → Fin e → ℝ) : AffineReluTeacher e m r where
  weights
    | .inl (i,j) => Fin.cases (g.weights (.inl (i,0))+
        ∑ k, g.weights (.inl (i,k.succ))*a k)
        (fun l => ∑ k, g.weights (.inl (i,k.succ))*A k l) j
    | .inr p => g.weights (.inr p)
  internalBias := g.internalBias
  readoutBias := g.readoutBias

theorem AffineReluTeacher.precomposeAffine_output {d e m r : ℕ} (g : AffineReluTeacher d m r)
    (a : RealInput d) (A : Fin d → Fin e → ℝ) (x : RealInput e) :
    (g.precomposeAffine a A).output x = g.output (fun k => a k+∑ l, A k l*x l) := by
  have hFirst : firstHidden relu (g.precomposeAffine a A).weights x =
      firstHidden relu g.weights (fun k => a k+∑ l, A k l*x l) := by
    funext i
    dsimp only [BatchTwoContinuous.firstHidden]
    congr 1
    rw [Fin.sum_univ_succ,Fin.sum_univ_succ]
    simp only [AffineReluTeacher.precomposeAffine,Fin.cases_zero,Fin.cases_succ,augmentedInput,mul_one,
      mul_add,Finset.sum_add_distrib,add_assoc]
    congr 1
    simp_rw [Finset.sum_mul,Finset.mul_sum]
    rw [Finset.sum_comm]
    apply congrArg (fun z => (∑ k : Fin d, g.weights (.inl (i,k.succ))*a k)+z)
    apply Finset.sum_congr rfl
    intro j _
    apply Finset.sum_congr rfl
    intro k _
    ring
  have hStep : (g.precomposeAffine a A).step = g.step := rfl
  unfold AffineReluTeacher.output
  rw [hStep,hFirst]
  rfl

def rawDyadicRounding {d : ℕ} (t : ℕ) (a x : RealInput d) (i : Fin d) : ℝ :=
  a i-2+4*(rawDyadicIndex ((x i-a i+2)/4) t:ℝ)/(2:ℝ)^t

def rawQuantizedCube {d : ℕ} (t : ℕ) (a x : RealInput d) : Cube (d*t) :=
  fun z => let u := (finProdFinEquiv : Fin d × Fin t ≃ Fin (d*t)).symm z
           rawDyadicBit ((x u.1-a u.1+2)/4) u.2.val

def rawQuantizerDecoderBias {d : ℕ} (t : ℕ) (a : RealInput d) (i : Fin d) : ℝ :=
  a i-2+∑ j : Fin t, 2*(2:ℝ)^(t-1-j.val)/(2:ℝ)^t

def rawQuantizerDecoderWeight {d : ℕ} (t : ℕ) (i : Fin d) (z : Fin (d*t)) : ℝ :=
  let u := (finProdFinEquiv : Fin d × Fin t ≃ Fin (d*t)).symm z
  if i = u.1 then 2*(2:ℝ)^(t-1-u.2.val)/(2:ℝ)^t else 0

theorem rawDyadicRounding_decode {d t : ℕ} (a x : RealInput d)
    (hy : ∀ i, (x i-a i+2)/4 ∈ Ico (0:ℝ) 1) (i : Fin d) :
    rawDyadicRounding t a x i = rawQuantizerDecoderBias t a i+
      ∑ z, rawQuantizerDecoderWeight t i z*labelReal (rawQuantizedCube t a x z) := by
  let e : Fin d × Fin t ≃ Fin (d*t) := finProdFinEquiv
  unfold rawDyadicRounding rawQuantizerDecoderBias
  rw [rawDyadicIndex_from_bits (hy i),← e.sum_comp]
  simp only [rawQuantizerDecoderWeight,rawQuantizedCube,show finProdFinEquiv = e from rfl,Equiv.symm_apply_apply,
    Fintype.sum_prod_type,ite_mul,zero_mul,Finset.sum_ite_irrel,Finset.sum_const_zero]
  rw [Finset.sum_ite_eq,if_pos (Finset.mem_univ i)]
  rw [Finset.mul_sum,Finset.sum_div]
  have he (j : Fin t) :
      4*((2:ℝ)^(t-1-j.val)*(1+labelReal (rawDyadicBit ((x i-a i+2)/4) j.val))/2)/(2:ℝ)^t =
        2*(2:ℝ)^(t-1-j.val)/(2:ℝ)^t+
          (2*(2:ℝ)^(t-1-j.val)/(2:ℝ)^t)*labelReal (rawDyadicBit ((x i-a i+2)/4) j.val) := by ring
  simp only [he,Finset.sum_add_distrib,add_assoc]

theorem rawDyadicRounding_distance {d : ℕ} (t : ℕ) (a x : RealInput d) (i : Fin d) :
    0 ≤ x i-rawDyadicRounding t a x i ∧ x i-rawDyadicRounding t a x i < 4/(2:ℝ)^t := by
  let y := (x i-a i+2)/4
  have he : x i-rawDyadicRounding t a x i = 4*rawDyadicResidual y t/(2:ℝ)^t := by
    unfold rawDyadicRounding rawDyadicResidual Int.fract y rawDyadicIndex
    field_simp
    ring
  rw [he]
  exact ⟨by positivity [(rawDyadicResidual_mem y t).1],div_lt_div_of_pos_right
    (mul_lt_of_lt_one_right (by norm_num) (rawDyadicResidual_mem y t).2) (by positivity)⟩

theorem rawDyadicRounding_measurable {d : ℕ} (t : ℕ) (a : RealInput d) :
    Measurable (rawDyadicRounding t a) := by
  apply measurable_pi_lambda
  intro i
  unfold rawDyadicRounding rawDyadicIndex
  have h : Measurable (fun x : RealInput d => (⌊(2:ℝ)^t*((x i-a i+2)/4)⌋ : ℤ)) :=
    Measurable.floor (by fun_prop)
  have hc : Measurable (fun x : RealInput d => ((⌊(2:ℝ)^t*((x i-a i+2)/4)⌋ : ℤ) : ℝ)) :=
    (measurable_of_countable (fun k : ℤ => (k:ℝ))).comp h
  exact measurable_const.add ((measurable_const.mul hc).div_const _)

theorem AffineReluTeacher.quantized_input_output {d t m r : ℕ} (g : AffineReluTeacher d m r)
    (a x : RealInput d) (hy : ∀ i, (x i-a i+2)/4 ∈ Ico (0:ℝ) 1) :
    (g.precomposeAffine (rawQuantizerDecoderBias t a) (rawQuantizerDecoderWeight t)).output
      (fun z => labelReal (rawQuantizedCube t a x z)) = g.output (rawDyadicRounding t a x) := by
  rw [g.precomposeAffine_output,show (fun i => rawQuantizerDecoderBias t a i+
      ∑ z, rawQuantizerDecoderWeight t i z*labelReal (rawQuantizedCube t a x z)) =
    rawDyadicRounding t a x from funext (fun i => (rawDyadicRounding_decode a x hy i).symm)]

end
end NeuralGeneralization.Agnostic
