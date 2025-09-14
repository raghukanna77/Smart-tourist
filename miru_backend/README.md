# Smart Tourist Safety System - Database Setup Guide

## Quick Setup Options

### Option 1: SQLite (Recommended for Development)
**Easiest setup - no additional software required**

1. Navigate to miru_backend folder:
   ```bash
   cd d:\smart_tourist\miru_backend
   ```

2. Run the database setup:
   ```bash
   python setup_database.py
   ```
   Choose option **2** for SQLite

3. Start the enhanced backend:
   ```bash
   python enhanced_backend.py
   ```

### Option 2: MySQL (Production Ready)
**Requires MySQL installation**

1. **Install MySQL:**
   - Download from: https://dev.mysql.com/downloads/mysql/
   - Install and set root password to: `miru@3435`
   - Or update the password in `enhanced_backend.py` line 27

2. **Setup Database:**
   ```bash
   cd d:\smart_tourist\miru_backend
   python setup_database.py
   ```
   Choose option **1** for MySQL

3. **Start Backend:**
   ```bash
   python enhanced_backend.py
   ```

## Backend Features

### ✅ Digital Tourist ID Generation
- Unique UUID-based tourist IDs
- QR codes with verification URLs
- Secure database storage

### ✅ Database Tables
- **tourists**: Main tourist information
- **verification_logs**: QR code scan tracking
- **emergency_contacts**: Multiple emergency contacts per tourist

### ✅ API Endpoints

| Endpoint | Method | Description |
|----------|--------|-------------|
| `/register` | POST | Register new tourist |
| `/verify/{id}` | GET | Verify tourist ID via QR |
| `/end_trip` | POST | End tourist trip |
| `/all_tourists` | GET | Get all tourists (admin) |
| `/blockchain_transactions` | GET | Get blockchain ledger |
| `/health` | GET | Health check |

### ✅ Sample API Usage

**Register Tourist:**
```json
POST /register
{
  "name": "John Doe",
  "age": 25,
  "dob": "1998-01-15",
  "kyc_type": "passport",
  "kyc_number": "AB123456789",
  "start_date": "2025-09-15",
  "end_date": "2025-09-22",
  "trip_itinerary": "Visiting beaches and temples",
  "emergency_contact": "+1-555-0123"
}
```

**Response:**
```json
{
  "message": "Tourist registered successfully!",
  "tourist_id": "550e8400-e29b-41d4-a716-446655440000",
  "name": "John Doe",
  "qr_code": "data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAA...",
  "status": "active",
  "valid_until": "2025-09-23"
}
```

## Flutter Integration

Your Flutter app can now use the `MiruBackendService` to:
- Register tourists and get digital IDs
- Display QR codes for verification
- End trips
- Verify tourist status

## Testing the Setup

1. **Start the backend server**
2. **Open browser to:** `http://10.94.109.213:5000`
3. **Test registration form**
4. **Scan QR code** to verify tourist ID

## Troubleshooting

### Database Connection Issues
- SQLite: Check if `database/` folder is created
- MySQL: Verify MySQL service is running and credentials are correct

### Port Issues
- Ensure port 5000 is available
- Update IP address in `enhanced_backend.py` if needed

### Flutter Connection Issues
- Update IP address in `MiruBackendService.dart` to match backend
- Ensure Flutter app and backend are on same network

## Next Steps

1. **Run database setup** (choose SQLite for quick start)
2. **Start enhanced backend server**
3. **Update Flutter app IP address** to match your backend
4. **Test tourist registration** from Flutter app
5. **Verify QR code scanning** works

Your digital tourist ID system is now ready! 🎉 
