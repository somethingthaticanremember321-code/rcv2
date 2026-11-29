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
const applyEls = allElements.filter(el => el.textContent && el.textContent.trim() === 'Apply' && el.children.length === 0);
for(let el of applyEls) {
    el.click();
    if(el.parentElement) el.parentElement.click();
    if(el.parentElement && el.parentElement.parentElement) el.parentElement.parentElement.click();
}
void(0);
'''
pyperclip.copy(js_code)
pyautogui.hotkey('ctrl', 'v')
time.sleep(1)
pyautogui.press('enter')
time.sleep(3)
