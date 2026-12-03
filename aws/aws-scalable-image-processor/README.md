# AWS Scalable Containerized Application

![AWS](https://img.shields.io/badge/AWS-232F3E?style=for-the-badge&logo=amazonwebservices&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-2496ED?style=for-the-badge&logo=docker&logoColor=white)
![Python](https://img.shields.io/badge/Python-3776AB?style=for-the-badge&logo=python&logoColor=white)
![Flask](https://img.shields.io/badge/Flask-000000?style=for-the-badge&logo=flask&logoColor=white)
![Linux](https://img.shields.io/badge/Linux-FCC624?style=for-the-badge&logo=linux&logoColor=black)

## Project Overview

This project demonstrates the deployment, monitoring, automatic scaling and troubleshooting of a containerized web application on Amazon Web Services (AWS).

The application was developed using Python and Flask, containerized with Docker, stored in Amazon ECR and deployed using Amazon ECS on EC2 infrastructure spanning two Availability Zones.

The project successfully demonstrated a complete automatic application scaling cycle, increasing the desired task count from two to three under CPU load and automatically returning to two when demand decreased.

Developed as part of my DevOps engineering training with CoderCo.

## Project Highlights

- Containerized Python application using Docker and Gunicorn.
- Centralized container image storage using Amazon ECR.
- Container orchestration using Amazon ECS on EC2.
- Multi-Availability Zone compute infrastructure.
- Application Load Balancer with automated health checks.
- Dynamic container host port allocation.
- CPU-based automatic scale-out and scale-in.
- IAM task roles and ECS Exec.
- CloudWatch monitoring and troubleshooting.
- Practical infrastructure testing and technical documentation.

## AWS Architecture

![AWS Architecture](aws-architecture.png)

The diagram illustrates the intended multi-AZ architecture and available ECS task placement across two Availability Zones.

### Application Request Flow

1. A user sends an HTTP request to the Application Load Balancer.
2. The load balancer identifies a healthy registered target.
3. Traffic is forwarded to the dynamically assigned host port.
4. The request reaches the Flask container running on EC2.
5. Gunicorn processes the request and returns the application response.

Separately, CloudWatch collects CPU utilization metrics, which ECS Service Auto Scaling uses to adjust the desired task count.

## Technologies Used

| Technology | Purpose |
|---|---|
| Python and Flask | Web application development |
| Gunicorn | WSGI application server |
| Docker | Application containerization |
| Amazon ECR | Container image registry |
| Amazon ECS | Container orchestration |
| Amazon EC2 | Compute infrastructure |
| Application Load Balancer | Traffic distribution and health checks |
| EC2 Auto Scaling Group | Infrastructure capacity management |
| ECS Service Auto Scaling | Automatic application scaling |
| Amazon VPC | Network infrastructure |
| AWS IAM | Access control and permissions |
| Amazon CloudWatch | Monitoring and logging |
| ECS Exec | Remote container troubleshooting |
| AWS CLI | AWS resource interaction |
| Git and GitHub | Version control and documentation |

## Infrastructure Configuration

| Component | Configuration |
|---|---|
| AWS Region | eu-west-2 — London |
| VPC CIDR | 10.0.0.0/16 |
| Public Subnet 1 | 10.0.1.0/24 |
| Public Subnet 2 | 10.0.3.0/24 |
| Availability Zones | eu-west-2a and eu-west-2b |
| EC2 Instance Type | t3.small |
| Registered EC2 Instances | 2 |
| ECS Launch Type | EC2 |
| Container Network Mode | Bridge |
| Container Port | 5006 |
| Host Port | Dynamically assigned |
| Task CPU | 0.5 vCPU |
| Task Memory | 512 MiB |
| ALB Listener | HTTP port 80 |
| Health Check Endpoint | /health |
| Minimum ECS Tasks | 2 |
| Maximum ECS Tasks | 4 |
| CPU Scaling Target | 70% |

## Project Structure

```text
aws-scalable-image-processor/
├── app.py
├── requirements.txt
├── Dockerfile
├── .dockerignore
├── .gitignore
├── aws-architecture.png
├── README.md
├── templates/
│   └── index.html
└── screenshots/
```

## Phase 1 — Local Application Development

I developed a lightweight Flask application with two endpoints:

- `/` — Displays the application homepage.
- `/health` — Returns a JSON health response with HTTP status code 200.

### Application Code

```python
from flask import Flask, render_template, jsonify

app = Flask(__name__)

@app.route("/")
def home():
    return render_template("index.html")

@app.route("/health")
def health():
    return jsonify({"status": "healthy"}), 200

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5006)
```

### Python Virtual Environment

I created a virtual environment to isolate Python dependencies from other local projects.

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
python3 app.py
```

### Application Dependencies

```text
Flask
boto3
gunicorn
```

Boto3 was included in preparation for future AWS image-processing functionality.

### Health Check Verification

```bash
curl -i http://127.0.0.1:5006/health
```

Response:

```json
{"status": "healthy"}
```

The application successfully returned HTTP status code 200.

![Local Flask application](screenshots/02-local-flask-homepage.png)

## Phase 2 — Docker Containerization

I created a Dockerfile using a lightweight Python base image and Gunicorn as the application server.

### Dockerfile

```dockerfile
FROM python:3.12-slim

WORKDIR /app

COPY requirements.txt .

RUN pip install --no-cache-dir -r requirements.txt

COPY . .

EXPOSE 5006

CMD ["gunicorn", "--bind", "0.0.0.0:5006", "app:app"]
```

### Building the Docker Image

```bash
docker build -t aws-image-processor:v1 .
```

### Running the Container

```bash
docker run -d \
  --name image-processor \
  -p 5006:5006 \
  aws-image-processor:v1
```

### Container Verification

```bash
docker ps
docker logs image-processor
curl -i http://localhost:5006/health
```

I verified that application requests were handled by Gunicorn inside the Docker container rather than the local Flask development server.

### Docker Layer Caching

I modified the application homepage and created a second image version.

```bash
docker build -t aws-image-processor:v2 .
```

| Build | Observed Build Time |
|---|---:|
| Initial build | 5.5 seconds |
| Subsequent cached build | 1.2 seconds |
| Observed reduction | 78.2% |

Docker reused the dependency installation layer because the requirements file had not changed.

I also ran both application versions simultaneously using different host ports.

| Container | Host Port | Container Port |
|---|---:|---:|
| Application V1 | 5006 | 5006 |
| Application V2 | 5007 | 5006 |

This demonstrated container network isolation and host-to-container port mapping.

![Docker images and running containers](screenshots/10-docker-images-and-containers.png)

## Phase 3 — Amazon Elastic Container Registry

I created an Amazon ECR repository named `aws-image-processor` to store application container images.

The container image was uploaded to ECR and referenced by the ECS task definition using its image digest.

This provided an immutable image reference and separated application packaging from infrastructure deployment.

### Example ECR Deployment Commands

```bash
AWS_REGION=eu-west-2

AWS_ACCOUNT_ID=$(aws sts get-caller-identity \
  --query Account \
  --output text)

ECR_URI="${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com/aws-image-processor"

aws ecr get-login-password --region "$AWS_REGION" \
  | docker login \
  --username AWS \
  --password-stdin \
  "${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"

docker build --platform linux/amd64 \
  -t aws-image-processor:v2 .

docker tag aws-image-processor:v2 "$ECR_URI:v2"

docker push "$ECR_URI:v2"
```

The AMD64 platform is appropriate for the x86-based EC2 instances used in this deployment.

![Amazon ECR container images](screenshots/13-ecr-image-list.png)

## Phase 4 — Amazon ECS and EC2 Infrastructure

I created an ECS cluster named `devops-image-processor-cluster`.

The cluster used an EC2 capacity provider backed by an EC2 Auto Scaling Group.

The infrastructure was expanded to two t3.small EC2 instances across separate Availability Zones.

### ECS Task Definition

The task definition, `devops-image-processor-task`, specified:

- Container image stored in Amazon ECR.
- Linux operating system.
- x86_64 architecture.
- Bridge network mode.
- Container port 5006.
- Dynamic host port allocation.
- CPU allocation of 0.5 vCPU.
- Memory allocation of 512 MiB.
- CloudWatch container logging.
- IAM task execution role.

### ECS Service

The ECS service managed application deployments and maintained the desired task count.

I configured and investigated:

- EC2 capacity providers.
- Rolling deployments.
- Deployment circuit breakers.
- Task placement strategies.
- Availability Zone rebalancing.
- Desired task count management.

![Successful ECS service deployment](screenshots/19-ecs-service-deployment.png)

## Phase 5 — Application Load Balancing

I configured an internet-facing Application Load Balancer to distribute HTTP requests across healthy application tasks.

### Load Balancer Configuration

| Component | Configuration |
|---|---|
| Load Balancer | devops-image-processor-alb |
| Scheme | Internet-facing |
| Listener | HTTP port 80 |
| Target Group | devops-image-processor-tg |
| Target Type | Instance |
| Health Check Protocol | HTTP |
| Health Check Path | /health |

### Dynamic Port Mapping

Dynamic port mapping allowed multiple ECS tasks to run on the same EC2 instance without host port conflicts.

| ECS Task | Host Port | Container Port |
|---|---:|---:|
| Task 1 | 32768 | 5006 |
| Task 2 | 32769 | 5006 |

The ECS service registered the dynamically assigned host ports with the load balancer target group.

### Application Verification

```bash
curl -i "http://${ALB_DNS}/health"
```

The application successfully returned HTTP status code 200 through the Application Load Balancer.

The deployed application was also accessible through the load balancer DNS name using a web browser.

![Application successfully deployed on AWS](screenshots/20-alb-application-homepage.png)

## Phase 6 — Multi-AZ Infrastructure

I expanded the EC2 infrastructure across two Availability Zones to support improved application resilience.

Initially, both ECS tasks were running on the same EC2 instance, despite additional infrastructure capacity becoming available.

This highlighted an important distinction between infrastructure availability and application availability.

Having EC2 instances across multiple Availability Zones does not automatically guarantee that application tasks are distributed evenly.

I investigated ECS task placement strategies and Availability Zone rebalancing to improve the architecture.

Further controlled failure testing would be required to establish complete Availability Zone resilience.

![Two registered ECS container instances](screenshots/28-ecs-two-registered-instances.png)

## Phase 7 — IAM and ECS Exec

I created a dedicated IAM task role named `devops-image-processor-task-role`.

The role provided the Systems Manager messaging permissions required for ECS Exec.

### IAM Policy

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "ssmmessages:CreateControlChannel",
        "ssmmessages:CreateDataChannel",
        "ssmmessages:OpenControlChannel",
        "ssmmessages:OpenDataChannel"
      ],
      "Resource": "*"
    }
  ]
}
```

I created a second ECS task definition revision, assigned the IAM task role and enabled ECS Exec.

This allowed me to access running containers without requiring SSH or an EC2 key pair.

### Connecting to a Running Container

```bash
aws ecs execute-command \
  --region eu-west-2 \
  --cluster devops-image-processor-cluster \
  --task "$TASK_ID" \
  --container Main \
  --interactive \
  --command "/bin/sh"
```

### Container Environment Verification

```bash
pwd
ls
whoami
hostname
```

These commands confirmed that I was operating inside the application container rather than AWS CloudShell.

![Successful ECS Exec connection](screenshots/38-ecs-exec-command.png)

## Phase 8 — ECS Service Auto Scaling

I configured a target tracking scaling policy based on average ECS service CPU utilization.

### Scaling Configuration

| Configuration | Value |
|---|---|
| Policy Name | devops-cpu-scaling |
| Policy Type | Target tracking |
| Metric | ECSServiceAverageCPUUtilization |
| Minimum Tasks | 2 |
| Maximum Tasks | 4 |
| Target CPU Utilization | 70% |
| Initial Desired Count | 2 |

### Controlled CPU Load Testing

To test automatic scaling, I generated a controlled five-minute CPU workload inside the application containers.

```bash
python -c 'import time; end = time.monotonic() + 300; exec("while time.monotonic() < end:\n    pass")'
```

The workload automatically stopped after approximately 300 seconds.

### Initial Scaling Test

During the initial test, I generated CPU load inside only one of the two running containers.

The average ECS service CPU utilization reached approximately 50%, which was below the configured 70% scaling target.

This demonstrated the importance of understanding service-level CPU utilization rather than relying solely on the highest utilization of an individual container.

### Successful Automatic Scale-Out

I established separate ECS Exec sessions in both running containers and generated CPU load simultaneously.

The average service CPU utilization exceeded 70%, reaching approximately 70.8% during the observed measurement.

ECS Service Auto Scaling subsequently increased the desired task count from two to three.

The additional task was successfully registered with the Application Load Balancer, and all three targets were reported as healthy.

![CPU scaling target exceeded](screenshots/42-service-cpu-target-exceeded.png)

![Successful automatic scale-out](screenshots/44-automatic-scale-out-success.png)

### Successful Automatic Scale-In

After the controlled CPU workload ended, CPU utilization returned toward its normal baseline.

ECS Service Auto Scaling automatically reduced the desired task count from three back to two.

The successful scaling activity confirmed that ECS fulfilled the requested capacity adjustment.

![Successful automatic scale-in](screenshots/50-automatic-scale-in-success.png)

### Automatic Scaling Timeline

| Event | Time — 3 December 2026 | Desired Task Count |
|---|---|---:|
| Initial application capacity | Before load testing | 2 |
| Scale-out started | 13:12 UTC | 3 |
| Scale-out completed | 13:13 UTC | 3 |
| Scale-in started | 13:29 UTC | 2 |
| Scale-in completed | 13:30 UTC | 2 |

```mermaid
flowchart LR
    A[2 ECS Tasks] --> B[CPU Load Increases]
    B --> C[CPU Target Exceeded]
    C --> D[3 ECS Tasks]
    D --> E[CPU Load Ends]
    E --> F[CPU Utilization Decreases]
    F --> G[2 ECS Tasks]
```

## Final Testing Results

| Test | Result |
|---|---|
| Local Flask application | Passed |
| Local health endpoint | Passed |
| Docker container deployment | Passed |
| Multiple container versions | Passed |
| ECR image upload | Passed |
| ECS service deployment | Passed |
| Application Load Balancer connectivity | Passed |
| Dynamic host port mapping | Passed |
| Multi-AZ EC2 infrastructure | Verified |
| ECS Exec connection | Passed |
| CPU scaling target exceeded | Verified |
| Automatic application scale-out | Passed |
| Three healthy ALB targets | Verified |
| Automatic application scale-in | Passed |
| Desired count restored to two | Verified |
| Automatic EC2 infrastructure scaling | Further testing required |
| Complete Availability Zone failover | Further testing required |

The existing EC2 infrastructure had sufficient capacity to accommodate the additional ECS task.

The scaling history also contained unsuccessful scaling attempts, including a later attempt recorded at 13:35 UTC. Their exact causes were not conclusively established.

Both successful scale-out and scale-in operations were independently recorded in the ECS scaling history.

## Application Scaling vs Infrastructure Scaling

One of the most important lessons from this project was understanding the difference between ECS Service Auto Scaling and EC2 Auto Scaling.

| ECS Service Auto Scaling | EC2 Auto Scaling |
|---|---|
| Adjusts application task count | Adjusts EC2 instance count |
| Scales containerized workloads | Scales underlying compute capacity |
| Responds to application metrics | Responds to infrastructure scaling policies |
| Adds or removes ECS tasks | Launches or terminates EC2 instances |

The practical scaling test demonstrated automatic ECS task scaling.

Automatic EC2 instance scaling remains an area for further testing.

Reducing the number of ECS tasks releases application capacity but does not necessarily reduce EC2 billing unless the underlying instance capacity is also reduced.

## Challenges and Troubleshooting

### 1. Local Port Conflict

The local Flask development server and Docker were both using port 5006.

I investigated the listening processes using:

```bash
lsof -nP -iTCP:5006 -sTCP:LISTEN
```

I identified the local Python process and stopped the Flask development server.

I then verified the HTTP response headers and confirmed that requests were handled by Gunicorn inside the Docker container.

### 2. Docker Image Versions

After building the second Docker image, I initially expected the existing container to display the updated application automatically.

I learned that building a new image does not automatically replace an existing running container.

I created a separate container from the updated image and assigned it a different host port.

### 3. Uneven ECS Task Distribution

Both ECS tasks initially ran on the same EC2 instance.

I investigated the relationship between available EC2 capacity, ECS placement strategies and Availability Zone rebalancing.

This improved my understanding of multi-AZ infrastructure and application resilience.

### 4. ECS Exec Environment

Initially, I was operating inside AWS CloudShell rather than the application container.

I used the AWS CLI to connect explicitly to a running ECS task and verified the environment using Linux commands and container hostnames.

### 5. CPU Scaling Threshold

Generating CPU load in only one container was insufficient to exceed the service average CPU target.

I investigated CloudWatch metrics and identified the difference between individual task utilization, service utilization and cluster utilization.

Generating load across both containers successfully triggered automatic scale-out.

### 6. Unsuccessful Scaling Activities

Some scaling activities were recorded as failed.

I monitored the scaling history and confirmed that subsequent scaling operations successfully increased and decreased the desired task count.

The root causes of the unsuccessful activities remain opportunities for further investigation.

## Security Considerations

The project incorporated the following security practices:

- IAM roles instead of hardcoded AWS credentials.
- Dedicated ECS task permissions.
- Separate task execution and application task roles.
- ECS Exec instead of direct SSH access.
- Application Load Balancer health checks.
- Docker and Git ignore files.
- Immutable ECR image references using image digests.

This project was implemented as a learning environment rather than a production-ready system.

Further security improvements would include private application subnets, HTTPS, more restrictive network access, non-root container execution and automated vulnerability scanning.

## Monitoring and Observability

Amazon CloudWatch was used to monitor:

- ECS service CPU utilization.
- ECS cluster CPU utilization.
- Workload changes during testing.
- Application scaling behavior.

CloudWatch container logging was also configured.

The ECS console and Application Load Balancer target group were used to verify running task counts, deployment status, registered container instances, target health and scaling activity history.

## Key Learning Outcomes

Through this project, I developed practical experience in:

- Python application development.
- Python virtual environments.
- Docker image creation and optimization.
- Docker layer caching and port mapping.
- Amazon ECR image management.
- ECS container orchestration.
- EC2-backed container infrastructure.
- Application Load Balancing.
- Multi-AZ infrastructure design.
- Dynamic port allocation.
- CPU-based application scaling.
- IAM task and execution roles.
- ECS Exec container troubleshooting.
- CloudWatch metrics and monitoring.
- Infrastructure troubleshooting.
- Technical documentation and version control.

## Cost Management and Resource Cleanup

AWS resources can continue generating charges even when an application is not actively receiving traffic.

The resource cleanup plan includes:

- Disabling ECS Service Auto Scaling.
- Scaling down and removing the ECS service.
- Deleting the Application Load Balancer.
- Deleting unused target groups.
- Removing unused ECS capacity providers.
- Removing the project EC2 Auto Scaling Group and associated instances.
- Deleting unused ECS cluster resources.
- Reviewing ECR image storage.
- Reviewing CloudWatch log retention.
- Reviewing unused EBS volumes, Elastic IP addresses and NAT Gateways.

Shared resources should only be removed after confirming that they are not required by other projects.

## Additional Project Evidence

The screenshots directory contains additional evidence of the infrastructure configuration, application deployment, troubleshooting, monitoring and scaling tests.

[View project screenshots](screenshots/)

## Future Improvements

- Rebuild the infrastructure using Terraform.
- Implement repeatable Infrastructure as Code.
- Automate application deployments using CI/CD pipelines.
- Implement S3 image uploads.
- Implement Lambda-based thumbnail generation.
- Move application instances into private subnets.
- Configure HTTPS using AWS Certificate Manager.
- Integrate Route 53 DNS.
- Implement container-level health checks.
- Improve dependency version pinning.
- Implement automated container vulnerability scanning.
- Test automatic EC2 infrastructure scaling.
- Perform controlled Availability Zone failure testing.
- Implement additional CloudWatch alarms and notifications.

The original project concept included an image-processing platform using S3 and Lambda. These features have not yet been implemented.

The current application provides the containerized infrastructure foundation for that future functionality.

## Conclusion

This project demonstrates my ability to deploy, monitor, scale and troubleshoot a containerized application on AWS.

Rather than simply configuring cloud services, I performed practical tests to verify application connectivity, container deployment, load balancer health checks and automatic application scaling.

The most significant achievement was successfully demonstrating a complete automatic application scaling cycle:

**2 tasks → 3 tasks → desired capacity restored to 2 tasks.**

This project strengthened my understanding of AWS infrastructure, container orchestration, networking, monitoring, security and troubleshooting.

My next objective is to recreate this infrastructure using Terraform, moving from manual cloud resource configuration toward automated, repeatable Infrastructure as Code.

---

**DevOps Engineering Portfolio | CoderCo**

Building practical cloud infrastructure through hands-on learning, experimentation and continuous improvement.