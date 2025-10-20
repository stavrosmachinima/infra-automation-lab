# Architecture Diagram

## Assignment 1: Ansible + VMs/Containers

```
┌─────────────────────────────────────────────────────────────┐
│                     Internet / Client                        │
└────────────────────────────┬────────────────────────────────┘
                             │
                             │ HTTP :80
                             ▼
                  ┌──────────────────────┐
                  │   Load Balancer      │
                  │   (lb01)             │
                  │   Nginx              │
                  │   192.168.33.10      │
                  └──────────┬───────────┘
                             │
          ┌──────────────────┼──────────────────┐
          │                  │                  │
          ▼                  ▼                  ▼
    ┌─────────┐        ┌─────────┐       ┌─────────┐
    │ web01   │        │ web02   │       │ web03   │
    │ Flask   │        │ Flask   │       │ Flask   │
    │ :5000   │        │ :5000   │       │ :5000   │
    │.33.11   │        │.33.12   │       │.33.13   │
    └────┬────┘        └────┬────┘       └────┬────┘
         │                  │                  │
         └──────────────────┼──────────────────┘
                            │
               ┌────────────┴────────────┐
               │                         │
               ▼                         ▼
        ┌─────────────┐         ┌──────────────┐
        │   MySQL     │         │    Redis     │
        │   (db01)    │         │  (redis01)   │
        │   :3306     │         │    :6379     │
        │  .33.20     │         │   .33.21     │
        └─────────────┘         └──────────────┘
```

## Assignment 2: Docker Swarm

```
                    Docker Swarm Cluster
    ┌───────────────────────────────────────────────┐
    │                                               │
    │  ┌─────────────┐                            │
    │  │   Nginx LB  │ :80 (published)            │
    │  │  (1 replica)│                            │
    │  └──────┬──────┘                            │
    │         │ frontend network                   │
    │         │                                    │
    │    ┌────┴────┬────────┬─────────┐          │
    │    │         │        │         │          │
    │  ┌─▼───┐  ┌─▼───┐  ┌─▼───┐   │          │
    │  │Flask│  │Flask│  │Flask│   │          │
    │  │ #1  │  │ #2  │  │ #3  │   │          │
    │  └──┬──┘  └──┬──┘  └──┬──┘   │          │
    │     └────────┴────────┴───────┘          │
    │              │ backend network             │
    │     ┌────────┴────────┐                  │
    │     │                 │                  │
    │  ┌──▼────┐      ┌─────▼──┐             │
    │  │MySQL  │      │ Redis  │             │
    │  │(vol)  │      │ (vol)  │             │
    │  └───────┘      └────────┘             │
    └───────────────────────────────────────────┘
```

### Key Components:

- **Nginx**: Reverse proxy with round-robin load balancing
- **Flask**: 3 replicas, stateless application servers
- **MySQL**: Single instance with persistent volume
- **Redis**: Hit counter cache with persistent volume
- **Networks**: Overlay networks for service isolation
