FL Soundfont Collector
======================

This version groups soundfonts by their immediate original parent folder.

Example
-------
Original file:
C:\Users\Allan\Downloads\SoundfontFolder\Piano.sf2

New location:
Desktop\FL Soundfonts\SoundfontFolder\Piano.sf2

It does NOT recreate the complete path such as:
Desktop\FL Soundfonts\C\Users\Allan\Downloads\SoundfontFolder\Piano.sf2


How to use
----------
1. Extract all files from the ZIP.
2. Double-click "Run Soundfont Collector.bat".
3. Choose:
   - Yes: Move the .sf2 files
   - No: Copy the .sf2 files
   - Cancel: Exit
4. The program creates "FL Soundfonts" on your Desktop.
5. A log file is saved inside that folder.

Notes
-----
- Copying is safer but uses more storage.
- Moving soundfonts can cause programs or projects to lose track of their old locations.
- Folders with the same name are combined into the same destination folder.
- Duplicate filenames are preserved by adding numbers such as:
  Piano.sf2
  Piano (1).sf2
  Piano (2).sf2
- Files found directly in a drive root are placed in folders such as "Drive_C".
- If some folders cannot be scanned, right-click the BAT file and choose
  "Run as administrator."
