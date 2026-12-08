# Guessing Game

A phone friendly classroom guessing game. Students submit a student number and guess for a selected round. The instructor results screen separates a limited public view from private instructor details.

## One time setup

1. Create a free Supabase project for the class.
2. In Supabase, open **SQL Editor**, paste and run [supabase/schema.sql](supabase/schema.sql). If the database was already set up, run the updated script again to add the name fields and previous average display, and restrict instructor access to the designated account.
3. In **Authentication → Users**, create the instructor account. Keep public sign ups disabled.
4. Copy the instructor account's UUID from **Authentication → Users**. In **SQL Editor**, run `insert into public.instructors (user_id) values ('AUTH_USER_UUID');` after replacing `AUTH_USER_UUID` with that UUID.
5. In **Project Settings → API**, copy the Project URL and the public anon key.
6. Edit the two constants near the bottom of [index.html](index.html), replacing `YOUR_SUPABASE_PROJECT_URL` and `YOUR_SUPABASE_ANON_KEY`.
7. In the repository, open **Settings → Pages**, choose **GitHub Actions** as the build and deployment source. The included workflow will publish the site from the main branch.
8. Wait for the Pages workflow to finish. Share the published site address with students. Sign in through the Instructor tab, create a round, and leave it active while students submit.

The anon key is intended for use in a public web page. The database policies restrict students to viewing active round names and submitting guesses. Students cannot read submissions. Only the instructor UUID added to `public.instructors` can manage rounds or view results. Do not enable public account sign ups.

## In class

Students choose the round, enter their first name, last initial, student ID, and guess, then submit. Each student ID can be used once per round. The same ID can be used in later rounds. Every round uses the same guess entry. Naming a round “Round 4” or “Round 5” automatically turns on the previous averages display.

When creating or editing a round, the instructor can turn on **Show earlier round averages to students**. The student page places earlier closed round averages under **Knowledge from previous rounds**. A read only **Expected average** box shows the mean of those earlier round averages as a reference. Students still enter their own guess. Individual guesses and student IDs remain private. The instructor can close a round and switch between two results views. The public results show the winning student's first name and last initial. The private instructor view shows the round average, two thirds of the average, student IDs, every submitted guess, and the distance from the target. The CSV includes the private details. Each round is analyzed independently.

The winning target is two thirds of the mean of the submitted guesses. If multiple guesses are equally close, all tied students are shown.

## Data

Each submission stores the round, first name, last initial, student ID, guess, and submission time in your Supabase project. Older submissions made before the name fields were added may have blank names. The site uses WMU brown, gold, and white from the university's [color guide](https://wmich.edu/marcom/creative/visual-identity/color-guide). This is a classroom activity tool, not an official gradebook. Remove test submissions or delete the project when you no longer need the data.
