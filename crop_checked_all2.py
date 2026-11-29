from PIL import Image

img = Image.open(r'C:\Users\zyad1\.gemini\antigravity\brain\772bda82-e3f8-4596-a48d-76076251e482\checked_all.jpg')
cropped = img.crop((100, 150, 450, 300))
cropped.save('cropped_checked_all2.jpg')
