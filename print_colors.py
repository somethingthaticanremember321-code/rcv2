from PIL import Image
import numpy as np

img = Image.open(r'C:\Users\zyad1\.gemini\antigravity\brain\772bda82-e3f8-4596-a48d-76076251e482\apply_js_any_clicked.jpg')
arr = np.array(img)

print(f"Shape: {arr.shape}")
for y in range(680, 720, 10):
    for x in range(1050, 1250, 20):
        print(f"x={x}, y={y}: {arr[y, x]}")
