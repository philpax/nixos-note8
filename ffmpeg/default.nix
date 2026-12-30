# The decoders of FFmpeg, with frames from V4L2 that programs can show without a copy. It is cross-compiled from the
# nixpkgs of the system, so that it fits the other libraries of FFmpeg there. A complete FFmpeg would take most of an
# hour under emulation, and would have to be built again for each update.
{ path }:
let
  cross = import path {
    localSystem = "x86_64-linux";
    crossSystem = "aarch64-linux";
  };
in
(cross.ffmpeg_9.override {
  withHeadlessDeps = false;
  withSmallDeps = false;
  buildAvutil = true;
  buildAvcodec = true;
  buildSwresample = true;
  withDav1d = true;
  withDrm = true;
  withV4l2M2m = true;
  withZlib = true;
}).overrideAttrs
  (old: {
    patches = (old.patches or [ ]) ++ [
      ./patches/0001-v4l2-drmprime.patch
      ./patches/0002-v4l2m2m-keep-timestamps-without-a-time-base.patch
      ./patches/0003-v4l2m2m-pass-on-the-HDR-metadata-of-HEVC.patch
    ];
  })
