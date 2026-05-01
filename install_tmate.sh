#!/bin/bash

# سكريبت تثبيت وتشغيل tmate - نسخة محسنة باستخدام Static Binary
# هذا السكريبت يقوم بتثبيت وتشغيل tmate بدون الحاجة لـ apt أو مكتبات خارجية

echo "=============================================="
echo "     تثبيت وتشغيل tmate - Static Binary"
echo "=============================================="
echo ""

# متغيرات
WORK_DIR="/tmp/tmate-install"
TMATE_VERSION="2.4.0"
TMATE_URL="https://github.com/tmate-io/tmate/releases/download/${TMATE_VERSION}/tmate-${TMATE_VERSION}-static-linux-amd64.tar.xz"
LOG_FILE="/tmp/tmate-session.log"

# دالة للطباعة الملونة
print_status() {
    echo -e "\033[0;32m✅ $1\033[0m"
}

print_error() {
    echo -e "\033[0;31m❌ $1\033[0m"
}

print_info() {
    echo -e "\033[0;33mℹ️  $1\033[0m"
}

# التحقق من وجود wget أو curl
if ! command -v wget &> /dev/null && ! command -v curl &> /dev/null; then
    print_error "يرجى تثبيت wget أو curl أولاً"
    exit 1
fi

# إنشاء مجلد العمل
echo "[1/5] إنشاء مجلد العمل..."
mkdir -p "$WORK_DIR"
cd "$WORK_DIR"
print_status "تم إنشاء المجلد: $WORK_DIR"
echo ""

# تحميل tmate static binary
echo "[2/5] تحميل tmate ${TMATE_VERSION} Static Binary..."
if [ -f "tmate-${TMATE_VERSION}-static-linux-amd64.tar.xz" ]; then
    print_info "الملف موجود مسبقاً، جاري التحقق..."
else
    print_info "جاري التحميل من: $TMATE_URL"
    if command -v wget &> /dev/null; then
        wget --no-hsts -O "tmate-${TMATE_VERSION}-static-linux-amd64.tar.xz" "$TMATE_URL" 2>&1 | tail -2
    else
        curl -L -o "tmate-${TMATE_VERSION}-static-linux-amd64.tar.xz" "$TMATE_URL" 2>&1 | tail -2
    fi
fi

if [ ! -f "tmate-${TMATE_VERSION}-static-linux-amd64.tar.xz" ] || [ ! -s "tmate-${TMATE_VERSION}-static-linux-amd64.tar.xz" ]; then
    print_error "فشل في تحميل tmate"
    exit 1
fi

print_status "تم تحميل الملف بنجاح"
ls -lh "tmate-${TMATE_VERSION}-static-linux-amd64.tar.xz"
echo ""

# استخراج الملفات
echo "[3/5] استخراج الملفات..."
if [ ! -d "tmate-${TMATE_VERSION}-static-linux-amd64" ]; then
    tar -xf "tmate-${TMATE_VERSION}-static-linux-amd64.tar.xz" 2>&1 | tail -2
fi

if [ ! -f "tmate-${TMATE_VERSION}-static-linux-amd64/tmate" ]; then
    print_error "فشل في استخراج الملفات"
    exit 1
fi

chmod +x "tmate-${TMATE_VERSION}-static-linux-amd64/tmate"
print_status "تم استخراج الملفات بنجاح"
echo ""

# التحقق من إصدار tmate
echo "[4/5] التحقق من التثبيت..."
TMATE_PATH="tmate-${TMATE_VERSION}-static-linux-amd64/tmate"
$TMATE_PATH --version | head -1
print_status "tmate جاهز للعمل"
echo ""

# إنشاء جلسة tmate
echo "[5/5] إنشاء جلسة tmate..."

# حذف الجلسات السابقة
rm -f /tmp/tmate.sock 2>/dev/null
rm -f "$LOG_FILE" 2>/dev/null

# تشغيل tmate في الخلفية
cd "$WORK_DIR"
nohup $TMATE_PATH -S /tmp/tmate.sock new-session -d > "$LOG_FILE" 2>&1 &
TMATE_PID=$!

echo "جاري إنشاء الجلسة (يرجى الانتظار 3 ثوانٍ)..."
sleep 3

# التحقق من إنشاء الجلسة
if [ ! -S /tmp/tmate.sock ]; then
    print_error "فشل في إنشاء جلسة tmate"
    echo "سجل الأخطاء:"
    cat "$LOG_FILE"
    exit 1
fi

print_status "تم إنشاء الجلسة بنجاح!"
echo ""

# استخراج الروابط
echo "جاري استخراج روابط الاتصال..."
sleep 1

# SSH Link (Full access)
SSH_LINK=$($TMATE_PATH -S /tmp/tmate.sock display -p '#{tmate_ssh}' 2>/dev/null)

# SSH Read-Only Link
SSH_RO_LINK=$($TMATE_PATH -S /tmp/tmate.sock display -p '#{tmate_ssh_ro}' 2>/dev/null)

# Web Link
WEB_LINK=$($TMATE_PATH -S /tmp/tmate.sock display -p '#{tmate_web}' 2>/dev/null)

# عرض النتائج
echo ""
echo "=============================================="
echo "          🎉 تم بنجاح! روابط الاتصال:"
echo "=============================================="
echo ""
echo "📡 SSH (كامل الوصول):"
echo "$SSH_LINK"
echo ""
echo "👀 SSH (قراءة فقط):"
echo "$SSH_RO_LINK"
echo ""
echo "🌐 الويب (الأسهل للاستخدام):"
echo "$WEB_LINK"
echo ""
echo "=============================================="
echo "    رابط الويب هو الأسهل للاستخدام!"
echo "=============================================="
echo ""
echo "معلومات الجلسة:"
echo "- PID: $TMATE_PID"
echo "- Socket: /tmp/tmate.sock"
echo "- سجل: $LOG_FILE"
echo ""
echo "لإيقاف الجلسة: kill $TMATE_PID"
echo ""

# حفظ الروابط في ملف
cat > /tmp/tmate-links.txt << EOF
==============================================
          روابط جلسة tmate
==============================================
تم إنشاؤها في: $(date)

📡 SSH (كامل الوصول):
$SSH_LINK

👀 SSH (قراءة فقط):
$SSH_RO_LINK

🌐 الويب:
$WEB_LINK

==============================================
EOF

print_status "تم حفظ الروابط في: /tmp/tmate-links.txt"
echo ""
print_info "يمكن مشاركة هذه الروابط مع الآخرين للوصول إلى طرفية هذه الجلسة!"
