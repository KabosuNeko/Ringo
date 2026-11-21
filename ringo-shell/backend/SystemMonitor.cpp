#include "SystemMonitor.h"
#include <QFileInfo>
#include <QFile>
#include <QNetworkInterface>
#include <cmath>
#include <algorithm>

SystemMonitor::SystemMonitor(QObject *parent) : QObject(parent) {
    m_telemetryTimer.setInterval(1000);
    m_telemetryTimer.setSingleShot(false);
    connect(&m_telemetryTimer, &QTimer::timeout, this, &SystemMonitor::pollTelemetry);

    // Network and uptime only feed the mini dashboard, so they share the
    // telemetry timer's lifetime (see setTelemetryActive).
    m_netTimer.setInterval(30000);
    m_netTimer.setSingleShot(false);
    connect(&m_netTimer, &QTimer::timeout, this, &SystemMonitor::pollNetwork);

    m_uptimeTimer.setInterval(60000);
    m_uptimeTimer.setSingleShot(false);
    connect(&m_uptimeTimer, &QTimer::timeout, this, &SystemMonitor::pollUptime);
}

void SystemMonitor::setTelemetryActive(bool active) {
    if (m_telemetryActive == active) return;
    m_telemetryActive = active;
    emit telemetryActiveChanged();

    if (m_telemetryActive) {
        // Immediate sampling so the dashboard is populated on open.
        pollRam();
        pollBandwidth();
        pollCpu();
        pollNetwork();
        pollUptime();
        m_telemetryTimer.start();
        m_netTimer.start();
        m_uptimeTimer.start();
    } else {
        m_telemetryTimer.stop();
        m_netTimer.stop();
        m_uptimeTimer.stop();
        m_prevRx = -1;
        m_prevTx = -1;
        m_prevCpuTotal = 0;
        m_prevCpuIdle = 0;
        setRxRate(QStringLiteral("0 B/s"));
        setTxRate(QStringLiteral("0 B/s"));
    }
}

void SystemMonitor::pollTelemetry() {
    pollBandwidth();
    pollCpu();
    pollRam();
}

QString SystemMonitor::fmtRate(double bps) {
    if (!std::isfinite(bps) || bps < 0) return QStringLiteral("...");
    if (bps < 1024) return QString::number(qRound(bps)) + QStringLiteral(" B/s");
    if (bps < 1048576) return QString::number(bps / 1024.0, 'f', 1) + QStringLiteral(" KB/s");
    return QString::number(bps / 1048576.0, 'f', 1) + QStringLiteral(" MB/s");
}

QString SystemMonitor::fmtUptime(double seconds) {
    if (!std::isfinite(seconds) || seconds < 0) return QStringLiteral("...");
    int s = int(seconds);
    int d = s / 86400; s %= 86400;
    int h = s / 3600; s %= 3600;
    int m = s / 60;
    if (d > 0) return QString::number(d) + QStringLiteral("d ") + QString::number(h) + QStringLiteral("h");
    if (h > 0) return QString::number(h) + QStringLiteral("h ") + QString::number(m) + QStringLiteral("m");
    return QString::number(m) + QStringLiteral("m");
}

void SystemMonitor::setRxRate(const QString &v) { if (m_rxRate==v) return; m_rxRate=v; emit rxRateChanged(); }
void SystemMonitor::setTxRate(const QString &v) { if (m_txRate==v) return; m_txRate=v; emit txRateChanged(); }
void SystemMonitor::setIp(const QString &v) { if (m_ip==v) return; m_ip=v; emit ipChanged(); }
void SystemMonitor::setIface(const QString &v) { if (m_iface==v) return; m_iface=v; emit ifaceChanged(); }
void SystemMonitor::setVpn(bool v) { if (m_vpn==v) return; m_vpn=v; emit vpnChanged(); }
void SystemMonitor::setUptime(const QString &v) { if (m_uptime==v) return; m_uptime=v; emit uptimeChanged(); }

void SystemMonitor::pollBandwidth() {
    QFile f(QStringLiteral("/proc/net/dev"));
    if (!f.open(QIODevice::ReadOnly | QIODevice::Text)) return;
    // skip 2 header lines
    f.readLine(); f.readLine();
    qint64 totalRx = 0, totalTx = 0;
    while (!f.atEnd()) {
        const QByteArray line = f.readLine();
        int colon = line.indexOf(':');
        if (colon < 0) continue;
        // Physical interfaces only: a VPN (wg0, tun0) or bridge carries traffic
        // that also crosses the real NIC and would be counted twice. Loopback
        // has no device either.
        const QByteArray iface = line.left(colon).trimmed();
        if (!QFileInfo::exists(QStringLiteral("/sys/class/net/%1/device").arg(QString::fromLatin1(iface)))) continue;
        // fields after colon: rx_bytes ... (8th field) tx_bytes
        const char *p = line.constData() + colon + 1;
        qint64 vals[10];
        int n = 0;
        while (*p && n < 10) {
            while (*p == ' ' || *p == '\t') ++p;
            if (!*p || *p == '\n') break;
            qint64 v = 0;
            while (*p >= '0' && *p <= '9') { v = v * 10 + (*p - '0'); ++p; }
            vals[n++] = v;
        }
        if (n >= 10) { totalRx += vals[0]; totalTx += vals[8]; }
    }
    double rx = double(totalRx);
    double tx = double(totalTx);
    if (m_prevRx < 0) {
        m_prevRx = rx; m_prevTx = tx;
        setRxRate(fmtRate(0));
        setTxRate(fmtRate(0));
        return;
    }
    double dRx = rx - m_prevRx; if (dRx < 0) dRx = 0;
    double dTx = tx - m_prevTx; if (dTx < 0) dTx = 0;
    m_prevRx = rx; m_prevTx = tx;
    setRxRate(fmtRate(dRx));
    setTxRate(fmtRate(dTx));
}

void SystemMonitor::pollCpu() {
    QFile f(QStringLiteral("/proc/stat"));
    if (!f.open(QIODevice::ReadOnly | QIODevice::Text)) return;
    QByteArray line = f.readLine();
    if (!line.startsWith("cpu ")) return;

    const char *p = line.constData() + 4; // skip "cpu "
    quint64 vals[8] = {};
    int n = 0;
    while (*p && n < 8) {
        while (*p == ' ') ++p;
        if (!*p || *p == '\n') break;
        quint64 v = 0;
        while (*p >= '0' && *p <= '9') { v = v * 10 + (*p - '0'); ++p; }
        vals[n++] = v;
    }
    if (n < 4) return;
    // user nice system idle iowait irq softirq steal
    quint64 total = 0;
    for (int i = 0; i < n; ++i) total += vals[i];
    quint64 idleAll = vals[3] + (n > 4 ? vals[4] : 0);

    if (m_prevCpuTotal > 0 && total > m_prevCpuTotal) {
        quint64 dTotal = total - m_prevCpuTotal;
        quint64 dIdle = idleAll > m_prevCpuIdle ? (idleAll - m_prevCpuIdle) : 0;
        int usage = std::clamp(static_cast<int>(std::round(100.0 * (1.0 - double(dIdle) / double(dTotal)))), 0, 100);
        if (m_cpuPercent != usage) {
            m_cpuPercent = usage;
            emit cpuPercentChanged();
        }
    }
    m_prevCpuTotal = total;
    m_prevCpuIdle = idleAll;
}

void SystemMonitor::pollRam() {
    QFile f(QStringLiteral("/proc/meminfo"));
    if (!f.open(QIODevice::ReadOnly | QIODevice::Text)) return;
    quint64 memTotal = 0;
    quint64 memAvailable = 0;
    int found = 0;
    while (found < 2) {
        QByteArray line = f.readLine();
        if (line.isEmpty()) break;
        if (line.startsWith("MemTotal:")) {
            const auto parts = line.simplified().split(' ');
            if (parts.size() >= 2) {
                memTotal = parts[1].toULongLong();
                found++;
            }
        } else if (line.startsWith("MemAvailable:")) {
            const auto parts = line.simplified().split(' ');
            if (parts.size() >= 2) {
                memAvailable = parts[1].toULongLong();
                found++;
            }
        }
    }
    if (memTotal > 0) {
        quint64 memUsed = (memTotal > memAvailable) ? (memTotal - memAvailable) : 0;
        int pct = std::clamp(static_cast<int>(std::round(100.0 * double(memUsed) / double(memTotal))), 0, 100);
        if (m_ramPercent != pct) {
            m_ramPercent = pct;
            emit ramPercentChanged();
        }
    }
}

void SystemMonitor::pollNetwork() {
    QString defaultIface;
    {
        QFile f(QStringLiteral("/proc/net/route"));
        if (f.open(QIODevice::ReadOnly | QIODevice::Text)) {
            f.readLine(); // header
            while (!f.atEnd()) {
                const QByteArray line = f.readLine();
                // fields are tab-separated: iface destination ...
                int tab1 = line.indexOf('\t');
                if (tab1 < 0) continue;
                int tab2 = line.indexOf('\t', tab1 + 1);
                if (tab2 < 0) continue;
                QByteArray dest = line.mid(tab1 + 1, tab2 - tab1 - 1).trimmed();
                if (dest == "00000000") {
                    defaultIface = QString::fromLatin1(line.left(tab1).trimmed());
                    break;
                }
            }
        }
    }
    QString ipStr = QStringLiteral("unknown");
    QString ifaceStr = defaultIface.isEmpty() ? QStringLiteral("unknown") : defaultIface;
    bool vpn = false;
    const auto ifaces = QNetworkInterface::allInterfaces();
    for (const auto &iface : ifaces) {
        QString name = iface.name();
        if (name.startsWith(QStringLiteral("tun")) || name.startsWith(QStringLiteral("wg")) || name.contains(QStringLiteral("proton"))) {
            if (iface.flags().testFlag(QNetworkInterface::IsUp)) vpn = true;
        }
        if (!defaultIface.isEmpty() && name == defaultIface) {
            for (const auto &entry : iface.addressEntries()) {
                auto ip = entry.ip();
                if (ip.protocol() == QAbstractSocket::IPv4Protocol && !ip.isLoopback()) {
                    ipStr = ip.toString();
                    break;
                }
            }
        }
    }
    if (ipStr == QStringLiteral("unknown")) {
        for (const auto &iface : ifaces) {
            if (iface.flags().testFlag(QNetworkInterface::IsUp) && !iface.flags().testFlag(QNetworkInterface::IsLoopBack)) {
                for (const auto &entry : iface.addressEntries()) {
                    auto ip = entry.ip();
                    if (ip.protocol() == QAbstractSocket::IPv4Protocol && !ip.isLoopback()) {
                        ipStr = ip.toString();
                        if (ifaceStr == QStringLiteral("unknown")) ifaceStr = iface.name();
                        break;
                    }
                }
                if (ipStr != QStringLiteral("unknown")) break;
            }
        }
    }
    setIp(ipStr);
    setIface(ifaceStr);
    setVpn(vpn);
}

void SystemMonitor::pollUptime() {
    QFile f(QStringLiteral("/proc/uptime"));
    if (!f.open(QIODevice::ReadOnly | QIODevice::Text)) return;
    QByteArray data = f.readAll();
    double secs = data.split(' ')[0].toDouble();
    setUptime(fmtUptime(secs));
}
