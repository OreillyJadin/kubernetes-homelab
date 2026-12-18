# NFS CSI (optional)

`local-path` is the default volume class. Use it for databases and anything
that wants the SSD.

`nfs-bulk` is a second class aimed at the WD Blue. The Proxmox host exports
`/mnt/bulk/nfs/k8s` to the LAN. The chart is rendered by the optional Argo
CD Application and is left out of the root app until that export exists and
`storageClass.parameters.server` matches the host. Reclaim policy is Retain
so deleting a claim does not delete the directory on the only bulk disk.

The export uses `no_root_squash` so the CSI node plugin can create
directories. It is restricted to the example LAN CIDR by
`infra/scripts/prepare-data-disk.sh`. Do not publish port 2049.

Chart: `csi-driver-nfs` 4.13.6 from
`https://kubernetes-csi.github.io/csi-driver-nfs`.
