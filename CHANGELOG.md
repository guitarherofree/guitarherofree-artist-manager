# Changelog

To publish a release, add a `## x.y.z` section at the top with notes and push to main.

## 0.5.1
- **Orbit: production, visibility and expansion are now categories.** Each place or residency belongs to one of them, chosen with a Production / Visibility / Expansion switch on its row, in place of the three percentage sliders.
- The year line is colored by category, with a legend, so you can see how the year moves between production, visibility and expansion. **How the year splits** shows each category's months and share of the year, and which stays are in it.
- **Type the months.** Each place has a months box next to its slider. Type any amount up to 12 (say 1.25) or use the arrows for half-month steps. Residencies have a weeks box the same way.
- Totals round to the nearest quarter month, so a 4-week residency reads as 1 month.
- Stays you saved in 0.5.0 go into the category that had the biggest share. Change any of them with one click.

## 0.5.0
- **Orbit**, a new page under You, for planning where you spend the year. Lay out your places in travel order and see the year as one line, January to December, with where you'll be and when.
- Slide each place's months in half-month steps. Give a place the range you usually stay (say 6–8 months) and Manager tells you when you're outside it. **Fit to the Year** adjusts your places to add up to 12 months, keeps them inside their ranges, and puts any extra time on your home base.
- Each stay has three sliders for **production**, **visibility** and **expansion** that always add up to 100%. The page shows how the whole year divides between them, weighted by how long you're in each place.
- **Residencies**: add the program, host, location, status, application deadline and link. A residency can take its own time in the year or happen during another stay, in which case its weeks come out of that stay. Residencies you haven't heard back on still count, shown lighter, and you can put an application deadline on your task list.
- **Start with Mexico, Georgia, Berlin, New York and London** fills in your usual year to adjust from. Pick the plan's year and the month it starts in, and export it as Markdown.
- Page buttons no longer get squeezed by long page descriptions.

## 0.4.1
- The original app icon is back. Everything else from 0.4.0 stays the same.

## 0.4.0
- **A new look.** Manager has a calmer, more polished design: deep indigo with brass accents, serif titles, quieter cards, and colors that mean the same thing everywhere (green for done, brass for waiting, red for overdue or a problem). Dark mode gets its own matching colors.
- **Today** now opens with the date, a countdown to your next release with its progress and next step, four numbers at a glance, and a day-by-day “Coming up” list.
- The sidebar is grouped into Music, Promotion, People, You and Manager, with your artist name at the top.
- People get initials avatars and releases get colored cover tiles in their lists. Import, export and link checks in Coverage, Targets, Team and Contacts moved into a ••• menu next to the add button.
- Works better in smaller windows: pages no longer get pushed off the top of the window on short screens, tabs turn into a menu when there isn't room for them, and contact pages stack their cards instead of squeezing them.

## 0.3.0
- **Legacy**: a new page for planning what happens to your music if you can't look after it. Choose who would handle your catalog and a backup, note your will, trust and agreements and where each one is, list the accounts someone would need and where each sign-in is kept (never the password), write down where your masters, stems and session files are, and set out your wishes for the catalog, unreleased music, licensing and your name, image and voice.
- A readiness checklist shows what's left, and Manager reminds you to review the plan once a year (or as often as you choose).
- Print or export a letter for your executor or attorney with all of it, plus your releases with their codes and songwriter splits and where your royalties are collected.
- Legacy organizes things; it isn't legal advice. An estate attorney can turn it into a will or trust that counts.

## 0.2.1
- **Team** and **Contacts** are now separate pages in the sidebar. Team holds the people you work with, with what each one handles and a filter for check-ins that are due. Contacts holds everyone else, with the import options.
- Turning “Part of my team” on or off moves a person to the other page, and Manager takes you there.
- Links to a person from the Career Plan, Calendar, Coverage and Targets open the right page.

## 0.2.0
- First release published on GitHub. From now on Manager updates itself the same way as your other apps: it checks shortly after it opens and then daily, downloads new versions in the background, and installs them when you quit or click **Restart Now**. Check any time with **Manager › Check for Updates…**.
- **Targets**: publications, labels, radio shows, podcasts, playlists and festivals to pitch or keep an eye on, with how they take submissions, the people there, every pitch and piece of coverage, and a date to look again. Paste a website and Manager fills in the details. Includes a new label pitch.
- **Coverage**: save reviews, articles, interviews, premieres, radio plays, podcasts, video and mentions from a link, with a saved copy of the page, attachments, link checks, pull quotes for the press kit, and CSV import and export.
- Spotify editorial pitches, review requests, pitching several contacts at once, and importing contacts from the Contacts app, a vCard or a CSV.
- The app is now called **Manager**. Your data moves over from Artist Manager automatically.
- Install this version by hand once, because earlier builds can't update themselves to it. macOS asks again for access to Contacts and for notifications. Afterwards you can delete the old Artist Manager app; the ArtistManager folder in Downloads is no longer needed.

## 0.1.0
- First build, made on your Mac: onboarding and a career plan, Today, profile and brand, releases, press kit, email list, calendar, tasks, contacts, and approvals with an activity log and undo.
