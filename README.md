# Driver Drowsiness Detection App - Setup Guide

This document explains how to set up and run the backend and frontend for the Driver Drowsiness Detection application.

## Prerequisites

- Python 3.8+ with pip
- Flutter SDK
- OpenAI API key OR Groq API key (for AI analysis)
- Android Emulator or physical device

---

## Part 1: Backend Setup

### 1.1 Install Python Dependencies

```
bash
cd Awake-Driverdrowsiness/backend2
pip install -r requirements.txt
```

### 1.2 Configure API Keys

Create a `.env` file in the `backend2/` directory:

```
bash
# Option 1: OpenAI API (recommended for vision)
OPENAI_API_KEY=your_openai_api_key_here

# Option 2: Groq API (faster, free tier available)
# GROQ_API_KEY=your_groq_api_key_here
```

To get an API key:
- **OpenAI**: https://platform.openai.com/api-keys
- **Groq**: https://console.groq.com/

### 1.3 Run the Backend

```
bash
cd Awake-Driverdrowsiness/backend2/backend
daphne -b 0.0.0.0 -p 8000 backend.asgi:application
```

The server will start on `http://0.0.0.0:8000`

**Important**: Keep this terminal open while using the app.

---

## Part 2: Flutter Frontend Setup

### 2.1 Get Your Computer's IP Address

**macOS:**
```
bash
ipconfig getifaddr en0
```

**Linux:**
```
bash
hostname -I
```

**Windows:**
```
bash
ipconfig
```

Look for IPv4 address (e.g., `192.168.1.100`)

### 2.2 Run the Flutter App

```
bash
cd Awake-Driverdrowsiness
flutter run
```

Or to run on a specific device:
```
bash
flutter devices  # List available devices
flutter run -d <device_id>
```

---

## Part 3: Connecting Emulator to Backend

### For Android Emulator:

The emulator has its own virtual network. To connect to your computer's backend:

1. **Use `10.0.2.2` instead of localhost**
   - In the app's server dialog, enter: `10.0.2.2`

2. **Port forwarding (alternative):**
   
```
bash
   adb reverse tcp:8000 tcp:8000
   
```
   Then use `localhost` in the app

### For iOS Simulator:

Use your computer's local IP address:
- Enter `192.168.x.x` (your computer's IP) in the server dialog

### For Physical Device:

1. Make sure your phone and computer are on the **same WiFi network**
2. Find your computer's local IP address (e.g., `192.168.1.100`)
3. Enter that IP in the app's server dialog
4. If connection fails, check firewall settings

---

## Part 4: Using the App

### 4.1 Initial Setup

1. Launch the app on your device/emulator
2. Tap the **link icon** (top-left) to open server configuration
3. Enter your server IP:
   - Android Emulator: `10.0.2.2`
   - iOS Simulator: `192.168.1.x` (your Mac's IP)
   - Physical Device: `192.168.1.x` (your computer's IP)
4. Tap **Connect**

### 4.2 Starting Analysis

1. Ensure connection shows "Connected" (green status)
2. Tap the **play button** to start real-time analysis
3. The app will send video frames to the backend
4. AI will analyze for drowsiness and return results
5. Alerts will sound if drowsiness is detected

### 4.3 Camera Switching

- Tap the **camera switch icon** to toggle between front/back camera
- Only available if device has multiple cameras

---

## Troubleshooting

### Connection Issues

1. **"Connection refused"**
   - Backend not running → Start the backend with daphne
   - Wrong IP → Use correct local IP address

2. **"Connection timeout"**
   - Firewall blocking → Allow Python through firewall
   - Different networks → Ensure phone and computer on same WiFi

3. **"Analysis service not initialized"**
   - Missing API key → Add OPENAI_API_KEY or GROQ_API_KEY to .env
   - Invalid API key → Check your API key is correct

### Frame Sending Issues

1. **Frames not being sent**
   - Check `_isConnected` is true before starting analysis
   - Ensure server IP is reachable

2. **No analysis results**
   - Check backend terminal for incoming frames
   - Verify API key is set and valid

### Performance Issues

1. **Slow analysis**
   - Reduce frame rate in app settings
   - Use Groq API (faster than OpenAI)
   - Skip more frames (increase analysis interval)

---

## API Endpoints

- **WebSocket**: `ws://<server_ip>:8000/ws/video-analysis/`
- **HTTP Health**: `http://<server_ip>:8000/api/health/`
- **WebSocket Info**: `http://<server_ip>:8000/api/ws-info/`

---

## Project Structure

```
Awake-Driverdrowsiness/
├── lib/
│   ├── main.dart              # Flutter app entry point
│   ├── video_analysis_service.dart  # WebSocket client
│   └── alert_service.dart     # Alert system
├── backend2/
│   ├── backend/
│   │   ├── backend/
│   │   │   ├── settings.py   # Django settings
│   │   │   ├── asgi.py       # ASGI config
│   │   │   └── urls.py       # URL routing
│   │   └── machineapi/
│   │       ├── consumers.py  # WebSocket consumer
│   │       ├── openai_service.py  # OpenAI integration
│   │       └── groq_service.py    # Groq integration
│   └── requirements.txt
└── README.md
```

---

## Security Notes

- Don't commit `.env` files with API keys
- Use HTTPS (`wss://`) in production
- Add proper authentication for production deployment
- Restrict ALLOWED_HOSTS in production

---

## Support

For issues, check:
1. Backend terminal for error messages
2. Flutter console for debug output
3. Network connectivity between device and computer
