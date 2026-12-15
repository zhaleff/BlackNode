#!/usr/bin/env bash

if pgrep -x wf-recorder >/dev/null; then
    printf '{"text":"\uf03d","class":"recording","tooltip":"Recording in progress"}\n'
else
    printf '{"text":"","class":"idle","tooltip":""}\n'
fi
