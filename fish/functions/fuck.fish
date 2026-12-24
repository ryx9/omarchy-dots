function fuck --description "Correct your previous console command using thefuck"
    set -l fucked_up_command $history[1]
    if test -z "$fucked_up_command"
        echo "fuck: no previous command in history" >&2
        return 1
    end

    # Pass exact command before the placeholder and any flags (-y, -r, -d) after.
    env TF_SHELL=fish TF_ALIAS=fuck PYTHONIOENCODING=utf-8 \
        thefuck $fucked_up_command THEFUCK_ARGUMENT_PLACEHOLDER $argv \
        | string collect | read -lz unfucked_command

    if test -n "$unfucked_command"
        eval $unfucked_command
        set -l cmd_status $status
        builtin history delete --exact --case-sensitive -- $fucked_up_command
        builtin history append -- $unfucked_command
        builtin history save
        return $cmd_status
    end
end
