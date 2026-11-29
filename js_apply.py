import pyautogui
import time
import pyperclip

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
        if (node.shadowRoot) {
            traverse(node.shadowRoot, allElements);
        }
    }
    for (let i = 0; i < node.childNodes.length; i++) {
        traverse(node.childNodes[i], allElements);
    }
}
const allElements = [];
traverse(document, allElements);
const applyBtn = allElements.find(el => (el.tagName === 'BUTTON' || el.tagName === 'MATERIAL-BUTTON' || el.getAttribute('role') === 'button') && el.textContent && el.textContent.trim() === 'Apply');
if (applyBtn) applyBtn.click();
void(0);
'''
pyperclip.copy(js_code)
pyautogui.hotkey('ctrl', 'v')
time.sleep(1)
pyautogui.press('enter')
time.sleep(3)
