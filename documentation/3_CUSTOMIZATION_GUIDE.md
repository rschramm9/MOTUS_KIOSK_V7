# CUSTOMIZING YOUR KIOSK CONTENT

### Build the Motus Kiosk web app

### Who do I talk to?

-   Owner/Originator: Richard Schramm - [schramm.r@gmail.com](mailto:schramm.r@gmail.com){.email}

- Please let me know if you experience problems or have questions. I am happy to try and help.

- *Also please let me know if you use the system!*  I would love to compile a list of locations where the app has been deployed!

  

### 1.0 - Introduction

**This** document is a guide on how to customize your own MOTUS_KIOSK with your own logos, colors, look and content 

There is also a companion document that describes all of the available kiosk configuration parameters  - the CONFIGURATION_GUIDE_README.md which is found in the top-level Project's documentation directory

***Do not modify anything in the DEFAULT template kiosk of the Project folder.***  Always make sure you are working on your own renamed copy inside your Documents/kiosks directory that you created in Step 9 of WINDOWS_START_HERE.md



### 11.0 - Configure your own "Home" tab content

The descriptive content that appears in the in the main page body when ever the "Home" tab is open comes from a language dependent .html file.

**WARNING:** Teaching html document structure is beyond the scope of this documentation. Be careful to maintain correct opening and closing html tags as described below and verify that your changes render correctly in an html browser such as firefox or chrome before replacing the existing files.

**Homepage HTML files are found in your kiosk's  www/homespages subdirectory.** If you followed instructions that would be your Documents folder at kiosks/<customkiosk>/www/homepages

I suggest you at minimum modify the page title from "Default Homepage for a Generic Motus Data Kiosk" to something more relevant to you so you have a good visual cue your looking at the correct homepage.

There will be one file for each language that the application supports - currently: English, Spanish and French. 

- Begin by **copying** the default english file from *default_homepage_en.html* to *customkiosk_homepage_en.html* (or name of your choice)
- Place any images you intend to use into the www/homepages/homepage_images folder.
- Open the new html file with either an html editor or a plain text text editor.  Any standard text editor (eg Notepad) can be used as the text within these pages is relatively simple to identify.  (An html editor can be useful if you are new to editing html).  Or an editor with color "syntax highlighting" can help identify the content needing modification  (see Figure 1.)

 ![Figure1](./images/SH_EditHomepage.png)

- Carefully work through the document replace any content within standard html 'tags'. (eg <div> </div>div or <p></p> tags.

- Link to your own images in the homepages/homepage_images directory by modifying the image links <img> in the html file to point to the correct images.

- *Someplace visible in your kiosk you **must** give proper credit to the Motus folks and Birds Canada and should include a statement regarding Acceptable Use.* I have chosen to put that in the section "Credits" on the "Home" screen.

- Save your edited file.

- You can easily check your work as you go by opening the file in any web browser. 

- Once you are satified with your new page (using a browser to check)  you need to make files for the other languages your support (ge. _es.html, _es,html files) as described in **Appendix 1**  of this document.

- Test all newly translated files by opening in a web browser.

- Finally - **make sure to set the correct filenames in your kiosk.cfg configuration file.**   Then retest using the kiosk application.

  

### 12.0 - Configure your own "Species" tab content

*It is up to you if you want to work on creating your own species page content at this point. You can easily delay this task and jump to configuring windows to autostart and run the application as a locked-down kiosk.*

The descriptive content that appears in the in the in the "Species" tab when ever a new animal is selected comes from a language dependent .html file in the project sub-directory www/speciespages.

**WARNING:**  *when creating species content, it is your responsibility to be sure you have legal permission to use all images, maps and text you incorporate. Be sure to give proper credit for anything you use. Most content taken from the web is protected by copyright or other terms of use.  Many favorite birding sites such as Audubon, EBird and Cornell have prohibitions against repurposing (or reposting) their images and content.  If you cant find and document a clear statement that you have the permission to use - don't use it.*

There should be several files for each species you want to describe - one in each language you wish to support.  
Notice that the filenames must all begin with "species_"  and end with the same pattern for the supported languages (eg.  _en.html, _fr.html, _es.html )

The file name choice here is critical. The software builds a compacted lowercase filename using the motus plain english species name field.
 All special characters (~!@#$%^&*(){}+:"<>?,./;'[]-=) and any white space are removed.  The program builds the filename string by adding the leading "species"  and the trailing "_en.html" and then tries to match that to a file in the speciespages directory.  

So motus detections of an  "American Robin" will match to a file  named "species_americanrobin_en.html" for English and "species_americanrobin_en.html" in Spanish etc.

Similarly a motus species name of "Swainson's Trush" compacted and formatted become filename of "species_swainsonsthrush_en.html"   (or _es.html and _fr.html for other languages)

A motus species name of "Eastern Whip-poor-will" compacted and formatted become filename of "species_easternwhippoorwiil_en.html" (or _es.html and _fr.html for other languages)

**Species HTML files are found in your kiosk's  www/speciespages.**

To add your own species files:

- Copy ***one*** of the existing species pages to be used as a template for the new species. For example to make a new page for a Swainson's Thrush, copy *species_americanrobin_en.html* to *species_swainsonsthrush_en.html* (if you prefer to work in French or Spanish, use the _fr or _es file)
- Place any images you intend to use into the www/speciespages/species_images folder
- Open the html file with either an html editor or a plain text text editor.  () An html editor can be useful if you are new to editing html).   Or any standard text editor (eg Notepad) can be used as the text within these pages is relatively simple to identify. However an editor with color "syntax highlighting" can help identify the content needing modification (see Figure 2.) 
  ![Figure2](./images/SH_EditHtml.png)
- Carefully work through the document replace any content within standard html 'tags'. (eg <div> </div>div or <p></p> tags.
- Link to your own images in the speciespages/species_images directory by modifying the image links <img> in the html file to point to the correct images.
- Save your edited file following the filename pattern described above.
- You can easily check your work as you go by opening the file in any web browser. 
- Once you are satified with your new page (using a browser to check)  you need to make files for the other languages your support (ge. _es.html, _es,html files) as described in **Appendix 1**  of this document.

-  Finally test all new files by opening in a web browser, then retest using the kiosk application.


​    

### Appendix 1 - Translating HTML

After you are satified with your new page in your chosen language (using a browser to check)  you need to make files for any other languages you support (e.g.   _es.html,  _es.html )

- Copy the html file you wish to translate to make one each for the other languages  The files will still be in english at this point - but with a new filenames indicating the language you will translate to: some_page_en.html is copied to both some_page_fr.html and some_page_es.html

- If you have an "html page translation application" you can use it to translate each file. 

- Otherwise, you will need to manually translate each file using a free tool such as Goodle Translate

   (http://translate.google.com)

  - Open the just-coped file(s) in an html or plain text editor.

  - Work your way through the file tag by tag or in small sections by selecting and copying the translatable text content and pasting into Google Translate.  

  - Set the target translation language and then then select the translated content and copy (select,copy and paste ) it back into the html file in place of the original English content.

  - When finished with the entire document - save the translated html and then test by opening it in any browser.

  - Repeat for any additional files in other languages.

