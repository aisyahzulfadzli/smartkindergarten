 import cv2
 import time
 from flask import Flask,jsonify
 import threading

 app=Flask(__name__)

 latest_temperature="0.0"
 scanned_student_id="Waiting for Scan..."
 scan_timestamp=""

 def qr_scanner_thread():
    global latest_temperature, scanned_student_id, scan_timestamp
    print("Camera QR Scanner background loop started...")
    cap = cv2.VideoCapture(0)
    detector = cv2.QRCodeDetector()

    try:
         while True:
            ret,frame=cap.read()
            if not ret:
                time.sleep(0.1)
                continue    
            data, bbox, _ = detector.detectAndDecode(frame)

            if data:
                scanned_student_id=data
                latest_temperature="36.5"  # Simulate a temperature reading
                scan_timestamp=time.strftime("%Y-%m-%d %H:%M:%S")
                print(f"\n[QR DETECTED]: {scanned_student_id}, | Time: {scan_timestamp},")
                time.sleep(3)
                
                time.sleep(0.05)
            except Exception as e:
                print(f"Camera Loop Error:{e}")
            finally:
                cap.release()

def temperature_reader_thread():
    global latest_temperature
    print("Temperature reading hardware loop started...")
    while True:
        try:# Simulate reading temperature from a sensor
       
        pass 

        except Exception as e:
            print(f"Temperature Reader Loop Error:{e}")
        time.sleep(1)

@app.route('/get_system_data',methods=['GET'])
def get_system_data():
    global latest_temperature, scanned_student_id, scan_timestamp
    return jsonify({
        'temperature': latest_temperature,
        'student_id': scanned_student_id,
        'timestamp': scan_timestamp
    })

if __name__ == '__main__':
    threading.Thread(target=qr_scanner_thread, daemon=True).start()
    threading.Thread(target=temperature_reader_thread, daemon=True).start()
    print("Launching Combined System Server...")
    app.run(host='0.0.0.0',port=5000,debug=False)
    