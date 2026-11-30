# scrcpy taskbar

**One click to see your Android phone on your PC. One click to hear it. No cable needed.**

![Animation: clicking the green Scrcpy button on the Windows taskbar opens the phone's screen on the PC. After that window is closed, clicking the purple Audcpy button plays the phone's audio on the PC, and clicking it again stops it.](assets/demo.gif)

This add-on puts two buttons on your Windows taskbar. Each one finds your phone, connects to it if needed, and starts [scrcpy](https://github.com/Genymobile/scrcpy) with ready-to-use settings. scrcpy is a free app that streams your phone to your PC.

| Button | What you get | Click it again |
| --- | --- | --- |
| <img src="assets/scrcpy.png" width="32" height="32" alt=""> **Scrcpy** | Your phone's screen and audio, controlled with your mouse and keyboard | Brings the window to the front |
| <img src="assets/audcpy.png" width="32" height="32" alt=""> **Audcpy** | Your phone's audio only | Stops the audio |

**Scrcpy already includes audio**, so use one button at a time. If something needs your attention, a message tells you what to check.

*This is an unofficial add-on and isn't affiliated with scrcpy or Genymobile. It's been tested with a Samsung Galaxy S25 Ultra. Using another phone? [Tell us how it went](https://github.com/AlonResearch/scrcpy-taskbar/issues).*

## What you need

- A PC with **Windows 10 or 11**
- A phone with **Android 11 or newer**
- **scrcpy** and **this add-on** (steps 1 and 2)
- **Both devices on the same local network**, using one of the options below

### Choose how to connect

| Option | What to do |
| --- | --- |
| **Home Wi-Fi** (easiest) | Connect your phone and PC to the same Wi-Fi network. |
| **PC connected by cable** | Connect your phone to the Wi-Fi from the same router as your PC. |
| **PC hotspot** | In Windows, open **Settings > Network & internet > Mobile hotspot** and turn it on. Choose **Wi-Fi** under **Share over**, then connect your phone to that Wi-Fi network. Your PC needs an internet connection to share and a Wi-Fi adapter that supports hotspots. |
| **Another phone's hotspot** | Turn on the hotspot on a **second** phone. Connect your PC and the phone you want to see or hear to it. |

Home networks and hotspots must let their devices connect to each other. Guest Wi-Fi often blocks this.

> **Why not use this phone's own hotspot?** Android usually needs the phone to **join** a Wi-Fi network before Wireless debugging will turn on. Use a hotspot from your PC or another phone instead.

> **Does a hotspot use mobile data?** The screen and audio go directly between your devices over the local network, so **the stream doesn't use your data plan**. Other internet use, such as app syncing or Windows updates, can still use the plan of the device sharing its connection. If you only have a small data plan, pause updates and large downloads.

## Set it up once

### 1. Download scrcpy

1. Open the [official scrcpy download page](https://github.com/Genymobile/scrcpy/releases/latest).
2. Under **Assets**, download the file that starts with **`scrcpy-win64`**. For a Windows PC with an ARM processor, choose **`scrcpy-winarm64`** if it's listed.
3. Right-click the ZIP, choose **Extract All**, and put it in a folder you'll keep, such as Documents.

<details>
<summary>Prefer to install it with a command?</summary>

Open **Terminal** from the Start menu and run:

```
winget install --exact Genymobile.scrcpy
```

</details>

### 2. Download this add-on

1. **[Download scrcpy taskbar (ZIP)](https://github.com/AlonResearch/scrcpy-taskbar/archive/refs/heads/main.zip)**
2. Right-click the ZIP, choose **Extract All**, and put it in a folder you'll keep. The buttons need this folder to stay where it is.

### 3. Turn on Wireless debugging

On your phone:

1. Open **Settings > About phone**. On Samsung phones, then open **Software information**.
2. Tap **Build number** seven times and enter your PIN if asked. This unlocks **Developer options**.
3. Go back to **Settings** and open **Developer options**. It's usually at the bottom, or under **System**.
4. Find **Wireless debugging** and turn it on. If asked, allow it on your current network.

Can't find something? Search for its name in your phone's Settings.

### 4. Find your phone's IP address

1. In **Developer options**, tap the **words** "Wireless debugging", not the switch. This opens its page.
2. Look for **IP address & Port**. It looks like this:

   ```
   192.168.1.20:37123
   └─ address ┘ └port┘
   ```

3. Keep this page open. You'll type the address into Setup. Your numbers will be different.

<details>
<summary>Another place to find the IP address</summary>

Open the details of the Wi-Fi network your phone is using:

- **Samsung:** Settings > Connections > Wi-Fi > the gear next to your network. You may need to tap **View more**.
- **Google Pixel:** Settings > Network & internet > Internet > the gear next to your network.

Look for **IP address** or **IPv4 address**. It usually looks like `192.168.x.x`, `10.x.x.x`, or `172.16.x.x` to `172.31.x.x`. This page doesn't show the Wireless debugging port.

</details>

### 5. Connect your phone to your PC

1. On your PC, open the add-on's folder and double-click **`Setup.cmd`**.
2. If asked where scrcpy is, open the folder from step 1 and choose **`scrcpy.exe`**.
3. Type your phone's IP address, such as `192.168.1.20`. If Setup can't find your phone, try again with the port, such as `192.168.1.20:37123`.
4. The first time, you'll usually be asked to pair:
   - On your phone's Wireless debugging page, tap **Pair device with pairing code**.
   - Click **OK** on your PC, then type the **6-digit code**. Keep the code open on your phone until you're done.
   - If you're asked for an address, use the one shown **with the code**. Its port is different from the one in step 4.
5. Check that the phone's model is right, then click **OK**.

### 6. Pin the buttons

When Setup finishes, a folder opens with **Scrcpy** and **Audcpy**. Right-click each one and choose **Pin to taskbar**. On Windows 11, you may need to choose **Show more options** first.

**You're ready!** Just click a button whenever you want to connect.

## Everyday use

- **Keep Wireless debugging on** while you use the buttons over Wi-Fi. Android may turn it off after a restart or a network change. If that happens, turn it back on and click the button again.
- **To stop Audcpy**, click its button again or close its small window.
- **If your phone's IP address changes**, the buttons can usually still find it. Setup saves the phone's serial number and uses that to find it. If they can't, run `Setup.cmd` again with the new address and port.
- **If you change networks**, connect both devices to the new one and turn Wireless debugging on again.
- **To use a USB cable**, finish Setup, turn on **USB debugging** in Developer options, plug in your phone, and tap **Allow** if asked. The buttons use USB first when it's available.
- **To change phones**, run `Setup.cmd` again. It saves one phone at a time.

## Default settings

Both buttons use scrcpy's standard settings, which are a good starting point for most people:

| Setting | Scrcpy | Audcpy |
| --- | --- | --- |
| **Video** | Your phone's resolution when possible, H.264, 8 Mbps | Off |
| **Frame rate** | No limit set by scrcpy; depends on your phone and connection | Off |
| **Audio** | Opus, 128 kbps, when your phone allows it | Opus, 128 kbps |
| **Where audio plays** | On your PC, not your phone | On your PC, not your phone |
| **Extra delay for smoother playback** | Video: none; audio: 50 ms | Audio: 50 ms |
| **Mouse and keyboard control** | On | Off |
| **Copy and paste between devices** | On | Off |
| **Phone's screen** | Wakes when you connect, then follows its usual sleep timer | Isn't woken by scrcpy |

scrcpy 5.0 and newer also use your PC's graphics hardware to play the video when possible. Future scrcpy versions may change these defaults.

<details>
<summary>The exact scrcpy commands</summary>

```
Scrcpy:  scrcpy --serial <your phone> --window-title <phone model>
Audcpy:  scrcpy --serial <your phone> --no-video --no-control
```

`<your phone>` is the connection the add-on finds for your saved phone. See scrcpy's [video](https://github.com/Genymobile/scrcpy/blob/master/doc/video.md), [audio](https://github.com/Genymobile/scrcpy/blob/master/doc/audio.md) and [control](https://github.com/Genymobile/scrcpy/blob/master/doc/control.md) guides for details.

</details>

## If something doesn't work

| Problem | What to try |
| --- | --- |
| **Can't find your phone** | Unlock it, check that Wireless debugging is on, and make sure both devices are on the same network. Turn off any VPN and try again. |
| **Still can't find it** | Run `Setup.cmd` again and enter the full **IP address & Port** from step 4. |
| **Wireless debugging won't stay on** | Connect the phone to Wi-Fi first. If it's sharing its own hotspot, use one of the [other connection options](#choose-how-to-connect). |
| **You're using guest, hotel or public Wi-Fi** | Use your PC's hotspot or a USB cable. Run Setup over Wi-Fi once before using USB. |
| **You're asked to pair again** | Follow the steps on your PC. The phone no longer recognizes this PC, for example because its access was removed. |
| **There's no sound** | Play something on your phone, then check your PC's volume and selected speakers. On Android 11, unlock the phone before you click. |
| **Windows warns about or blocks the add-on** | First, make sure you downloaded it from this page. If Windows shows a warning, choose **Run**, or **More info > Run anyway**. If it's still blocked, delete the extracted folder. Right-click the ZIP, choose **Properties**, tick **Unblock**, click **OK**, then extract it again. |
| **Nothing happens when you click** | Look for a message behind your other windows. If you moved the add-on's folder, run `Setup.cmd` again and re-pin the buttons. |

Still stuck? [Report a problem](https://github.com/AlonResearch/scrcpy-taskbar/issues) with your phone model, Android version and the message you see. **Never post a pairing code.** Hide serial numbers and IP addresses in screenshots and logs.

## Staying safe

Wireless debugging gives a paired PC a lot of control over your phone, so:

- **Only pair PCs you trust.** Never share a pairing code.
- **Turn off Wireless debugging when you're done**, especially on shared Wi-Fi.
- **On public Wi-Fi or networks you don't trust, use USB** and keep Wireless debugging off.
- **Use a strong password for any hotspot**, and only share it with people you trust.
- **Don't open or forward debugging ports on your router.**
- **To remove a PC's access over Wi-Fi**, open **Wireless debugging > Paired devices** on your phone, choose the PC and tap **Forget**. If you've also used USB, tap **Revoke USB debugging authorizations** in Developer options.

<details>
<summary><b>Technical security details</b></summary>

- The add-on never runs `adb tcpip` and doesn't accept port 5555, adb's older unencrypted mode. If the saved phone is connected that way, the add-on switches that mode off. It leaves other devices alone.
- With Wireless debugging, the phone checks the PC's key, so only paired PCs can connect. Keep `%USERPROFILE%\.android\adbkey` private: anyone who copies it could connect as your PC.
- The PC does **not** verify the phone's certificate. [adb accepts any certificate from the phone](https://android.googlesource.com/platform/packages/modules/adb/+/refs/heads/main/transport.cpp). IP addresses, discovery names and serial numbers can be faked. Checking the serial number prevents mix-ups, but won't stop a deliberate impostor on your network.
- If a network blocks discovery, the add-on can only try the last address that worked.

</details>

## Update or remove

**Update the add-on:** download the ZIP again, extract it, and replace the files in the same folder. Your phone stays set up.

**Update scrcpy:** download the new ZIP and extract it over your current scrcpy files. If you installed it with the command, run `winget upgrade --exact Genymobile.scrcpy` instead.

**Remove the add-on:**

1. Unpin both buttons and delete the add-on's folder.
2. Press **Windows + R**, enter `%LOCALAPPDATA%`, and delete the `scrcpy-taskbar` folder. It contains your settings and logs, including your phone's serial number and local IP address.
3. Press **Windows + R**, enter `shell:programs`, and delete the `scrcpy taskbar` folder.
4. Remove the PC's access on your phone, as described in [Staying safe](#staying-safe).

## For developers

Run `powershell -NoProfile -ExecutionPolicy Bypass -File .\test.ps1` to test without a phone, then try both buttons on a real one. To use a particular adb, set the `ADB` environment variable to its full path.

## License

This add-on is available under the [MIT License](LICENSE). scrcpy is a separate project with its own license.
