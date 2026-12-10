# Goal:
# verify the host_name label follows the host name of the running system:
# networking.hostName is empty, and the host name is set after the collector
# started (like cloud-init does at boot)
{ self, ... }:

{
  perSystem =
    { pkgs, ... }:
    {
      checks.runtime-host-name = pkgs.testers.runNixOSTest {
        name = "runtime-host-name";

        # machine: telegraf -> opentelemetry -> prometheus,
        #          alloy -> opentelemetry -> loki
        nodes.machine =
          { ... }:
          {
            imports = [ self.nixosModules.telemetry ];

            # like a cloud-init image: the host name is unknown at build time
            networking.hostName = "";
            system.stateVersion = "25.05";

            telemetry = {
              enable = true;
              telegraf.enable = true;
              prometheus.enable = true;
              alloy.enable = true;
              loki.enable = true;
            };
          };

        testScript = builtins.readFile ./test.py;
      };
    };
}
