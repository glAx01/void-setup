#!/bin/bash
#
# Bootstrap Void Linux with LUKS2 encrypted root

set -euo pipefail

setup_disk() {
    local disk="/dev/${1}"
    local root="${disk}p2"
    local efi="${disk}p1"

    # Create partition
    wipefs -a "${disk}"
    cfdisk "${disk}"
    clear

    # Encrypt root with LUKS2
    cryptsetup luksFormat --type luks2 "${root}"
    cryptsetup luksOpen "${root}" root

    # Create and mount filesystem
    mkfs.ext4 -L ROOT /dev/mapper/root
    mount /dev/mapper/root /mnt/

    mkfs.vfat -n BOOT "${efi}"
    mkdir -p /mnt/boot/
    mount "${efi}" /mnt/boot/
}

install_packages() {
    local packages=(base-system cryptsetup systemd-boot booster efitools efitools-efi sbsigntool)

    xbps-install -Sy -R https://repo-default.voidlinux.org/current -r /mnt "${packages[@]}"
}

main() {
    local disk=$1

    setup_disk "${disk}"

    # Copy RSA keys to root
    mkdir -p /mnt/var/db/xbps/keys/
    cp /var/db/xbps/keys/* /mnt/var/db/xbps/keys/

    install_packages

    xgenfstab /mnt/ > /mnt/etc/fstab

    cp -r /root/void-setup/ /mnt/root/void-setup/

    echo "Bootstrapping complete. chroot to system using 'xchroot /mnt/' and run 'setup.sh' in /root/void-setup/"
}

main "$@"
