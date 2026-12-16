import sys, numpy as np, cv2
from PIL import Image
def comps(path, gap=3, minarea=20):
    im = np.array(Image.open(path).convert('RGBA'))
    a = (im[:,:,3] > 0).astype(np.uint8)
    k = np.ones((gap*2+1, gap*2+1), np.uint8)
    d = cv2.dilate(a, k)
    n, lab, stats, _ = cv2.connectedComponentsWithStats(d, 8)
    out = []
    for i in range(1, n):
        x, y, w, h, ar = stats[i]
        sub = a[y:y+h, x:x+w] * (lab[y:y+h, x:x+w] == i)
        ys, xs = np.nonzero(sub)
        if len(xs) < minarea: continue
        out.append((x+xs.min(), y+ys.min(), x+xs.max()+1, y+ys.max()+1))
    out.sort(key=lambda b: (b[1]//16, b[0]))
    return out
if __name__ == '__main__':
    for b in comps(sys.argv[1], int(sys.argv[2]) if len(sys.argv) > 2 else 3): print(b)
