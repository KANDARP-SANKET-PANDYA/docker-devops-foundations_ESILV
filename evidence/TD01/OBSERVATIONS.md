# TD01 Observations

## Container IDs
- When stopping and restarting the container (`td01-web`), the container ID stayed the same because the instance was paused, not deleted.
- After removing the container and running `docker run` again, Docker assigned a completely new container ID.

## HTTP Access
- While the container was running, `curl` / browser checks returned `200 OK`.
- Once stopped, `curl` failed with `Connection refused` because NGINX was no longer running.

## Port Binding
- The port binding was set to `127.0.0.1:8080:8080`.
- Using `127.0.0.1` keeps the container bound strictly to localhost so it isn't exposed to external networks.

## Engineer Mode (Remote VPS & Networking)
- **Docker Inspect Location:** `docker inspect` runs on the local client CLI but queries the Docker daemon on the target host (local machine or remote VPS via SSH).
- **SSH Tunneling:** Binding a service to `127.0.0.1` on a remote VPS isolates it to the server's internal loopback interface. A local laptop browser requires an SSH port-forwarding tunnel (`ssh -L`) to map a local port to the remote VPS loopback address.
