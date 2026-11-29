import urllib.request
import json
import time

def send_key(key):
    req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': key}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

def type_text(text):
    req = urllib.request.Request('http://127.0.0.1:8080/type', data=json.dumps({'text': text}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

print('Opening Find...')
send_key('f3')
time.sleep(1)

print('Typing Morocco...')
type_text('Morocco')
time.sleep(1)

print('Pressing Esc...')
send_key('esc')
time.sleep(0.5)

print('Pressing Shift+Tab to focus checkbox...')
req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': 'tab'}).encode(), headers={'Content-Type': 'application/json'})
# Since I can't use hotkey due to old server, wait!
# If I can't use hotkey, how do I Shift+Tab?
# PyAutoGUI write doesn't do Shift+Tab.
# BUT wait! My search_box_tab.py used Shift+Tab!
# How did it do it?
