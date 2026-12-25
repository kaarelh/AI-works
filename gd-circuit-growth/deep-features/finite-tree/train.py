"""Dense local tanh filters. Simultaneous full-batch gradient descent."""
import numpy as np


class Block:
    def __init__(self, rng, shape, g, b):
        self.g = g
        self.b = b
        self.W = rng.normal(size=(*shape, 3))/np.sqrt(3)
        self.a = rng.normal(size=(*shape, 1))/np.sqrt(shape[-1])
        self.W0 = self.W.copy()
        self.a0 = self.a.copy()

    def forward(self, X, reset=False):
        W, a = (self.W0, self.a0) if reset else (self.W, self.a)
        self.X = X
        self.h = np.tanh(self.g*(X @ W.swapaxes(-1,-2)))
        self.y = np.tanh(self.b*(self.h @ a))[..., 0]
        return self.y

    def backward(self, v):
        r = (self.b * v * (1-self.y**2))[..., None]
        t = self.g*(r * self.a.swapaxes(-1,-2))*(1-self.h*self.h)
        self.da = self.h.swapaxes(-1,-2) @ r
        self.dW = t.swapaxes(-1,-2) @ self.X
        return t @ self.W

    def update(self, rate):
        self.a -= rate*self.da
        self.W -= rate*self.dW
