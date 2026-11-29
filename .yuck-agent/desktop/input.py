import pyautogui

class InputService:
    def __init__(self):
        pyautogui.FAILSAFE = False

    def click(self, x, y, button='left', clicks=1):
        pyautogui.click(x=x, y=y, button=button, clicks=clicks)

    def type_text(self, text):
        pyautogui.write(text, interval=0.01)

    def press_key(self, key):
        pyautogui.press(key)
        
    def hotkey(self, keys):
        pyautogui.hotkey(*keys)

    def scroll(self, clicks):
        pyautogui.scroll(clicks)
        
    def drag(self, start_x, start_y, end_x, end_y):
        pyautogui.moveTo(start_x, start_y)
        pyautogui.dragTo(end_x, end_y, button='left', duration=0.5)
