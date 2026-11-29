import urllib.request
import json
import time

def send_key(key):
    req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': key}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

def type_text(text):
    req = urllib.request.Request('http://127.0.0.1:8080/type', data=json.dumps({'text': text}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

def focus_search_box():
    send_key('f3')
    time.sleep(0.5)
    for _ in range(20):
        send_key('backspace')
    time.sleep(0.1)
    type_text('Manage country')
    time.sleep(0.5)
    send_key('esc')
    time.sleep(0.2)
    send_key('tab')
    time.sleep(0.1)
    send_key('tab')
    time.sleep(0.1)
    send_key('tab')
    time.sleep(0.5)

print('Pressing F5 to refresh and start clean...')
send_key('f5')
time.sleep(5)

countries = ['Morocco', 'Egypt', 'Saudi Arabia', 'Turkey']

for country in countries:
    print(f'Processing {country}...')
    
    print('Focusing search box...')
    focus_search_box()
    
    print('Clearing search box just in case...')
    for i in range(20):
        send_key('backspace')
    time.sleep(0.5)
    
    print(f'Typing {country}...')
    type_text(country)
    time.sleep(2)
    
    print('Tabbing to checkbox and checking...')
    send_key('tab')
    time.sleep(0.5)
    send_key('space')
    time.sleep(1.5)
    
print('Opening bulk edit modal...')
send_key('f3')
time.sleep(0.5)
for _ in range(20):
    send_key('backspace')
time.sleep(0.1)
type_text('Set prices')
time.sleep(0.5)
send_key('enter') # Go to second match (the button in blue bar)
time.sleep(0.5)
send_key('esc')
time.sleep(0.2)
send_key('enter')
time.sleep(3)
