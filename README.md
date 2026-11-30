# scrcpy taskbar

An unofficial Windows add-on for [scrcpy](https://github.com/Genymobile/scrcpy) that gives you two taskbar buttons:

- **Scrcpy** shows your phone's screen. If it's already open, clicking again brings it to the front.
- **Audcpy** plays your phone's audio. Click again to stop it.

Each button checks the connection and connects to your phone first if needed. No console window stays open. If something needs your attention, a message explains what to do and usually offers **Retry**.

scrcpy isn't included or modified, so you can update it separately. This project isn't affiliated with Genymobile.

## What you need

- Windows 10 or 11
- An Android 11 or newer phone with Wireless debugging
- scrcpy from its [official releases](https://github.com/Genymobile/scrcpy/releases), or `winget install --exact Genymobile.scrcpy`

## Set up

1. Put this folder where you want to keep it. The buttons point here.
2. On the phone, turn on **Developer options > Wireless debugging**. Connect it to the same network as your PC.
3. Run **`Setup.cmd`**. If it can't find scrcpy, it asks you to select `scrcpy.exe`.
4. Type the phone's IP address from the Wireless debugging screen. If it can't be found, use the full IP address and port.
5. If asked to pair, tap **Pair device with pairing code** on the phone. Keep that screen open and type the code on your PC.
6. Check the phone's model and serial number, then click **OK**.
7. Pin **Scrcpy** and **Audcpy** from the folder that opens.

The IP address is only used to choose the phone during setup. After that, the add-on looks for the phone's saved serial number, so its IP address and port can change. Where a network blocks discovery, it can only try the last address that worked. If that has changed, run Setup again with the new IP address and port.

To change phones, run `Setup.cmd` again. One phone is saved at a time. If that phone is connected by USB, USB is used first.

## Security

- **It never runs `adb tcpip` and doesn't accept port 5555.** If the saved phone is connected through port 5555, the add-on switches that mode off. Other devices are left alone.
- **The phone checks your PC.** With Wireless debugging, only paired PCs can connect. Anyone who gets your PC's adb key (`%USERPROFILE%\.android\adbkey`) could connect as your PC, so keep it private.
- **Your PC doesn't verify the phone's certificate.** [adb accepts any certificate from the phone](https://android.googlesource.com/platform/packages/modules/adb/+/refs/heads/main/transport.cpp). IP addresses, discovery names and serial numbers can all be faked. Checking the serial number prevents mix-ups, but won't stop a deliberate impostor on your network. Use USB on networks you don't trust.
- **Only type a pairing code into your own PC**, and check that the address it shows matches your phone. Turn off Wireless debugging when you're done, and never forward its ports on your router.

## Troubleshooting

Guest and public Wi-Fi often stop devices from reaching each other. Use USB there; run Setup on another network first if you haven't saved the phone yet.

Settings and logs are in `%LOCALAPPDATA%\scrcpy-taskbar`. They include your phone's serial number and local IP address, so check them before sharing. To use a particular adb, set the `ADB` environment variable to its full path. Otherwise, the add-on uses the one beside scrcpy.

To remove the add-on, unpin the buttons, then delete this folder, the settings folder and **scrcpy taskbar** in the Start menu's Programs folder. To remove the PC's access too, forget it under **Wireless debugging > Paired devices** on the phone.

## Development

Run the tests without a phone:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\test.ps1
```

They use a fake adb, so also test both buttons on a real phone.

## License

[Apache License 2.0](LICENSE)
