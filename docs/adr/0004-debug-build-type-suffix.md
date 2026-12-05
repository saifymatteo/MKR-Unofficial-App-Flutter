# Debug builds use an ID suffix, not product flavors

Debug and Play builds must install side by side on one phone. The debug build type adds `.debug` to the app ID and is labelled "MKR Debug"; profile adds `.profile`. We chose build types over product flavors, because flavors add `--flavor` to every build and run command and to CI.

## Consequences

AGP 9 disables custom `resValue` in build types. So each build type sets its label in its own `strings.xml` (`android/app/src/debug/res`, `src/profile/res`).
