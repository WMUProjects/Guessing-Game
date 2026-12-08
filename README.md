# Guessing Game

A phone friendly classroom guessing game. Students submit a student number and guess for a selected round. The instructor results screen separates a limited public view from private instructor details.

## One time setup

1. Create a free Supabase project for the class.
2. In Supabase, open **SQL Editor**, paste and run [supabase/schema.sql](supabase/schema.sql). If the database was already set up, run the updated script again to add the new round settings, calculation field, and public average function.
3. In **Authentication → Users**, create the instructor account. Keep public sign ups disabled.
4. In **Project Settings → API**, copy the Project URL and the public anon key.
5. Edit the two constants near the bottom of [index.html](index.html), replacing `YOUR_SUPABASE_PROJECT_URL` and `YOUR_SUPABASE_ANON_KEY`.
6. In the repository, open **Settings → Pages**, choose **GitHub Actions** as the build and deployment source. The included workflow will publish the site from the main branch.
7. Wait for the Pages workflow to finish. Share the published site address with students. Sign in through the Instructor tab, create a round, and leave it active while students submit.

The anon key is intended for use in a public web page. The database policies restrict students to viewing active round names and submitting guesses. Students cannot read the submissions. Only an authenticated instructor can see results. Do not enable public account sign ups.

## In class

Students choose the round, enter their first name, last initial, and student ID, then submit. Each student ID can be used once per round. The same ID can be used in later rounds. Standard rounds ask students to enter a guess. For Rounds 4 and 5, entering the round name as “Round 4” or “Round 5” automatically selects expected average mode and turns on the previous averages display. Students enter their expected average, see two thirds calculated to two decimal places, and submit that calculated value as their guess. The instructor can also choose either setting manually.

When creating or editing a round, the instructor can turn on **Show earlier round averages to students**. The student page then displays averages from earlier closed rounds, along with two thirds of each average. Individual guesses and student IDs remain private. The instructor can close a round and switch between two results views. The public results show the round average, two thirds of the average, and the winner's first name and last initial. The private instructor view also shows student IDs, expected averages when applicable, every submitted guess, and the distance from the target. The CSV includes the private details. Each round is analyzed independently.

The winning target is two thirds of the mean of the submitted guesses. If multiple guesses are equally close, all tied students are shown.

## Data

Each submission stores the round, first name, last initial, student ID, guess, expected average when applicable, and submission time in your Supabase project. Older submissions made before the name fields were added may have blank names. The site uses WMU brown, gold, and white from the university's [color guide](https://wmich.edu/marcom/creative/visual-identity/color-guide). This is a classroom activity tool, not an official gradebook. Remove test submissions or delete the project when you no longer need the data.
