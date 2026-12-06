function game-on --description 'Save and stop both agent VMs for gaming'
    incus stop --stateful local:agent-main local:agent-sub
end

function game-off --description 'Resume both agent VMs'
    incus start local:agent-main local:agent-sub
end
