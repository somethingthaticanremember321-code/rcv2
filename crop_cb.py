from PIL import Image

img = Image.open(r'C:\Users\zyad1\.gemini\antigravity\brain\772bda82-e3f8-4596-a48d-76076251e482\morocco_checked.jpg')
cropped = img.crop((150, 100, 350, 350))
cropped.save('cropped_cb.jpg')
