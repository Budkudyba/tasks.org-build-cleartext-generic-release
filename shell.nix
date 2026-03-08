{ pkgs ? import <nixpkgs> {
    config.allowUnfree = true;
    config.android_sdk.accept_license = true;
  }
}:
#let
#  buildToolsVersion = "36.0.0";
#  platformToolsVersion = "36.0.0";

#  buildToolsVersions = [ "35.0.0" "36.0.0" ];
#  platformVersions = [ "35" "36" ];
#  platformVersion = "36";
#  cmdLineToolsVersion = "8.0";

#  androidSdk = pkgs.androidenv.composeAndroidPackages {
#    cmdLineToolsVersion = cmdLineToolsVersion;
#    toolsVersion = null;
#    platformToolsVersion = platformToolsVersions;
#    buildToolsVersions = buildToolsVersions;
#    platformVersions = [ platformVersion ];
#    includeEmulator = false;
#    includeSources = false;
#    includeSystemImages = false;
#  };
#in

let
  platformToolsVersion = "36.0.0";
  buildToolsVersions = [ "35.0.0" "36.0.0" ];
  platformVersions = [ "34" "35" "36" ];
  cmdLineToolsVersion = "8.0";

  aapt2BuildToolsVersion = "36.0.0";

  androidSdk = pkgs.androidenv.composeAndroidPackages {
    cmdLineToolsVersion = cmdLineToolsVersion;
    toolsVersion = null;
    platformToolsVersion = platformToolsVersion;
    buildToolsVersions = buildToolsVersions;
    platformVersions = platformVersions;
    includeEmulator = false;
    includeSources = false;
    includeSystemImages = false;
  };
in

pkgs.mkShell rec {
  packages = [
    pkgs.jdk17
    pkgs.python3
    androidSdk.androidsdk
    pkgs.git
    pkgs.patch
    pkgs.which
    pkgs.findutils
    pkgs.coreutils
  ];

  ANDROID_SDK_ROOT = "${androidSdk.androidsdk}/libexec/android-sdk";
  ANDROID_HOME = ANDROID_SDK_ROOT;
  JAVA_HOME = pkgs.jdk17;
#  GRADLE_OPTS = "-Dorg.gradle.project.android.aapt2FromMavenOverride=${ANDROID_SDK_ROOT}/build-tools/${buildToolsVersion}/aapt2";
  GRADLE_OPTS =
    "-Dorg.gradle.project.android.aapt2FromMavenOverride=${ANDROID_SDK_ROOT}/build-tools/${aapt2BuildToolsVersion}/aapt2";

  shellHook = ''
    export JAVA_HOME=${pkgs.jdk17}
  '';
}
