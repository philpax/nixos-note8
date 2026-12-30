# Hardware video decoding in Firefox and mpv, for H.264 and HEVC, and in mpv also for VP8 and VP9.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  decoder = import ../ffmpeg { inherit (pkgs) path; };
in
{
  # For build.sh and the like: this is built on x86_64.
  system.build.ffmpegDecoder = decoder.lib;

  nixpkgs.overlays = [
    (_: prev: {
      # Firefox loads FFmpeg at run time, so this does not build Firefox again.
      wrapFirefox = prev.wrapFirefox.override { ffmpeg_9 = decoder; };

      # Only the library with the decoders is replaced. The output gpu-next, the default, drops more frames here.
      # Without the fast profile, the GPU is too slow for 4K video with HDR, and becomes 10 degrees hotter.
      mpv = prev.mpv.override {
        extraMakeWrapperArgs = [
          "--prefix"
          "LD_LIBRARY_PATH"
          ":"
          "${lib.getLib decoder}/lib"
          "--add-flags"
          "--hwdec=v4l2m2m --vo=gpu --profile=fast"
        ];
      };
    })
  ];

  # Firefox always decodes VP9 with its own library, which cannot use the hardware. Without VP9, streaming sites such
  # as YouTube send H.264. Mozilla has the same default on Android. VP9 files still play.
  programs.firefox.autoConfig = lib.mkIf config.programs.firefox.enable ''
    defaultPref("media.mediasource.vp9.enabled", false);
  '';
}
