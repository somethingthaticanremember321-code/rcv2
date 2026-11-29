from PIL import Image
import numpy as np

img = Image.open(r'C:\Users\zyad1\.gemini\antigravity\brain\772bda82-e3f8-4596-a48d-76076251e482\apply_real_clicked.jpg')
arr = np.array(img)

for y in range(690, 720, 10):
    for x in range(1120, 1200, 10):
        print(f"x={x}, y={y}: {arr[y, x]}")
