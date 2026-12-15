{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  addDriverRunpath,
  makeWrapper,
  copyDesktopItems,
  makeDesktopItem,
  libX11,
  libXi,
  libXcursor,
  libXfixes,
  libGL,
  alsa-lib,
  dbus,
  sqlite,
  ffmpeg,
  xdg-utils,
  zenity,
}:

let
  # version/build/url/hash are updated by update.sh
  info = lib.importJSON ./version.json;
in
stdenv.mkDerivation {
  pname = "umoupen";
  version = "${info.version}-build${toString info.build}";

  src = fetchurl { inherit (info) url hash; };

  sourceRoot = "Umoupen-linux-x86_64";

  nativeBuildInputs = [
    autoPatchelfHook
    addDriverRunpath
    makeWrapper
    copyDesktopItems
  ];

  # DT_NEEDED
  buildInputs = [
    stdenv.cc.cc.lib
    libX11
    libXi
    libXcursor
    libXfixes
    libGL
    alsa-lib
  ];

  # loaded via dlopen (libdbus for the portal, libsqlite3)
  runtimeDependencies = [
    dbus.lib
    sqlite
  ];

  dontConfigure = true;
  dontBuild = true;
  # the binary ships already stripped
  dontStrip = true;

  installPhase = ''
    runHook preInstall

    # the tarball's build must be the one recorded in version.json
    grep -qx 'build=${toString info.build}' buildmeta.txt

    install -Dm755 Umoupen $out/libexec/umoupen/Umoupen
    install -Dm644 README.txt $out/share/doc/umoupen/README.txt

    # icon (not shipped in the tarball; taken from the official AppImage)
    install -Dm644 ${./umoupen.png} $out/share/icons/hicolor/256x256/apps/umoupen.png

    makeWrapper $out/libexec/umoupen/Umoupen $out/bin/umoupen \
      --prefix PATH : ${
        lib.makeBinPath [
          ffmpeg
          xdg-utils
          zenity
          dbus
        ]
      }

    runHook postInstall
  '';

  postFixup = ''
    # libGL from the host driver (/run/opengl-driver/lib)
    addDriverRunpath $out/libexec/umoupen/Umoupen
  '';

  desktopItems = [
    (makeDesktopItem {
      name = "umoupen";
      desktopName = "Umoupen";
      comment = "Animate and draw";
      exec = "umoupen %F";
      terminal = false;
      icon = "umoupen";
      startupWMClass = "Umoupen";
      categories = [
        "Graphics"
        "2DGraphics"
        "RasterGraphics"
        "VectorGraphics"
      ];
    })
  ];

  meta = {
    description = "Drawing and animation app (raster + vector, frame-by-frame, storyboarding)";
    homepage = "https://github.com/umousoft/umoupen-releases";
    license = lib.licenses.unfree;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "umoupen";
  };
}