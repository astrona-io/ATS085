---
estimated_duration: 30m
---

# Lab: Peer A Cluster With A BGP Router And Advertise A Service

Graded lab. **UNTESTED**: the files passed static checks only (`astrona validate`, `bash -n`). The lab has not been run, and the reference solution has not been proven.

The task is in `question.md`; the walkthrough is in `solution.md`.

## Run it

```sh
astrona run -c sections/section-020/module-03/labs/lab-01
astrona submit -c sections/section-020/module-03/labs/lab-01
astrona destroy ats-085-lab-020-03-01
```

## Checks

| Script | What it proves |
| --- | --- |
| `validate-peer-config.sh` | The CiliumBGPPeerConfig router has IPv4 unicast and selects advertisements with the label advertise=bgp |
| `validate-cluster-config.sh` | The CiliumBGPClusterConfig starfleet-bgp selects bgp=enabled nodes and peers with ASN 65000 at the address of worker2 |
| `validate-advertisement.sh` | A CiliumBGPAdvertisement with the label advertise=bgp announces LoadBalancer addresses of Services |
| `validate-session-established.sh` | The router shows its session with the node as Established |
| `validate-route-learned.sh` | The router has a BGP route for the address of the Service bridge |
