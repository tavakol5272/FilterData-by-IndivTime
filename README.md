# Filter Data by Indiv Time

MoveApps

Github repository: *[github.com/movestore/FilterData-by-IndivTime](https://github.com/movestore/FilterData-by-IndivTime)*

## Description
Selects a time section of each track: the first or last specified duration of each track, all locations from or until a specified timestamp, all locations between two timestamps, or a custom time range per track uploaded as a table. The data can be filtered to the selected time sections, or all locations can be kept and annotated with the attribute `in_time` ('in'/'out'). Optionally creates an editable table with the first and last timestamp of each track.

## Documentation
This App keeps only the part of each track that falls within a chosen time period, for example the first weeks after tagging, a particular season, or a different period for each animal.

The period can be the same length of time at the start or end of every track, from or until a fixed date, between two fixed dates, or set individually for each track in an uploaded table. Instead of removing the other locations, the App can also keep all locations and mark each one as inside or outside the selected period. To prepare such a table, the App can create one with the first and last date of every track, which can be edited and uploaded again.

### Application scope
#### Generality of App usability
This App was developed for any taxonomic group.

#### Required data properties
The App should work for any kind of location data.

### Input type
`move2::move2_loc`

### Output type
`move2::move2_loc`

### Artefacts
`track_time_table.csv`: only created if `Create editable time table` is selected. A csv file with one row per track of the input data and three columns: track ID, timestamp of the first location and timestamp of the last location of the track, in the format `YYYY-MM-DDTHH:MM:SSZ` (UTC, e.g. `2014-08-03T02:01:23Z`). The column names are taken from the settings `Track ID column name`, `Start timestamp column name` and `End timestamp column name`, so the table can be edited and uploaded directly in the mode 'Custom time range per track'.

### Settings
`Time selection mode` (mode): How the time section of each track is chosen. Default: First duration of each track. Options:

1. First duration of each track: e.g. the first 3 months of each track.
2. Last duration of each track: e.g. the last 3 months of each track.
3. From a timestamp to track end: e.g. from 2021-03-15 onwards.
4. From track start to a timestamp: e.g. up to 2023-07-20.
5. Between two timestamps: e.g. from 2023-05-01 to 2023-07-01, the same for all tracks.
6. Custom time range per track: a separate start and end for each track, given in the `Custom time table`.

`Duration` (duration): Only for modes 1 and 2. Length of the time section, counted from the first or back from the last location of each track. Must be larger than 0; a whole number for months and years. Default: none.

`Duration unit` (duration_unit): Only for modes 1 and 2. Options: `hours`, `days`, `weeks`, `months`, `years`. Months and years are calendar periods (e.g. 15 Jan + 3 months = 15 Apr). Default: `days`.

`Start timestamp` (start_time): Only for modes 3 and 5. Locations at or after this time (UTC) are kept. Default: none.

`End timestamp` (end_time): Only for modes 4 and 5. Locations at or before this time (UTC) are kept. Default: none.

`Custom time table` (custom_table): Only for mode 6. A .csv file with one row per track and three columns: track ID (must match the data), start and end timestamp in UTC. Recommended format: `YYYY-MM-DDTHH:MM:SSZ`, as in `track_time_table.csv`; other common formats, including Excel's, are also read. An empty start or end means the first or last location of the track; a date-only end includes the whole day. Default: no file.

`Track ID column name` (track_col): Column with the track IDs in the custom table and in `track_time_table.csv`. Default: `track_id`.

`Start timestamp column name` (start_col): Column with the start timestamps in the custom table and in `track_time_table.csv`. Default: `start_timestamp`.

`End timestamp column name` (end_col): Column with the end timestamps in the custom table and in `track_time_table.csv`. Default: `end_timestamp`.

`Create editable time table` (create_table): If selected, creates the artefact `track_time_table.csv`. Default: `false`.

`Filter data or annotate` (filter): `Filter`: the data are filtered to the selected time section of each track. `Annotate`: all locations are returned with the added attribute `in_time`: `in` for locations in the selected time section, `out` for all others, and `NA` for locations without a timestamp. Default: `Filter`.


### Changes in output data
**Filter (default):** The App filters the input data to the selected time section of each track, start and end included. Tracks without locations in their time section are removed. No columns are added or changed.

**Annotate:** All locations are kept and the attribute `in_time` is added: `in` for locations in the selected time section (start and end included), `out` for all others (including tracks missing from the custom table), and `NA` for locations without a timestamp. An existing attribute `in_time` is overwritten with a warning.

### Errors and null handling
**Missing or invalid settings:** The App stops with an error if a setting required by the selected mode is missing or invalid (e.g. no duration, 1.5 months, an unreadable timestamp). Settings not used by the selected mode are ignored. Empty column name settings fall back to their defaults.

**Start after end:** If a start is after its end (mode 5 or in the custom table), the App swaps them with a warning.

**Custom table:** The App stops with an error if no table is uploaded, if a named column is missing, if a track ID appears more than once, or if a timestamp cannot be read (the error lists these values). Dates with `/` are read as month/day/year; values that look like day/month/year stop the App, and values that could be read both ways are listed in a warning. Track IDs not in the data are ignored, and tracks missing from the table are removed, both with a warning.

**Editing the table in Excel:** Excel may change the timestamp format, remove the seconds, or save with `;` as separator (European settings). Missing seconds give a warning; a `;` separator makes the App stop. Check the file in a text editor before uploading, and save it as comma-separated csv.

**Input data:** Locations without a timestamp are removed with a warning (annotate: kept with `in_time = NA`).

**No data:** If no location has a valid timestamp or lies in the selected time range(s), the App returns NULL with a warning. In annotate mode all locations are returned instead, with `in_time = 'out'` (or `NA` if no location has a timestamp).

### Technical details
- Each track is processed separately, using `move2::mt_track_id()` and `move2::mt_time()`.
- In filter mode the output is a row subset of the input, so order, projection and attributes are unchanged. In annotate mode only the event attribute `in_time` is added.
- Months and years are added with the `lubridate` operators `%m+%` / `%m-%` (e.g. 31 Jan + 1 month = 28/29 Feb).
- Timestamps in the custom table are recognised by fixed patterns rather than guessed, so ambiguous dates are reported.
- The logs show the selected time range and the number of kept locations for each track.
