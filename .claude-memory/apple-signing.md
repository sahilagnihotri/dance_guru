---
name: apple-signing
description: "Apple Developer team and bundle id convention for Dance Guru (read from Xcode, not asked)"
metadata:
  node_type: memory
  type: reference
  originSessionId: 2be8c606-9d9b-4a28-8755-71ea01fdd644
  modified: 2026-11-30T03:20:09.796Z
---

Xcode is signed in with two teams (`defaults read com.apple.dt.Xcode IDEProvisioningTeamByIdentifier`):
Agnihotri AS 5W67TF3579 (paid, Company) and a free Personal Team R9Y65KMZ3M. Use 5W67TF3579: CloudKit needs the
paid team, and SleepScope uses it too.

Bundle prefix convention from SleepScope is `se.agnihotri` (container `iCloud.se.agnihotri.<app>`), so Dance Guru
uses `se.agnihotri.danceguru` and `iCloud.se.agnihotri.danceguru`, replacing the plan's com.sahilagnihotri guess.

**How to apply:** look these up locally before asking Sahil; Sahil said "you should have info already, we are logged
in with developer account in xcode" (2026-11-30).
