# ingress-nginx

One replica, published as a LoadBalancer. K3s ServiceLB (`svclb`) opens
ports 80 and 443 on the node that hosts the controller. Traefik is disabled
in the K3s server config so the two controllers do not both claim those ports.

`externalTrafficPolicy: Local` keeps client addresses. The Service is only
useful on the LAN. Do not forward 80 or 443 from the home router until TLS
is in place.

Chart: `ingress-nginx` 4.15.1 from `https://kubernetes.github.io/ingress-nginx`.
