import pyautogui
import time
import ctypes

try:
    ctypes.windll.shcore.SetProcessDpiAwareness(2)
except Exception as e:
    pass

pyautogui.FAILSAFE = False

countries = ['Egypt', 'Saudi Arabia', 'Turkey']
for country in countries:
    print(f'Clicking search box at 750, 400 for {country}...')
    pyautogui.click(750, 400)
    time.sleep(0.5)
    
    print('Clearing search box...')
    for _ in range(20): pyautogui.press('backspace')
    time.sleep(0.5)
    
    print(f'Typing {country}...')
    pyautogui.typewrite(country)
    time.sleep(2)
    
    print('Tabbing to checkbox (Tab x2) and checking...')
    pyautogui.press('tab')
    time.sleep(0.5)
    pyautogui.press('tab')
    time.sleep(0.5)
    pyautogui.press('space')
    time.sleep(1)

print('Clicking Apply at 1150, 700...')
pyautogui.click(1150, 700)
time.sleep(3)
