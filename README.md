# Flask Student Registration System

A Flask CRUD application for student records stored in MongoDB. This fork includes two CI/CD examples for the assignment: a Jenkins declarative pipeline and a GitHub Actions workflow.

## Assignment tasks

### Task 1: Jenkins CI/CD pipeline

The Jenkins pipeline has Build, Test, and Deploy to staging stages. It is configured to react to GitHub pushes and sends success or failure email through Jenkins' Email Extension plugin.

Files:

- [Jenkins pipeline source](Jenkinsfile)
- [GitHub Actions pipeline source](.github/workflows/flask-ci-cd.yml)
- [Shared SSH deployment script for GitHub Actions](scripts/deploy.sh)
- [Application tests](test_app.py)
- [Application dependencies](requirements.txt)

The Jenkinsfile runs on a Jenkins agent that has Python 3, `venv`, `rsync`, and a MongoDB service listening at `127.0.0.1:27017`. It deploys from `main` using SSH to a staging host. The remote host must have Python 3, `rsync`, and a `flask-practice` systemd service. Jenkins itself is not installed or configured as part of this repository work, and the pipeline has not been run in Jenkins.

The key Jenkins stages are:

```groovy
stage('Build') {
    steps {
        sh 'python3 -m venv .venv && .venv/bin/pip install -r requirements.txt'
    }
}
stage('Test') {
    steps {
        sh '".venv/bin/python" -m pytest -q'
    }
}
```

The full [Jenkinsfile](Jenkinsfile) also contains the `main`-branch staging deploy, GitHub push trigger, and email notifications.


### Task 2: GitHub Actions CI/CD pipeline

The [Flask CI/CD workflow](.github/workflows/flask-ci-cd.yml) installs Python dependencies, runs pytest against a MongoDB service container, and compiles the app. It deploys to staging on pushes to `staging` and to production for version tags beginning with `v` (for example, `v1.0.0`). The deployment script uses SSH and `rsync`.

The workflow gates deployments on a passing CI job:

```yaml
deploy-staging:
  needs: build-and-test
  if: github.ref == 'refs/heads/staging'
  environment: staging

deploy-production:
  needs: build-and-test
  if: startsWith(github.ref, 'refs/tags/v')
  environment: production
```

See the complete [GitHub Actions workflow](.github/workflows/flask-ci-cd.yml) and [deployment script](scripts/deploy.sh) for all commands.

## Steps I followed

1. Forked the supplied project to [CodeVoyageCyber/flask_Practice](https://github.com/CodeVoyageCyber/flask_Practice) and cloned that fork locally.
2. Reviewed the Flask app, its requirements, and its existing pytest tests to determine what the pipelines need.
3. Added a root-level [Jenkinsfile](Jenkinsfile) with dependency installation, pytest, staging deployment on `main`, and email notifications.
4. Added the [GitHub Actions workflow](.github/workflows/flask-ci-cd.yml) for CI, staging deploys from `staging`, and production deploys from version tags.
5. Added [scripts/deploy.sh](scripts/deploy.sh) to perform SSH-based deployments with host key checking.
6. Documented the prerequisites, secrets, and run steps here.

Jenkins was not installed or run, and no Jenkins screenshots are included. After setting up Jenkins, create a Multibranch Pipeline for this repository, add the GitHub webhook, configure the credentials below, then run a build and capture your own screenshots if required for submission.

## Jenkins setup and run steps

### Prerequisites

- A Jenkins controller and agent with Git, Python 3, `python3 -m venv`, `rsync`, and network access to GitHub and the staging server.
- Jenkins plugins: Pipeline, GitHub, SSH Agent, and Email Extension.
- MongoDB running on the Jenkins agent at `mongodb://127.0.0.1:27017/test_student_db`. The tests insert and remove records in this test database.
- A staging server reachable over SSH. Create the target directory and a `flask-practice` systemd service on that server. The service should run the app from the deployment directory and restart after each deploy.
- The staging account needs permission to write to the deployment directory and restart the service.
- Add the staging server's verified host key to the Jenkins agent's `known_hosts` file so SSH host key checking succeeds.

### Configure Jenkins

1. Create a **Multibranch Pipeline** job and point it to `https://github.com/CodeVoyageCyber/flask_Practice.git`.
2. In GitHub, configure a webhook to the Jenkins GitHub webhook endpoint (`/github-webhook/`). Enable push events. The Jenkinsfile also declares the GitHub push trigger.
3. Add an SSH private key credential with ID `staging-ssh-key`.
4. Set the following environment variables for the Jenkins agent/job: `STAGING_HOST`, `STAGING_USER`, and `STAGING_PATH`.
5. Configure Jenkins SMTP under **Manage Jenkins → System**. Set `BUILD_EMAIL_RECIPIENT` in the job/agent environment and verify the Email Extension plugin can send mail.
6. Run the pipeline. Check the Build and Test stages; on `main`, a passing test stage proceeds to Deploy to staging. Post-build email is sent on success or failure when a recipient is configured.

The Jenkins pipeline source is [Jenkinsfile](Jenkinsfile). The `main` branch deployment uses the Jenkins SSH Agent plugin and the `rsync`/SSH tools installed on the agent.

## GitHub Actions setup and run steps

The workflow runs CI on pushes to `main` and `staging`, and on tags matching `v*`. To enable deployments:

1. Prepare separate staging and production Linux servers. Install Python 3 and `rsync`, create a deployment directory, and configure a `flask-practice` systemd service that can be restarted by the deploy user.
2. In **Settings → Environments**, create `staging` and `production` environments. Add each environment's secrets listed below to its matching environment.
3. Add these Actions secrets:

   | Staging secret | Production secret | Value |
   | --- | --- | --- |
   | `STAGING_HOST` | `PRODUCTION_HOST` | Server hostname or IP |
   | `STAGING_USER` | `PRODUCTION_USER` | SSH deployment user |
   | `STAGING_PATH` | `PRODUCTION_PATH` | Absolute app directory on the server |
   | `STAGING_SSH_KEY` | `PRODUCTION_SSH_KEY` | Private SSH key for that server |
   | `STAGING_KNOWN_HOSTS` | `PRODUCTION_KNOWN_HOSTS` | Verified SSH host-key line(s) for that server |

4. Push to `staging` to deploy there after tests pass. Push a version tag such as `v1.0.0` to deploy to production after tests pass.

Example commands:

```bash
git checkout -b staging
git push -u origin staging

# After merging/releasing the production version:
git tag v1.0.0
git push origin v1.0.0
```

The workflow uses GitHub-hosted Ubuntu runners with MongoDB 7 for tests. Review [`.github/workflows/flask-ci-cd.yml`](.github/workflows/flask-ci-cd.yml) and [`scripts/deploy.sh`](scripts/deploy.sh) for the executable configuration.

## Run locally

```bash
git clone https://github.com/CodeVoyageCyber/flask_Practice.git
cd flask_Practice
python3 -m venv .venv
source .venv/bin/activate       # Windows: .venv\Scripts\activate
pip install -r requirements.txt
```

Set `MONGO_URI` and `SECRET_KEY` in a local `.env` file, then start the app:

```bash
python app.py
```

The application listens at [http://localhost:5000](http://localhost:5000). Run tests with MongoDB available at `127.0.0.1:27017`:

```bash
python -m pytest -q
```

## Existing security workflow

The fork also contains the pre-existing [SecureGate workflow](.github/workflows/securegate.yml), which expects SecureGate and related service secrets. It is separate from the Flask CI/CD workflow described above; configure its required secrets or disable that workflow if it is not part of your setup.

## Application notes

- MongoDB must be reachable through `MONGO_URI` for the app to serve student records.
- Do not commit `.env` files or deployment credentials.
- The tests use a dedicated `test_student_db`; keep that URI pointed at a disposable test database.

## License

MIT. See [LICENSE](LICENSE).
