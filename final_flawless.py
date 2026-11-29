import pyautogui
import time
import urllib.request
import json

pyautogui.FAILSAFE = False

print('Clicking center to focus...')
pyautogui.click(960, 540)
time.sleep(0.5)

print('Pressing Esc 5 times to close any modals...')
for _ in range(5):
    pyautogui.press('esc')
    time.sleep(0.5)

print('Refreshing...')
pyautogui.press('f5')
time.sleep(6)

print('Finding Manage country...')
pyautogui.hotkey('ctrl', 'f')
time.sleep(0.5)
for _ in range(20): pyautogui.press('backspace')
time.sleep(0.2)
pyautogui.typewrite('Manage country')
time.sleep(1)
pyautogui.press('esc')
time.sleep(0.5)
pyautogui.press('enter') # Open modal
time.sleep(3)

print('Tabbing to search box (3 tabs)...')
for _ in range(3):
    pyautogui.press('tab')
    time.sleep(0.5)

countries = ['Morocco', 'Egypt', 'Saudi Arabia', 'Turkey']
for country in countries:
    print(f'Typing {country}...')
    pyautogui.typewrite(country)
    time.sleep(2)
    
    print('Tabbing to checkbox and checking...')
    pyautogui.press('tab')
    time.sleep(0.5)
    pyautogui.press('space')
    time.sleep(1)
    
    print('Shift-Tabbing back to search box and clearing...')
    pyautogui.hotkey('shift', 'tab')
    time.sleep(0.5)
    for _ in range(20): pyautogui.press('backspace')
    time.sleep(1)

print('Clicking Apply via F3...')
pyautogui.hotkey('ctrl', 'f')
time.sleep(0.5)
for _ in range(20): pyautogui.press('backspace')
time.sleep(0.2)
pyautogui.typewrite('Apply')
time.sleep(1)
pyautogui.press('esc')
time.sleep(0.5)
pyautogui.press('enter')
time.sleep(3)

print('Finding Set price button in blue bar...')
pyautogui.hotkey('ctrl', 'f')
time.sleep(0.5)
pyautogui.typewrite('Set price')
time.sleep(1)
pyautogui.press('enter') # Cycle to second match
time.sleep(0.5)
pyautogui.press('esc')
time.sleep(0.5)
pyautogui.press('enter')
time.sleep(3)
