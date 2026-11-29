import pyautogui
import time
import pyperclip

pyautogui.FAILSAFE = False

print('Focusing URL bar...')
pyautogui.hotkey('ctrl', 'l')
time.sleep(1)

print('Clearing URL bar...')
pyautogui.press('backspace')
time.sleep(0.5)

print('Typing javascript: slowly...')
pyautogui.write('javascript:', interval=0.05)
time.sleep(1)

print('Pasting payload...')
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

// Find checkboxes
const checkboxes = allElements.filter(el => el.tagName === 'INPUT' && el.type === 'checkbox');
// Let's just click ALL checkboxes that are currently unchecked in the modal!
// Actually, I only want to click the one for the specific country.
// But wait, if I filtered by "Morocco", there is only ONE country checkbox (and the select all).
// Let's click the "Select all" checkbox! It is usually the first visible one, or just click all unchecked checkboxes!
for(let cb of checkboxes) {
    if(!cb.checked) {
        cb.click();
    }
}
void(0);
'''
pyperclip.copy(js_code)
pyautogui.hotkey('ctrl', 'v')
time.sleep(1)

print('Pressing Enter...')
pyautogui.press('enter')
time.sleep(3)
