#! /bin/bash

NAME=${1:-test}
NAME=unsafe$NAME

# Kill any autossh tunnel left over from a previous run for this name.
# The trailing $ anchors the match so "unsafetest" does not also kill "unsafetest2".
# autossh terminates its child ssh when it receives SIGTERM.
pkill -f "^/usr/lib/autossh/autossh .* ${NAME}\$" && echo "Killed existing autossh for $NAME"

# Clean up any existing instance
uv run rcp_lxd clean --tailscale-logout -f --name $NAME
        
# Create node, run all ansible playbooks, and run desktop setup
#uv run rcp_lxd create --name $NAME --cpu 4 --memory 16GiB --gpu 0 --distro resolute
uv run rcp_lxd create --name $NAME --cpu 4 --memory 32GiB --gpu 0 --distro resolute
uv run rcp_lxd run-ansible --name $NAME --system-setup 
#uv run rcp_lxd run-ansible --name $NAME --rcpaffenroth-setup --unsafe-ok

# Mount shared directory in /workspace on container
lxc config device add $NAME unsafeworkspace disk source=$HOME/projects/0_core/rcp_lxd/shared path=/workspace shift=true

# Setup the port mapping for ollama
# NOTE: THis is the trickest one. It depends on a unsafe* entry in 
# .ssh/config and that the name of the machine starts with unsafe.
# NOTE: Even trickier I need to remove the old name so that port forwarding
# is not deactivated automatically.  This should be cleaned up...
ssh-keygen -f '/home/rcpaffenroth/.ssh/known_hosts' -R $NAME
autossh -f -N -R tsrcp3:11434:localhost:11434 $NAME

# Reminders
echo "Log in:  ssh $NAME$"
echo "Setup: /workspace/setup.sh"

