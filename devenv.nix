{ config, pkgs, ... }:

{
  imports = [ ./examples/_devenv.nix ];

  dotenv.enable = true;

  browsers.chrome.enable = true;

  # Match ChromeDriver to the browser in the shell, even with a system Chrome installed.
  env.WASM_BINDGEN_TEST_WEBDRIVER_JSON = pkgs.writeText "webdriver.json" (
    builtins.toJSON {
      "goog:chromeOptions".binary = config.browsers.chrome.executable;
    }
  );

  packages = with pkgs; [
    just
    jq
    lychee

    cargo-audit
    cargo-deny
    cargo-release
    cargo-watch
  ];

  languages.rust = {
    enable = true;
    channel = "stable";
    lld.enable = true;

    wasm = {
      enable = true;
      cargoLock = ./Cargo.lock;
      wasm-bindgen-test-runner.enable = true;
    };
  };
}
