require "yaml"

config = YAML.load_file("config.yml")

BOX_IMAGE       = config["box_image"]
VM_CPUS         = config["vm_cpus"]
VM_MEMORY       = config["vm_memory"]
NETWORK_IP      = config["network_ip"]
VM_HOSTNAME     = config["vm_hostname"]
VM_NAME         = config["vm_name"]

Vagrant.configure("2") do |cfg|
  cfg.vm.define VM_NAME do |node|
    node.vm.box = BOX_IMAGE
    node.vm.hostname = VM_HOSTNAME

    node.vm.synced_folder "./shared", "/vagrant"

    node.vm.network "private_network", ip: NETWORK_IP

    node.vm.provider "virtualbox" do |vb|
      # Nome único para evitar conflito com VMs existentes
      vb.name = VM_NAME
      vb.cpus = VM_CPUS
      vb.memory = VM_MEMORY
      vb.linked_clone = true
    end

    node.vm.provision "shell", inline: <<-SHELL
      echo "Atualizando pacotes..."
      apt-get update -y
      apt-get install -y curl wget gnupg lsb-release ca-certificates vim
    SHELL

    node.vm.provision "shell", path: "./scripts/add_user.sh"
  end
end
