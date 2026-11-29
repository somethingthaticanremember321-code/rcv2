import pyautogui
import time
import pyperclip
import ctypes

try: ctypes.windll.shcore.SetProcessDpiAwareness(2)
except: pass
pyautogui.FAILSAFE = False

print('Focusing URL bar...')
pyautogui.hotkey('ctrl', 'l')
time.sleep(1)
pyautogui.press('backspace')
time.sleep(0.5)
pyautogui.write('javascript:', interval=0.05)
time.sleep(1)

js_code = '''
function traverse(node, allElements) {
    if (node.nodeType === Node.ELEMENT_NODE) {
        allElements.push(node);
        if (node.shadowRoot) traverse(node.shadowRoot, allElements);
    }
    for (let i = 0; i < node.childNodes.length; i++) traverse(node.childNodes[i], allElements);
}
const allElements = [];
traverse(document, allElements);
const inputs = allElements.filter(el => el.tagName === 'INPUT');
let targetInput = null;
for(let el of inputs) {
    if(el.placeholder && el.placeholder.includes('Search country')) {
        targetInput = el;
        break;
    }
    if(el.getAttribute('aria-label') && el.getAttribute('aria-label').includes('Search country')) {
        targetInput = el;
        break;
    }
}
if(targetInput) {
    targetInput.focus();
    targetInput.scrollIntoView({behavior: "smooth", block: "center", inline: "nearest"});
} else {
    // If not found, just scroll down 1000px so we can see it
    window.scrollBy(0, 1000);
}
void(0);
'''
pyperclip.copy(js_code)
pyautogui.hotkey('ctrl', 'v')
time.sleep(1)
pyautogui.press('enter')
time.sleep(3)
