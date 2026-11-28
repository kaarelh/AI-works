import NeuralGeneralization.AgnosticGaussianProgramCover

/-! A program prefix is determined by the layer parameters already
chosen. Later sampled layers can be installed without altering it. -/

namespace NeuralGeneralization.Agnostic

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 3600000

variable {H : ℕ} {m v : ℕ → ℕ}

theorem gaussian_program_states_congr (a b : GaussianProgramParameter H m v → ℝ)
    (x : Fin (m 0) → ℝ) (l : ℕ)
    (h : ∀ k < l, gaussianProgramLayerParameters a k = gaussianProgramLayerParameters b k) :
    gaussianProgramStates a x l = gaussianProgramStates b x l := by
  induction l with
  | zero => rfl
  | succ l ih =>
    have hp := ih (fun k hk => h k (Nat.lt_succ_of_lt hk))
    simp only [gaussianProgramStates,hp,h l (Nat.lt_succ_self l)]

def gaussianProgramReplaceLayer (a : GaussianProgramParameter H m v → ℝ) (l : Fin H)
    (p : GaussianLayerParameter (m l.val) (m (l.val+1)) (v l.val) → ℝ) :
    GaussianProgramParameter H m v → ℝ
  | .inl ⟨k,j⟩ => if h : k = l then p (h ▸ j) else a (.inl ⟨k,j⟩)
  | .inr j => a (.inr j)

theorem gaussian_program_replace_layer_same (a : GaussianProgramParameter H m v → ℝ)
    (l : Fin H) (p : GaussianLayerParameter (m l.val) (m (l.val+1)) (v l.val) → ℝ) :
    gaussianProgramLayerParameters (gaussianProgramReplaceLayer a l p) l.val = p := by
  funext j
  unfold gaussianProgramLayerParameters
  rw [dif_pos l.isLt]
  change (if h : l = l then p (h ▸ j) else a (.inl ⟨l,j⟩)) = p j
  rw [dif_pos rfl]

theorem gaussian_program_replace_layer_other (a : GaussianProgramParameter H m v → ℝ)
    (l : Fin H) (p : GaussianLayerParameter (m l.val) (m (l.val+1)) (v l.val) → ℝ)
    (k : ℕ) (hk : k ≠ l.val) :
    gaussianProgramLayerParameters (gaussianProgramReplaceLayer a l p) k =
      gaussianProgramLayerParameters a k := by
  funext j
  unfold gaussianProgramLayerParameters
  by_cases hl : k < H
  · have he : (⟨k,hl⟩ : Fin H) ≠ l := fun h => hk (congrArg Fin.val h)
    simp only [dif_pos hl,gaussianProgramReplaceLayer,dif_neg he]
  · simp only [dif_neg hl]

theorem gaussian_program_replace_layer_bound (a : GaussianProgramParameter H m v → ℝ)
    (l : Fin H) (p : GaussianLayerParameter (m l.val) (m (l.val+1)) (v l.val) → ℝ)
    {B : ℝ} (ha : ∀ j, |a j| ≤ B) (hp : ∀ j, |p j| ≤ B) :
    ∀ j, |gaussianProgramReplaceLayer a l p j| ≤ B := by
  rintro (⟨k,j⟩ | j)
  · change |if h : k = l then p (h ▸ j) else a (.inl ⟨k,j⟩)| ≤ B
    split_ifs
    · apply hp
    · apply ha
  · exact ha _

theorem gaussian_program_replace_layer_eval (a : GaussianProgramParameter H m v → ℝ)
    (l : Fin H) (p : GaussianLayerParameter (m l.val) (m (l.val+1)) (v l.val) → ℝ)
    (x : Fin (m 0) → ℝ) :
    let s := gaussianProgramStates a x l.val
    gaussianProgramStates (gaussianProgramReplaceLayer a l p) x (l.val+1) =
      (gaussianProgramLayerFactor p s.1 s.2,gaussianProgramLayerVariance p s.1 s.2) := by
  intro s
  have hS : gaussianProgramStates (gaussianProgramReplaceLayer a l p) x l.val = s := by
    apply gaussian_program_states_congr
    exact fun k hk => gaussian_program_replace_layer_other a l p k hk.ne
  simp only [gaussianProgramStates,hS,gaussian_program_replace_layer_same]

def gaussianProgramReplaceReadout (a : GaussianProgramParameter H m v → ℝ) (c : Fin (m H) → ℝ) :
    GaussianProgramParameter H m v → ℝ
  | .inl j => a (.inl j)
  | .inr i => c i

theorem gaussian_program_replace_readout_states (a : GaussianProgramParameter H m v → ℝ)
    (c : Fin (m H) → ℝ) (x : Fin (m 0) → ℝ) (l : ℕ) :
    gaussianProgramStates (gaussianProgramReplaceReadout a c) x l = gaussianProgramStates a x l := by
  apply gaussian_program_states_congr
  intro k _
  funext j
  unfold gaussianProgramLayerParameters
  split_ifs <;> rfl

end
end NeuralGeneralization.Agnostic
