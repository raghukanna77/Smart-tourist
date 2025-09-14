# Smart Tourist App Deployment Guide

## 🚀 Free Deployment Options

### 1. Backend Deployment (Flask Chatbot)

#### Option A: Railway (Recommended)
1. Go to [railway.app](https://railway.app)
2. Sign up with GitHub
3. Create new project from GitHub repo
4. Select the `chatbot` folder
5. Railway will auto-detect Flask app
6. Environment variables are automatically set

#### Option B: Render
1. Go to [render.com](https://render.com)
2. Create new Web Service
3. Connect your GitHub repo
4. Root directory: `chatbot`
5. Build command: `pip install -r requirements.txt`
6. Start command: `python app.py`

### 2. Frontend Deployment (Flutter Web)

#### Option A: Firebase Hosting (Recommended)
```bash
# Install Firebase CLI
npm install -g firebase-tools

# Build Flutter web
flutter build web

# Initialize Firebase (if not done)
firebase login
firebase init hosting

# Deploy
firebase deploy
```

#### Option B: Netlify
1. Go to [netlify.com](https://netlify.com)
2. Drag and drop the `build/web` folder
3. Or connect GitHub for automatic deployments

### 3. Update Backend URL

After deploying the Flask backend, update the frontend:

```bash
# Build with deployed backend URL
flutter build web --dart-define=BACKEND_URL=https://your-backend-url.railway.app
```

## 📋 Deployment Checklist

- [ ] Flask backend deployed (Railway/Render)
- [ ] Frontend built with correct backend URL
- [ ] Flutter web app deployed (Firebase/Netlify)
- [ ] CORS configured for production domain
- [ ] SSL certificates enabled (automatic on most platforms)

## 🌐 Expected Costs

- **Firebase Hosting**: FREE (up to 10GB storage + 10GB/month bandwidth)
- **Railway**: FREE ($5/month credit, sufficient for small apps)
- **Render**: FREE (sleeps after 15 min inactivity)
- **Netlify**: FREE (100GB bandwidth/month)

## 🔗 Live URLs Structure

- Frontend: `https://your-app.web.app` (Firebase)
- Backend API: `https://your-backend.railway.app` (Railway)
- Chatbot: `https://your-backend.railway.app` (same as backend)

## 🛠️ Production Optimizations

1. **Flutter Web Optimizations**:
   ```bash
   flutter build web --release --web-renderer html
   ```

2. **Flask Optimizations**:
   - Set `debug=False` in production
   - Use production WSGI server (Gunicorn)
   - Enable CORS for your frontend domain only

3. **Performance**:
   - Enable CDN (automatic on Firebase/Netlify)
   - Compress assets
   - Use environment variables for configuration