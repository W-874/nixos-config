{ pkgs, ... }:

{
  programs.dux-shell = {
      enable = true;

          systemd = {
	        enable = true;
		      restartIfChanged = true;
		          };
				        };

					  services.upower.enable = true;
					    services.power-profiles-daemon.enable = true;

					      environment.systemPackages = with pkgs; [
					          cliphist
						      qt6.qtwayland
						        ];
							}
