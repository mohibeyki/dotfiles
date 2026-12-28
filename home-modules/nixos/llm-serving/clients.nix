{ pkgs, baseUrl }:
key: model:
let
  provider = "strata";
  providerName = "Strata (local)";
  apiKey = "strata-local";
  name = "${model.title} (Strata, local)";
in
{
  modelRef = "${provider}/${model.id}";

  openCodeConfig = pkgs.writers.writeJSON "strata-opencode-${key}.json" {
    "$schema" = "https://opencode.ai/config.json";
    model = "${provider}/${model.id}";
    compaction = {
      auto = true;
      buffer = model.context - model.openCodeCompactAt;
    };
    share = "disabled";
    providers.${provider} = {
      package = "@opencode/ai/providers/openai-compatible";
      name = providerName;
      settings = {
        baseURL = "${baseUrl}/v1";
        inherit apiKey;
      };
      models.${model.id} = {
        inherit name;
        type = "chat";
        capabilities = {
          tools = true;
          input = [ "text" ];
          output = [ "text" ];
          reasoning = {
            supported = true;
          }
          // model.openCode.reasoning;
        };
        compatibility.reasoningField = "reasoning_content";
        inherit (model.openCode) variants;
        limit = {
          inherit (model) context;
          output = model.maxOutput;
        };
      };
    };
  };

  piProvider = pkgs.writeText "strata-provider-${key}.ts" ''
    export default function (pi) {
      pi.registerProvider("${provider}", ${
        builtins.toJSON {
          name = providerName;
          baseUrl = "${baseUrl}/v1";
          api = "openai-completions";
          inherit apiKey;
          models = [
            {
              inherit (model) id;
              inherit name;
              reasoning = true;
              input = [ "text" ];
              contextWindow = model.context;
              maxTokens = model.maxOutput;
              cost = {
                input = 0;
                output = 0;
                cacheRead = 0;
                cacheWrite = 0;
              };
              compat = {
                supportsDeveloperRole = false;
                supportsReasoningEffort = true;
              };
              inherit (model.pi) thinkingLevelMap;
            }
          ];
        }
      });
    }
  '';
}
