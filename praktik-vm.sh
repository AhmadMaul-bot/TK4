#!/usr/bin/env bash
# Jalankan hanya di VM Linux dengan: sudo bash praktik-vm.sh |& tee bukti/hasil-vm.txt
set -euo pipefail

work=$(mktemp -d "${TMPDIR:-/tmp}/tk4d.XXXXXXXX")
mkdir -p "$work/ext4" "$work/btrfs"
cleanup() {
  mountpoint -q "$work/btrfs" && umount "$work/btrfs"
  mountpoint -q "$work/ext4" && umount "$work/ext4"
  echo "Image dan data praktik tetap tersedia di: $work"
}
trap cleanup EXIT

echo "=== Lingkungan ==="
date -Is
uname -a
lsblk -f
echo "=== Membuat filesystem pada file image sementara, BUKAN disk fisik ==="
truncate -s 128M "$work/ext4.img"
truncate -s 256M "$work/btrfs.img"
mkfs.ext4 -F "$work/ext4.img"
mkfs.btrfs -f "$work/btrfs.img"
file "$work/"*.img
echo "=== Mount dan uji ext4 ==="
mount -o loop "$work/ext4.img" "$work/ext4"
printf 'foto-produk-contoh\n' > "$work/ext4/produk.txt"
sync
sha256sum "$work/ext4/produk.txt"
df -Th "$work/ext4"
echo "=== Mount dan uji Btrfs/snapshot ==="
mount -o loop "$work/btrfs.img" "$work/btrfs"
btrfs subvolume create "$work/btrfs/database"
printf 'backup-db-versi-1\n' > "$work/btrfs/database/dump.sql"
btrfs subvolume snapshot -r "$work/btrfs/database" "$work/btrfs/snapshot-sebelum-perubahan"
printf 'backup-db-versi-2\n' > "$work/btrfs/database/dump.sql"
echo "Aktif:"; cat "$work/btrfs/database/dump.sql"
echo "Snapshot:"; cat "$work/btrfs/snapshot-sebelum-perubahan/dump.sql"
btrfs subvolume list "$work/btrfs"
df -Th "$work/btrfs"
echo "=== Verifikasi isi (snapshot harus tetap versi 1) ==="
test "$(cat "$work/btrfs/snapshot-sebelum-perubahan/dump.sql")" = backup-db-versi-1
test "$(cat "$work/btrfs/database/dump.sql")" = backup-db-versi-2
echo "LULUS: data aktif berubah, snapshot read-only tetap utuh"
