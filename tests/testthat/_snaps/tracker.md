# columns without a readable name keep NORC's name and are reported

    Code
      data <- get_tracker(path = csv, names = "readable")
    Condition
      Warning:
      Some columns have no readable name and keep NORC's name.
      i Columns: MY_FLAG.

---

    Code
      suppressWarnings(get_tracker(path = csv, names = "readable"))
    Condition
      Error in `get_tracker()`:
      ! Readable column names would not be unique.
      x Clashing names: fish_2025.
      i Use `names = "source"` for this file.

# lower-case names refuse to merge columns that differ by case

    Code
      get_tracker(path = path, names = "lower")
    Condition
      Error in `get_tracker()`:
      ! Lower-case column names would not be unique.
      x Clashing names: age.
      i Use `names = "source"` for this file.

# an unknown reserved option is rejected

    Code
      get_tracker(path = "unused.zip", reserved = "drop")
    Condition
      Error in `get_tracker()`:
      ! `reserved` must be one of "na" or "keep", not "drop".

# ZIP imports allow a specific member to be selected

    Code
      get_tracker(path = archive)
    Condition
      Error in `tracker_member()`:
      ! The ZIP contains multiple supported data files.
      i Set `member` to an exact archive member: 'a.csv' and 'b.csv'.

# a failed download tells users how to open a local archive

    Code
      get_tracker()
    Condition
      Error in `tracker_path()`:
      ! Couldn't download a usable NORC archive for 2025.
      i Source: <https://www.norc.org/content/dam/norc-org/datasets/NORC_TRACKER_PUF_2026.zip>.
      i If you have the ZIP, supply its local file path with `path`.
      Caused by error in `utils::download.file()`:
      ! Simulated network failure.

# an unreadable ZIP identifies the archive and supported formats

    Code
      get_tracker(path = archive)
    Condition
      Error in `tracker_zip_entries()`:
      ! Couldn't open 'broken.zip' as a ZIP archive.
      i Check that the ZIP is intact or download a fresh copy from NORC.
      Caused by error in `utils::unzip()`:
      ! zip file 'broken.zip' cannot be opened

# an unsupported year is rejected before any file is read

    Code
      get_tracker(year = 2019, path = "unused.zip")
    Condition
      Error in `get_tracker()`:
      ! `year` must be a single supported participation year.
      i Available years: 2025.

