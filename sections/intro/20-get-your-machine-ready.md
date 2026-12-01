# Get Your Machine Ready

The exercises run on your computer. Install the `astrona` command-line tool, a container engine that kind can use (Podman or Docker), `kubectl`, `helm`, `curl` and a shell. Sections on Cilium also use the `cilium` command-line tool. The multi-cluster section starts two kind clusters, so keep at least 8 GiB of memory free. Other sections need about 4 GiB.

Every playground and lab starts its own disposable kind cluster and downloads pinned container images and charts. Start one with `astrona run -c <path>` and remove it with `astrona destroy <name>`. Print the kubeconfig of a running environment with `astrona kubeconfig <name>`, and export it as `KUBECONFIG` before you run `kubectl`. Grade a lab with `astrona submit -c <path>`.

If a start fails, run `astrona destroy <name>` for that environment and start it again. Check that the container engine is running and that no other kind cluster uses the same ports. Run one environment at a time.
