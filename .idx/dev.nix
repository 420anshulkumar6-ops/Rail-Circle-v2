{ pkgs, ... }: {
  channel = "stable-24.05";
  packages = [
    pkgs.flutter
    pkgs.jdk17
  ];
  idx = {
    extensions = [
      "Dart-Code.flutter"
      "Dart-Code.dart-code"
    ];
    previews = {
      enable = true;
      previews = {
        web = {
          command = [ "flutter" "run" "-d" "web-server" "--web-port" "$PORT" "--web-hostname" "0.0.0.0" ];
          manager = "flutter";
        };
      };
    };
  };
}
