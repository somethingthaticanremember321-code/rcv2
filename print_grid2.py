from PIL import Image
import numpy as np

img = Image.open(r'C:\Users\zyad1\.gemini\antigravity\brain\772bda82-e3f8-4596-a48d-76076251e482\apply_real_clicked.jpg')
arr = np.array(img)

for y in range(700, 800, 20):
    for x in range(1100, 1200, 20):
        print(f"x={x}, y={y}: {arr[y, x]}")
