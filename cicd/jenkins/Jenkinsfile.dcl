pipeline {
    agent any

    environment {
        REGISTRY = "roboshop-registry.${DOMAIN_NAME}"
        REGION = "us-east-1"
    }

    stages {
        stage('Checkout') {
            steps {
                checkout scm
            }
        }

        stage('Build Catalogue') {
            steps {
                sh "docker build -t joindevops/catalogue:latest ./docker/catalogue/"
                sh "docker tag joindevops/catalogue:latest ${env.REGISTRY}/catalogue:${env.BUILD_NUMBER}"
                sh "docker push ${env.REGISTRY}/catalogue:${env.BUILD_NUMBER}"
            }
        }

        stage('Build User') {
            steps {
                sh "docker build -t joindevops/user:latest ./docker/user/"
                sh "docker tag joindevops/user:latest ${env.REGISTRY}/user:${env.BUILD_NUMBER}"
                sh "docker push ${env.REGISTRY}/user:${env.BUILD_NUMBER}"
            }
        }

        stage('Build Cart') {
            steps {
                sh "docker build -t joindevops/cart:latest ./docker/cart/"
                sh "docker tag joindevops/cart:latest ${env.REGISTRY}/cart:${env.BUILD_NUMBER}"
                sh "docker push ${env.REGISTRY}/cart:${env.BUILD_NUMBER}"
            }
        }

        stage('Build Shipping') {
            steps {
                sh "docker build -t joindevops/shipping:latest ./docker/shipping/"
                sh "docker tag joindevops/shipping:latest ${env.REGISTRY}/shipping:${env.BUILD_NUMBER}"
                sh "docker push ${env.REGISTRY}/shipping:${env.BUILD_NUMBER}"
            }
        }

        stage('Build Payment') {
            steps {
                sh "docker build -t joindevops/payment:latest ./docker/payment/"
                sh "docker tag joindevops/payment:latest ${env.REGISTRY}/payment:${env.BUILD_NUMBER}"
                sh "docker push ${env.REGISTRY}/payment:${env.BUILD_NUMBER}"
            }
        }

        stage('Build Frontend') {
            steps {
                sh "docker build -t joindevops/frontend:latest ./docker/frontend/"
                sh "docker tag joindevops/frontend:latest ${env.REGISTRY}/frontend:${env.BUILD_NUMBER}"
                sh "docker push ${env.REGISTRY}/frontend:${env.BUILD_NUMBER}"
            }
        }

        stage('Deploy to Dev') {
            when {
                branch 'main'
            }
            steps {
                sh "kubectl apply -f k8s/argocd-manifests/dev/"
                sh "kubectl rollout status deployment/frontend -n roboshop-dev --timeout=300s"
            }
        }
    }

    post {
        always {
            cleanWs()
        }
    }
}
