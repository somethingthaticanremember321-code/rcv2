import pyautogui
import time

pyautogui.FAILSAFE = False

print('Clicking middle of screen to dismiss tooltip...')
pyautogui.click(960, 540)
time.sleep(1)

print('Clicking search box (1460, 880) physical...')
pyautogui.click(1460, 880)
time.sleep(1)

print('Typing Morocco...')
pyautogui.typewrite('Morocco')
time.sleep(3)

print('Tabbing to checkbox...')
pyautogui.press('tab')
time.sleep(1)

print('Pressing space...')
pyautogui.press('space')
time.sleep(2)
