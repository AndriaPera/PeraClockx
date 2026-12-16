PERACLOCK SOURCE REPLACEMENT

Replace these four files in your GitHub repository, keeping the same paths:
- SchoolClock/Models.swift
- SchoolClock/SchoolClockApp.swift
- SchoolClock/ContentView.swift
- SchoolClock/ScheduleEditor.swift

Also replace SchoolClock.xcodeproj/project.pbxproj with the included version to change the installed app's display name to PeraClock.

The Xcode scheme and build product remain named SchoolClock, so the existing GitHub Actions workflow should continue to package SchoolClock.app.

This version includes the confirmed weekly subjects and lesson slots, the Home/Lessons/Settings tabs, current-lesson highlighting, local timetable storage, theme presets, and accent colors. It does not yet include push/local notifications, Live Activities, a Lock Screen widget extension, or the language selector.
