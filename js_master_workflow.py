import pyautogui
import time
import pyperclip
import urllib.request
import json

def send_key(key):
    req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': key}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

def run_js(js_code):
    print('Focusing URL bar...')
    pyautogui.hotkey('ctrl', 'l')
    time.sleep(1)
    pyautogui.press('backspace')
    time.sleep(0.5)
    pyautogui.write('javascript:', interval=0.05)
    time.sleep(0.5)
    pyperclip.copy(js_code)
    pyautogui.hotkey('ctrl', 'v')
    time.sleep(1)
    pyautogui.press('enter')
    time.sleep(2)

print('Pressing F5 to refresh and ensure clean state...')
send_key('f5')
time.sleep(6)

pyautogui.FAILSAFE = False

print('Step 1: Open Manage country modal')
js1 = '''
const links = Array.from(document.querySelectorAll('a, span, div[role="button"], button'));
const manageLink = links.find(l => l.textContent && l.textContent.trim().includes('Manage country / region availability'));
if (manageLink) manageLink.click();
void(0);
'''
run_js(js1)

print('Step 2: Check 4 countries and click Apply')
js2 = '''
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
setTimeout(() => {
    const buttons = Array.from(document.querySelectorAll('button, material-button, div[role="button"]'));
    const applyBtn = buttons.find(b => b.textContent && b.textContent.trim() === 'Apply');
    if (applyBtn) applyBtn.click();
}, 500);
void(0);
'''
run_js(js2)

print('Step 3: Click Set price in blue bar')
js3 = '''
const buttons = Array.from(document.querySelectorAll('button, material-button, div[role="button"], span'));
const setPriceBtn = buttons.find(b => b.textContent && b.textContent.trim() === 'Set price');
if (setPriceBtn) setPriceBtn.click();
void(0);
'''
run_js(js3)

print('Done!')
