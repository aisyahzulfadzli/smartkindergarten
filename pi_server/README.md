Pi server examples

Two example servers are provided:

1) HTTP polling server (server_http.py)
   - Endpoint: GET /get_temp
   - Run: python3 server_http.py
   - Binds to 0.0.0.0:5000 so the Flutter app can reach it via http://<pi-ip>:5000/get_temp

2) WebSocket push server (server_ws.py)
   - Pushes a temperature string once per second on WS connections
   - Run: python3 server_ws.py
   - Listens on ws://0.0.0.0:5001

Notes:
- Replace the placeholder `read_sensor()` in server_http.py and the random value in server_ws.py with your real thermometer-reading code.
- Ensure you install dependencies:

```bash
python3 -m pip install -r requirements.txt
```

- Make sure your Pi is connected to the same network as the phone and that the Pi's firewall allows the port.
- Use `hostname -I` to see the Pi's IP. Update `piIpAddress` in the Flutter app accordingly (e.g. 172.20.10.3:5000 for HTTP or 172.20.10.3:5001 for WS).

3) Kiosk service (QR → buzzer → temperature → app)
   - File: `kiosk_service.py`
   - Behavior: runs a camera loop to scan QR codes, triggers a buzzer when a QR is found, reads a temperature (serial or simulated), and exposes:
         - `GET /get_system_data` -> {"student_id": "...", "temperature": "..."}
         - `GET /get_temp`        -> {"temperature": "..."}
         - `POST /reset`          -> resets the kiosk state
   - Run: `python3 kiosk_service.py` (binds to 0.0.0.0:5000)

Installation notes for kiosk service:
   - Install dependencies:
      ```bash
      python3 -m pip install -r requirements.txt
      python3 -m pip install pyzbar opencv-python-headless pyserial
      ```
   - Enable camera (if using CSI camera): run `sudo raspi-config` → Interface Options → Camera → enable, then reboot.
   - Configure pins/serial in `kiosk_service.py` and test with a USB webcam first: adjust `CAMERA_INDEX` if needed.

Security and testing:
   - For first testing, the script uses a simulated temperature fallback. Replace `read_temperature_from_serial()` parsing code with your K3 device protocol if available.
   - Run the script on the Pi, then verify from another device:
      - `curl http://<pi-ip>:5000/get_system_data`
      - Or open `http://<pi-ip>:5000/get_temp` in browser.
