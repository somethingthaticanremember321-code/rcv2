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

print('Escaping Find...')
send_key('esc')
time.sleep(0.5)

print('Tabbing to checkbox and pressing Space...')
send_key('tab') # Should focus the checkbox (or maybe Shift+Tab is needed? I'll try shift+tab just in case? No, usually text is after the checkbox in DOM? Actually, checkbox is before text.)
time.sleep(0.5)
# Actually, the checkbox is BEFORE the country name in the table. 
# So Shift+Tab is more likely to hit the checkbox if the text is focused!
