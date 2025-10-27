pipeline {
    agent any
    
    environment {
        AZURE_SUBSCRIPTION_ID = credentials('azure-subscription-id')
        AZURE_CREDENTIALS = credentials('azure-service-principal')
        ACR_NAME = 'portfoliodevacr'
        IMAGE_NAME = 'portfolio'
        IMAGE_TAG = "${env.BUILD_NUMBER}"
        GIT_REPO = 'https://github.com/Finney04S/My_Portfolio_Website.git'
    }
    
    stages {
        stage('Checkout') {
            steps {
                git branch: 'main', url: "${GIT_REPO}"
            }
        }
        
        stage('Build Docker Image') {
            steps {
                script {
                    docker.build("${IMAGE_NAME}:${IMAGE_TAG}")
                    docker.build("${IMAGE_NAME}:latest")
                }
            }
        }
        
        stage('Push to ACR') {
            steps {
                script {
                    sh '''
                        az login --service-principal \
                            -u ${AZURE_CREDENTIALS_USR} \
                            -p ${AZURE_CREDENTIALS_PSW} \
                            --tenant ${AZURE_TENANT_ID}
                        
                        az acr login --name ${ACR_NAME}
                        
                        docker tag ${IMAGE_NAME}:${IMAGE_TAG} \
                            ${ACR_NAME}.azurecr.io/${IMAGE_NAME}:${IMAGE_TAG}
                        
                        docker tag ${IMAGE_NAME}:latest \
                            ${ACR_NAME}.azurecr.io/${IMAGE_NAME}:latest
                        
                        docker push ${ACR_NAME}.azurecr.io/${IMAGE_NAME}:${IMAGE_TAG}
                        docker push ${ACR_NAME}.azurecr.io/${IMAGE_NAME}:latest
                    '''
                }
            }
        }
        
        stage('Terraform Plan') {
            steps {
                dir('terraform') {
                    sh '''
                        terraform init
                        terraform plan -out=tfplan
                    '''
                }
            }
        }
        
        stage('Terraform Apply') {
            when {
                branch 'main'
            }
            steps {
                dir('terraform') {
                    sh 'terraform apply -auto-approve tfplan'
                }
            }
        }
        
        stage('Deploy with Ansible') {
            steps {
                ansiblePlaybook(
                    playbook: 'ansible/playbook.yml',
                    inventory: 'ansible/inventory.ini',
                    extras: "-e acr_login_server=${ACR_NAME}.azurecr.io"
                )
            }
        }
        
        stage('Health Check') {
            steps {
                script {
                    sh '''
                        sleep 30
                        curl -f http://your-website-url || exit 1
                    '''
                }
            }
        }
    }
    
    post {
        success {
            echo 'Deployment successful!'
        }
        failure {
            echo 'Deployment failed!'
        }
        always {
            cleanWs()
        }
    }
}
