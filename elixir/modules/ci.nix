{ lib, ... }:
{
  imports = [ ../../modules/ci.nix ];
  kit.ci.lockfiles = lib.mkDefault [ "mix.lock" ];

  scripts.check.exec = lib.mkDefault ''
    set -e
    mix compile --warnings-as-errors
    mix format --check-formatted
    if grep -q '"credo"' mix.lock; then mix credo --strict; fi
    # advisories are reported here and in Dependency-Track, like osv-scanner in CI
    mix hex.audit || true
    mix test
  '';

  enterTest = "MIX_ENV=test check";
}
