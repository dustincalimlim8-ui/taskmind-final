# TaskMind

![TaskMind Logo](web/icons/Icon-192.png)

**Your Connected Academic Workspace**

TaskMind is a web-based academic task management and student tracking system designed to improve collaboration between students and instructors. It provides a centralized platform for managing classrooms, assignments, submissions, grades, schedules, and academic responsibilities.

## Live Application

https://ucutaskmind.web.app

## Project Objectives

- Simplify academic task and assignment management.
- Improve communication between students and instructors.
- Provide accessible tracking of academic performance.
- Organize deadlines and academic schedules.
- Support secure and convenient assignment submissions.

## User Roles

### Student

- Create and manage a personal account.
- Join classrooms using class codes.
- View assigned academic activities.
- Submit assignments using links or supported files.
- Connect Google Drive for web-based file submissions.
- View grades and academic progress.
- Manage personal tasks and deadlines.
- Access calendar and notifications.
- Customize profile and application settings.

### Instructor

- Create and manage classrooms.
- Manage classroom members.
- Create and distribute assignments.
- Monitor student submissions.
- Review submitted academic requirements.
- Record and manage student grades.
- Communicate with classroom members.
- Monitor classroom activities.

## Core Features

- Role-based authentication
- Classroom management
- Assignment and submission management
- Student performance tracking
- Grade management
- Google Drive integration for web
- Calendar and deadline tracking
- Personal to-do list
- Academic notifications
- Messaging
- Profile management
- Light and dark mode
- Customized password recovery
- Privacy Policy and Terms of Service
- Responsive web interface

## Technology Stack

| Component | Technology |
|-----------|------------|
| Frontend | Flutter |
| Programming Language | Dart |
| Database | Cloud Firestore |
| Authentication | Firebase Authentication |
| Web Hosting | Firebase Hosting |
| File Integration | Google Drive API |
| Backend Runtime | Node.js |
| Backend Framework | Express.js |
| Email Integration | Gmail API |
| Backend Hosting | Render |
| Version Control | Git and GitHub |
| Development Environment | Visual Studio Code |

## System Architecture

TaskMind uses a cloud-based client-server architecture.

The Flutter application communicates with Firebase Authentication
and Cloud Firestore for account management, academic records,
classroom activities, and application data.

Google Drive API provides web-based file integration.

A separate Node.js and Express backend hosted on Render handles
customized password recovery using Firebase-generated reset links
and Gmail API email delivery.

## System Architecture Diagram

```mermaid
flowchart TD
    A[Student] --> C[TaskMind Flutter Application]
    B[Instructor] --> C
    C --> D[Firebase Authentication]
    C --> E[Cloud Firestore]
    C --> F[Google Drive API]
    C --> G[Render Backend]
    G --> D
    G --> H[Gmail API]
    I[Firebase Hosting] --> C
```

## Security Implementation

- Firebase Authentication for account management.
- Firestore Security Rules for authorized data access.
- User role validation.
- Assignment submission validation.
- Restricted backend service account permissions.
- Firebase-generated password reset links.
- Basic password reset request rate limiting.
- Generic password recovery responses for account privacy.
- Private backend credentials stored outside the frontend.
- HTTPS communication through cloud hosting services.

## Project Structure

```text
TaskMind/
|-- android/          Android application configuration
|-- ios/              iOS application configuration
|-- lib/              Main Flutter application source code
|-- web/              Web assets and integration scripts
|-- firestore.rules   Database access rules
|-- firebase.json     Firebase hosting configuration
|-- pubspec.yaml      Project dependencies
|-- README.md         Project documentation
```

## Installation and Local Development

### Prerequisites

- Flutter SDK
- Dart SDK
- Git
- Visual Studio Code or Android Studio
- Firebase CLI for deployment

### Install Dependencies

```bash
flutter pub get
```

### Run the Web Application

```bash
flutter run -d chrome --web-hostname=localhost --web-port=5000
```

### Analyze Source Code

```bash
flutter analyze
```

### Build the Web Application

```bash
flutter build web --release
```

### Deploy to Firebase Hosting

Authorized project access is required.

```bash
firebase deploy --only hosting:production --project taskmind-64ac1
```

## Testing

The project has undergone the following testing activities:

- Flutter static code analysis
- Student and instructor functional testing
- Classroom and assignment workflow testing
- Assignment submission testing
- Google Drive integration testing
- Firestore Security Rules testing
- Password recovery testing
- Basic backend rate limiting testing
- Regression testing
- Public website end-to-end testing

The latest local Flutter analysis reported no detected issues.

## Current Limitations

- Internet connectivity is required for cloud-based features.
- Free backend hosting may experience cold-start delays.
- Google Drive integration is currently implemented for web.
- Android deployment and device testing are in progress.
- Backend rate limiting uses temporary in-memory counters.
- Advanced abuse protection and proxy validation require
  further improvement.
- Google OAuth verification has not been completed.

## Privacy and Terms

- Privacy Policy: https://ucutaskmind.web.app/privacy.html
- Terms of Service: https://ucutaskmind.web.app/terms.html

## Project Status

Active development and capstone preparation.

The web application is deployed and operational.
Android application preparation is ongoing.

## Contact

For system-related concerns:

taskminducu@gmail.com

---

TaskMind | Learn. Organize. Achieve.
