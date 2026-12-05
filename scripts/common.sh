# Sourced by the other scripts. Override any of these in the environment.
REPO_ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
SRC=${SRC:-$REPO_ROOT/work/src}            # crDroid source tree (~135 GB shallow)
CCACHE=${CCACHE:-$REPO_ROOT/work/ccache}   # ccache dir (capped at 50 GB)
DIST=${DIST:-$REPO_ROOT/work/dist}         # packaged images
IMAGE=${IMAGE:-tb322fc-crdroid13-build:24.04}
CRDROID_BRANCH=17.0                        # crDroid 13.x = Android 17
GAPPS_BRANCH=cinnamonbun                   # MindTheGapps for Android 17
LUNCH=lineage_gsi_arm64-cp2a-userdebug
OUT=$SRC/out/target/product/generic_arm64
