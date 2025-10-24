#!/bin/bash

# 检查是否以 root 权限运行
if [ "$EUID" -ne 0 ]; then 
    echo "请使用 sudo 运行此脚本"
    exit 1
fi

# 列出 /Users 目录下的所有用户目录
echo "可用的用户目录："
echo "----------------"
ls -1 /Users | grep -v -E "^(\.|Shared|Deleted Users)" | cat -n

# 让用户选择目录
echo
echo "请选择用户目录（输入数字）："
read -r choice

# 获取选择的目录
USER_HOME=$(ls -1 /Users | grep -v -E "^(\.|Shared|Deleted Users)" | sed -n "${choice}p")
if [ -z "$USER_HOME" ]; then
    echo "无效的选择"
    exit 1
fi

USER_HOME="/Users/$USER_HOME"
CURRENT_USER=$(basename "$USER_HOME")

# 验证用户和主目录是否正确
if [ ! -d "$USER_HOME" ]; then
    echo "选择的目录不存在：$USER_HOME"
    exit 1
fi

# 如果选择了 root 用户，显示警告
if [ "$CURRENT_USER" = "root" ]; then
    echo "⚠️ 警告：不建议使用 root 用户目录，这可能会导致权限问题"
    echo "建议选择普通用户目录"
    read -p "是否继续？(y/n) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        exit 1
    fi
fi

echo "已选择用户: $CURRENT_USER"
echo "用户主目录: $USER_HOME"

# 设置文件路径
SCRIPT_PATH="$USER_HOME/.inode"
PLIST_FILE="com.iflytek.network.plist"
LAUNCH_AGENTS_DIR="/Library/LaunchDaemons"
PLIST_PATH="$LAUNCH_AGENTS_DIR/$PLIST_FILE"
LOG_DIR="$SCRIPT_PATH/log"

# 创建必要的目录
mkdir -p "$LOG_DIR"
mkdir -p "$LAUNCH_AGENTS_DIR"
mkdir -p "$SCRIPT_PATH"

# 拷贝 start.sh 到脚本目录
cp start.sh "$SCRIPT_PATH/start.sh"

# 设置 start.sh 的权限
chown -R root:wheel "$SCRIPT_PATH"
chmod -R 755 "$SCRIPT_PATH"
chmod +x "$SCRIPT_PATH/start.sh"

# 生成 plist 文件
cat > "$PLIST_PATH" << EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>com.iflytek.network</string>
    <key>ProgramArguments</key>
    <array>
        <string>/bin/bash</string>
        <string>$SCRIPT_PATH/start.sh</string>
    </array>
    <key>StartInterval</key>
    <integer>60</integer>
    <key>RunAtLoad</key>
    <true/>
    <key>UserName</key>
    <string>root</string>
    <key>GroupName</key>
    <string>wheel</string>
    <key>KeepAlive</key>
    <true/>
    <key>StandardErrorPath</key>
    <string>$LOG_DIR/network_error.log</string>
    <key>StandardOutPath</key>
    <string>$LOG_DIR/network_output.log</string>
</dict>
</plist>
EOF

# 设置正确的权限
sudo chown root:wheel "$PLIST_PATH"
sudo chmod 644 "$PLIST_PATH"

echo "✅ $PLIST_PATH 文件已生成"

create_logrotate() {
    local logrotate_file="/etc/logrotate.d/inode.logrotate"
    local log_dir="$LOG_DIR"

    # 检查目录是否存在
    if [[ ! -d "$log_dir" ]]; then
        echo "Error: Log directory '$log_dir' does not exist." >&2
        return 1
    fi

    # 创建 logrotate 配置
    cat > "$logrotate_file" << EOF
$log_dir/*.log {
    hourly
    rotate 4
    compress
    delaycompress
    missingok
    notifempty
    create 644 root wheel
}
EOF

    # 设置文件权限
    chmod 644 "$logrotate_file"
    chown root:wheel "$logrotate_file"

    echo "Logrotate configuration created: $logrotate_file"
}

# 配置 logrotate
if [ -d "/etc/logrotate.d" ]; then
    create_logrotate
    echo "✅ logrotate 配置已安装"
else
    echo "⚠️ 未找到 logrotate 配置目录，请手动安装 logrotate"
fi

# 加载服务
echo "正在加载服务..."
# 先尝试卸载已存在的服务
sudo launchctl bootout system "$PLIST_PATH"
# 使用 bootstrap 加载服务
sudo launchctl load -w "$PLIST_PATH"

if [ $? -eq 0 ]; then
    echo "✅ 服务安装完成"
else
    echo "⚠️ 服务加载失败，请检查日志"
    echo "请检查以下内容："
    echo "1. 确保 start.sh 文件存在且具有正确的权限"
    echo "2. 检查日志文件目录权限"
    echo "3. 确保系统有足够的磁盘空间"
fi

echo "📝 日志文件位置："
echo "   - 标准输出：$LOG_DIR/network_output.log"
echo "   - 错误输出：$LOG_DIR/network_error.log"
echo "📊 日志轮转配置："
echo "   - 每小时轮转"
echo "   - 保留最近4天的日志"
echo "   - 轮转后的日志会被压缩"
echo "🔄 服务将每1分钟运行一次"
