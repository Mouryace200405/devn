#!/bin/bash

echo "=== Generic Jenkins + Ansible Setup for ANY Maven Project ==="
echo ""

# Ask for Maven project path
read -p "Enter FULL path of Maven project (must contain pom.xml): " MAVEN_SRC

# Validate pom.xml
if [ ! -f "$MAVEN_SRC/pom.xml" ]; then
  echo "ERROR: pom.xml not found in provided path"
  exit 1
fi

# Ask for Jenkins job name
read -p "Enter Jenkins JOB NAME: " JOB_NAME

# Ask for deployment directory
read -p "Enter DEPLOYMENT directory (e.g. /opt/myapp): " DEPLOY_DIR

# Fixed base directories (standard & safe)
JENKINS_PROJECTS="/opt/jenkins-projects"
ANSIBLE_BASE="/opt/ansible/ansible-deploy"
PLAYBOOK="$ANSIBLE_BASE/deploy.yml"

# Derived paths
WORKSPACE="/var/lib/jenkins/workspace/$JOB_NAME"
PROJECT_NAME="$(basename "$MAVEN_SRC")"
JAR_GLOB="$WORKSPACE/$PROJECT_NAME/target/*.jar"

echo ""
echo "Preparing directories..."
echo ""

# Prepare Jenkins-readable project directory
sudo mkdir -p "$JENKINS_PROJECTS"
sudo rm -rf "$JENKINS_PROJECTS/$PROJECT_NAME"
sudo cp -r "$MAVEN_SRC" "$JENKINS_PROJECTS/"

# Prepare Ansible directory
sudo mkdir -p "$ANSIBLE_BASE"

# Create Ansible playbook
cat <<EOF | sudo tee "$PLAYBOOK" > /dev/null
---
- name: Deploy Maven Application
  hosts: localhost
  connection: local
  become: yes

  tasks:
    - name: Ensure deployment directory exists
      file:
        path: $DEPLOY_DIR
        state: directory
        mode: '0755'

    - name: Copy JAR file
      copy:
        src: "{{ item }}"
        dest: $DEPLOY_DIR/app.jar
        mode: '0755'
      with_fileglob:
        - "$JAR_GLOB"

    - name: Run application
      shell: nohup java -jar $DEPLOY_DIR/app.jar > $DEPLOY_DIR/app.log 2>&1 &
EOF

# Fix ownership for Jenkins
sudo chown -R jenkins:jenkins "$JENKINS_PROJECTS"
sudo chown -R jenkins:jenkins "/opt/ansible"

echo ""
echo "=== SETUP COMPLETE ==="
echo ""
echo "PASTE THESE VALUES INTO JENKINS:"
echo ""
echo "SOURCE CODE MANAGEMENT:"
echo "  None"
echo ""
echo "BUILD STEP 1 (Execute shell):"
echo "  cp -r /opt/jenkins-projects/$PROJECT_NAME/* ."
echo ""
echo "BUILD STEP 2 (Invoke top-level Maven targets):"
echo "  Goals: clean package"
echo "  POM: $PROJECT_NAME/pom.xml"
echo ""
echo "BUILD STEP 3 (Invoke Ansible Playbook):"
echo "  Playbook path: $PLAYBOOK"
echo "  Inventory: /etc/ansible/hosts"
echo "  Become: CHECKED"
echo ""
echo "POST-BUILD ACTION:"
echo "  Archive artifacts: $PROJECT_NAME/target/*.jar"
echo ""
