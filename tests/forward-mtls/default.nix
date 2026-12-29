# Goal:
# verify mutual TLS on the OTLP link: the sink accepts a collector with a
# client certificate and rejects a collector without one
{ self, ... }:

{
  perSystem =
    { pkgs, ... }:
    let
      # Test certificates. The keys land in the Nix store, which is fine for a
      # test only: a real setup keeps the keys out of the store.
      certificates =
        pkgs.runCommand "forward-mtls-certificates" { nativeBuildInputs = [ pkgs.openssl ]; }
          ''
            mkdir -p $out
            cd $out

            openssl req -x509 -newkey rsa:2048 -nodes -days 3650 \
              -subj "/CN=test certificate authority" \
              -keyout certificate-authority-key.pem -out certificate-authority.pem

            sign() {
              name="$1"
              extension="$2"
              openssl req -newkey rsa:2048 -nodes -subj "/CN=$name" \
                -keyout "$name-key.pem" -out "$name.request"
              openssl x509 -req -days 3650 -in "$name.request" \
                -CA certificate-authority.pem -CAkey certificate-authority-key.pem \
                -CAcreateserial -extfile <(echo "$extension") -out "$name.pem"
            }

            sign sink "subjectAltName=DNS:sink"
            sign source "extendedKeyUsage=clientAuth"
          '';

      sender =
        hostName: tls:
        { ... }:
        {
          imports = [ self.nixosModules.telemetry ];
          networking.hostName = hostName;
          networking.firewall.enable = false;
          system.stateVersion = "25.05";

          telemetry = {
            enable = true;
            telegraf.enable = true;
            opentelemetry.exporter.endpoints.sink = {
              endpoint = "sink:4317";
              inherit tls;
            };
          };
        };
    in
    {
      checks.forward-mtls = pkgs.testers.runNixOSTest {
        name = "forward-mtls";

        # source: presents a client certificate, the sink accepts it
        nodes.source = sender "source" {
          enable = true;
          certificateAuthorityFile = "${certificates}/certificate-authority.pem";
          certificateFile = "${certificates}/source.pem";
          keyFile = "${certificates}/source-key.pem";
        };

        # intruder: trusts the sink but has no client certificate, the sink
        # rejects it
        nodes.intruder = sender "intruder" {
          enable = true;
          certificateAuthorityFile = "${certificates}/certificate-authority.pem";
        };

        # sink: receiver with mutual TLS, prometheus as the metrics sink
        nodes.sink =
          { ... }:
          {
            imports = [ self.nixosModules.telemetry ];
            networking.hostName = "sink";
            networking.firewall.enable = false;
            system.stateVersion = "25.05";

            telemetry = {
              enable = true;
              opentelemetry.receiver = {
                endpoint = "0.0.0.0:4317";
                tls = {
                  enable = true;
                  certificateFile = "${certificates}/sink.pem";
                  keyFile = "${certificates}/sink-key.pem";
                  clientCertificateAuthorityFile = "${certificates}/certificate-authority.pem";
                };
              };
              prometheus.enable = true;
            };
          };

        testScript = builtins.readFile ./test.py;
      };
    };
}
