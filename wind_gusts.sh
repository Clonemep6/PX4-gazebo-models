#!/bin/bash
# Live gust modulator for the default_wind world. Publishes gz Wind
# messages at ~2 Hz (wall) with mean + sinusoidal gust + noise, in
# sim time (publish interval scaled by measured RTF via /clock is
# unnecessary at SITL RTF<<1: gust periods are specified in sim-time
# but the loop advances in wall time; at RTF~0.07 a 2 s wall publish
# interval is ~0.14 s sim, plenty smooth for >=4 s gust periods).
#
# Usage: wind_gusts.sh MEAN DIR_DEG AMP_PCT PERIOD_S NOISE_STD
#   MEAN      mean wind speed [m/s]            (4)
#   DIR_DEG   blows-toward azimuth, gz world   (90 = +y)
#   AMP_PCT   gust amplitude fraction of mean  (0.4)
#   PERIOD_S  gust period [s, wall-clock]      (60 -> ~4 s sim at RTF 0.07; scale by 1/RTF)
#   NOISE_STD additive gaussian-ish noise std  (0.3) [via awk randn approx]
# Peak gust approx MEAN*(1+AMP_PCT) + 3*NOISE_STD.
# Stop: kill this script and publish enable_wind:false (one-shot in
# wind_toggle_off below) or just kill it (last wind persists).
MEAN=${1:-4}; DIR=${2:-90}; AMP=${3:-0.4}; PER=${4:-60}; STD=${5:-0.3}
TOPIC=${WIND_TOPIC:-"/world/default_wind/wind/"}
echo "wind_gusts: mean=$MEAN dir=$DIR amp=$AMP period_wall=${PER}s noise=$STD topic=$TOPIC"
while true; do
  read X Y <<<$(awk -v m="$MEAN" -v d="$DIR" -v a="$AMP" -v p="$PER" -v s="$STD" -v t="$(date +%s.%N)" 'BEGIN{
    rad=d*3.14159265/180.0;
    g=m*a*sin(6.2831853*t/p);
    n=s*(rand()+rand()+rand()-1.5)*1.4142;
    spd=m+g+n; if(spd<0)spd=0;
    printf "%.3f %.3f", spd*cos(rad), spd*sin(rad)}')
  gz topic -t "$TOPIC" -m gz.msgs.Wind -p "linear_velocity: {x: $X, y: $Y, z: 0}, enable_wind: true" >/dev/null 2>&1
  sleep 2
done
