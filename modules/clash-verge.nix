{ pkgs, ... }:

{
  programs.clash-verge = {
    enable = true;
    package = pkgs.clash-verge-rev;

    # TUN 所需的网络权限
    tunMode = true;

    # 启用特权后台服务
    serviceMode = true;

    # 限制服务 Socket 的访问组
    group = "users";
  };
}
