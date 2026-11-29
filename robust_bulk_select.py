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
    time.sleep(1)
    type_text('All regions')
    time.sleep(1)
    send_key('esc')
    time.sleep(0.5)
    send_key('tab')
    time.sleep(0.5)

countries = ['Morocco', 'Egypt', 'Saudi Arabia', 'Turkey']

for country in countries:
    print(f'Processing {country}...')
    
    focus_search_box()
    
    print(f'Typing {country}...')
    type_text(country)
    time.sleep(3) # Wait for filter
    
    print('Tabbing to checkbox and checking...')
    send_key('tab')
    time.sleep(0.5)
    send_key('space')
    time.sleep(2)
    
    print('Focusing search box to clear...')
    focus_search_box()
    for i in range(25):
        send_key('backspace')
        time.sleep(0.05)
    time.sleep(2) # Wait for unfilter

print('Opening bulk edit modal...')
send_key('f3')
time.sleep(1)
type_text('Set price')
time.sleep(1)
send_key('esc')
time.sleep(0.5)
send_key('enter')
time.sleep(3)
