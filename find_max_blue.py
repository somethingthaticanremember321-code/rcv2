from PIL import Image
import numpy as np

img = Image.open(r'C:\Users\zyad1\.gemini\antigravity\brain\772bda82-e3f8-4596-a48d-76076251e482\apply_real_clicked.jpg')
arr = np.array(img)

max_blue = 0
best_pos = (0,0)

for y in range(0, arr.shape[0]):
    for x in range(0, arr.shape[1]):
        r, g, b = arr[y, x]
        # Look for something very blue compared to R and G
        if int(b) > 200 and int(b) > int(r) + 100 and int(b) > int(g) + 100:
            print(f"FOUND BLUE at {x}, {y}: {arr[y,x]}")
            exit(0)
