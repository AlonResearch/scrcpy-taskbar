# scrcpy taskbar

**See your Android phone's screen or hear its audio on your Windows PC, with one click and no cable.**

You get two buttons for your taskbar:

| Button | What it does | Click it again |
| --- | --- | --- |
| **Scrcpy** | Shows and controls your phone | Brings the window to the front |
| **Audcpy** | Plays your phone's audio on your PC | Stops the audio |

If your phone isn't connected, the button connects it first. You don't need to type commands, and no console window stays open. If something goes wrong, a message tells you what to check.

This is an unofficial add-on for the free app [scrcpy](https://github.com/Genymobile/scrcpy), which does the screen and audio streaming. It isn't affiliated with scrcpy or Genymobile.

## What you need

- A PC with Windows 10 or 11
- A phone with Android 11 or newer
- Both on the same Wi-Fi or home network

It's new and has only been tested with a Samsung Galaxy S25 Ultra so far. If you try another phone, please [tell us how it went](../../issues).

## Set it up once

### 1. Get scrcpy

Open **Terminal** from the Start menu, paste this, and press Enter:

```
winget install --exact Genymobile.scrcpy
```

Or download the Windows version from [scrcpy's official releases](https://github.com/Genymobile/scrcpy/releases/latest) and extract it.

### 2. Get this add-on

1. [Download the ZIP](../../archive/refs/heads/main.zip).
2. Right-click the ZIP and choose **Properties**. If you see **Unblock**, tick it and click **OK**. This tells Windows you trust the download.
3. Extract it to a folder you'll keep, such as Documents. The buttons stop working if you move or delete that folder.

### 3. Get your phone ready

1. Open **Settings > About phone** and tap **Build number** seven times. On Samsung phones, it's under **Software information**. This unlocks **Developer options**.
2. In **Settings**, open **Developer options > Wireless debugging** and turn it on. If asked, allow it on your network.
3. Tap the words **Wireless debugging** to open its page, and leave it open. You'll need the **IP address & Port** shown there.

Menu names can vary by phone. Searching Settings for "Build number" or "Wireless debugging" usually helps.

### 4. Connect your phone

1. On your PC, double-click **`Setup.cmd`** in the folder you extracted. If it asks for `scrcpy.exe`, choose it in your scrcpy folder.
2. Type the IP address from your phone, such as `192.168.1.20`. If your phone isn't found, try again with the port too, such as `192.168.1.20:37123`.
3. If asked to pair, tap **Pair device with pairing code** on the phone, then click **OK** on the PC. **Keep the code on the phone's screen** while you type it on your PC.
4. Check that the phone's name is right, then click **OK**.

### 5. Add the buttons to your taskbar

A folder opens with **Scrcpy** and **Audcpy**. Right-click each one and choose **Pin to taskbar**. On Windows 11, it may be under **Show more options**.

**That's it.** From now on, just click a button.

## Using it

- **Keep Wireless debugging on** while you use the buttons over Wi-Fi. Android may turn it off when you restart the phone or change networks. If so, turn it back on and click the button again.
- **Audcpy opens a small scrcpy window.** Click Audcpy again or close that window to stop the audio.
- **Your phone's IP address can change.** Setup uses it to find your phone, then remembers the phone's serial number.
- **You can also use a USB cable.** After setup, turn on **USB debugging** in Developer options, plug in the phone and tap **Allow** if asked. USB is used first when it's available.
- **To use a different phone**, run `Setup.cmd` again. It remembers one phone at a time.

## If something doesn't work

| Problem | What to try |
| --- | --- |
| **Can't find the phone** | Check that both devices are on the same network, Wireless debugging is on, and the phone is unlocked. Try turning off any VPN. |
| **Still can't find it** | Run `Setup.cmd` again and enter the full **IP address & Port** from the main Wireless debugging page. |
| **Asked to pair again** | Follow the steps on your PC. This happens if the PC was removed from the phone or its access was revoked. |
| **You're on guest, hotel or public Wi-Fi** | These networks often stop devices from connecting to each other. Use a USB cable, or set up the phone on your home network first. |
| **The audio is on, but you can't hear it** | Play something on the phone, then check the volume and selected speakers on your PC. Some apps don't allow their audio to be captured. |
| **Nothing happens when you click** | Check that the add-on's folder hasn't been moved, and look for a message behind your other windows. |

Still stuck? [Open an issue](../../issues) with your phone model, Android version and the message you see. **Don't post pairing codes.** Hide serial numbers and IP addresses in any screenshots or logs.

## Staying safe

Wireless debugging gives a paired PC a lot of control over your phone, so:

- **Only pair PCs you trust.** Never share a pairing code.
- **Turn off Wireless debugging when you're done**, especially on shared Wi-Fi.
- **On public Wi-Fi or networks you don't trust, use USB** and keep Wireless debugging off.
- **Don't open or forward debugging ports on your router.**
- **To remove a PC's access over Wi-Fi**, open **Wireless debugging > Paired devices** on your phone, choose the PC and tap **Forget**. If you've also used USB, tap **Revoke USB debugging authorizations** in Developer options.

<details>
<summary><b>Technical security details</b></summary>

- The add-on never runs `adb tcpip` and doesn't accept port 5555, adb's older unencrypted mode. If the saved phone is connected that way, the add-on switches that mode off. It leaves other devices alone.
- With Wireless debugging, the phone checks the PC's key, so only paired PCs can connect. Keep `%USERPROFILE%\.android\adbkey` private: anyone who copies it could connect as your PC.
- The PC does **not** verify the phone's certificate. [adb accepts any certificate from the phone](https://android.googlesource.com/platform/packages/modules/adb/+/refs/heads/main/transport.cpp). IP addresses, discovery names and serial numbers can be faked. Checking the serial number prevents mix-ups, but won't stop a deliberate impostor on your network.
- If a network blocks discovery, the add-on can only try the last address that worked.

</details>

## Update or remove it

**Update scrcpy:** if you installed it with the command above, run `winget upgrade --exact Genymobile.scrcpy`. If you use the ZIP, extract the new version over the old one.

**Update this add-on:** download the ZIP again, unblock it, and replace the files in the same folder. Your phone stays set up.

**Remove it:**
1. Unpin both buttons and delete the add-on's folder.
2. Press **Windows + R**, enter `%LOCALAPPDATA%`, and delete the `scrcpy-taskbar` folder. It contains your settings and logs, including your phone's serial number and local IP address.
3. Press **Windows + R**, enter `shell:programs`, and delete the `scrcpy taskbar` folder.
4. Remove the PC's access on your phone, as described in [Staying safe](#staying-safe).

scrcpy is a separate app, so this doesn't remove it.

<details>
<summary><b>For developers</b></summary>

The add-on is a PowerShell script with a small VBScript launcher that hides the console. It doesn't include or change scrcpy's code.

- It uses the adb in the `ADB` environment variable if that's set to a valid path. Otherwise, it uses the one beside scrcpy, then looks on `PATH`.
- Settings and logs are in `%LOCALAPPDATA%\scrcpy-taskbar`.

Run the tests without a phone:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\test.ps1
```

They use a fake adb, so test both buttons on a real phone too.

</details>

## License

This add-on uses the [Apache License 2.0](LICENSE). scrcpy is a separate project, also under Apache 2.0.
