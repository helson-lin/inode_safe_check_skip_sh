# iNode 网络自动重连工具

一个用于 macOS 系统的 iNode 客户端网络自动监控和重连工具。当检测到网络连接异常时，自动重启 iNode 客户端服务以恢复网络连接。

> ⚠️ 使用该脚本就不需要自己手动启动iNode客户端（如果你启动了，脚本运行就不正常了。）
> 
> iNode客户端测试版本**iNode E0585**

## 功能特性

- 🔍 **网络监控**：每60秒自动检查网络连通性（百度和网关）
- 🔄 **自动重连**：网络异常时自动重启 iNode 客户端服务
- 📝 **日志记录**：完整的运行日志，包括标准输出和错误输出
- 🔁 **日志轮转**：自动压缩和清理旧日志（每小时轮转，保留4天）
- 🚀 **开机自启**：通过 LaunchDaemon 实现系统级守护进程
- ⏰ **定时执行**：每分钟运行一次检查任务

## 系统要求

- macOS 系统
- 已安装 iNode 客户端（路径：`/Applications/iNodeClient`, 版本：**E0585**）
- root 权限（安装时需要）

## 安装说明

### 1. 下载项目代码

```sh
git clone <repository-url>
cd inode_sh
```

### 2. 执行安装

使用 root 权限运行安装脚本：

```sh
sudo bash ./install.sh
```

### 3. 安装过程

安装脚本会执行以下操作：

1. 提示选择用户目录（脚本将安装到 `~/.inode` 目录）
2. 创建必要的目录结构
3. 复制 `start.sh` 到 `~/.inode/start.sh`
4. 生成 LaunchDaemon 配置文件（`/Library/LaunchDaemons/com.iflytek.network.plist`）
5. 配置日志轮转（如果系统支持）
6. 自动加载并启动服务

### 4. 验证安装

安装完成后，可以通过以下命令检查服务状态：

```sh
# 查看服务是否运行
sudo launchctl list | grep com.iflytek.network

# 查看日志输出
tail -f ~/.inode/log/network_output.log
```

## 文件结构

```
~/.inode/
├── start.sh              # 主执行脚本
└── log/
    ├── network_output.log   # 标准输出日志
    └── network_error.log    # 错误输出日志

/Library/LaunchDaemons/
└── com.iflytek.network.plist  # 系统守护进程配置

/etc/logrotate.d/
└── inode.logrotate       # 日志轮转配置
```

## 使用说明

### 启动服务

服务会在安装完成后自动启动，也会在系统启动时自动运行。

手动启动服务：

```sh
sudo launchctl load -w /Library/LaunchDaemons/com.iflytek.network.plist
```

### 停止服务

```sh
sudo launchctl unload /Library/LaunchDaemons/com.iflytek.network.plist
```

### 重启服务

```sh
sudo launchctl unload /Library/LaunchDaemons/com.iflytek.network.plist
sudo launchctl load -w /Library/LaunchDaemons/com.iflytek.network.plist
```

### 查看日志

**实时查看运行日志：**

```sh
# 查看标准输出
tail -f ~/.inode/log/network_output.log

# 查看错误日志
tail -f ~/.inode/log/network_error.log
```

**查看历史日志：**

```sh
# 查看最近的日志
cat ~/.inode/log/network_output.log

# 查看压缩的历史日志
zcat ~/.inode/log/network_output.log.1.gz
```

## 卸载说明

如需卸载服务，执行以下步骤：

```sh
# 1. 停止并卸载服务
sudo launchctl unload /Library/LaunchDaemons/com.iflytek.network.plist

# 2. 删除配置文件
sudo rm /Library/LaunchDaemons/com.iflytek.network.plist

# 3. 删除脚本和日志目录（可选）
rm -rf ~/.inode

# 4. 删除日志轮转配置（如果存在）
sudo rm /etc/logrotate.d/inode.logrotate
```

## 工作原理

### 监控流程

1. **网络检查**
   - 使用 `ping` 命令检查百度（www.baidu.com）的可达性
   - 检查默认网关的连通性

2. **异常处理**
   - 当检测到网络不可达时，触发重连流程
   - 停止 iNode 客户端的 `AuthenMngService` 和 `iNodeMon` 进程
   - 清理可能的残留进程
   - 重新启动 iNode 客户端服务
   - 等待网络恢复（最多30秒）

3. **日志记录**
   - 所有操作都会记录详细的时间戳和状态信息
   - 日志文件每小时自动轮转，保留最近4天的记录
   - 旧日志自动压缩以节省空间

### 执行间隔

- 服务每 **60秒** 运行一次检查（由 LaunchDaemon 的 `StartInterval` 配置）
- 每次检查耗时通常在几秒到几十秒之间，取决于网络状态

## 故障排除

### 服务无法启动

**问题：** 运行 `launchctl list` 没有看到服务

**解决方案：**

```sh
# 检查 plist 文件是否存在
ls -la /Library/LaunchDaemons/com.iflytek.network.plist

# 检查 start.sh 是否存在且可执行
ls -la ~/.inode/start.sh

# 重新加载服务
sudo launchctl load -w /Library/LaunchDaemons/com.iflytek.network.plist
```

### iNode 客户端路径不正确

**问题：** iNode 客户端不在默认路径 `/Applications/iNodeClient`

**解决方案：**

编辑 `~/.inode/start.sh` 文件，修改第4行的路径：

```sh
service_path="/Applications/iNodeClient"  # 修改为实际路径
```

然后重启服务。

### 日志文件过大

**问题：** 日志文件占用过多磁盘空间

**解决方案：**

1. 检查日志轮转是否正常工作：
   ```sh
   ls -lh ~/.inode/log/
   ```

2. 手动清理旧日志：
   ```sh
   rm ~/.inode/log/*.log.*
   ```

3. 调整日志轮转策略（编辑 `/etc/logrotate.d/inode.logrotate`）

### 网络重连失败

**问题：** 日志显示网络重连失败

**可能原因及解决方案：**

1. **iNode 客户端本身的问题**
   - 尝试手动打开 iNode 客户端检查是否能正常认证
   - 检查账号密码是否正确

2. **网络环境问题**
   - 检查物理网络连接
   - 确认认证系统是否正常

3. **权限问题**
   - 确保服务以 root 权限运行
   - 检查 `~/.inode/start.sh` 的执行权限

## 注意事项

⚠️ **重要提醒：**

1. **备份配置**：在修改任何配置文件之前，建议先备份
2. **日志监控**：定期查看日志，确保服务正常运行
3. **网络环境**：本工具仅适用于 iNode 客户端认证环境
4. **系统更新**：macOS 系统更新可能影响 LaunchDaemon 配置，更新后请检查服务状态
5. **权限要求**：服务需要 root 权限才能正常运行
6. **资源占用**：服务运行占用资源很小，对系统性能影响可忽略

## 技术细节

- **进程管理**：使用 `pgrep`、`pkill` 管理 iNode 进程
- **网络检测**：使用 `ping` 和 `netstat` 检查网络状态
- **定时任务**：使用 macOS LaunchDaemon 实现系统级定时任务
- **日志管理**：使用 logrotate 实现自动日志清理和压缩
- **错误处理**：完善的超时和重试机制

## 许可证

本项目采用 [MIT License](LICENSE) 开源协议。

⚠️ **免责声明：**

**使用本项目所产生的任何风险由使用者自行承担。作者不对因使用本软件而导致的任何直接或间接损失、数据丢失、网络中断、系统故障或其他任何问题承担责任。**

使用本项目即表示您同意：
- 本软件按"原样"提供，不提供任何明示或暗示的保证
- 作者不对软件的适用性、可靠性或准确性做任何承诺
- 您自行承担使用本软件的所有风险和责任
- 在任何情况下，作者均不对使用本软件造成的任何损害负责
- 使用软件进行商业侵害问题，自行承担风险和责任。

请在充分测试后再在生产环境中使用本项目。

## 贡献

欢迎提交 Issue 和 Pull Request！

## 常见问题

**Q: 为什么不能手动启动 iNode 客户端？**

A: 使用该脚本后就不需要自己手动启动 iNode 客户端。如果手动启动了 iNode 客户端，会与脚本产生冲突，导致脚本运行不正常。启动 iNode 客户端后，安全检查会在几分钟内导致断网。

**Q: 脚本会影响系统性能吗？**

A: 不会。脚本运行占用资源很小，仅在检测到网络异常时才会重启 iNode 服务，对系统性能影响可忽略。

**Q: 可以修改检查间隔时间吗？**

A: 可以。编辑 `/Library/LaunchDaemons/com.iflytek.network.plist` 文件，修改 `StartInterval` 的值（单位为秒），然后重启服务即可。