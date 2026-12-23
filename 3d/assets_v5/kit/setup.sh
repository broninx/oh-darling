#!/bin/bash
# Run once in each modeling thread. About 1 minute.
set -e
K=/home/user/el4cteo/blender-skills
[ -d $K/.git ] || git clone -q https://github.com/EL4CTEO/blender-skills $K
git -C $K checkout -q 164b01d
python3 -c 'import bpy' 2>/dev/null || pip install -q --root-user-action=ignore bpy==5.3.1 pillow numpy
python3 -c 'import PIL, numpy' 2>/dev/null || pip install -q --root-user-action=ignore pillow numpy
mkdir -p /home/user/v5 && cp -r /mnt/project-files/assets_v5/kit /home/user/v5/
echo "READY. Kit: /home/user/v5/kit"
