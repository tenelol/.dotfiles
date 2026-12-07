function agent-view --description 'Watch the virtual desktop of an agent VM'
    set -l vm agent-main
    switch "$argv"
        case '' main agent-main
        case sub agent-sub
            set vm agent-sub
        case '*'
            echo 'Usage: agent-view [main|sub]' >&2
            return 2
    end

    ssh -nT agent@$vm 'while magick import -window root -resize 960x540 -quality 75 jpeg:-; sleep 0.5; end' | nix shell nixpkgs#ffmpeg -c ffplay -loglevel error -window_title "$vm" -autoexit -probesize 32 -framerate 2 -f mjpeg -i -
end
