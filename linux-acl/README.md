# Linux ACL: least-privilege access to backup files

Backup can create files, Monitoring can read known backup files but cannot modify them, and Application has no access to the backup directory. The checks run as the three service accounts, not as root.

## Topology

Four Ubuntu 24.04 containers in Containerlab: `acl-server`, `backup-client`, `monitor-client`, and `app-client`. Each mounts the same local `./shared` folder at `/shared`. The point-to-point links describe the lab topology; file access uses the bind mount, not the network. This is a local POSIX ACL exercise, not NFS or a production security boundary.

## Reproduce

On a Linux host with Containerlab, rootful Docker with its default UID mapping, and a local filesystem that supports POSIX ACLs:

```sh
cd linux-acl
(umask 022; mkdir -p shared)
docker build -t devops-labs/linux-acl:ubuntu24.04 .
sudo containerlab deploy -t topology.clab.yml
sudo sh ./verify.sh
```

Run from a fresh clone. Use `sudo docker build ...` if your Docker setup requires it. The script creates a fresh test directory beneath the bind mount, so re-running doesn't replace existing fixtures.

| Service | Check | Expected | Observed in the original lab |
| --- | --- | --- | --- |
| Backup (UID 2101) | Create the sample | Allowed | Allowed |
| Monitoring (UID 2102) | Read the known file | Allowed | Allowed |
| Monitoring (UID 2102) | Append to the file | Denied | Permission denied |
| Application (UID 2103) | Read the backup file | Denied | Permission denied |
| Application (UID 2103) | Create a file in the backup directory | Denied | Permission denied |

The verifier sets and checks the policy across all four containers. Monitoring receives directory traversal without directory listing. The named file ACL inherits `r-x`, but a regular file created without execute permission has a mask of `rw-` here. The effective permission is the intersection, `r--`:

```text
user:2102:r-x   #effective:r--
group::---
mask::rw-
```

The mode reports `660` because with an extended ACL the group-class bits show the mask, not the owning group's ACL entry. The service accounts use `nologin`; a privileged lab operator uses `runuser` to execute just the tests under those identities.

To stop the lab:

```sh
sudo containerlab destroy -t topology.clab.yml
```

The generated test folders stay in `linux-acl/shared/` for inspection. Use a disposable clone, and don't bind existing or production data into the lab.

References: [Containerlab bind mounts](https://containerlab.dev/manual/nodes/#binds) · [Linux ACL semantics](https://man7.org/linux/man-pages/man5/acl.5.html)
