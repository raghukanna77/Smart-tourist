# MongoDB Query Commands to See Location Data

## 1. Connect to your MongoDB
mongo mongodb://localhost:27017/smart_tourist_db

## 2. View all location data
db.devicelocations.find().pretty()

## 3. View specific tourist location (ST12345)
db.devicelocations.find({"digitalId": "ST12345"}).pretty()

## 4. View latest location updates (sorted by timestamp)
db.devicelocations.find().sort({"timestamp": -1}).limit(5).pretty()

## 5. Count total location records
db.devicelocations.count()

## 6. View all users in the database
db.users.find().pretty()

## 7. View active SOS alerts
db.sosalerts.find({"status": "ACTIVE"}).pretty()

## Example location document structure:
{
  "_id": ObjectId("..."),
  "digitalId": "ST12345",
  "deviceId": "DEV001", 
  "location": {
    "type": "Point",
    "coordinates": [80.2707, 13.0827]  // [longitude, latitude]
  },
  "address": "Marina Beach, Chennai, Tamil Nadu, India",
  "accuracy": 5.0,
  "timestamp": ISODate("2024-09-12T10:30:00Z"),
  "isEmergency": false
}