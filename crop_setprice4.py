from PIL import Image

img = Image.open(r'C:\Users\zyad1\.gemini\antigravity\brain\772bda82-e3f8-4596-a48d-76076251e482\after_apply.jpg')
cropped = img.crop((1700, 950, 1920, 1080))
cropped.save('cropped_setprice4.jpg')
