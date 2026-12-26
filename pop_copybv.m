% pop_copybv - copy a Brain Vision file set and updates the appropriate
% file names (DataFile and MarkerFile lines) in .vhdr (or .ahdr) and .vmrk
% (or .amrk) files with a new file name. The copy keeps the data file's
% extension. It first tries DataFile from the header, then <header name>.eeg.
% If neither exists, it looks in the DataFile folder for a unique match
% to the full filename, ignoring case.
% 
% Usage:
%   >> [com] = pop_copybv();   % a window pops up for input file and output files
%   >> [com] = pop_copybv(hdr_file);   % a window pops up for outputfile
%   >> [com] = pop_copybv(hdr_file, outputfile);   % no window pops up
%
% Inputs:
%   hdr_file      - vdhr_file to copy
%   outputfile     - new file name (including path if different than pwd,
%                    extension is ignored, but best to use .vhdr)
%
% Author: Joshua Koen, University of Notre Dame

% Copyright (C) 2019, Joshua Koen (jkoen@nd.edu)
%
% This program is free software; you can redistribute it and/or modify
% it under the terms of the GNU General Public License as published by
% the Free Software Foundation; either version 2 of the License, or
% (at your option) any later version.
%
% This program is distributed in the hope that it will be useful,
% but WITHOUT ANY WARRANTY; without even the implied warranty of
% MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
% GNU General Public License for more details.
%
% You should have received a copy of the GNU General Public License
% along with this program; if not, write to the Free Software
% Foundation, Inc., 59 Temple Place, Suite 330, Boston, MA  02111-1307  USA

function com = pop_copybv( hdr_file, outputfile )

% initialize com
com = '';

% handle vhdr_file
if nargin < 1
    [hdr_file, hdrpath] = uigetfile2({'*.vhdr;*.ahdr'}, 'Select Brain Vision a/vhdr-file - pop_copybv()');
    if isempty( hdr_file ), return; end
    hdr_file = fullfile(hdrpath,hdr_file); % Remove extension
end

% Handle output file (Removes dot extension)
if nargin < 2
    [outputfile, outputpath] = uiputfile('*', 'Output file');
    if isempty(outputfile), return; end    
    outputfile = fullfile(outputpath,outputfile);
end

% Determine extensions
[hdrpath, hdr_file, hdr_extension] = fileparts(hdr_file); 
[outputpath, outputfile] = fileparts(outputfile);

% Determine marker extension
switch hdr_extension
    case '.vhdr'
        mrk_extension = '.vmrk';
    case '.ahdr'
        mrk_extension = '.amrk';
    otherwise
        error(['Only vhdr and ahdr files are handled: extension ' hdr_extension ' not recognized.'])
end

% Locate all three input files before creating any output
hdrfile_in = fullfile(hdrpath, [hdr_file hdr_extension]);
mrkfile_in = fullfile(hdrpath, [hdr_file mrk_extension]);
if exist(hdrfile_in, 'file') ~= 2
    error('pop_copybv:fileNotFound', 'Header file not found: %s', hdrfile_in);
end
if exist(mrkfile_in, 'file') ~= 2
    error('pop_copybv:fileNotFound', 'Marker file not found: %s', mrkfile_in);
end

datafile = bv_datafile(hdrfile_in);
datafile_in = fullfile(hdrpath, [hdr_file '.eeg']);
if ~isempty(datafile)
    datafile = fullfile(hdrpath, datafile);
    if exist(datafile, 'file') == 2
        datafile_in = datafile;
    elseif exist(datafile_in, 'file') ~= 2
        [folder, name, ext] = fileparts(datafile);
        files = dir(fullfile(folder, '*'));
        matches = files(~[files.isdir] & strcmpi({files.name}, [name ext]));
        if numel(matches) ~= 1
            error('pop_copybv:fileNotFound', 'Data file not found: %s or %s', datafile, datafile_in);
        end
        datafile_in = fullfile(folder, matches.name);
    end
elseif exist(datafile_in, 'file') ~= 2
    error('pop_copybv:fileNotFound', 'Data file not found: %s', datafile_in);
end
[~, dat_name, dat_extension] = fileparts(datafile_in);

% Open input hdr and mrk files for reading
[vhdr_in, close_hdr_in] = bv_openfile(hdrfile_in, 'r');
[vmrk_in, close_mrk_in] = bv_openfile(mrkfile_in, 'r');

% Open output paths for writing
[vhdr_out, close_hdr_out] = bv_openfile(fullfile(outputpath, [outputfile hdr_extension]), 'w');
[vmrk_out, close_mrk_out] = bv_openfile(fullfile(outputpath, [outputfile mrk_extension]), 'w');

% File output names for .vhdr
DataFile = [ outputfile dat_extension ];
MarkerFile = [ outputfile mrk_extension ];

% Update header header
disp('pop_copybv(): copying and updating header file');
while ~feof(vhdr_in)
    this_line = fgetl(vhdr_in);
    this_line = bv_text_catcher(this_line, DataFile, MarkerFile);
    fwrite(vhdr_out,sprintf('%s\n',this_line));
end

% Update vmrk file
disp('pop_copybv(): copying and updating marker file');
while ~feof(vmrk_in)
    this_line = fgetl(vmrk_in);
    this_line = bv_text_catcher(this_line, DataFile, MarkerFile);
    fwrite(vmrk_out,sprintf('%s\n',this_line));
end

% Copy the data file
disp(['pop_copybv(): copying data file ' dat_name dat_extension]);
copyfile(datafile_in, fullfile(outputpath, DataFile));

% update com
com = sprintf('pop_copybv( ''%s'', ''%s'' );', ...
    hdrfile_in, fullfile(outputpath, [outputfile hdr_extension]) );

function out_text = bv_text_catcher(in_text, DataFile, MarkerFile)
    % bv_text_catcher() - checks information in a line of text from a .vhdr or
    % .vmrk file for the DataFile= or MarkerFile= lines to update them
    % appropriately.
    %
    % Usage:
    %   >> bv_text_catcher(in_text,DataFile,MarkerFile);   % a window pops up
    %   >> EEG = pop_writebva(EEG, filename);
    %
    % Inputs:
    %   in_text    - line of text to evaluate for presence of 'DataFile=' or
    %                'MarkerFile='
    %   DataFile   - String for the new DataFile name to save in the .vhdr and
    %                .vmrk files. should only be file name and extension (no
    %                path).
    %   MarkerFile- String for the new DataFile name to save in the .vhdr file.
    %               Should only be file name and extension (no path).
    
    % Error Check
    if ~ischar(in_text) || ~ischar(DataFile) || ~ischar(MarkerFile) || nargin < 3
        error('bv_file_catcher requires string inputs for in_text, DataFile, and MarkerFile');
    end
    
    
    if strncmpi(strtrim(in_text), 'DataFile=', 9) % DataFile replace
        out_text = sprintf('DataFile=%s', DataFile);
    elseif strncmpi(strtrim(in_text), 'MarkerFile=', 11) % MarkerFile replace
        out_text = sprintf('MarkerFile=%s', MarkerFile);
    else % Otherwise simply pass it in
        out_text = in_text;
    end

end


end % of function

function datafile = bv_datafile(hdrfile)
    % Read only DataFile, since readbvconf can fail on blank lines in Octave.
    datafile = '';
    [fid, cleanup] = bv_openfile(hdrfile, 'r');
    this_line = fgetl(fid);
    while ischar(this_line)
        this_line = strtrim(this_line);
        if strncmpi(this_line, 'DataFile=', 9)
            datafile = this_line(10:end);
            return
        end
        this_line = fgetl(fid);
    end
end

function [fid, cleanup] = bv_openfile(filename, mode)
    [fid, message] = fopen(filename, mode);
    if fid == -1
        error('pop_copybv:openFailed', 'Cannot open %s: %s', filename, message);
    end
    cleanup = onCleanup(@() fclose(fid));
end

