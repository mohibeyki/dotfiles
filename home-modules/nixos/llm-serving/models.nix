{
  lib,
  engines,
  dataDir,
}:
let
  # VRAM that the Qwen engine leaves free. The rest holds the trunk and the hot experts.
  qwenVramReserveMib = 4096;

  context = 409600;
  limits = {
    inherit context;
    maxOutput = 51200;
    openCodeCompactAt = 356000;
  };

  qwenDir = "${dataDir}/models/qwen4-35b-a3b";
  qwenPack = "${dataDir}/packs/qwen4";
  qwenTrunk = "${qwenDir}/trunk40.gguf";
  qwenNgramTable = "${qwenDir}/Qwen4-35B-A3B-UD-Q4_K_XL-00002-of-00002.gguf";
  qwenExpertProfile = "${qwenDir}/expert-profile-40x256.bin";
  qwenDrafter = "${qwenDir}/mtp-rt";

  glimmerDir = "${dataDir}/models/muse-glimmer-1.5-30b";
  glimmerModel = "${glimmerDir}/Muse-Glimmer-1.5-30B-UD-Q3_K_XL.gguf";
  glimmerDrafter = "${glimmerDir}/dflash-Muse-Glimmer-1.5-30B-Q4_K_M.gguf";
  glimmerTokenizer = "${glimmerDir}/tokenizer";
  glimmerEfforts = [
    "low"
    "medium"
    "high"
    "xhigh"
  ];
in
{
  qwen = limits // {
    label = "Qwen";
    title = "Qwen4-35B-A3B";
    description = "Fast, for agents";
    icon = "bolt";
    id = "qwen4-35b-a3b-ud-q4_k_xl";

    requiredFiles = [
      qwenTrunk
      qwenNgramTable
      qwenExpertProfile
      "${qwenDrafter}/experts.bin"
      "${qwenPack}/native_experts.txt"
      "${qwenPack}/tokenizer"
    ];
    environment = [
      # Without this, the prompt reader fills free VRAM above 3 GiB with a weight cache.
      "STRATA_PF_W8A8_CACHE_MIB=0"
    ];
    server = {
      exe = lib.getExe engines.qwen4;
      args = [
        "--pack"
        qwenPack
        "--native"
        qwenTrunk
        "--native-dense-gguf"
        qwenTrunk
        "--ple-gguf"
        qwenNgramTable
        "--expert-profile"
        qwenExpertProfile
        "--expert-cache"
        "auto"
        "--vram-reserve-mib"
        (toString qwenVramReserveMib)
        "--kv"
        "int8"
        "--max-context"
        (toString context)
        "--kv-resident"
        "32768"
      ];
      # The server changes a 4096 prefill chunk to "auto" unless it is in user_args.
      user_args = [
        "--prefill"
        "4096"
      ];
      tokenizer = "${qwenPack}/tokenizer";
      arch = "qwen4exp_q4_lite";
      drafting = "auto";
      effort = "high";
      thinking = "on";
      ui_thinking_written = "on";
      qwen4_mtp = qwenDrafter;
      qwen4_mtp_mode = "auto";
      qwen4_mtp_spec = 3;
    };

    openCode = {
      reasoning = {
        effort = [
          "low"
          "medium"
          "high"
        ];
        toggle = true;
      };
      variants = [
        {
          id = "low";
          settings.reasoningEffort = "low";
          body.reasoning_budget_tokens = 2048;
        }
        {
          id = "none";
          body.reasoning_effort = "none";
        }
        {
          id = "budget";
          body.reasoning_budget_tokens = 4096;
        }
      ];
    };
    pi = {
      thinkingLevelMap = {
        off = "none";
        minimal = null;
        xhigh = "xhigh";
      };
      defaultThinking = null;
    };
  };

  glimmer = limits // {
    label = "Glimmer";
    title = "Muse Glimmer 1.5 30B";
    description = "Careful, for hard problems";
    icon = "psychology";
    id = "muse-glimmer-1.5-30b-ud-q3_k_xl";

    requiredFiles = [
      glimmerModel
      glimmerDrafter
      "${glimmerTokenizer}/vocab.json"
    ];
    environment = [ ];
    server = {
      exe = lib.getExe engines.glimmer;
      args = [
        "--model"
        glimmerModel
        "--ctx"
        (toString context)
        "--parallel"
        "1"
        "--kv"
        "q8_0"
        "--prefill-fp8"
        "auto"
        "--draft"
        glimmerDrafter
      ];
      tokenizer = glimmerTokenizer;
      arch = "muse-glimmer";
      drafting = "off";
      reasoning_effort = "low";
    };

    openCode = {
      reasoning = {
        effort = glimmerEfforts;
        toggle = false;
      };
      variants = map (level: {
        id = level;
        settings.reasoningEffort = level;
      }) glimmerEfforts;
    };
    pi = {
      thinkingLevelMap = {
        off = null;
        minimal = null;
        xhigh = "xhigh";
      };
      defaultThinking = "low";
    };
  };
}
