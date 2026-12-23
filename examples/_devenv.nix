{ config, lib, ... }:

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
  env = {
    CF_SEND_TELEMETRY = "false";
    WRANGLER_SEND_METRICS = "false";

    # Keep worker-build from downloading its own tools.
    WASM_BINDGEN_BIN = lib.getExe' config.languages.rust.wasm.wasm-bindgen.package "wasm-bindgen";
    WASM_OPT_BIN = lib.getExe' config.languages.rust.wasm.wasm-opt.package "wasm-opt";
    ESBUILD_BIN = lib.getExe config.worker-build.esbuild.package;
  };

  dioxus = {
    enable = true;
    cargoLock = ../Cargo.lock;
  };

  worker-build = {
    enable = true;
    cargoLock = ../Cargo.lock;
  };

  languages.javascript = {
    enable = true;
    npm.enable = true;
  };

  languages.tailwindcss.enable = true;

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
}
