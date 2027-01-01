# Raspberry Pi 5 OS preparation

Complete this once on a new SD card, before running any MOTUS_KIOSK_V7 scripts. See the [installation quick-start](4_INSTALLATION_RPI.md) after finishing. Preserve the accepted working SD; the next-generation installer is not an upgrade tool.

## 1. Prepare the hardware and image an SD card

- Raspberry Pi 5, reliable power supply, adequate cooling, display, keyboard/mouse or touchscreen, and a new SD card with enough space for Raspberry Pi OS, R packages and kiosk data. Keep an Ethernet connection available for administrative recovery where practical.
- On your Mac, PC  or other workstation, install [Raspberry Pi Imager](https://www.raspberrypi.com/software/). See the official [Imager instructions](https://www.raspberrypi.com/documentation/computers/imager.html) for the current screens and OS customisation options. Labels may differ across Imager versions.
- Choose Raspberry Pi 5 as the device. Select **Raspberry Pi OS (64-bit), with desktop, based on Debian 13 (Trixie)**. Do not choose Lite, 32-bit, or plain Debian/Ubuntu. If Imager offers another release as its default, select the correct Trixie image explicitly; do not assume that the latest image is compatible.
- Select a new SD card as storage. Use a high-quality 32 Gb SD card
- Double-check imager's the target is the SD card 
- > [!WARNING]
  >
  > ***Do not select computer's internal or other external drive. writing the image will premanently erase it!***

  

## 2. Customise before writing

In the imager's OS customisation screens, enter the following values. If using an older Imager or the first-boot setup wizard, set the equivalent values there.

| Setting | Value |
|---|---|
| Hostname | A unique site-appropriate name, e.g. **motus-kiosk** (letters, digits and hyphens) for the computer. This is **not** the your motus kiosk name. |
| User | Exactly **admin**, lowercase. This is the installer and administrative account. |
| Password | Strong unique admin password, stored securely. The separate kiosk user Linux password is requested later by the installer. |
| Localisation | Correct country, time zone, keyboard layout and Wi-Fi regulatory country. |
| Network | Intended Wi-Fi credentials or Ethernet. Do not reuse an old saved network accidentally. |
| SSH | Enable authorized remote administration; use an appropriate supported authentication method and keep recovery access. Do not enable unnecessary public remote access. |
| Desktop | Use the standard Raspberry Pi desktop; keep Labwc/Wayland. Do not choose X11 or another desktop environment for this qualification. |

**Do not create MOTUS_USER (or another dedicated kiosk account) in Imager. Only create the admin account** 

- Write and verify the image. 
- Eject the card, then insert it into the Pi and boot. Complete any remaining first-boot wizard questions as administrator.
- Confirm the graphical desktop is available. 

> [!WARNING]
>
>  I have found that on first bootup of a newly imaged SD card, the RPi does not connect the debian desktop - presenting a black screen.  I have needed to unplug and re-plug in the micro-HDMI cable at the RPi5.



## 3. Verify the base OS and access

Open a terminal on the RPi desktop as admin.

~~~bash
whoami
uname -m
tr -d '\0' </proc/device-tree/model; echo
grep -E '^(PRETTY_NAME|VERSION_CODENAME)=' /etc/os-release
hostnamectl --static
ip -4 -br address
sudo -v
systemctl --failed
~~~

Expect admin, aarch64, Raspberry Pi 5, Trixie, the intended hostname and a usable IPv4 address. Resolve unexpected failed units before installation. From a graphical terminal, inspect the session:

~~~bash
echo "$XDG_SESSION_TYPE"
echo "$XDG_CURRENT_DESKTOP"
~~~

Expect Wayland and the Raspberry Pi Labwc desktop; an SSH terminal may report tty instead. Do not change the session based on an SSH-only environment variable.

From another computer's terminal window ( OSX = iTerm or Windows = cmd.exe), substitute the actual hostname:

~~~bash
ssh admin@kiosk-rpi.local
~~~

If the hostname name is not advertised yet, use the actual IPv4 address you discovered from the "ip -4 -br address" command above,  (hostname recognition is verified during an upcoming step which should correct any missing recognition). 

Confirm SSH and sudo work. If SSH reports a changed host key after reimaging a test card, independently verify the Pi identity before removing the specific obsolete known-host entry. Never ignore an unexplained host-key change.

Test physical keyboard, touchscreen/mouse, display and internet access. Check the Pi's time.

## 4. Continue

Record the OS and hardware information, hostname, network type and card designation. Keep real passwords, Wi-Fi credentials, and private logs out of Git. Continue with [RPi5 installation quick-start](4_INSTALLATION_RPI.md). The [master installation guide v039](MOTUS_KIOSK_RPi5_Installation_Guide_v039.md) contains detailed checks and troubleshooting.
