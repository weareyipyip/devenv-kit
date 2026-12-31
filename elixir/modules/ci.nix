{ lib, config, ... }:
let
  ignored = config.kit.ci.auditIgnorePackages;
in
{
  imports = [ ../../modules/ci.nix ];

  options.kit.ci.auditIgnorePackages = lib.mkOption {
    type = lib.types.listOf lib.types.str;
    default = [ ];
    example = [ "hackney" ];
    description = "Hex packages whose advisories `mix deps.audit` in the check script ignores.";
  };

  config = {
    kit.ci.lockfiles = lib.mkDefault [ "mix.lock" ];

    # credo, sobelow and mix_audit run when the project has them in mix.lock
    scripts.check.exec = lib.mkDefault ''
      set -e
      has() { grep -q "\"$1\"" mix.lock; }
      mix compile --warnings-as-errors
      mix format --check-formatted
      mix deps.unlock --check-unused
      # how strict comes from the project's .credo.exs
      if has credo; then mix credo; fi
      if has sobelow; then
        if [ -f .sobelow-conf ]; then mix sobelow --config; else mix sobelow --exit; fi
      fi
      if has mix_audit; then
        mix deps.audit${lib.optionalString (ignored != [ ]) " --ignore-package-names ${lib.concatStringsSep "," ignored}"}
      fi
      # advisories are reported here and in Dependency-Track, like osv-scanner in CI
      mix hex.audit || true
      mix test
    '';

    enterTest = "MIX_ENV=test check";
  };
}
