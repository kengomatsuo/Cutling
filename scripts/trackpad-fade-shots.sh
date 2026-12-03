#!/bin/bash
# A device-queue job: films TrackpadFadeFilmUITests through scripts/film-shots.sh, since the run's video skips the frames
# where both keyboards go blank. APPEARANCE=dark and PREDICTIVE=off as film-shots.sh takes them.
exec "$(cd "$(dirname "$0")" && pwd)/film-shots.sh" TrackpadFadeFilmUITests
