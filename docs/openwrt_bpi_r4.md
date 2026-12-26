# Banana Pi R4 (OpenWrt) Integration Guide

This document outlines the steps to integrate your BPI-R4 router as the primary Service Discovery and Gateway layer for your NixOS fleet.

## 1. Network Topology
- **Host Bridge (`cbr0`)**: `10.85.46.1/24` (NixOS Workstation container bridge)
- **BPI-R4 LAN**: use a non-overlapping LAN subnet (e.g. `192.168.1.1/24`) with a static route for `10.85.46.0/24` via the workstation's LAN IP — and on the workstation enable IPv4 forwarding (`boot.kernel.sysctl."net.ipv4.ip_forward" = 1`), allow forwarding between the LAN interface and `cbr0` in the firewall, and verify the return route back to the BPI-R4 LAN — or attach a dedicated BPI-R4 port directly to the `cbr0` link as `10.85.46.2/24`. Do not reuse `10.85.46.0/24` on an unbridged LAN, or the subnet route below will not reach `cbr0` containers.

## 2. Service Discovery (DNS)
Use an internal unicast DNS domain (e.g. `home.arpa` per RFC 8375) rather than `.local` (which RFC 6762 reserves for link-local mDNS):
1. **AdGuard Home / Dnsmasq**:
   - Add a custom DNS rewrite: `*.home.arpa` -> `10.85.46.107` (Caddy Proxy).
   - This ensures internal service names (e.g., `authelia.home.arpa`, `grafana.home.arpa`) resolve to the reverse proxy over unicast DNS.
2. **Caddy Virtual Hosts & Trust**:
   - Add matching Caddy site blocks for each `*.home.arpa` hostname so Caddy routes requests to the right backend.
   - Issue certificates for `*.home.arpa` from the internal CA (public CAs cannot issue for private domains) and distribute the internal CA root to client devices.

## 3. WireGuard / Tailscale Subnet Router
- Install `tailscale` or use the OpenWrt WireGuard package.
- Configure the BPI-R4 as a **Subnet Router** advertising `10.85.46.0/24` (requires the `cbr0` attachment or static route from Section 1).
- This allows you to access your AI agents and dashboard from anywhere securely.

## 4. VLAN Isolation (The AI Airlock)
- Create a dedicated VLAN for ports connected to your AI inference nodes.
- Use OpenWrt's firewall to restrict this VLAN to **Local DNS** and **WAN HTTPS** only.
- This creates a hardware-level "Airlock" that mirrors the NixOS Zero-Trust policy.

## 5. Port Forwarding
If you need external access (not recommended, use VPN instead):
- Forward `:443` -> `10.85.46.107:443` (Caddy).
- **Security Warning**: Ensure Authelia is active on all endpoints before doing this.

---
*Status: Pending Activation of BPI-R4.*
