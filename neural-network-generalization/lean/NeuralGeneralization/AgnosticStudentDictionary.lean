import NeuralGeneralization.AgnosticStudentDictionaryBudget
import NeuralGeneralization.AgnosticRawSupremumTail

/-! The Student-hidden, normalized Gaussian-readout prior concentrates
near a width-independent finite family of literal rational tanh networks. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set ConcreteModel BatchTwoContinuous

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 8400000

theorem raw_student_dictionary_compression {ν a θ : ℝ}
    (hν : 1 < ν) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) :
    ∃ C > (0:ℝ), ∀ (d r : ℕ) {q ε : ℝ}, 1 ≤ q → 0 < ε → ε ≤ 1 →
      let H := (r:ℝ)+1
      let L := rawStudentBudget d r q ε
      ∃ W B R : ℕ, 0 < W ∧ 0 < B ∧ 0 < R ∧ (W:ℝ) ≤ C*L ∧
        Real.log ((2*B*R+1:ℕ):ℝ) ≤ C*H*L ∧
        Real.log (Fintype.card (RawStudentDictionaryCodes d W r B R):ℝ) ≤
          C*((d:ℝ)*H*L^2+H^2*L^3) ∧
        ∀ {N : ℕ}, 0 < N →
          let μ := sharedRawPrior d N r ν a θ
          ∃ E : Set (SharedRawLatents d N r), MeasurableSet E ∧ μ.real Eᶜ ≤ Real.exp (-q) ∧
            ∀ w ∈ E, ∃ k : RawStudentDictionaryCodes d W r B R, ∀ x, inCube x →
              |sharedRawOutput w x-rawStudentDictionaryOutput k x| ≤ ε := by
  obtain ⟨P,hP,hPrune⟩ := raw_student_pruning_schedule (a := a) hν hθ hθ₁
  obtain ⟨G,hG,hGate⟩ := raw_student_gate_schedule hθ hθ₁ hP
  obtain ⟨F,hF,hFactors⟩ := raw_student_factor_schedule (a := a) hν hθ hG
  let J₀ := 1+G+F
  have hJ₀ : 1 ≤ J₀ := by unfold J₀; linarith only [hG,hF]
  let J := 1+J₀+1+Real.log (4*(J₀+1))
  have hJ' : 0 ≤ Real.log (4*(J₀+1)) := Real.log_nonneg (by linarith only [hJ₀])
  have hJ : 1 ≤ J := by unfold J; linarith only [hJ₀,hJ']
  have hJG : G+1 ≤ J := by unfold J J₀; linarith only [hG,hF,hJ']
  obtain ⟨M,hM,hMesh⟩ := raw_student_rounding_budget hJ
  let C := J+M+(J^2+2*J)*M
  have hJM : 0 ≤ (J^2+2*J)*M := by positivity [zero_le_one.trans hJ,hM.le]
  have hC : 0 < C := by unfold C; linarith only [hJ,hM,hJM]
  have hCJ : J ≤ C := by unfold C; linarith only [hM,hJM]
  have hCM : M ≤ C := by unfold C; linarith only [hJ,hJM]
  have hCJM : (J^2+2*J)*M ≤ C := by unfold C; linarith only [hJ,hM]
  refine ⟨C,hC,?_⟩
  intro d r q ε hq hε hε₁ H L
  have hL := (raw_student_budget_bounds (d := d) (r := r) hq hε hε₁).1
  change 1 ≤ L at hL
  have hL₀ : 0 ≤ L := zero_le_one.trans hL
  have hH₀ : 0 ≤ H := by unfold H; positivity
  obtain ⟨t,ht,ht₁,htL,hApprox⟩ := hPrune d r hq hε hε₁
  obtain ⟨U,V,_,hV,hUL,hVL,hGateP⟩ := hGate d r hq hε hε₁ ht ht₁ htL
  obtain ⟨B',hB',hBL',hFactorP⟩ := hFactors d r U hq hε hε₁ hUL
  have hBL₀ : Real.log B' ≤ J₀*L := hBL'.trans
    (mul_le_mul_of_nonneg_right (by unfold J₀; linarith only [hG]) hL₀)
  have hVL₀ : V ≤ J₀*L := hVL.trans
    (mul_le_mul_of_nonneg_right (by unfold J₀; linarith only [hF]) hL₀)
  obtain ⟨B,hB,hCap,hLog⟩ := raw_student_integer_cap hJ₀ hL hB' hV hBL₀ hVL₀
  have hBL : Real.log (B:ℝ) ≤ J*L :=
    hLog.trans (mul_le_mul_of_nonneg_right (by unfold J; linarith) hL₀)
  let W := U+1
  have hWL : (W:ℝ) ≤ J*L := by
    have he : (W:ℝ) = (U:ℝ)+1 := by unfold W; push_cast; rfl
    rw [he]
    apply (show (U:ℝ)+1 ≤ (G+1)*L by
      change (U:ℝ) ≤ G*L at hUL
      nlinarith only [hUL,hL]).trans
    exact mul_le_mul_of_nonneg_right hJG hL₀
  obtain ⟨R,hR,hMeshE,hAlphabet⟩ := hMesh d W r B hB hq hε hε₁ hWL hBL
  refine ⟨W,B,R,Nat.succ_pos _,hB,hR,hWL.trans (mul_le_mul_of_nonneg_right hCJ hL₀),
    hAlphabet.trans (mul_le_mul_of_nonneg_right (mul_le_mul_of_nonneg_right hCM hH₀) hL₀),?_,?_⟩
  · rw [raw_student_dictionary_card hR,Nat.cast_pow,Real.log_pow]
    have hc := raw_student_dictionary_count_bound (d := d) (r := r) hL hJ hWL
    have hcv : 0 ≤ Real.log (((2*B*R+1:ℕ):ℝ)) :=
      Real.log_nonneg (by exact_mod_cast Nat.succ_le_succ (Nat.zero_le (2*B*R)))
    have hNum : 0 ≤ (J^2+2*J)*((d:ℝ)*L+H*L^2) := by positivity [zero_le_one.trans hJ,hL₀,hH₀]
    have hb := mul_le_mul hc hAlphabet hcv hNum
    exact hb.trans ((by ring :
      (J^2+2*J)*((d:ℝ)*L+H*L^2)*(M*H*L) = ((J^2+2*J)*M)*((d:ℝ)*H*L^2+H^2*L^3)).le.trans
      (mul_le_mul_of_nonneg_right hCJM (by positivity [hH₀,hL₀])))
  · intro N hN μ
    obtain ⟨A,hA,hAP,hAZ⟩ := hApprox hN
    let G₀ := rawStudentGateGood (N := N) (r := r) t U V
    let S := rawStudentGateBank (d := d) ⁻¹' G₀
    let T := (rawStudentFactorBad (d := d) (N := N) (r := r) t U V B')ᶜ
    letI : IsProbabilityMeasure (rawStudentFactorLaw d N r ν a) :=
      raw_student_factor_law_probability (zero_lt_one.trans hν)
    letI : IsProbabilityMeasure μ := sharedRawPrior_probability hN (zero_lt_one.trans hν) hθ
    have hMap := (measurePreserving_fst (μ := rawStudentGateLaw N r θ)
      (ν := rawStudentFactorLaw d N r ν a)).comp
        (raw_student_gate_factor_law hN (zero_lt_one.trans hν) hθ)
    change MeasurePreserving (rawStudentGateBank (d := d)) μ (rawStudentGateLaw N r θ) at hMap
    have hG₀ : MeasurableSet G₀ := raw_student_gate_good_measurable hN hθ t U V
    have hS : MeasurableSet S := hG₀.preimage hMap.measurable
    obtain ⟨hT,hTP⟩ := hFactorP (N := N) hN t V
    have hSP : μ.real Sᶜ ≤ Real.exp (-q)/8 := by
      unfold S
      rw [← preimage_compl,measureReal_def,← Measure.map_apply hMap.measurable hG₀.compl,hMap.map_eq,
        ← measureReal_def]
      exact hGateP hN
    refine ⟨(S ∩ T) ∩ A,(hS.inter hT.compl).inter hA,?_,?_⟩
    · rw [compl_inter,compl_inter]
      have hTP' : μ.real Tᶜ ≤ Real.exp (-q)/8 := by
        unfold T
        rwa [compl_compl]
      have h := (measureReal_union_le (μ := μ) (Sᶜ ∪ Tᶜ) Aᶜ).trans
        (add_le_add (measureReal_union_le _ _) hAP)
      exact h.trans (by linarith only [hSP,hTP',Real.exp_nonneg (-q)])
    · intro w hw
      have hGateW : rawStudentGateBank w ∈ G₀ := hw.1.1
      let e := rawStudentRetainedPlacement (fun s => (hGateW s).1)
      let z := rawStudentCompactWeights t w e
      have hz : boundedWeights (B:ℝ) z := fun j =>
        (raw_student_compact_weights_bounded hN ht hV hB' w e hGateW hw.1.2 j).trans hCap
      obtain ⟨k,hk⟩ := raw_student_dictionary_covers_box hB hR z hz
      refine ⟨k,fun x hx => ?_⟩
      have hb := (hk x hx).trans hMeshE
      rw [raw_student_compact_output] at hb
      exact (abs_sub_le _ _ _).trans ((add_le_add (hAZ w hw.2 x) hb).trans_eq (by ring))

end
end NeuralGeneralization.Agnostic
