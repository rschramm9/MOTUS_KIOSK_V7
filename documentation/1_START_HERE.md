# Start Here - Version 7



### 1.0 Where do I begin, who can I talk to?

-   This document will guide you to begin the actual installation depending on your platform choice.
-   Owner/Originator: Richard Schramm - [schramm.r@gmail.com](mailto:schramm.r@gmail.com){.email}
-   Please let me know if you experience problems or have questions. I am happy to try and help.
- *Also please let me know if you use the system!*  I would love to compile a list of locations where the app has been deployed!

###  2.0 Preliminaries

Documentation assumes to two user accounts - one with administrator privileges and one non-administrator.    "Admin" and "MOTUS_USER".  You are free to substitute your own names.

By the end of the installation process you will have a fully running kiosk that is in a seperate directory outside of the MOTUS_KIOSK "Project"  that is checked out from a github repository.

- *You are responsible for adhering to the license agreements provided in the top-level license folder of this project*

- *You are responsible for implementing the computer security recommendations described in documentation/Kiosk_Security.md file of this project in addition to your organization's policies.*

- *You are responsible for customizing, maintaining and backing up your own custom kiosk content seperate from the main MOTUS_KIOSK Project.*  

**Each platform/operating system has its own installation instructions in it installation/documents folder.**

**Other documents such as this and the CONFIGURATION and CUSTOMIZATION guides apply across all platform types and are found in the top-level Project "documentation" folder.**



### 3.0 Which platform and operating system to choose?

The kiosk installation path if very different depending on which computer and operating system you choose to use.  Your choice is directly related to the degree of difficulty in installing the application.

**Raspberry Pi 5:**  A low cost computer 64-bit linux computer (~$200). It's linux operating system is much easier to install and configure as well as being more stable over the long term.   A lot of effort has been put in to automating the kiosk installation.

**Microsoft Windows:** is supported on Intel and AMD 64-bit processors and has been acceptably stable once installed. However I find it is becomming more and more difficult to maintain and secure.  It is constanly evolving with frequent updates adding more unnecessary AI, social media 'features', configurations an personalization settings.  This mainly affects installation because it’s difficult to document every possible kiosk installation and setup given all the variants. *It may require some persistance and research on your part if things dont appear exactly as described in the kiosk installation instructions.* 

**Apple OSX:**  Is supported as an R and RStudio application ONLY. **No OSX kiosk mode is available**.  


### 4.0 Where to go next?

| Task | Destination |
| --- | --- |
| Install on Raspberry Pi 5 | `installations/rpi/documentation/` |
| Install on Windows | `installations/windows/documentation/` |
| Install on macOS | Documentation pending |
| Customize your kiosk | `documentation/3_Customization_Guide.md` |
| Configure your kiosk | `documentation/2_Configuration_Guide.md` |
| Review kiosk security considerations | `documentation/4_Kiosk_Security` |
| Read the license and Motus Collaboration Policies | — |
| Find kiosk maintenance tips and tricks | — |
| Find miscellaneous resources | — |
