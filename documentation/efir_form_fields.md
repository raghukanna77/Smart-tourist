# E-FIR Dynamic Form Fields Documentation

## Overview
The E-FIR (Electronic First Information Report) system provides comprehensive incident reporting with dynamic form fields that change based on the incident type selected.

## Incident Types and Fields

### 1. Missing Person
**Common Fields:**
- Missing Person Name *
- Age
- Gender (Dropdown: Male, Female, Other)
- Clothing Description
- ID Information
- Last Seen Time (Date/Time picker)
- Last Seen Location *
- Possible Companions
- Photo Available? (Toggle switch)

### 2. Theft / Robbery / Lost Property
**Specific Fields:**
- Items Stolen (List) *
- Approximate Value
- Precise Location of Incident *
- Witnesses (Names/Contacts)
- CCTV Available? (Toggle switch)
- CCTV URL/Location (appears if CCTV Available = Yes)

### 3. Assault / Physical Harassment / Sexual Harassment
**Specific Fields:**
- Injury Details
- Assailant Description (Height, clothes, distinguishing marks)
- Medical Assistance Required? (Toggle switch)
- Photo Evidence Available? (Toggle switch)
- Audio Note Available? (Toggle switch)

### 4. Fraud / Scamming
**Specific Fields:**
- Transaction Amount
- Account Details
- Transaction ID
- Merchant/Vendor Details
- Screenshots Available? (Toggle switch)
- Receipts Available? (Toggle switch)

### 5. Medical Emergency
**Specific Fields:**
- Patient Age
- Known Medical Conditions
- Known Allergies
- Current Symptoms *
- Nearest Hospital Called? (Toggle switch)
- Ambulance Required? (Toggle switch)

### 6. Accident / Traffic Violation
**Specific Fields:**
- Vehicle Type
- Vehicle Registration
- Number of Injured
- Police Patrol Notified? (Toggle switch)
- Photos Available? (Toggle switch)
- Video Available? (Toggle switch)

### 7. Suspicious Activity / Public Disturbance
**Specific Fields:**
- Activity Description *
- Persons Involved
- Time Observed (Date/Time picker)

### 8. Other
**Specific Fields:**
- Custom Category *
- Attachments/Additional Info

## Common Fields (All Incident Types)
1. **Reporter Details:**
   - Full Name *
   - Phone Number *
   - Digital Tourist ID

2. **Incident Details:**
   - Location of Incident *
   - Incident Date & Time (Date/Time picker)
   - Brief Description *

## Field Types
- **Text Fields:** Single line and multi-line inputs
- **Dropdowns:** For predefined options (Gender, etc.)
- **Toggle Switches:** For Yes/No questions
- **Date/Time Pickers:** For temporal data
- **Required Fields:** Marked with asterisk (*)

## Form Validation
- All required fields must be filled
- Phone numbers validated for format
- Form submission blocked until validation passes

## Data Storage
- Web: Mock data simulation
- Mobile/Desktop: MongoDB integration
- All submissions generate unique FIR IDs
- Automatic priority assignment based on incident type

## Priority Levels
- **High:** Missing Person, Medical Emergency, Assault/Harassment
- **Medium:** Theft/Robbery, Accident/Traffic, Fraud
- **Low:** Suspicious Activity, Other

## Access Points
1. **Police Dashboard:** "File New E-FIR" button in E-FIRs tab
2. **Tourist Dashboard:** "File E-FIR" quick action button
3. **Direct Navigation:** EFIRFormScreen widget

## Features
- Dynamic field rendering based on selection
- Form state management
- Loading indicators during submission
- Success confirmation dialogs
- Error handling and user feedback
- Responsive design for all screen sizes