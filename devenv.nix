{ config, lib, pkgs, ... }:

let
  cwd = "${config.git.root}/examples";
  serve = example: port: {
    inherit cwd;
    after = [ "examples:install" ];
    ports.http.allocate = port;
    exec = "just serve ${example} ${toString config.processes."examples:${example}".ports.http.value}";
  };
in
{
  cachix.pull = [ "sagikazarmark-ci" ];
  dotenv.enable = true;

  env = {
    # Match ChromeDriver to the browser in the shell, even with a system Chrome installed.
    WASM_BINDGEN_TEST_WEBDRIVER_JSON = pkgs.writeText "webdriver.json" (
      builtins.toJSON {
        "goog:chromeOptions".binary = config.browsers.chrome.executable;
      }
    );

    CF_SEND_TELEMETRY = "false";
    WRANGLER_SEND_METRICS = "false";

    # Keep worker-build from downloading its own tools.
    WASM_BINDGEN_BIN = lib.getExe' config.languages.rust.wasm.wasm-bindgen.package "wasm-bindgen";
    WASM_OPT_BIN = lib.getExe' config.languages.rust.wasm.wasm-opt.package "wasm-opt";
    ESBUILD_BIN = lib.getExe config.worker-build.esbuild.package;
  };

  packages = with pkgs; [
    just
    actionlint
    jq
    lychee

    cargo-audit
    cargo-deny
    cargo-release
    cargo-watch
  ];

  browsers.chrome.enable = true;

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

  languages.javascript = {
    enable = true;
    npm.enable = true;
  };

  languages.tailwindcss.enable = true;

  dioxus = {
    enable = true;
    cargoLock = ./Cargo.lock;
  };

  worker-build = {
    enable = true;
    cargoLock = ./Cargo.lock;
  };

  tasks."examples:install" = {
    inherit cwd;
    description = "Install the Cloudflare CLI and Wrangler";
    exec = "just install";
  };

  processes = {
    "examples:orders" = serve "orders" 8787;
    "examples:chat" = serve "chat" 8788;
    "examples:poll" = serve "poll" 8789;
  };

  outputs = import ./examples/default.nix { inherit config pkgs; };
}
