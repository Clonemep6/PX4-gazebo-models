#!/bin/bash
# Generate worlds/default_wind.sdf (copy of default.sdf + <wind> element).
# NOTE: the gz-sim WindEffects *plugin* is deliberately not used: with
# this world it blocks scene/info registration (PX4 startup timeout).
# Steady wind from <wind> alone works (verified: hover drift + pitot
# response at 4 m/s). Gusts are layered live by wind_gusts.sh, which
# publishes time-varying Wind messages; toggle at runtime with:
#   gz topic -t "/world/default_wind/wind/" -m gz.msgs.Wind \
#     -p 'linear_velocity: {x: 0, y: 4, z: 0}, enable_wind: true'
#   gz topic -t "/world/default_wind/wind/" -m gz.msgs.Wind \
#     -p 'linear_velocity: {x: 0, y: 0, z: 0}, enable_wind: false'
# Boot with: PX4_GZ_WORLD=default_wind make px4_sitl gz_advanced_plane
#
# Env knobs (defaults in parentheses):
#   WIND_MEAN      mean wind speed [m/s]           (4)
#   WIND_DIR_DEG   blows-toward direction, gz world azimuth deg, 0=+x, 90=+y (90)
set -e
cd "$(dirname "$0")"
MEAN=${WIND_MEAN:-4}
DIR=${WIND_DIR_DEG:-90}
python3 - "$MEAN" "$DIR" <<'PY'
import math, sys
mean, ddeg = float(sys.argv[1]), float(sys.argv[2])
rad = math.radians(ddeg)
vx, vy = mean * math.cos(rad), mean * math.sin(rad)
src = open('worlds/default.sdf').read()
block = f"""
    <wind>
      <linear_velocity>{vx:.3f} {vy:.3f} 0</linear_velocity>
    </wind>
"""
assert '</world>' in src
src = src.replace('<world name="default">', '<world name="default_wind">', 1)
open('worlds/default_wind.sdf', 'w').write(src.replace('</world>', block + '  </world>', 1))
print(f"default_wind.sdf: mean {mean} m/s toward {ddeg:.0f} deg (vx={vx:.2f} vy={vy:.2f})")
PY
