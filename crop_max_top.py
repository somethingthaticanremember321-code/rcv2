from PIL import Image

img = Image.open(r'C:\Users\zyad1\.gemini\antigravity\brain\772bda82-e3f8-4596-a48d-76076251e482\maximized.jpg')
cropped = img.crop((1200, 100, 1900, 300))
cropped.save('cropped_max_top.jpg')
