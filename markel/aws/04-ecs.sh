#!/bin/bash
# Tarea 4 - Cluster y servicio ECS Fargate con ALB y healthchecks (CloudShell, us-east-1)
# Sustituye TU_ID_DE_CUENTA por el ID de tu cuenta de AWS.
ACCOUNT_ID=TU_ID_DE_CUENTA
ROLE=arn:aws:iam::$ACCOUNT_ID:role/LabRole
VPC=$(aws ec2 describe-vpcs --filters Name=isDefault,Values=true --query 'Vpcs[0].VpcId' --output text)
SUBS=$(aws ec2 describe-subnets --filters Name=vpc-id,Values=$VPC Name=default-for-az,Values=true --query 'Subnets[0:2].SubnetId' --output text)
ALBSG=$(aws ec2 create-security-group --group-name almitel-alb-sg --description 'ALB AlmiTel' --vpc-id $VPC --query GroupId --output text)
aws ec2 authorize-security-group-ingress --group-id $ALBSG --protocol tcp --port 80 --cidr 0.0.0.0/0
TASKSG=$(aws ec2 create-security-group --group-name almitel-task-sg --description 'Tareas ECS AlmiTel' --vpc-id $VPC --query GroupId --output text)
aws ec2 authorize-security-group-ingress --group-id $TASKSG --protocol tcp --port 80 --source-group $ALBSG
ALB=$(aws elbv2 create-load-balancer --name almitel-alb --subnets $SUBS --security-groups $ALBSG --tags Key=Project,Value=AlmiTel --query 'LoadBalancers[0].LoadBalancerArn' --output text)
TG=$(aws elbv2 create-target-group --name almitel-tg --protocol HTTP --port 80 --vpc-id $VPC --target-type ip --health-check-path / --health-check-interval-seconds 15 --healthy-threshold-count 2 --unhealthy-threshold-count 3 --query 'TargetGroups[0].TargetGroupArn' --output text)
aws elbv2 create-listener --load-balancer-arn $ALB --protocol HTTP --port 80 --default-actions Type=forward,TargetGroupArn=$TG
aws logs create-log-group --log-group-name /ecs/almitel
aws ecs create-cluster --cluster-name almitel-cluster --tags key=Project,value=AlmiTel
aws ecs register-task-definition --family almitel-web --requires-compatibilities FARGATE --network-mode awsvpc --cpu 256 --memory 512 --execution-role-arn $ROLE --task-role-arn $ROLE --container-definitions '[{"name":"web","image":"public.ecr.aws/nginx/nginx:stable","essential":true,"portMappings":[{"containerPort":80}],"logConfiguration":{"logDriver":"awslogs","options":{"awslogs-group":"/ecs/almitel","awslogs-region":"us-east-1","awslogs-stream-prefix":"web"}}}]'
S=$(echo $SUBS | tr -s '[:space:]' ',' | sed 's/,$//')
aws ecs create-service --cluster almitel-cluster --service-name almitel-web --task-definition almitel-web --desired-count 2 --launch-type FARGATE --network-configuration "awsvpcConfiguration={subnets=[$S],securityGroups=[$TASKSG],assignPublicIp=ENABLED}" --load-balancers targetGroupArn=$TG,containerName=web,containerPort=80 --health-check-grace-period-seconds 30 --deployment-configuration 'deploymentCircuitBreaker={enable=true,rollback=true},maximumPercent=200,minimumHealthyPercent=50' --tags key=Project,value=AlmiTel
