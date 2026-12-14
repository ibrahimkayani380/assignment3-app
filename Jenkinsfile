pipeline {
  agent any
  options { timeout(time: 30, unit: 'MINUTES') }
  environment {
    COMPOSE     = 'docker compose -p assignment3'
    TESTS_REPO  = 'https://github.com/ibrahimkayani380/assignment3-tests.git'
    SENDER      = 'ibrahimkayani380@gmail.com'
    DEPLOY_URL  = 'http://16.171.248.161:8081'
  }
  stages {
    stage('Read committer email') {
      steps {
        script {
          env.COMMIT_SHA   = sh(script: 'git rev-parse --short HEAD', returnStdout: true).trim()
          env.COMMIT_NAME  = sh(script: 'git log -1 --pretty=format:%an', returnStdout: true).trim()
          env.COMMIT_EMAIL = sh(script: '''
            e="$(git log -1 --pretty=format:%ae)"
            case "$e" in
              *@users.noreply.github.com)
                login="${e%@*}"; login="${login#*+}"
                pub=$(curl -s https://api.github.com/users/$login | python3 -c 'import sys,json; print(json.load(sys.stdin).get("email") or "")' 2>/dev/null)
                if [ -n "$pub" ]; then e="$pub"; fi ;;
            esac
            echo "$e"
          ''', returnStdout: true).trim()
          echo "Commit ${env.COMMIT_SHA} by ${env.COMMIT_NAME} <${env.COMMIT_EMAIL}>"
        }
      }
    }
    stage('Build and Deploy') {
      steps {
        sh '$COMPOSE up -d --build'
        sh '''
          for i in $(seq 1 60); do
            code=$(curl -s -o /dev/null -w "%{http_code}" http://localhost:8081/ || true)
            if [ "$code" = "200" ]; then echo "Application is up"; exit 0; fi
            sleep 5
          done
          echo "Application did not become ready"
          $COMPOSE logs --tail=40
          exit 1
        '''
      }
    }
    stage('Fetch Selenium tests') {
      steps {
        sh 'rm -rf selenium-tests && git clone --depth 1 $TESTS_REPO selenium-tests'
      }
    }
    stage('Run Selenium tests (container)') {
      steps {
        sh 'docker build -t assignment3-selenium-tests selenium-tests'
        sh '''
          set +e
          docker run --rm --shm-size=1g --network assignment3_default -e BASE_URL=http://web:80 \
            assignment3-selenium-tests > test_output.txt 2>&1
          echo $? > test_exit.txt
          tail -45 test_output.txt
        '''
        script {
          if (readFile('test_exit.txt').trim() != '0') {
            currentBuild.result = 'UNSTABLE'
          }
        }
      }
    }
  }
  post {
    always {
      archiveArtifacts artifacts: 'test_output.txt', allowEmptyArchive: true
      script {
        def output  = fileExists('test_output.txt') ? readFile('test_output.txt') : 'No test output was produced.'
        def lines   = output.readLines()
        def summary = lines ? lines[-1] : ''
        def tail    = lines.size() > 45 ? lines[-45..-1].join('\n') : output
        try {
          mail from: env.SENDER,
               to: env.COMMIT_EMAIL,
               subject: "Assignment 3 | Build #${env.BUILD_NUMBER} | ${currentBuild.currentResult} | ${summary}",
               body: "Hello ${env.COMMIT_NAME},\n\nYour push (commit ${env.COMMIT_SHA}) triggered the pipeline.\n" +
                     "Result: ${currentBuild.currentResult}\nDeployment: ${env.DEPLOY_URL}\nBuild: ${env.BUILD_URL}\n\n" +
                     "Selenium test results:\n${tail}\n"
        } catch (e) {
          echo "Email could not be sent: ${e}"
        }
      }
    }
  }
}
