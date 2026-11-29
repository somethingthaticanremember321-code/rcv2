import pyautogui
import time
import pyperclip

pyautogui.FAILSAFE = False

print('Clicking Console tab in drawer (1280, 760)...')
pyautogui.click(1280, 760)
time.sleep(1)

print('Clicking Console input area (1280, 800)...')
pyautogui.click(1280, 800)
time.sleep(1)

print('Pasting payload...')
js_code = '''const countryNames = ['Morocco', 'Egypt', 'Saudi Arabia', 'Turkey'];
const rows = Array.from(document.querySelectorAll('div[role="row"]'));
for (const row of rows) {
    const textContent = row.textContent;
    if (countryNames.some(c => textContent.includes(c))) {
        const checkbox = row.querySelector('input[type="checkbox"]');
        if (checkbox && !checkbox.checked) {
            checkbox.click();
        }
    }
}
'''
pyperclip.copy(js_code)
pyautogui.hotkey('ctrl', 'v')
time.sleep(1)

print('Pressing Enter...')
pyautogui.press('enter')
time.sleep(2)
