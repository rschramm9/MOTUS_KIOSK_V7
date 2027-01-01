# Tips, Tricks and Maintenance for Motus Kiosk

### For the MOTUS Nature Center Kiosk App V7.x

### Who do I talk to?

-   Owner/Originator: Richard Schramm - [schramm.r@gmail.com](mailto:schramm.r@gmail.com){.email}

### 1.0 - One Kiosk Monitoring Multiple Motus Receivers

A single kiosk can monitor one or many receivers. Users select which receiver to display data from in the dropdown menu in the upper-right corner. See Configuration_Guide Section 2.1

### 2.0 - Manage different configurations of a Kiosk 

A single kiosk can have multiple kiosk.cfg files - e.g. one for the local computer running a locked down display and another for a web deployed version for the same kiosk app. 

- Naavigate to where your current kiosk.cfg file is, Just a copy it and give it a different name.  
- Modify it as needed
- Edit the top-level startup.cfg file to point to the new .cfg file

### 3.0 - Manage Multiple Kiosks

You may be responsible for kiosks at different sites or locations that have different look&feel or content.  

The best way to manage this is to keep all of the site-specific content in (logos, images, html pages etc) in a folder like yourusername/Documents/kiosks.

Create that directory, then copy the 'kiosks'  folder from the the R Project directory to it.

Then point the startup.cfg file to whichever one you want to run at any given time.

### 4.0 - Remove wild points, false or ambiguous detections or "Test Tags"

#### 4.1 The 'ignore files'

Each kiosk instance has three files in the MOTUS_KIOSK/kiosks/*kioskname*/data/ignoredetections folder. See the DEFAULT kiosk for examples at MOTUS_KIOSK/kiosks/DEFAULT/data/ignoredetections

For a specific tag that we want to block anywhere it is detected see file:  **ignore_by_tag.csv**  The common use case for this would be a known "TestTag"  that we dont ever want to show the user.

For individual detections of a tag that we want to block if seen at a receiver, use **ignore_by_tag_receiver.csv**  The common use case for this would be the Motus "ambiguous detection"  case where there are two tags out in the world with the same ID. Typically this will stand out on the maps as detections from a tag on receivers on the west coast that suddenly makes jumps to one or more receivers on the east coast.

For individual detections of a tag at a receiver on a specific date see **ignore_by_tag_receiver_date.csv**    The common use case for this would be "false detections"  case where a receiver thinks it has seen a tag more-or-less by chance from some local radio noise source at the same frequency.  If you start getting many of these for a tag then you may be actually be seeing an "ambigous detection"  You may consider block them all regardless of date by using the "ambiguous detections" filter described above

In case you detect a tags at your local receiver, and the flight map of those tags show frequent wild detections from known very noisy receiver, you may want to block that remote receiver.  See **ignore_by_receiver.csv**



### 5.0 - Suspect Detections Filter

Suspect detections filter never worked well. It was depercated in Version 6 and removed in Version 7



### 6.0 - How to Cleanup Data Cache

If a kiosk has its EnableWriteCache set to 1 (default) ,  recently retrieved detection data are stored in a local cache to reduce calls out to motus.org.  These can grow old and you may want to purge them after some period to recover space.   Each kiosk instance has its own data cache.  Cached files are in the data/cache subdirectory of wherever your kiosk folder is stored (eg.  /Users/MOTUS_USER/Documents/kiosks/*kioskname*/data/cache ).  They all end in name .Rda  It is always completely safe to delete any or all of them.



### 7.0 - BuildCache.R

The kiosk app utilizes a data cache to improve performance by storing recent data requests in a local file. If data cached on disk is older than the age threshold set in the kiosk.cfg file, fresh data is requested from motus.org.  Some sites are frequented by birds with frequent tag burst rates or significant residence times that can make the motus.org data request take 30-45 seconds or more to load.  This can make the user interface frustrating to use.

One approach to consider to improve responsiveness is to build a subset of the most recently detected tags for each receiver in your kiosk.cfg.  If you build the cache late at night and set the cache maximum age to 24 hrs then cached data will always be available and up-to-date within last 24 hrs.

***WARNING: Over-use of BuildCache may result in restrictions or a block placed on your kiosk's access to data.***  

BuildCache setup is different between MSWindows and linux variants such as Raspberry Pi 5 

See the folder:  installation/<platform>/documentation for the BUILDCACHE.md file that matches your platform
