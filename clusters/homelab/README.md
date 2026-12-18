# Homelab cluster

One K3s cluster. Argo CD is installed with `bootstrap/install.sh`, which
applies the Helm chart, the AppProject, and the root Application. The
bootstrap Kustomization contains only the root Application. Kustomize will
not load the project from a sibling directory, and the project already lives
in `apps/` so the root Application keeps reconciling it. The root Application
syncs `apps/` and does not sync `bootstrap/`, so it does not fight the Helm
release that installed Argo CD itself.

Child Applications live in `apps/`. `apps/optional/nfs-csi.yaml` is valid and
unused until the 1 TB export is ready.

The Git remote is `https://github.com/OreillyJadin/kubernetes-homelab` on
`main`. A public checkout needs no repository credential. If the repository
is made private later, add a read-only deploy token as a Sealed Secret and
reference it from the Applications. Do not commit the token.
