# Minimal Arch Linux install

[← README](../README.md) · next: [Installing archane →](installation.md)

1. [Live system](#1-live-system) · 2. [Inside the new system](#2-inside-the-new-system) · 3. [First boot](#3-first-boot)

A minimal UEFI install with GRUB and NetworkManager: just enough for archane to go on top.
Prefer a menu? Run `archinstall`, pick the **minimal** profile, NetworkManager for networking and
a user with sudo, then skip to [Installing archane](installation.md).

> [!NOTE]
> Device names below (`/dev/nvme0n1`, `p1`…`p4`) are examples. Check yours with `lsblk` and
> adapt every command. Dual-booting? Reuse the existing EFI partition, and **don't format it**.

## 1. Live system

1. **Bigger font** (HiDPI screens)

   ```bash
   setfont ter-132n
   ```

2. **Connect to Wi-Fi** (ethernet works out of the box)

   ```bash
   iwctl
   device list                               # find your device, e.g. wlan0
   station wlan0 get-networks
   station wlan0 connect "<wifi name>"       # prompts for the password
   exit
   ping -c 3 archlinux.org
   ```

3. **Check you booted in UEFI mode**. This must list files:

   ```bash
   ls /sys/firmware/efi/efivars
   ```

4. **Clock and timezone**

   ```bash
   timedatectl set-ntp true
   timedatectl set-timezone Asia/Kathmandu   # timedatectl list-timezones
   ```

5. **Partition the disk**

   ```bash
   lsblk                    # find the disk
   cfdisk /dev/nvme0n1
   ```

   A simple layout (GPT):

   | Partition | Size | Type | Use |
   |---|---|---|---|
   | `/dev/nvme0n1p1` | 1 GiB | EFI System | `/boot/efi` (skip if one already exists) |
   | `/dev/nvme0n1p2` | 50–100 GiB | Linux filesystem | `/` |
   | `/dev/nvme0n1p3` | rest | Linux filesystem | `/home` |
   | `/dev/nvme0n1p4` | = RAM (for hibernate) or 4–8 GiB | Linux swap | swap |

6. **Format**

   ```bash
   mkfs.fat -F32 /dev/nvme0n1p1     # only if you created a new EFI partition
   mkfs.ext4 /dev/nvme0n1p2         # root
   mkfs.ext4 /dev/nvme0n1p3         # home
   mkswap /dev/nvme0n1p4 && swapon /dev/nvme0n1p4
   ```

7. **Mount**

   ```bash
   mount /dev/nvme0n1p2 /mnt
   mount --mkdir /dev/nvme0n1p3 /mnt/home
   mount --mkdir /dev/nvme0n1p1 /mnt/boot/efi
   ```

8. **Fastest mirrors**

   ```bash
   reflector --country Nepal,India,Singapore --latest 10 --sort rate --save /etc/pacman.d/mirrorlist
   # (or the old way: pacman -Sy pacman-contrib && rankmirrors -n 10 mirrorlist.bak > mirrorlist)
   ```

9. **Install the base system**

   ```bash
   pacstrap -K /mnt base base-devel linux linux-lts linux-headers linux-firmware \
       intel-ucode sudo nano vim git networkmanager
   # AMD CPU: amd-ucode instead of intel-ucode
   ```

10. **fstab and chroot**

    ```bash
    genfstab -U /mnt >> /mnt/etc/fstab
    cat /mnt/etc/fstab               # sanity check
    arch-chroot /mnt
    ```

## 2. Inside the new system

1. **Root password and your user**

   ```bash
   passwd
   useradd -m -G wheel,storage,power,video,audio,input <username>
   passwd <username>
   EDITOR=vim visudo                # uncomment:  %wheel ALL=(ALL:ALL) ALL
   ```

   (`input` is used by keyboard click sounds; the archane installer adds `docker` later.)

2. **Locale**

   ```bash
   vim /etc/locale.gen              # uncomment en_US.UTF-8 UTF-8
   locale-gen
   echo LANG=en_US.UTF-8 > /etc/locale.conf
   ```

3. **Hostname**

   ```bash
   echo arch > /etc/hostname
   cat >> /etc/hosts <<'EOF'
   127.0.0.1   localhost
   ::1         localhost
   127.0.1.1   arch.localdomain arch
   EOF
   ```

4. **Timezone and hardware clock**

   ```bash
   ln -sf /usr/share/zoneinfo/Asia/Kathmandu /etc/localtime
   hwclock --systohc
   ```

5. **GRUB**

   ```bash
   pacman -S grub efibootmgr dosfstools mtools os-prober
   vim /etc/default/grub            # dual boot: uncomment GRUB_DISABLE_OS_PROBER=false
   grub-install --target=x86_64-efi --efi-directory=/boot/efi --bootloader-id=grub_uefi --recheck
   grub-mkconfig -o /boot/grub/grub.cfg
   ```

6. **Networking on boot**

   ```bash
   systemctl enable NetworkManager
   ```

7. **Leave and reboot**

   ```bash
   exit
   umount -R /mnt
   reboot
   ```

## 3. First boot

Log in as your user (on the TTY), connect to the network, update:

```bash
nmcli device wifi connect "<wifi name>" password "<password>"
sudo pacman -Syu
```

You now have a minimal Arch system. Continue with **[Installing archane →](installation.md)**.
