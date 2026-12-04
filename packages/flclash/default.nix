{
  lib,
  stdenv,
  flutter,
  fetchFromGitHub,
  runCommand,
  go_1_27,
  cargo,
  rustc,
  gitMinimal,
  cacert,
  writeShellScriptBin,
  pkg-config,
  autoPatchelfHook,
  glib,
  gtk3,
  libsecret,
  libayatana-appindicator,
  yq-go,
}:

let
  pname = "flclash";
  version = "0.9.5";

  flclashSource = fetchFromGitHub {
    owner = "chen08209";
    repo = "FlClash";
    tag = "v${version}";
    hash = "sha256-CtFL6YtSx2K70Yhc+4O9NdcrVwuDD6LNOUZZL1NKZHE=";
  };

  clashMeta = fetchFromGitHub {
    owner = "chen08209";
    repo = "Clash.Meta";
    rev = "fea29264f541cba170bb8b7dda84697aa1dbcc3b";
    hash = "sha256-jdfcIPBJQ1C/6Rfw4E3o0nekGeXB/ryd9JY3+iwH2I0=";
  };

  prismUi = fetchFromGitHub {
    owner = "chen08209";
    repo = "prism_ui";
    rev = "cae9a43572bddb9b20b9350ef7fde3f434a758c7";
    hash = "sha256-RbEjDlQ8drkh57dJWLV2mwKjSFrGbqFKU58keo3nTsY=";
  };

  src = runCommand "flclash-${version}-source" { } ''
    cp -r ${flclashSource} $out
    chmod -R u+w $out

    rm -rf $out/core/Clash.Meta $out/plugins/prism_ui
    mkdir -p $out/core $out/plugins
    cp -r ${clashMeta} $out/core/Clash.Meta
    cp -r ${prismUi} $out/plugins/prism_ui
  '';

  goModules = stdenv.mkDerivation {
    pname = "flclash-go-modules";
    inherit version src;

    nativeBuildInputs = [
      go_1_27
      gitMinimal
      cacert
    ];

    env.GOTOOLCHAIN = "local";

    buildPhase = ''
      runHook preBuild

      export GOMODCACHE=$TMPDIR/go-mod
      export GOCACHE=$TMPDIR/go-cache
      export GOPATH=$TMPDIR/go

      (cd core && go mod vendor)

      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall

      mkdir -p $out
      cp -r core/vendor $out/vendor

      runHook postInstall
    '';

    outputHashMode = "recursive";
    outputHash = "sha256-jILMA/G5GCLDlC7PBS1zbXXHVP2AdGJBnJd8XZrMzsc=";
  };

  cargoDeps = stdenv.mkDerivation {
    pname = "flclash-cargo-deps";
    inherit version src;

    nativeBuildInputs = [
      cargo
      rustc
      gitMinimal
      cacert
    ];

    env.CARGO_HOME = "/build/cargo-home";

    dontPatchShebangs = true;

    buildPhase = ''
      runHook preBuild

      mkdir -p vendor-helper vendor-rust-api
      (cd services/helper && cargo vendor --locked "$PWD/../../vendor-helper" >/dev/null)
      (cd plugins/rust_api/rust && cargo vendor --locked "$PWD/../../../vendor-rust-api" >/dev/null)

      mkdir vendor
      for dir in vendor-helper/* vendor-rust-api/*; do
        name="$(sed -n 's/^name = "\(.*\)"$/\1/p' "$dir/Cargo.toml" | head -n 1)"
        version="$(sed -n 's/^version = "\(.*\)"$/\1/p' "$dir/Cargo.toml" | head -n 1)"
        target="vendor/$name-$version"
        if [ -e "$target" ]; then
          diff -r "$dir" "$target" >/dev/null || {
            echo "vendor: conflicting content for $name-$version" >&2
            exit 1
          }
        else
          cp -r "$dir" "$target"
        fi
      done

      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall

      mkdir -p $out
      cp -r vendor $out/vendor

      runHook postInstall
    '';

    outputHashMode = "recursive";
    outputHash = "sha256-Wi3Le+7PcwH8zqRRq7zd9KwQqlNWStKv5ilTOflCHdM=";
  };

  rustup = writeShellScriptBin "rustup" ''
    case "$1" in
      run)
        shift 2
        exec "$@"
        ;;
      show | toolchain)
        echo "${rustc.version}-${stdenv.hostPlatform.rust.rustcTarget} (default)"
        ;;
      *)
        exec ${cargo}/bin/cargo "$@"
        ;;
    esac
  '';
in

flutter.buildFlutterApplication {
  inherit pname version src;

  pubspecLock =
    let
      lock = lib.importJSON ./pubspec.lock.json;
    in
    lock
    // {
      sdks = lock.sdks // {
        dart = ">=3.10.0 <4.0.0";
      };
    };

  flutterBuildFlags = [ "--dart-define=APP_ENV=stable" ];

  patches = [ ./autostart-wrapper.patch ];

  customSourceBuilders.sqlcipher_flutter_libs = { src, ... }: src;

  nativeBuildInputs = [
    go_1_27
    cargo
    rustc
    rustup
    pkg-config
    autoPatchelfHook
  ];

  buildInputs = [
    glib
    gtk3
    libsecret
    libayatana-appindicator
  ];

  preBuild = ''
    substituteInPlace .dart_tool/package_config.json \
      --replace-fail "file://${src}" "file://$PWD"

    cp -r ${goModules}/vendor core/vendor

    export HOME=$TMPDIR
    export GOCACHE=$TMPDIR/go-cache

    mkdir -p "$HOME/.cargo"
    cat > "$HOME/.cargo/config.toml" <<EOF
    [source.crates-io]
    replace-with = "vendored-sources"

    [source.vendored-sources]
    directory = "${cargoDeps}/vendor"

    [env]
    PKG_CONFIG_PATH = "''${PKG_CONFIG_PATH}"
    EOF
    export CARGO_NET_OFFLINE=true
  '';

  postInstall = ''
    install -Dm 444 ${./flclash.desktop} $out/share/applications/flclash.desktop
    install -Dm 444 assets/images/icon.png $out/share/icons/hicolor/512x512/apps/flclash.png
    rm -f $out/bin/manifest.json
  '';

  extraWrapProgramArgs = [
    "--prefix"
    "LD_LIBRARY_PATH"
    ":"
    "${placeholder "out"}/app/${pname}/lib"
    "--prefix"
    "LD_LIBRARY_PATH"
    ":"
    (lib.makeLibraryPath [
      libayatana-appindicator
      libsecret
    ])
    "--run"
    "LD_LIBRARY_PATH=\${LD_LIBRARY_PATH//'\"'/}"
  ];

  passthru = {
    pubspecSource = runCommand "pubspec.lock.json" {
      inherit src;
      nativeBuildInputs = [ yq-go ];
    } ''
      ${lib.getExe yq-go} eval --output-format=json --prettyPrint "$src/pubspec.lock" > $out
    '';
  };

  meta = {
    description = "Multi-platform proxy client based on ClashMeta";
    homepage = "https://github.com/chen08209/FlClash";
    mainProgram = "FlClash";
    license = lib.licenses.gpl3Only;
    platforms = [ "x86_64-linux" ];
    sourceProvenance = [ lib.sourceTypes.fromSource ];
  };
}
