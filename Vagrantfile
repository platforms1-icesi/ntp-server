# -*- mode: ruby -*-
# vi: set ft=ruby :

Vagrant.configure("2") do |config|
  # NTP Server Configuration
  config.vm.define "ntp-server" do |server|
    # Base box Ubuntu 22.04 LTS
    server.vm.box = "ubuntu/jammy64"
    
    # Hostname
    server.vm.hostname = "ntp-server"
    
    # Network Configuration
    server.vm.network "public_network",
                      ip: "192.168.20.30",
                      netmask: "255.255.255.0",
                      gateway: "192.168.20.1",
                      bridge: "Intel(R) Gigabit ET Dual Port Server Adapter"

    # server.vm.network "public_network", type: "dhcp", bridge: "wlo1"

    # VirtualBox Configuration
    server.vm.provider "virtualbox" do |vb|
      vb.name = "NTP-Server-Plataformas"
      vb.memory = "512"
      vb.cpus = 1
    end
    
    # Provisioning Script
    server.vm.provision "shell", path: "scripts/provision_ntp_server.sh"
  end
end