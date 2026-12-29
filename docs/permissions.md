# Permissions

DictaTide needs two macOS permissions. It asks for both at the first start. The DictaTide window lists
each missing permission with an **Allow…** button that opens System Settings.
Click **?** in the DictaTide window to see the steps and the current permissions.
Select **Hotkey and paste** or **Microphone**. Each **Allow…** button opens the matching instructions.
The help window stays visible while you use System Settings. Drag the header to move the window.
Click **×** to close the help window.

| Permission | Why the app needs it |
|---|---|
| **Microphone** | to record your speech while you hold the hotkey |
| **System & App Protection Override** (macOS 27.3 and later) or **Accessibility** (earlier versions) | to see the hotkey in every app and to send ⌘V |

## Give the permissions

Install the app first: see [Build DictaTide](building.md).

### Microphone

1. Click **Allow** in the macOS dialog.
2. If you closed the dialog, open System Settings → Privacy & Security → Microphone and turn on DictaTide.

### macOS 27.3 and later: System & App Protection Override

1. Click **Allow…** in the DictaTide window.
2. Click **+** below the list.
3. Select **DictaTide** under **Recently Requested**. If DictaTide is missing, use **Choose App…**
   to open `/Applications/DictaTide.app`.
4. Check that the dialog names DictaTide. Choose **Override System Protections** only if you trust this copy.
5. Review each permission in the next dialog. Scroll down to see the full list.
6. If you agree, click **OK** next to each permission, one at a time.
7. After you confirm every item, click **Allow System & App Protection Override**.

Access to single apps is not enough, because the hotkey must work in every app.

### Earlier versions: Accessibility

1. Click **Allow…** in the DictaTide window.
2. Turn on DictaTide in the list. If the list does not show it, add `/Applications/DictaTide.app` with **+**.

The app checks the permissions every two seconds. When both are granted, the window shows
"Hold Right ⌘ and speak".

## What the app does with this access

This is broad access, so here is what the code does with it:

- **Keyboard**: the app receives key events from every app. It compares them with the hotkey and does not
  store or log them. See [`HotkeyMonitor.swift`](../Sources/DictaTide/HotkeyMonitor.swift).
- **Microphone**: the app records only while you hold the hotkey and for 0.2 seconds after. The audio stays
  in memory and is not written to disk.
- **Clipboard**: for each finished part of the text, the app puts the part on the clipboard and sends ⌘V. It
  restores the earlier content 0.7 seconds after the last part. See [`Paster.swift`](../Sources/DictaTide/Paster.swift).
- **Network**: the app has no network code. Only the build downloads files.

## Problems

**The window shows "Needs permission" after you gave access.** Remove DictaTide from the list in System
Settings, add `/Applications/DictaTide.app` again and restart the app. On macOS 27.3 and later, check that
you chose *Override System Protections* and not access to single apps.

**The window shows "This output device has no mute control".** Dictation works, but the app cannot mute this
output device. Sound from the speakers can reach the microphone.
