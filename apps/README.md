# Applications

`base/` holds the portable manifests. `homelab/` is the overlay for this
cluster: it sets the namespace and adds the LAN ingress host.

Linkding is the sample workload carried forward from the original Flux
layout. It uses the `local-path` StorageClass that K3s installs, so the
bookmark database lives on the worker's virtual disk (the SSD) rather than
the spinning backup drive. Keep `replicas` at 1. That claim is ReadWriteOnce.

Add the first user from the running pod, or seal an environment secret with
the controller in `infrastructure/sealed-secrets`. Do not commit a password.

```bash
kubectl --namespace linkding exec deploy/linkding -- \
  python manage.py createsuperuser
```

Point `linkding.home.arpa` at the ingress LoadBalancer address. `home.arpa`
is the stand-in domain used everywhere in this repository.
