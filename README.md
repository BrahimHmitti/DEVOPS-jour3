# ☸️ DevOps Dojo #3 — Kubernetes Orchestration, Helm, HPA, Blue-Green & Kubeshark

End-to-end Kubernetes orchestration lab deploying and scaling the Guestbook & Redis stack on **Minikube / Kubernetes**.

## 🏗️ Key Components
- **Declarative K8s Manifests**: `pod.yaml`, `deployment.yaml`, `service.yaml`, `redis-simple.yaml` with Liveness & Readiness Probes on `/healthz`.
- **Helm Packaging (`guestbook-chart/`)**: Parameterized Helm chart (`Chart.yaml`, `values.yaml`, `templates/`).
- **Horizontal Pod Autoscaler & Load Testing**: `hpa.yaml` stress-tested with **Grafana k6** (`load-test.js`, `stress-test.js`).
- **Blue-Green Deployment**: `blue-green-blue.yaml`, `blue-green-green.yaml`, `blue-green-service.yaml` & zero-downtime switcher `blue-green-switch.sh`.
- **L4/L7 Network Observability & Secrets**: **Kubeshark** traffic inspection (`kubeshark-manager.sh`) and **External Secrets Operator (ESO)**.

## 🚀 Quick Start
```bash
chmod +x *.sh
./test-tp-complet.sh
```

- 📖 **[Detailed Guide (`how-to-start.md`)](./how-to-start.md)**
- 🛠️ **[Scripts Reference (`README-scripts.md`)](./README-scripts.md)**
- 🧠 **[Engineering Notes (`apprentissage.md`)](./apprentissage.md)**
