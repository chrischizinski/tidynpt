# a download that doesn't match the release is never cached

    Code
      get_tracker()
    Condition
      Error in `tracker_path()`:
      ! Couldn't download a usable NORC archive for 2025.
      i Source: <https://example.org/archive.zip>.
      i If you have the ZIP, supply its local file path with `path`.
      Caused by error in `tracker_path()`:
      ! The download doesn't match the published 2025 archive.
      i NORC may have revised the file, or the transfer was incomplete.

