#!/bin/bash
# Tarea 3 - Repositorios ECR (AWS CloudShell, us-east-1)
for r in almitel-web almitel-app; do
aws ecr create-repository --repository-name $r --image-tag-mutability IMMUTABLE --image-scanning-configuration scanOnPush=true --encryption-configuration encryptionType=AES256 --tags Key=Project,Value=AlmiTel
aws ecr put-lifecycle-policy --repository-name $r --lifecycle-policy-text '{"rules":[{"rulePriority":1,"description":"keep last 10","selection":{"tagStatus":"any","countType":"imageCountMoreThan","countNumber":10},"action":{"type":"expire"}}]}'
done
aws ecr describe-repositories --query 'repositories[].[repositoryName,imageTagMutability,imageScanningConfiguration.scanOnPush]' --output text
