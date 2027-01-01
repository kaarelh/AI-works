"""Finite checks of the readout argument with moving exceptional rows."""
import numpy as np


def run(seed, step):
    rng = np.random.default_rng(seed)
    size, num, exceptions, rounds = 512, 7, 8, 2048
    p = np.arange(1, num + 1, dtype=float)
    p /= p.sum()
    y = rng.choice([-1.0, 1.0], size=num)
    signs = rng.choice([-1.0, 1.0], size=(size, num))
    signs[-exceptions:] = 0.0
    gram = signs.T @ signs / size
    eigs = np.linalg.eigvalsh(np.sqrt(p[:, None] * p[None, :]) * gram)
    assert 0.0 < eigs.min() <= eigs.max() <= 1.0
    comparator = signs @ np.linalg.solve(gram, y)
    assert np.max(np.abs(signs.T @ comparator / size - y)) < 1e-12
    a = rng.normal(size=size)

    def square(v):
        return v @ v / size

    energy = square(a - comparator)
    initial = energy
    total = 0.0
    worst = 0.0
    for t in range(rounds):
        h = signs.copy()
        h[-exceptions:] = rng.choice([-1.0, 1.0], size=(exceptions, num))
        assert np.max(np.abs(h.T @ comparator / size - y)) < 1e-12
        scores = h.T @ a / size
        z = signs.T @ a / size
        residual = y - scores
        errors = scores - z
        assert np.max(np.abs(errors)) <= np.sqrt(square(a)*exceptions/size) + 1e-12
        loss = p @ (residual**2)
        total += step*loss
        a += step * h @ (p*residual)
        new_energy = square(a - comparator)
        assert new_energy <= energy - (2.0 - step)*step*loss + 1e-12
        energy = new_energy
        z_next = signs.T @ a / size
        assert np.max(np.abs(z_next - z - step*gram @ (p*residual))) < 1e-12
        norm = lambda x: np.sqrt(p @ (x*x))
        assert norm(z_next - y) <= (1-step*eigs.min())*norm(z - y) + step*norm(errors) + 1e-12
        if t >= rounds // 2:
            worst = max(worst, np.max(np.abs(residual)))
    assert total <= initial/(2.0 - step) + 1e-10
    print(f"step={step:g}, weighted loss sum={total:.6f}, "
          f"energy bound={initial/(2-step):.6f}, "
          f"worst late discrepancy={worst:.6f}")


if __name__ == "__main__":
    for i, step in enumerate((0.25, 0.5, 1.0)):
        run(134 + i, step)
