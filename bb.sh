#!/bin/bash

# --- 1. إعداد المتغيرات ---
CONTAINER_PATH="$HOME/my_container"
USER_NAME="yasin"
MEM_LIMIT="2G"
CPU_LIMIT="10%"

echo "[*] جاري بدء إنشاء الحاوية..."

# --- 2. بناء الهيكل الشجري ---
mkdir -p $CONTAINER_PATH/{bin,etc,lib,lib64,usr/bin,usr/lib,home,proc,sys,dev}

# --- 3. نسخ الأدوات الأساسية (بدون الحاجة لتحميل) ---
echo "[*] جاري نقل الأدوات الأساسية للسيرفر..."
BINARIES=(bash ls cat echo rm mkdir whoami pwd ps grep find)
for cmd in "${BINARIES[@]}"; do
    cp $(which $cmd) $CONTAINER_PATH/bin/
done

# --- 4. ربط المكتبات والملفات (الجسر السحابي) ---
echo "[*] ربط مكتبات النظام..."
mount --bind /lib $CONTAINER_PATH/lib
mount --bind /lib64 $CONTAINER_PATH/lib64
mount --bind /usr $CONTAINER_PATH/usr
mount --bind /proc $CONTAINER_PATH/proc
mount --bind /dev $CONTAINER_PATH/dev

# --- 5. إعداد المستخدم وكلمة السر ---
echo "[*] إعداد المستخدم: $USER_NAME"
echo "root:x:0:0:root:/root:/bin/bash" > $CONTAINER_PATH/etc/passwd
echo "$USER_NAME:x:1000:1000:$USER_NAME:/home:/bin/bash" >> $CONTAINER_PATH/etc/passwd
echo "root:x:0:" > $CONTAINER_PATH/etc/group
echo "$USER_NAME:x:1000:" >> $CONTAINER_PATH/etc/group

# --- 6. التشغيل النهائي مع تحديد الموارد ---
echo "[*] تشغيل الحاوية بالموارد المحدودة (2GB RAM / 10% CPU)..."
systemd-run --scope -p MemoryLimit=$MEM_LIMIT -p CPUQuota=$CPU_LIMIT \
chroot --userspec=$USER_NAME:$USER_NAME $CONTAINER_PATH /bin/bash
