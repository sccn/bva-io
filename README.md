# BVA-io for Brain Vision Analyzer format

This repository is a plugin for EEGLAB to import/export
Brain Vision Analyzer EEG data files.

# Version history
v1.78 - Exporting epoched data writes the "Time 0" marker in every epoch when time zero falls between two samples and event times are rounded

v1.77 - Copy and Rename uses the data file named in the header (.dat, .eeg or other) and keeps its extension and all markers; exporting continuous data no longer adds an empty event at sample 1

v1.76 - pop_loadbva explains why a MATLAB file is not a Brain Vision Analyzer export and which import function to use; channel labels are kept when a data channel is not listed in Channels

v1.75 - Minor fix to write files containing "." characters

v1.74 - Avoid crashing when marker file is empty

v1.73 - Writing data now in MULTIPLEXED format as a new option; show warning when VMRK file is missing

v1.72 - Avoid crashing when event file is absent

v1.71 - Allow to import .ahdr files

v1.7 - Better handling of VMRK and EEG file non-consistant witht the header VHDR file; allow empty marker info section; allow importing truncated binary file
