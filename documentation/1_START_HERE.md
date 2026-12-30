# Start Here - Version 7



### 1.0 Where do I begin, who can I talk to?

-   This document will present brief descriptions about the pieces that make up the motus kiosk and how it works with motus.org.  It will then guide you to the next steps to begin actual installation depending on your platform choice.
-   Owner/Originator: Richard Schramm - [schramm.r@gmail.com](mailto:schramm.r@gmail.com){.email}
-   Please let me know if you experience problems or have questions. I am happy to try and help.
- *Also please let me know if you use the system!*  I would love to compile a list of locations where the app has been deployed!

###  2.0 Preliminaries

Documentation assumes to two user accounts - one with administrator privileges and one non-administrator.    "Admin" and "MOTUS_USER".  You are free to substitute your own names.

By the end of the installation process you will have a fully running kiosk that is in a seperate directory outside of the MOTUS_KIOSK "Project"  that is checked out from a github repository.

- *You are responsible for adhering to the license agreements provided in the top-level license folder of this project*

- *You are responsible for implementing the computer security recommendations described in documentation/Kiosk_Security.md file of this project in addition to your organization's policies.*

- *You are responsible for customizing, maintaining and backing up your own custom kiosk content seperate from the main MOTUS_KIOSK Project.*  

Guides are provided in the Project to assist you with customization of your kiosk.



### 3.0 Which platform and operating system to choose?

The kiosk installation path if very different depending on which computer and operating system you choose to use.  Your choice is directly related to the degree of difficulty in installing the application.

**Raspberry Pi 5:**  A low cost computer 64-bit linux computer (~$200). It's linux operating system is much easier to install and configure as well as being more stable over the long term.   A lot of effort has been put in to automating the kiosk installation.

**Microsoft Windows:** is supported on Intel and AMD 64-bit processors and has been acceptably stable once installed. However I find it is becomming more and more difficult to maintain and secure.  It is constanly evolving with frequent updates adding more unnecessary AI, social media 'features', configurations an personalization settings.  This mainly affects installation because it’s difficult to document every possible kiosk installation and setup given all the variants. *It may require some persistance and research on your part if things dont appear exactly as described in the kiosk installation instructions.* 

**Apple OSX:**  Is supported as an R and RStudio application ONLY. **No OSX kiosk mode is available**.  



### 4.0 - A Brief Description of "The System"

The 'kiosk system' can be viewed as built on these .

-   The operating system
-   The kiosk is a container (special kind of web browser) that 'hosts' the web application (OpenKiosk)
-   The programing language and development environment that the application runs in (R, and R-Studio)
-   The web application that runs inside the kiosk window to render the user interface and obtain the data from motus.org ('the code and supporting files')
-   The motus.org remote data server.

![KioskArchitectureRev2](./images/BUILDING_KioskArchitectureRev2.png)

##### Operating System

MS Windows,  Raspberry Pi or Apple OSX as described in Section 1.0 

##### The programming/language environment

The Motus developers work in the R programing language. R-Studio provides a rich development environment and also integrates with the R package "Shiny" - which is what the actual web app (dashboard) has been developed in.

##### The OpenKiosk

The OpenKiosk is a basically a specialized web browser with configurable restrictions that will connect to our web application (via an http connect to a port on a web server).

See: <https://openkiosk.mozdevgroup.com>

There are many other ways to display the application including 1) running it in R and RStudio  2) view it in a standard Chrome or Firefox browser or 3) 'pushing' the web app to remote web server for access by the www 
> [!IMPORTANT]
*It is important to recognize this distinction between the Shiny dashboard web application and the kiosk behavior being provided by OpenKiosk.*

##### Motus.org

The Motus Collaboration Policy (<https://motus.org/policy/>) specifies we should only provide data from the public "Basic open-access dataset". That dataset is the coarse "summary-level detection information".

All of the desired tagged bird detection information is available via simple http requests to the public motus.org servers.

##### The Application

The application is built in R-Studio using the R package "Shiny" (see: <https://shiny.rstudio.com/>) Shiny is an R package that makes it easy to build interactive web apps straight from R. You can host standalone apps on a webpage or build dashboards. When run on the local machine from a cmd line it will start a 'shiny server' on a local machine URL that you can point your browser to.

##### Git and Github

The entire project in maintained and publically available on a source code repository called github. 

Since you are viewing this document you likely have likely already visited the project repository at https://github.com/rschramm9/MOTUS_KIOSK_V7

You can use 'git' commands in a terminal window to 

- make a local copy of the project (clone)  on your target computer.
- perodically 'pull' changes from the repository to apply any updates or bug fixes. 


###  5.0 Where to go next?

-   For installing on RPi5 navigate to the top level:   installations/rpi/documentation folder
-   For installing on MSwindows navigate to the top level:  installations/windows/documentation folder
-   For installing on Apple OSX (documents not available yet )
-   For for configuring your kiosk navigate to the top level: documentation/Configuration_Guide.md
-   For understanding kiosk security navigate to the top level: documentation/Kiosk_Security
-   For tips & tricks about maintaining your kiosk
-   For the license and motus collaboration policies
-   For misc. 

