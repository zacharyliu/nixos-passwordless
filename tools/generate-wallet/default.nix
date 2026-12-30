{ kdePackages, patchelf }:
let
  # Build inside KDE's CMake project: the backend headers are private and
  # compile-time options (notably GPGME) affect the layout of Backend.
  helper = kdePackages.kwallet.overrideAttrs (old: {
    pname = "kwallet-seed-helper";
    outputs = [ "out" ];
    separateDebugInfo = false;
    dontWrapQtApps = true;
    postPatch = (old.postPatch or "") + ''
      cp ${./seed.cpp} src/runtime/kwalletbackend/seed.cpp
      cat >> src/runtime/kwalletbackend/CMakeLists.txt <<'EOF'

      add_executable(kwallet-seed-helper seed.cpp)
      target_link_libraries(kwallet-seed-helper PRIVATE KF6WalletBackend Qt6::Widgets)
      EOF
    '';
    buildPhase = ''cmake --build . --target kwallet-seed-helper -j "$NIX_BUILD_CORES"'';
    installPhase = ''
      install -Dm755 "$(find . -type f -name kwallet-seed-helper -print -quit)" "$out/bin/kwallet-seed-helper"
      bin="$out/bin/kwallet-seed-helper"
      deps=$(${patchelf}/bin/patchelf --print-rpath "$bin" | tr : '\n' | grep '^/nix/store/' | paste -sd:)
      ${patchelf}/bin/patchelf --set-rpath "${kdePackages.kwallet}/lib:$deps" "$bin"
    '';
    doCheck = false;
    doInstallCheck = true;
    installCheckPhase = ''
      export HOME=$(mktemp -d)
      export XDG_DATA_HOME=$HOME/data
      mkdir "$XDG_DATA_HOME"
      "$out/bin/kwallet-seed-helper" --generate
      "$out/bin/kwallet-seed-helper" --verify
      test -s "$XDG_DATA_HOME/kwalletd/kdewallet.kwl"
      test -s "$XDG_DATA_HOME/kwalletd/kdewallet.salt"
    '';
  });
in helper
