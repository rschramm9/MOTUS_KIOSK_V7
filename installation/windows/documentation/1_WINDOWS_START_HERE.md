# 1  MS Windows - Start Here

### Build the Motus Kiosk web app

### Who do I talk to?

-   Owner/Originator: Richard Schramm - [schramm.r@gmail.com](mailto:schramm.r@gmail.com){.email}

- Please let me know if you experience problems or have questions. I am happy to try and help.

- *Also please let me know if you use the system!*  I would love to compile a list of locations where the app has been deployed!

  

### 1.0 - Introduction

**This** document is a guide on how to , the kiosk app out of source control (git), and how to do the first build.

In this document will guide you along the following path:

-   How get the  R and Studio  tools and packages  installed.
-   How to get the kiosk app out of source control (git).
-   Build and run the the default kiosk to make sure RStudio and everything setup and running correctly.
-   Clone the default kiosk into one that will become your own site-specific kiosk, ready to be customized.
-   Configure your copy of the kiosk.

At the end of these steps you should have your own copy of the shiny web app up-and-running using R-Studio on your local computer and ready to begin customizing it.

After customization, especially if you intend to deploy as a kiosk you will need  complete all the steps in the two documents: 

1) SETUP_FOR_WINDOWS_11.md or  SETUP_FOR_WINDOWS_10.md in the installation/windows/documents directory.  

2. FINAL_DEPLOYMENT_FOR_WINDOWS.md  in the installation/windows/documents directory.

There is also a document that describes  all of the available kiosk configuration parameters  - the CONFIGURATION_GUIDE_README.md which is found in the top-level Project's documentation directory



### 2.0 - Create two user accounts

Typically for a kiosk we want to utilize two users accounts - one with administrator privileges and one non-administrator account.  

While you may use any account name to get the project up-and-running - this and all other accompanying documentation assumes particular user accounts: "Admin" and "MOTUS_USER"

If you initially want to just see if you can get something running quickly you certainly can just install and run everything on your local account (if you have admin permissons).  However to deploy either as a public kiosk or to a web server to you will certainly want to revisit these pages and 'harden' the system to be stable and secure.

*If you need help creating user accounts and setting permissions on Windows platforms please see: SETUP_FOR_WINDOWS_11.md or SETUP_FOR_WINDOWS_10.md in the installation/windows/documents folder sections 12 through 15*

**2.1** - Create the Admin user account   (see: SETUP_FOR_WINDOWS_11.md section 12.0 )

**2.2** - Create the MOTUS_USER user account ** with no password**  (see: SETUP_FOR_WINDOWS_11.md section 14.0)



### 3.0 - Create the user's "Projects" folder

.  *I will use a folder named "Projects"  for the throughout this documentation.*

**3.1** Whichever username you want the code to live under (eg. MOTUS_USER), navigate to that user's home directory and create a new folder to hold the project.  (Eventually the Projects folder may contain different versions of your kiosk project as your site evolves)

Log in as user = MOTUS_USER (or your intended username from above)

- Open Windows File Explorer or (OSX Finder) 
- Navigate to the MOTUS_USER home directory (C:\Users\MOTUS_USER)
- File> NewFolder
- Rename the new folder to Projects

Or if your prefer to work in a cmd.exe terminal, enter the following
``` code
cd  C:\Users\MOTUS_USER
mkdir Projects
```



### 4.0 - Installing R and packages for your platform 

```
**** IMPORTANT NOTE ****:   it is important to understand where R software 'packages' will
 be installed. Packages can be installed 'globally'- once for all 'users', or individually -
once for each user account.  If R is already installed on your computer it is likely it
defaulted to requireing packages be installed per-user. I describe how to install packages
globally below. Just be aware you may need to install packages multiple times.
RStudio will help alert you to any missing packages.
```

**4.1**  Download R

If R is not already installed (see: <https://www.r-project.org/>) - Download the installer for your platform to your downloads folder

**4.2** Log in as an administrator - User=Admin

- Double-click the installer from your Downloads folder.

- The installer asks where to install. **We do not want the default "C:\ProgramFiles"**  Modify it to install into "C:\R\R-4.3.2" (or whatever your current R downloaded version is). 

- ![Install R](./images/SH_InstallingR.png)


  (Avoiding installation to C:\Program Files is what allows us to install packages globally)

- Accept all of the other installer defaults.

**4.3**  Run the R.exe console program as user = Admin to install packages  

**Note:** R may ask you to select a mirror site - Use one physically close to you. I used the mirror at OSU in Oregon)

Enter the following install.packages cmds into the R Console. I suggest doing them a few at a time to watch for any failures.  It can take serveral minutes to completely install some of the larger packages.

    install.packages("shiny")
    install.packages("shinymeta")
    install.packages("shinyjs")
    install.packages("shiny.i18n")
    install.packages("shinyWidgets")
    install.packages("shinybusy")
    install.packages("rvest")
    install.packages("tidyr")
    install.packages("lubridate")
    install.packages("sf")
    install.packages("tidyverse")
    install.packages("DT")
    install.packages("leaflet")
    install.packages("leaflet.extras2")
    install.packages("httr")
    install.packages("glue")
    install.packages("data.table")
    install.packages("anytime")
    install.packages("stringr")
    install.packages("xml2")
    install.packages("sf")
    install.packages("rjson")
    install.packages("fs")
    install.packages("units")
    install.packages("tictoc")

**4.4**  If you are not installing packages "globally" for all users as described above in 4.0 - repeat package installations using R console while logged in as user=MOTUS_USER.



**4.5  TROUBLESHOOTING Failed Package installs.**

**Note:** R may cleanly install or may report something like "The binary package is available but source versions are later".  

You can try installing with **install.packages("*thepkgname*", type="source")** to cause a recompile with RTools or  **install.packages("*thepkgname*", type="binary")**  Compiling from source would probably be best to get the latest fixes etc.

RTools is a separate program that must be installed. See https://cran.r-project.org/bin/windows/Rtools/

**Note:** Occasionally a package install may also hang with "package xxxx not found" displayed in the Console. So far that has been cleared by typing directly in the R-Studio Console like:

``` r
install.packages('xxxx', dependencies = TRUE)
or
install.packages('xxxx', dependencies = TRUE, repos='http://cran.rstudio.com/')
```



### 5.0 - Install RStudio IDE Free Edition for your platform

RStudio is the 'integrated development environment' (IDE) that is used to create and test programs in R. 

##### 5.1 - Install RStudio 

Log in as an **administrator.**

Download RStudio for your platform from <https://www.rstudio.com/products/rstudio/download/>

Typically the installer will be in your "Downloads" folder.  Double-click it to run and follow the instructions, acccepting all of the defaults (This app is ok to install to Program Files)



### 6.0 - Install  git

**git** is the repository checkout program that you will use to access the project on **github**. (github is the cloud repository that contains the code and documentation). Presumably if you are viewing this file you have at least visited the cloud repository. 

You will first (**as user=Admin**) need to install the program 'git' on the machine you wish to download the project to.  Below you will be looking to install the 64-bit version for your computer when you click here:  <https://git-scm.com/book/en/v2/Getting-Started-Installing-Git> 

NOTE: This install on windows machines can be a bit frustrating due to the variations of Windows 10 and 11 installations. WIndows 10 Pro was pretty straight forward. With Windows 10 Home Edition it is challenging to get git.exe recognized on the path. Persistence is key.. the git.exe install should be to C:\Program Files. You may need to 'cd' there in the cmd.exe window to run git...

Most issues involve git not being able to add itself to your "Path" environment variable.  To check/resolve

On windows, in the "Search Box" type "env" and it should show something like: "Edit System Environment Variables".  

Run that application and provide the Admin password when asked.

In the "System Properties" popup, select "Environment Variables", 

In the next Popup, select "Path" in the "System Variables" click "Edit"

Add a line that says "C:\Program Files\Git\cmd" 

![GitPath](./images/SHgitpath.png)



### 7.0 - Getting the Motus Kiosk code project from Github

Log in as user = MOTUS_USER (or your intended username from above)

This and all other accompanying documentation assumes a particular Windows user account (username=MOTUS_USER) and project directory structure: C:\Users\MOTUS_USER\_KIOSK\Projects

In your Projects folder..  (e.g.  **C:\Users\MOTUS_USER\Projects**)

*You dont need to register for a github account to clone a repository but it can be extremely helpful to do so if you want to check for updates,  submit bug reports, add your custom html pages into GitHub  etc. (see https://github.com/)*

Open a command window such as Cmd.exe (windows)  or iTerm (macs) and type:

``` code
cd  C:\Users\MOTUS_USER\Projects      (or  cd ~/Projects for Macs)
git clone https://github.com/rschramm9/MOTUS_KIOSK_V7.git
```

Git may pop-up an authentication options window in which case you will need to register an account with GitHub . -- provide your git credentials via a web browser if asked. Once authenticated, the download should proceed along the lines of:

``` code
Cloning into 'MOTUS_KIOSK_V7'...
remote: Enumerating objects: 11, done.
remote: Counting objects: 100% (11/11), done.
remote: Compressing objects: 100% (10/10), done.
remote: Total 11 (delta 4), reused 5 (delta 1), pack-reused 0
Receiving objects: 100% (11/11), 13.99 KiB | 2.33 MiB/s, done.
Resolving deltas: 100% (4/4), done.
```

A complete copy of the repository should now be in subdirectory at: C:\Users\MOTUS\_USER\Projects\MOTUS_KIOSK_V7

### 8.0 - Your first test build

**8.1** Getting the project into RStudio.

- Run the RStudio IDE.  Once open, Click File \> New Project
- From the "New Project" popup, select "Existing Directory"

- "Browse" **INTO** the folder: C:\Users\MOTUS\_USER\Projects\MOTUS_KIOSK_7 and click "Open"

- After the  'FileOpen' dialog returns you to the wizard, Click "Create Project" button.

- Familiarize yourself with this diagram as you proceed to run the application in RStudio

![RStudio](./images/SH_RStudio.png)



##### 8.2 Check the initial startup.cfg

We need to create a file named startup.cfg in the MOTUS_KIOSK_V7 top level directory. We will make this using a template file in the MOTUS_KIOSK_V7 folder.

**8.2.1** Open Windows Explorer and navigate to the top-level project folder (MOTUS_KIOSK_V7),  find **startup.cfg.template** , right-click on it and select 'Copy'. Then right-click in the same folder and select "Paste".  Right-click again on the copied file, and select 'Rename' and name it startup.cfg.  The contents of the file should look similar to below.

```
KiosksPath="~/Projects/MOTUS_KIOSK_V7/kiosks"
StartKiosk="DEFAULT"
KioskCfgFile="kiosk.cfg"
```

NOTE: The '~' instructs R to open the kiosk *relative* to the logged in users home directory.

##### 8.3 Check for missing packages (Again!) 

- Notice the row of tabs on the RStudio IDE right-side panel approximately mid page.  Select the 'Files' tab and navigate and open the file  ***global.R***  and open it.

- Check at the top of the code Editor Panel for any warnings regarding several packages that may need still need to be installed... 

![Missing package warning](./images/SH_MissingPackage.png)


- Go ahead and click the "Install" and wait while it installs any more package dependencies. (This can take around 4 to 5 minutes....)


​	Note: see hints back in section 4.5 regarding getting packages to install.

​	Repeat checking for other packages still needing to be installed (if any) for these source code files:

- open and check file: ui.R

- open and check file: server.R

  (And now in the in the code/modules sub-folder....)

- open and check file: code/modules/receiverDeploymentDetections.R

- open and check file: code/modules/ReceiverDetections.R

- open and check file: code/modules/tagDeploymentDetails.R

- open and check file: code/modules/tagDeploymentDetections.R

##### 8.4 Ready to run !

Now close the tabs for all source code files **EXCEPT** global.R, ui.R and server.R

With one of those three files selected for view in the code window ( upper left quadrant), notice a green arrow labeled "Run App" should be visible in the upper quadrant 'file window' -click that.

After RStudio builds the app it should pop-up the app in its own browser window.

Watch for warnings or error in the Console Panel ( lower left quadrant). 

**Two other things to observe...**

1-When the app is running - on the Console tab will be a red stop-sign. Use that to halt the app to make changes or reload the config file etc

2-Just after the app starts up, if you scroll down thru the output in the Console tab, you will find:

"Listening on [http://127.0.0.1:####](http://127.0.0.1:####){.uri}". This is the temporary URL server and port that Shiny assigns. You may be curious to try cutting that URL to your clipboard and pasting it into any browser on any machine on your local network. It should work!

### 9.0 - Ready to make your own kiosk to customize

Next we will create a clone of the DEFAULT kiosk and give it your own name in your own folder.  

***This will be the kiosk you modify and run, customized with your own content and receivers etc.***

Do you have a name in mind?  Use whatever you like (*except no spaces or special characters -  underscore should be OK*).  I strongly suggest you keep it short.  Long names may cause you headaches later on.  I will use the name "customkiosk" here for documentation purposes.

**9.1** Decide where to keep your content. It can be anywhere however there are a couple obvious choices. The goal is to separate your customized site-dependent kiosk code from the repository code.

1. Best practice is someplace outside of the repository project such as the user's "Documents" folder. eg  C:/Users/MOTUS_USER/Documents. 

   - This keeps good separation and protection of your customized content from the files that came from the repository. 
   - This separtion greatly simplifies updates and bug fixes to the core kiosk code without affecting your personal kiosk content.
   - It has advantages if you want to use a code repository like github to maintain your personal kiosk content. 

2. You may prefer to add it to the MOTUS_KIOSK_V7/kiosks folder (along side where DEFAULT lives).

   - This is discouraged as it can make installing future updates and bug fixes etc more difficult.
   - This is convient if you are modifying the core kiosk R code using the IDE (something most users should not need to do).

   *I will assume in this documentation that you will use option 1*  (C:/Users/MOTUS_USER/Documents/kiosks)

**9.2** Open WindowsExplorer (or OSX Finder) and do a copy...

- Navigate to:  C:\Users\MOTUS\_USER\Projects\MOTUS_KIOSK_V7 and identify the folder named "kiosks"

- **"Copy" (right-click > copy) the entire subfolder folder "kiosks"** 

- Navigate to your MOTUS_USER\Documents\ folder

- "Paste" the copy

- Navigate *into* that new kiosks folder (C:\Users\MOTUS_USER\Documents\kiosks)

- Right-click the "DEFAULT" folder and rename it to a name of your choosing .e.g.  "mykiosk".

  If you have been following along with my conventions for names you should, you should now have a folder:  C:\Users\MOTUS_USER\Documents\kiosks\mykiosk
  
  

### 10.0 - Configuration

##### 10.1 - Re-Point the startup.cfg to run your new kiosk.

Now back in the RStudio IDE -  select the 'Files' tab again and navigate to the top-level project folder (MOTUS_KIOSK_V7) and find the startup.cfg you created earlier.  Open it in the editor.

- Change the KiosksPath to whatever folder path you used above. 
- Change the StartKiosk value from DEFAULT to whatever name you used above (step 9.1). Again we can use relative paths here since we are working as a local user in the IDE.

```
KiosksPath="~/Documents/kiosks"
StartKiosk="mykiosk"
KioskCfgFile="kiosk.cfg"
```

- Save it and close the Startup.cfg file ( dont forget the 'Save' !)

- Select the global.R file again and click 'Run app' button.  The app should run properly and if you scroll back in the console window and you should see a line like  "global KioskName:mykiosk" 

From now on, you will be running and working to customize your own copy of the kiosk.

***Do not modify anything in the DEFAULT template kiosk of the Project folder.***

##### 10.2 - Edit your kiosk.cfg file.

In your own kiosk directory (mykiosk)  is a file called kiosk.cfg.  It contains the default set of key/value pairs that do things like set the target motus receiver deployment(s), your icons , banner logos, main title etc.

Jump over to the top-level Project's documentation folder:  **2_CONFIGURATION_GUIDE_README.md** and set the parameters in your kiosk.cfg as described there. 

I suggest you initially change at least the top few items to see some immeadiate results... perhaps just the logo and the receivers and the administrator contact.   (If your reciever hasnt had any detections you might want to stick to the defaults for awhile)  (Copy your organizations logo to your kiosk's  www/images/logos folder)

Then restart the web application in Studio to verify the results.

#### Where to go from here?

1) If you havent completed all steps in  SETUP_FOR_WINDOWS_11.md or  SETUP_FOR_WINDOWS_10.md in the installation/windows/documents directory.  I recommend you do that next.

2. If you have completed the above you can proceed to: FINAL_DEPLOYMENT_FOR_WINDOWS.md  in the installation/windows/documents directory which you will do all of the things necessary to make this an auto-start, stand alone kiosk.

3. You can detour to top-level Project's  documentation/CUSTOMIZING_YOUR_KIOSK.md to give you kiosk your own colors, images, html content etc.

   

   ##### If you take the detour - dont forget to come back and complete 1 & 2 above!

   




