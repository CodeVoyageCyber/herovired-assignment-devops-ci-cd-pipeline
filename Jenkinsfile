pipeline {
    agent any

    options {
        timestamps()
        disableConcurrentBuilds()
    }

    environment {
        VENV = '.venv'
        MONGO_URI = 'mongodb://127.0.0.1:27017/test_student_db'
    }

    triggers {
        // Also enable the GitHub webhook in the Jenkins job configuration.
        githubPush()
    }

    stages {
        stage('Build') {
            steps {
                sh '''
                    python3 -m venv "$VENV"
                    "$VENV/bin/python" -m pip install --upgrade pip
                    "$VENV/bin/pip" install -r requirements.txt
                '''
            }
        }

        stage('Test') {
            steps {
                sh '"$VENV/bin/python" -m pytest -q'
            }
        }

        stage('Deploy to staging') {
            when {
                branch 'main'
            }
            steps {
                sshagent(credentials: ['staging-ssh-key']) {
                    sh '''
                        set -eu
                        : "${STAGING_HOST:?Set Jenkins environment variable STAGING_HOST}"
                        : "${STAGING_USER:?Set Jenkins environment variable STAGING_USER}"
                        : "${STAGING_PATH:?Set Jenkins environment variable STAGING_PATH}"
                        rsync -az --delete \\
                          --exclude='.git/' --exclude='.env' --exclude='.venv/' \\
                          --exclude='venv/' --exclude='__pycache__/' --exclude='.pytest_cache/' \\
                          ./ "$STAGING_USER@$STAGING_HOST:$STAGING_PATH/"
                        ssh "$STAGING_USER@$STAGING_HOST" \\
                          "cd '$STAGING_PATH' && python3 -m venv .venv && .venv/bin/pip install -r requirements.txt && sudo systemctl restart flask-practice"
                    '''
                }
            }
        }
    }

    post {
        success {
            script {
                if (env.BUILD_EMAIL_RECIPIENT?.trim()) {
                    emailext to: env.BUILD_EMAIL_RECIPIENT,
                        subject: "SUCCESS: ${env.JOB_NAME} #${env.BUILD_NUMBER}",
                        body: "Build, tests, and any eligible deployment passed. ${env.BUILD_URL}"
                }
            }
        }
        failure {
            script {
                if (env.BUILD_EMAIL_RECIPIENT?.trim()) {
                    emailext to: env.BUILD_EMAIL_RECIPIENT,
                        subject: "FAILED: ${env.JOB_NAME} #${env.BUILD_NUMBER}",
                        body: "The pipeline failed. Review the console output: ${env.BUILD_URL}console"
                }
            }
        }
    }
}
