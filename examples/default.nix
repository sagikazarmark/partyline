{ config, pkgs }:

let
  src = pkgs.lib.cleanSourceWith {
    src = ../.;
    filter = path: type:
      let name = baseNameOf path; in
      pkgs.lib.cleanSourceFilter path type
      && !(pkgs.lib.hasPrefix "." name)
      && !(builtins.elem name [ "node_modules" "target" "build" "public" ]);
  };
  worker = dir: config.worker-build.import ../. {
    inherit src;
    buildAndTestSubdir = dir;
  };
  example = name:
    let
      backend = worker "examples/${name}/worker";
      web = config.dioxus.import ../. {
        inherit src;
        pname = "${name}-web";
        dxFlags = [ "--package" "${name}-web" "--locked" "--debug-symbols" "false" ];
      };
    in
    pkgs.runCommand "partyline-${name}" { } ''
      mkdir -p "$out/build"
      cp ${backend}/index.js ${backend}/index_bg.wasm "$out/build/"
      cp -R ${web}/public "$out/public"
    '';
in
{
  examples = pkgs.lib.genAttrs [ "orders" "chat" "poll" ] example;
  fixture = worker "e2e/fixture";
}
