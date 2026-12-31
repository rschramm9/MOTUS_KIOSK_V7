# Developers Notes


### Ankeny Hill Nature Center MOTUS Kiosk ###
This document is a collection of notes, ramblings, code snippets, problems encountered, future 'to do list' etc by the author to remind myself of what I did and why.   While mostly to assist me I include it in the project repository as possibly future developers and maintainers of the kiosk software might benefit from it.


### Who do I talk to? ###

* Owner/Originator:  Richard Schramm - schramm.r@gmail.com

### 1.0 Original Requirements ###

* R-1) A dashboard application that runs in the public area of the Nature Center as a dedicated full-screen kiosk.
* R-2) Presents bird flight data in tabular and graphic (maps)
* R-3) Runs unattended by staff. Kiosk is simple enough to navigate that a child or parents can figure it out
* R-4) Touchscreen interface, no mouse or keyboard. Mouse and keyboard will be locked away from public use.
* R-5) System boots directly to kiosk on power-up
* R-6) Prohibit users from accessing any other desktop or operating system cmd windows or settings
* R-7) Prohibit users from 'browsing' to any other websites, pages, URLs etc
* R-8) System returns to kiosk homepage and known defaults after some timeout
* R-9) Support multi-language user interface
* R-10) Support for Windows OS so computer can be used for other special purposes (e.g. Powerpoint presentations by Nature Center staff). 
  * R-10) REVISED:  Drop requiement for computer to be used for other tasks. 
  * R-10) ADDED:  Support for Raspberry Pi highly desirable
* R-11) Support for development on Mac OSX as my personally preferred home system. 
* R-12) An 'escape' from kiosk mode that allows an administrator to attach kybd/mouse and access the OS as a privileged user.
* R-13) Optional access for Nature Center staff to do powerpoint presentations etc (with kbd/mouse)
* R-14) Kiosk should only access 'public facing' Motus data via http per the Motus collaborator policy.
* R-15) No Motus account authentication is highly desirable
* R-16) Low cost hardware and open-source tools. Preferably no recurring fees etc

The design goal for Ankeny is to present a very friendly touchscreen UI with no keyboard,
 mouse or 'gestures' required.  We want something a precocious child and grandparent
 can navigate. 

So when considering adding new 'features', simplicity in the human interface is our priority.



### 2.0 - System Design Overview

The 'kiosk system' can be viewed as built on these .

-   The operating system
-   The kiosk is a container (special kind of web browser) that 'hosts' the web application (OpenKiosk)
-   The programing language and development environment that the application runs in (R, and R-Studio)
-   The web application that runs inside the kiosk window to render the user interface and obtain the data from motus.org ('the code and supporting files')
-   The motus.org remote data server.

![KioskArchitectureRev2](/Users/rich/Projects/MOTUS_KIOSK_V7/documentation/images/BUILDING_KioskArchitectureRev2.png)

##### Operating System

MS Windows,  Raspberry Pi or Apple OSX as described in Section 1.0 

##### The programming/language environment

The Motus developers work in the R programing language. R-Studio provides a rich development environment and also integrates with the R package "Shiny" - which is what the actual web app (dashboard) has been developed in.

##### The OpenKiosk

The OpenKiosk is a basically a specialized web browser with configurable restrictions that will connect to our web application (via an http connect to a port on a web server).

See: <https://openkiosk.mozdevgroup.com>

There are many other ways to display the application including 1) running it in R and RStudio  2) view it in a standard Chrome or Firefox browser or 3) 'pushing' the web app to remote web server for access by the www 

> [!IMPORTANT]
> *It is important to recognize this distinction between the Shiny dashboard web application and the kiosk behavior being provided by OpenKiosk.*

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



### 3.0 - Implementation Specifics ###

##### Operating System

**Raspberry Pi 5:**  A low cost computer 64-bit linux computer (~$200). It's linux operating system is much easier to install and configure as well as being more stable over the long term.   A lot of effort has been put in to automating the kiosk installation.

**Microsoft Windows:** is supported on Intel and AMD 64-bit processors and has been acceptably stable once installed. However I find it is becomming more and more difficult to maintain and secure.  It is constanly evolving with frequent updates adding more unnecessary AI, social media 'features', configurations an personalization settings.  This mainly affects installation because it’s difficult to document every possible kiosk installation and setup given all the variants. *It may require some persistance and research on your part if things dont appear exactly as described in the kiosk installation instructions.* 

**Apple OSX:**  Is supported as an R and RStudio application ONLY. **No OSX kiosk mode is available**.  


Nothing precludes you from choosing a different operation system. I have developed and run everything quite well on Mac OSX.  

NOTE: A significant amount of sysadmin level setup is needed with Windows-10 to get the kiosk app fully up and running smoothly. Including user account creation, directory creation, registry edits and group policy management , taskManager job setups, timeout and screen-saver behaviours, installing git, R and other 3rd party tools and packages etc.  It may sound duanting but it is sort of a one-time thing you can hopefully farm-out to someone who has familiarity with doing those kinds of things perhaps in a small office environment. All of this Windows-specific setup will be documented separately - hopefully with enough detail that a somewhat courageous intermediate windows user can follow..

See: WINDOWS_FIRSTBOOT_README.md

##### The Kiosk System 
Several options we examined. Those with $$ costs or subscriptions were rejected.

Microsoft's kiosk configuration option did not appear to easily meet R-10,11,12,13

I selected OpenKiosk to provide a kiosk shell that opens whenever user=MOTUS_KIOSK logs in 
See: https://openkiosk.mozdevgroup.com

The OpenKiosk is a basically a browser with configurable restrictions that will host our application. In
particular, see the 'Help' tab on that page.

##### The programming/language environment

Many language environments offer web dashboard-like frameworks.  The Motus users are heavily
invested in R. Initial thinking was we would need to use the Motus R package to access
the data so development began in R.  While the app can be run in the simple R 'console', R-Studio provides
a rich development and also integrates with the R package "shiny" which is what the
actual webapp has been developed in. 

NOTE: It turned out the Motus R package (as of 10/2022) has no API call to access flight data for individual tagged 'visiting' birds detected by our receiver that are not part of our Motus project.
Also the Motus collaboration agreement specifies we should only provide data from the 
public "Basic open-access dataset". That dataset is the coarse "summary-level detection information". 

Since all of the desired information was available via simple http requests to the public motus.org servers which we can then 'scrape' data from the returns .  We do not really need the Motus R package.  This does expose the kiosk app  to 'breakage' if folks at motus.org significantly change their web site.

Development continued in R as significant progress had been made on the dashboard. It is hoped that the Motus team will eventually provide a stable published API call to the "summary-level detection information" dataset we need.

##### The multi-language support

For multi-language support this app uses the i18n package to perform language translations see:https://github.com/Appsilon/shiny.i18n and also the article:  https://www.linkedin.com/pulse/multilanguage-shiny-app-advanced-cases-eduard-parsadanyan/

##### The Application
 The application is built in R-Studio using the R package "Shiny" (see: https://shiny.rstudio.com/)
 Shiny is an R package that makes it easy to build interactive web apps straight from R.
 You can host standalone apps on a webpage or build dashboards. When run on the local machine
 from a cmd line it will start a 'shiny server' on a local machine URL that you can point your browser to.
 Most importantly to us we can point OpenKiosk to that URL to display it as our dashboard.

You can also use R-Studio to deploy the whole application to Shiny.io to have it hosted as a publicly
 accessible web site via a www http request.  I did this for awhile so that the rest of my team could comment during development.

It is important to recognize the distinction between the Shiny dashboard application and the kiosk being provided by OpenKiosk.

There is a complete seperation of concerns... there are many ways to run and display the dashboard content - its just an app on an http server.  One of the ways to display the content and interact with it is via OpenKiosk. OpenKiosk is the tool I have chosen to to host the dashboard in a very locked-down fashion.  

### 4.0 - Understanding the Kiosk Dashboard Project Structure  ###

This app's structure utilizes techniques for creating a multilanguage
and modularized app as described by Eduard Parsadanyan in his article at: 
https://www.linkedin.com/pulse/multilanguage-shiny-app-advanced-cases-eduard-parsadanyan/
 and via exploring his ClinRTools modularized demo found at:
 https://bitbucket.org/statsconsult/clinrtoolsdemo/src/master/

Shiny dashboard apps typically have at least three .R source code files
1.	ui.R
2.	server.R
3.	global.R (optional)
See: https://shiny.rstudio.com/tutorial/written-tutorial/lesson1/ 

By ‘modularized’ here I mean – as demonstrated in the ClinRTools demo is a 
technique where the ui.R and server.R are minimal ‘skeletons’ – containing 
layout code the dashboard (banner, navbar etc) and top-level server code. 
Remainder of the ui and server code that is specific to what appears on the
ReceiverDetections  ‘sub-panel’ (or tab) are coded as functions in
 ReceiverDetections.R in the “modules” directory. The intent is to de-clutter
  the ui.R and server.R  and better contain the tab-specific code.

If you examine ReceiverDetections.R, you will find a UI_  function and a SERVER_ function. 
The UI_ builds the dashboard sidebar, and the tab panels showing detection details,
 flight history, and map.

The SERVER_ function  implements the code that populates the detections sidebar
and fills in the details on the three tabs ‘tag detail’, flightpath, and map.

Other module directory files contain functions to http query Motus, scrape
the results and return them as dataframes. 

All of the files needed from the modules directory  are ‘sourced ‘into the R session 
in global.R at startup.



### Appendix 1 - Troubleshooting early R Package Install issues circa 2022.

https://cran.r-project.org/doc/manuals/R-admin.html#Managing-libraries

and https://stackoverflow.com/questions/10818903/r-install-package-globally

And: https://stackoverflow.com/questions/24387660/how-to-change-libpaths-permanently-in-r

Sometimes package xxxx installs hang with message such as:

> ```
> Error in library(xxxx) : there is no package called 'xxxx'
> ```

See: https://stackoverflow.com/questions/47395807/error-there-is-no-package-called-and-trying-to-use-install-packages-to-so

This means that you don't have the package `readr` installed on your computer.

You then installed it with

```r
install.packages('xxxx', dependencies = TRUE)
or 
install.packages('xxxx', dependencies = TRUE, repos='http://cran.rstudio.com/')
```

which is good. Most packages are not "stand-alone", they use other packages too, called dependencies. Because you used the default `dependencies = TRUE`, all the dependencies (and their dependencies) were also installed.

You can look at the CRAN page for `readr`: [https://CRAN.R-project.org/package=readr](https://cran.r-project.org/package=readr) to see its dependencies (anything in the "Depends" or "Imports" fields is required). And of course you need the dependencies of those dependencies, etc. Now that `readr` is installed along with its dependencies, you can run `library(readr)` to load it.

Leaflet.extras2 packages failing to load issue - 12Nov-22

The ankeny windows nuc was having fits starting in the TaskScheduler.  Everything loaded fine in R-Studio and R console

It was complaining that it was compiled for 4.2.2 but we are running 4.2.1

So **I updated R and RStudio following this:**

https://www.linkedin.com/pulse/3-methods-update-r-rstudio-windows-mac-woratana-ngarmtrakulchol/

```
Solution 2) Windows only – use installr
installr is the R package which helps install and update software.
The R code you will need for updating R is: (credit goes to Cara Wogsland for the code)

install.packages("installr")
library(installr)
updateR()

```

```
Solution 3) Mac only – use updateR
Similar to installr, updateR is the package to help updating R on Mac OS.

The R code you will need is these 5 lines: (credit goes to jroberayalas for the code)

install.packages('devtools') #assuming it is not already installed
library(devtools)
install_github('andreacirilloac/updateR')
library(updateR)
updateR(admin_password = 'Admin user password')
```

The above failed on my MacBook - library(updateR) couldnt find updateR 

see also:: http://www.andreacirillo.com/2018/03/10/updater-package-update-r-version-with-a-function-on-mac-osx/

https://bootstrappers.umassmed.edu/bootstrappers-courses/courses/rCourse/Additional_Resources/Updating_R.html

https://bootstrappers.umassmed.edu/bootstrappers-courses/courses/rCourse/Additional_Resources/Updating_R.html

WINDOWSWINDOWTask to run the Motus Kiosk 



