# Hextris DevOps Deployment

## Prerequisites
- Docker installed
- AWS CLI installed and configured
- kubectl installed
- Terraform installed
- Helm installed

---

## Docker

1. Navigate to app folder
```bash
cd app
```

2. Build the Docker image
```bash
docker build -t hextris .
```

3. Test the container locally
```bash
docker run -p 8080:8080 hextris
```
Access at http://localhost:8080

4. Tag and push to Docker Hub
```bash
docker tag hextris:latest loukman50/hextris:latest
docker login
docker push loukman50/hextris:latest
```

---

## AWS Infrastructure Setup

### 1. Configure AWS
```bash
aws configure
# Enter your AWS Access Key ID
# Enter your AWS Secret Access Key
# Set region: eu-west-1
# Set output format: json
```

### 2. Deploy with Terraform
```bash
cd terraform
terraform init
terraform plan
terraform apply
```

**Provisioning Steps and architecture:**

To have a better view of the architecture there is a figure in the folder /diagrams that shows a high level overview.

This diagram illustrates a high-level view of the AWS architecture for deploying the containerized Hextris web application on Amazon EKS. It shows a single Availability Zone (AZ) for simplicity, though in the actual setup the infrastructure spans two Availability Zones for high availability.

Here's a summery of the steps of the provision process in each module:

1. **VPC Creation**
   - Creates VPC with CIDR 10.0.0.0/16
   - Provisions 2 public subnets (10.0.0.0/24, 10.0.1.0/24) across 2 AZs
   - Provisions 2 private subnets (10.0.10.0/24, 10.0.11.0/24) across 2 AZs
   - Sets up Internet Gateway for public access
   - Creates single NAT Gateway in first public subnet with Elastic IP
   - Configures route tables:
     - Public route table → Internet Gateway (0.0.0.0/0)
     - Private route table → NAT Gateway (0.0.0.0/0)
   - Applies EKS subnet tags for load balancer discovery

2. **EKS Control Plane**
   - Creates EKS cluster named `my-eks-cluster`
   - Deploys Kubernetes 1.32 control plane
   - Sets up OIDC provider for IRSA (IAM Roles for Service Accounts)
   - Configures cluster endpoints:
     - Public endpoint: enabled (API accessible from internet)
     - Private endpoint: enabled (nodes communicate via VPC)
   - Creates cluster IAM role with AmazonEKSClusterPolicy
   - Deploys control plane in private subnets
   - Enables cluster creator admin permissions via access entry

3. **Worker Nodes**
   - Launches EKS managed node group in private subnets only
   - Deploys 2 t3.medium EC2 instances 
   - Configures node IAM role with policies:
     - AmazonEKSWorkerNodePolicy
     - AmazonEKS_CNI_Policy
     - AmazonEC2ContainerRegistryReadOnly
   - Attaches cluster primary security group to nodes
   - Nodes bootstrap and join cluster via private endpoint
   - Sets up auto-scaling (min: 1, desired: 2, max: 3)
   - Nodes become Ready status

4. **ALB Controller**
   - Creates IAM role for AWS Load Balancer Controller with IRSA
   - Attaches ALB controller IAM policy (190+ permissions, file provided by the official doc and can be dowloaded with this command: 
   ```bash
    curl -o alb-controller-policy.json https://raw.githubusercontent.com/kubernetes-sigs/aws-load-balancer-controller/v2.14.1/docs/install/iam_policy.json
    ```
   - Deploys aws-load-balancer-controller via Helm
   - Controller starts in kube-system namespace
   - Monitors for Ingress resources with class `alb`

**Total deployment time: ~20 minutes**

### 3. Configure kubectl
```bash
aws eks update-kubeconfig --region eu-west-1 --name my-eks-cluster
kubectl get nodes
```

---

## Deploy Application

### 1. Install with Helm
```bash
helm upgrade --install hextris ./helm/hextris 
```

### 2. Wait for ALB provisioning
```bash
kubectl get ingress -w
```

### 3. Get application URL
```bash
kubectl get ingress hextris-hextris -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'
```

### 4. Access the application
Open the URL from step 3 in your browser.

My app is hosted and accebile from: http://k8s-default-hextrish-13310ce4a5-380305714.eu-west-1.elb.amazonaws.com/
---

## Jenkins Pipeline
Since the assignement mentioned only building the docker image, we can skip this step but if we want to push the image to the dockerHub we need to:

### 1. Create Docker Hub Credentials Secret
```bash
kubectl create secret docker-registry dockercred \
  --docker-server=https://index.docker.io/v1/ \
  --docker-username=YOUR_USERNAME \
  --docker-password=YOUR_PASSWORD \
  --namespace default
```
then we need to reference this secret in the Jenkinsfile to autheticate to the dockerHub from our job.

### 2. Configure Jenkins Pipeline

1. Create a new Pipeline job in Jenkins
```
New Item → Enter name → Select "Pipeline" → OK
```

2. Configure the pipeline
```
Pipeline section:
- Definition: Pipeline script from SCM
- SCM: Git
- Repository URL: YOUR_GITHUB_REPO_URL
- Branch: */main 
- Script Path: Jenkinsfile
```

3. Save and run the pipeline

Before we run the biuld we have to make sure that the kubernetes cloud agent is configured and can connect to out kube cluster.

```
Click "Build Now"
```

### 3. What the Pipeline Does

The Jenkinsfile automates the Docker build process:
- Creates a Kubernetes pod with Kaniko container
- Clones the repository
- Builds Docker image from `app/Dockerfile`
- Tags image as `loukman50/hextris:latest`
- If we want to Pushe to Docker Hub we need to remove `--no-push` flag in the Jenkinsfile


---





