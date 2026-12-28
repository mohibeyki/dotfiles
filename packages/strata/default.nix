{
  lib,
  callPackage,
  runCommand,
  fetchFromGitHub,
  makeWrapper,
  python3,
  curl,
  coreutils,
}:
let
  version = "0.2.44";

  src = fetchFromGitHub {
    owner = "Niko1221";
    repo = "Strata";
    rev = "464a7bde8c67caf98a65a971fa8bc9856720941c";
    hash = "sha256-pVgvqfF5INo0LFcosOcFzNHYH1freP95zX2vzYpogic=";
  };

  buildEngine = callPackage ./engine.nix { inherit src version; };

  engines = {
    qwen4 = buildEngine {
      binary = "strata";
      cmakeDir = "../engine";
      cmakeFlags = [
        (lib.cmakeBool "STRATA_NATIVE_EXPERTS" true)
        (lib.cmakeFeature "STRATA_GEOMETRY" "q4_lite")
      ];
    };

    glimmer = buildEngine {
      binary = "strata-glimmer";
      cmakeDir = "../engine/src/glimmer";
    };
  };

  python = python3.withPackages (
    ps: with ps; [
      jinja2
      numpy
      pillow
      psutil
      pyyaml
      regex
      requests
      tqdm
    ]
  );

  share = runCommand "strata-terminal-${version}" { } ''
    mkdir -p $out/engine/third_party
    cp -r ${src}/terminal $out/
    cp -r ${src}/engine/third_party/strata-gguf-py $out/engine/third_party/
    chmod -R u+w $out
    rm -r $out/terminal/{tests,bench}
  '';

  pythonTool =
    name: wrapperArgs:
    runCommand name
      {
        nativeBuildInputs = [ makeWrapper ];
        meta.mainProgram = name;
      }
      ''
        makeWrapper ${python}/bin/python3 $out/bin/${name} \
          --set PYTHONDONTWRITEBYTECODE 1 \
          ${wrapperArgs}
      '';
in
{
  inherit engines;

  server = pythonTool "strata-server" "--add-flags ${share}/terminal/serve/server.py";

  setup = pythonTool "strata-setup" ''
    --set STRATA_TERMINAL ${share}/terminal \
    --set STRATA_GLIMMER ${lib.getExe engines.glimmer} \
    --prefix PATH : ${
      lib.makeBinPath [
        coreutils
        curl
      ]
    } \
    --add-flags ${./setup-model.py}
  '';
}
