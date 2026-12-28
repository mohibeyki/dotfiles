{
  lib,
  gcc14Stdenv,
  cmake,
  ninja,
  cudaPackages,
  autoAddDriverRunpath,
  src,
  version,
}:
{
  binary,
  cmakeDir,
  cmakeFlags ? [ ],
}:
gcc14Stdenv.mkDerivation {
  pname = "${binary}-engine";
  inherit src version cmakeDir;

  nativeBuildInputs = [
    autoAddDriverRunpath
    cmake
    cudaPackages.cuda_nvcc
    ninja
  ];

  buildInputs = with cudaPackages; [
    cccl
    cuda_cudart
    libcublas
  ];

  cmakeFlags = [
    (lib.cmakeBool "STRATA_ENABLE_CUDA" true)
    (lib.cmakeBool "STRATA_BUILD_TESTS" false)
    (lib.cmakeFeature "CMAKE_CUDA_ARCHITECTURES" "89")
  ]
  ++ cmakeFlags;
  ninjaFlags = [ binary ];

  installPhase = ''
    runHook preInstall
    install -Dm755 ${binary} $out/bin/${binary}
    runHook postInstall
  '';

  meta = {
    description = "Strata inference engine for an RTX 4090";
    homepage = "https://github.com/Niko1221/Strata";
    platforms = [ "x86_64-linux" ];
    mainProgram = binary;
  };
}
