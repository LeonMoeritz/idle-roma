"""What stands in a city between knee and head (tools/solid.gd) as a raster of small cells, for tools/bend.py and tools/walk_through.py"""
import numpy as np


class Solid:
    def __init__(self, file, body, cell=0.1):
        self.cell = cell
        tri = np.fromfile(file, '<f4').reshape(-1, 3, 2)
        self.low = tri.min((0, 1)) - 5
        self.size = np.ceil((tri.max((0, 1)) + 5 - self.low) / cell).astype(int) + 1
        self.full = np.zeros(self.size, bool)
        for a, b, c in tri:      # its edges and its face, as dots closer together than a cell
            n = int(max(np.linalg.norm(b - a), np.linalg.norm(c - a), np.linalg.norm(c - b)) / (cell * 0.8)) + 1
            if n > 400: continue
            u, v = np.meshgrid(np.linspace(0, 1, n + 1), np.linspace(0, 1, n + 1))
            keep = u + v <= 1.0001
            q = self.at(a + u[keep][:, None] * (b - a) + v[keep][:, None] * (c - a))
            self.full[q[:, 0], q[:, 1]] = True
        self.wide = self.full.copy()      # half as wide as a person is at least
        r = int(np.ceil(body / cell))
        for i in range(-r, r + 1):
            for j in range(-r, r + 1):
                if (i * i + j * j) * cell * cell <= body * body + 1e-9: self.wide |= np.roll(self.full, (i, j), (0, 1))

    def at(self, p): return np.clip(((p - self.low) / self.cell).astype(int), 0, self.size - 1)

    def middle(self, q): return (np.array(q) + 0.5) * self.cell + self.low

    def hits(self, p, thin=False):
        q = self.at(p)
        return (self.full if thin else self.wide)[q[:, 0], q[:, 1]]
