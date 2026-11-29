from PIL import Image

img = Image.open(r'C:\Users\zyad1\.gemini\antigravity\brain\772bda82-e3f8-4596-a48d-76076251e482\after_final2.jpg')
cropped = img.crop((1700, 1050, 1920, 1150))
cropped.save('cropped_setprice2.jpg')
