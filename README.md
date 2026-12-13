# NexaCloud: load balancing layer on AWS

![AWS](https://img.shields.io/badge/AWS-232F3E?style=flat&logo=amazonaws&logoColor=white)
![EC2](https://img.shields.io/badge/EC2-FF9900?style=flat&logo=amazonec2&logoColor=white)
![Lambda](https://img.shields.io/badge/Lambda-FF9900?style=flat&logo=awslambda&logoColor=white)
![S3](https://img.shields.io/badge/S3-569A31?style=flat&logo=amazons3&logoColor=white)
![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg?style=flat)

> The traffic distribution layer of an intranet migration to AWS: a public Application Load Balancer in front of two web servers and a serverless error page, with a six-month cost estimate of the whole architecture.

## Project context

NexaCloud's intranet had to move to the cloud. A team of three split the work across three AWS Learner Lab accounts: application and database, APIs and images, and **load balancing, which is the part in this repository and the one I built**, together with the cost estimate.

| At a glance | |
|---|---|
| **Type** | Team project (3), Cloud Services course, Universidad Nacional de Colombia (2026) |
| **My scope** | Load balancer, secondary servers, error page, cost estimate |
| **Services** | ALB, EC2, Lambda, S3, IAM role, security groups |
| **Region** | us-east-1 |

The intranet application itself was provided by the course: [vincent-restrepo/servicios-nube-proyecto-2026](https://github.com/vincent-restrepo/servicios-nube-proyecto-2026).

## Preview

**Each server identifies itself**

![Page served by an EC2 instance](./docs/img/pantallazo-1.jpeg)

**Error page served from S3 through Lambda**

![Static error page](./docs/img/pantallazo-2.jpeg)

**Traffic distribution, verified from the terminal**

![curl loop showing the two instance IDs and the error page](./docs/img/pantallazo-3.jpeg)

## Architecture

```mermaid
flowchart LR
    U([Client]) -->|HTTP :80| ALB{{Application<br/>Load Balancer}}
    ALB -->|weight 1| E1[EC2 server 1]
    ALB -->|weight 1| E2[EC2 server 2]
    ALB -->|weight 1| L[Lambda]
    L -->|GetObject| S[(Private S3 bucket<br/>error.html)]
```

**The whole project, across the three labs**

![Full architecture diagram](./docs/img/diagrama.png)

| Component | Configuration |
|---|---|
| Application Load Balancer | Public, HTTP :80, forward to 3 target groups, weight 1 each |
| Target groups 1 and 2 | One `t2.micro` EC2 instance each, port 80 |
| Target group 3 | Lambda function that returns the error page |
| S3 bucket | Private, contains `error.html` |

## Design decisions

- **Mixed target types**: the same listener balances virtual machines and a serverless function.
- **Self-identifying servers**: each page shows its instance ID and Availability Zone, so the distribution can be checked at a glance.
- **IMDSv2** to read instance metadata with a session token.
- **Chained security groups**: the instances accept HTTP only from the load balancer's group.
- **Private bucket**: Block Public Access stays on; the Lambda reads the page with its execution role.
- **Honest status code**: the error page is returned with `503`, not `200`.

## Cost analysis

Estimate for the **whole project**, On-Demand, with [AWS Pricing Calculator](./docs/aws-pricing-calculator.pdf).

| Service | Configuration | USD/month | USD/6 months |
|---|---|---|---|
| EC2 (main app) | 1 × t3.micro + 8 GB gp3 | 8.23 | 49.38 |
| EC2 (secondary) | 2 × t2.micro + 8 GB gp3 each | 18.22 | 109.32 |
| RDS PostgreSQL | db.t4g.micro, 20 GB gp3, Single-AZ | 13.98 | 83.88 |
| Application Load Balancer | 1 ALB | 16.46 | 98.76 |
| API Gateway | ~100,000 requests/month | 0.35 | 2.10 |
| Lambda | 3 functions, ~100,000 invocations/month | 0.00 | 0.00 |
| S3 | 2 buckets, 10 GB each | 0.46 | 2.76 |
| CloudWatch + SNS | 1 alarm + 100 emails | 0.10 | 0.60 |
| Public IPv4 | 5 (3 EC2 + 2 ALB) | 18.25 | 109.50 |
| **Total** | | **76.05** | **456.30** |

**Takeaways**
- Public IPv4 addresses are about 24% of the bill, as much as the two secondary servers.
- The course submission counted 3 addresses (USD 68.75/month). This table corrects it to 5, since an ALB needs one per Availability Zone (minimum two).

## Reproduce it

The layer is provisioned manually in the AWS console.

1. **S3**: create a bucket with *Block Public Access* and upload `web/error.html`.
2. **Lambda**: create a function with `lambda/error-page.py` and set `BUCKET_NAME` and `KEY` in the code.
3. **Security groups**: `SG-ALB` allows TCP 80 from `0.0.0.0/0`; `SG-EC2-Secundarias` allows TCP 80 only from `SG-ALB`.
4. **EC2**: launch two Amazon Linux `t2.micro` instances, using `web/server-1.sh` and `web/server-2.sh` as user data.
5. **Target groups**: one per instance and one of type *Lambda*, allowing Elastic Load Balancing to invoke the function.
6. **ALB**: create it with an HTTP :80 listener forwarding to the three groups.

```bash
for i in {1..9}; do curl -s "http://<ALB_DNS>" | grep -iE "i-[0-9a-f]{17}|Error"; sleep 0.5; done
```

## Credits

The assignment and intranet application were provided by the course and are not included here. The application, database, API and monitoring layers were built by my teammates Efraín Gómez Ramírez and Michael Moreno Valoyes.

## License

Released under the MIT License. See [LICENSE](LICENSE).
