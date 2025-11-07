#!/usr/bin/env fish
# This is a script to re-encode all jpegs and pngs into JXLs (losslessly)
# JXL is a more efficient format, therefore this saves space.

set trashdir "$(pwd)/original-images_$(date -I)"

function err -d 'prints the given error message and exits'
    set_color brred >&2
    printf "%s\n" "$argv" >&2
    set_color normal >&2
    exit 1
end

function info -d 'prints info as cyan into stderr, to enhance readability and avoid being hidden and used by redirection'
    set_color brcyan >&2
    printf "%s\n" "$argv" >&2
    set_color normal >&2
end

fd . ./ --type file -E "original-images_*" -L -e jpeg -e jpg -e png | tee /tmp/file_list
or err "failed to search for image"

if test -z "$(cat /tmp/file_list)"
    err "no compatible images found"
end

info

read -P "Confirm converting of preceding list of files? [y/N] " input
if not test "$(string lower -- $input)" = y
    exit
end

info

info "making trash directory at '$trashdir'"
if not mkdir "$trashdir"
    if path is -f "$trashdir"
        err "trash directory '$trashdir' is a file, cannot continue"
    end
end

info

info "batch processing images.."
parallel --ungroup -j16 -v -q --halt now,fail=1 -a /tmp/file_list cjxl -e 10 --num_threads=0 --lossless_jpeg=1 -d 0 "{}" "{.}.jxl"
or err "failed to batch process images"

info

info "trashing old images.."
parallel --ungroup -j16 -v -q --halt now,fail=1 -a /tmp/file_list mv -vt "$trashdir" "{}"
or err "failed to trash old images"

info

set total_original 0
set total_jxl 0
info "checking resulting space savings.."
for i in $(cat /tmp/file_list)
    set original $(du -b "$trashdir/$i" | cut -f 1)
    set jxl $(du -b "$(path change-extension 'jxl' "$i")" | cut -f 1)

    set total_original $(math "$total_original+$original")
    set total_jxl $(math "$total_jxl+$jxl")
end
info "$(math $total_original/1000000)MB -> $(math $total_jxl/1000000)MB"

info

if rmdir "$trashdir" 2>/dev/null
    info "removed empty trash directory at '$trashdir'"
else
    read -P "Delete original images in '$trashdir' now? [y/N] " input

    if test "$(string lower -- $input)" = y
        rm -rv "$trashdir"
    end
end
