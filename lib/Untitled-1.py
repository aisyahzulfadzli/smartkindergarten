 from gpiozero import Button,Buzzer
 from http.server import BaseHTTPRequestHandler,HTTPServer
 import subprocess
 import time
 import threading
 import sys
 import os

 buzzer = Buzzer(26)
 sw1 = Button (20)
 sw2= Button (21)
 sw1Press=False

 def sw1Pressed():
        global sw1Press
        sw1Press=not sw1Press

    sw1.when_pressed=sw1Pressed
    print("1. Hardware configuration loaded successfully.")
    Request = None

    classe RequestHandler(BaseHTTPRequestHandler):
        def do_GET(self):
            global sw1Press
            if '/get_temp' in self.path:
                self.send_response(200)
                self.send_header('Content-type', 'text/plain')
                self.end_headers('Access-Control-Allow-Origin', '*')
                self.end_headers()
                temperature_to_send = "0.0"
               
                if os.path.exists('/home/pi/Desktop/temp.txt'):
                    with open('/home/pi/Desktop/temp.txt','r') as f:
                        temperature_to_send = f.read().strip()

                self.wfile.write(bytes(temperature_to_send, 'utf-8'))
                return

        messagetosend=bytes('WELCOME TO STUDENT ATTENDANCE SYSTEM CONTROL BY AISYAH ZULFADZLI'.'UTF-8')
        self.send_response(200)
        self.send_header('Content-type', 'text/plain')
        self.send_header('Content-Length', len(messagetosend))
        self.send_header()
        self.wfile.wtite(messagetosend)

        Request=self.requestline
        Request=Request[5:int(len(Request)-9)]
        print("Received Command from Flutter App:",Request)

        if Request=='ONAUTO':
            def alwats_run():
                subprocess.run("python3 satu.py;", shell=True)
                time.sleep(5)
                subprocess.run("python2 dua.py;", shell=True)
                time.sleep(5)

            def alywas_thread():
                while True:
                    always_run()
                    if sw1Press:
                        buzzer.beep(0.1,0.1,1)
                        time.sleep(2)
                        break
            t = threading.Thread(target=always_thread)
            t.start()

        if Request == 'ONFM':
            subprocess.Popen("python3 satu.py;", shell=True)
        elif Request == 'ONQR':
            subprocess.Popen("python3 /home/pi/Desktop/COMBINE_FILE/facemask_detection/qrcode_series2.py",shell=True)
        elif  Request == 'DUMMY': 
            print == ("DUMMY CHECK") 
       elif Request == 'OFFSYS':
            sys.exit()
        return
print("2. Attempting to launch the network server on Port 5000...")
server_address_httpd = ('0.0.0.0', 5000)
httpd=HTTPServer(server_address_httpd, RequestHandler_httpd)
print('3. Success!Starting Server...System is LIVE and ready for Flutter App!')
httpd.serve_forever()