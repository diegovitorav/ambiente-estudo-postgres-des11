🧩 **Solução Permanente — Impedir o carregamento automático do KVM**
--------------------------------------------------------------------

Se você **não utiliza o KVM** e deseja **impedir que ele seja carregado automaticamente** no sistema:

### 1\. Criar o arquivo de blacklist

```bash
sudo bash -c 'cat > /etc/modprobe.d/blacklist-kvm.conf << EOF
blacklist kvm
blacklist kvm_amd
blacklist kvm_intel
EOF'
```

### 2\. Atualizar o `initramfs`

```bash
sudo update-initramfs -u
```

### 3\. Reiniciar o sistema

```bash
sudo reboot
```

Após reiniciar, o KVM não será mais carregado automaticamente, permitindo que o VirtualBox funcione corretamente.

* * *

⚙️ **Solução Temporária — Descarregar os módulos do KVM manualmente**
---------------------------------------------------------------------

Se preferir manter o KVM instalado, mas apenas **desativá-lo temporariamente**, siga os passos abaixo antes de iniciar o VirtualBox:

### 1\. Verificar se o KVM está carregado

```bash
lsmod | grep kvm
```

### 2\. Descarregar os módulos do KVM

Para processadores **AMD**:

```bash
sudo modprobe -r kvm_amd
```

Para processadores **Intel**:

```bash
sudo modprobe -r kvm_intel
```

Remover o módulo principal:

```bash
sudo modprobe -r kvm
```

### 3\. Confirmar a remoção

```bash
lsmod | grep kvm
```

Se não houver saída, o KVM foi descarregado com sucesso.

### 4\. Iniciar a máquina virtual

```bash
vagrant up
```