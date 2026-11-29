import urllib.request
import json
import time

def send_key(key):
    req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': key}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

def send_type(text):
    req = urllib.request.Request('http://127.0.0.1:8080/type', data=json.dumps({'text': text}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

def send_hotkey(keys):
    # This might fail with 404, so we do it with key down / up if possible?
    # No, Alt+Left is easy if we have a way. The server might not have hotkey.
    # Let's just click the back button! It's at X=20, Y=60
    pass

def click(x, y):
    req = urllib.request.Request('http://127.0.0.1:8080/click', data=json.dumps({'x': x, 'y': y}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

print('Clicking Back button...')
click(20, 60)
time.sleep(3)

print('Pressing F6...')
send_key('f6')
time.sleep(1)

js_code = "javascript:(function(){function traverse(node, allElements) { if (node.nodeType === Node.ELEMENT_NODE) { allElements.push(node); if (node.shadowRoot) traverse(node.shadowRoot, allElements); } for (let i = 0; i < node.childNodes.length; i++) traverse(node.childNodes[i], allElements); } const allElements = []; traverse(document, allElements); let btns = allElements.filter(el => el.textContent && el.textContent.trim() === 'Set prices'); for (let btn of btns) { let rect = btn.getBoundingClientRect(); if (rect.width > 0 && rect.height > 0) { btn.click(); break; } } })();void(0);"

print('Typing JS to click Set prices...')
send_type(js_code)
time.sleep(3)

print('Pressing enter...')
send_key('enter')
time.sleep(5)
