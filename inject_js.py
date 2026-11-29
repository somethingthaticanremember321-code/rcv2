import pyautogui
import time
import pyperclip

pyautogui.FAILSAFE = False

print('Pressing Esc 3 times...')
pyautogui.press('esc', presses=3, interval=0.5)
time.sleep(1)

print('Pressing Ctrl+Shift+J to open console...')
pyautogui.hotkey('ctrl', 'shift', 'j')
time.sleep(2)

print('Pasting Javascript...')
js_code = '''
const countryNames = ['Morocco', 'Egypt', 'Saudi Arabia', 'Turkey'];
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

print('Pressing Enter to execute...')
pyautogui.press('enter')
time.sleep(2)
