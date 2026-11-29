import urllib.request
import json
import time

def type_text(text):
    req = urllib.request.Request('http://127.0.0.1:8080/type', data=json.dumps({'text': text}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

def send_key(key):
    req = urllib.request.Request('http://127.0.0.1:8080/key', data=json.dumps({'key': key}).encode(), headers={'Content-Type': 'application/json'})
    urllib.request.urlopen(req)

print('Focusing console and running JS...')
send_key('esc')
time.sleep(1)

js_line = "var links = Array.from(document.querySelectorAll('a')).filter(a => a.innerText.includes('View subscription') || (a.getAttribute('aria-label') && a.getAttribute('aria-label').includes('View'))); if (links.length >= 2) { links[1].click(); } else { var subLinks = Array.from(document.querySelectorAll('a')).filter(a => a.href && a.href.includes('/subscriptions/')); if(subLinks.length >= 2) subLinks[1].click(); }"

type_text(js_line)
time.sleep(1)
send_key('enter')
time.sleep(3)
