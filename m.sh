#!/bin/bash

echo "=== Jenkins + Ansible Setup Script ==="
echo ""

# Ask for Maven project directory (already built project)
read -p "Enter FULL path of Maven project (e.g. /home/ivan/Desktop/pg8): " MAVEN_SRC

# Ask for project folder name (inside Jenkins workspace)
read -p "Enter Maven project folder name (e.g. helloworld): " PROJECT_NAME

# Fixed locations (as per your Jenkins plan)
JENKINS_PROJECTS="/opt/jenkins-projects"
ANSIBLE_BASE="/opt/ansible"
ANSIBLE_DIR="$ANSIBLE_BASE/ansible-deploy"
PLAYBOOK="$ANSIBLE_DIR/deploy.yml"

echo ""
echo "Creating directories..."
echo ""

# Create Jenkins projects directory
sudo mkdir -p "$JENKINS_PROJECTS"

# Move Maven project
sudo cp -r "$MAVEN_SRC" "$JENKINS_PROJECTS/"

# Create Ansible directories
sudo mkdir -p "$ANSIBLE_DIR"

# Create Ansible playbook
cat <<EOF | sudo tee "$PLAYBOOK" > /dev/null
---
- name: Deploy Maven Application
  hosts: local
  become: yes

  tasks:
    - name: Create deployment directory
      file:
        path: /opt/myapp
        state: directory
        mode: '0755'

    - name: Copy the JAR file
      copy:
        src: /var/lib/jenkins/workspace/\${JOB_NAME}/${PROJECT_NAME}/target/${PROJECT_NAME}-1.0-SNAPSHOT.jar
        dest: /opt/myapp/${PROJECT_NAME}.jar
        mode: '0755'

    - name: Run application
      shell: nohup java -jar /opt/myapp/${PROJECT_NAME}.jar > /opt/myapp/app.log 2>&1 &
EOF

# Fix permissions for Jenkins
sudo chown -R jenkins:jenkins "$JENKINS_PROJECTS"
sudo chown -R jenkins:jenkins "$ANSIBLE_BASE"

echo ""
echo "=== SETUP COMPLETE ==="
echo ""
echo "PUT THESE VALUES IN JENKINS:"
echo ""
echo "Execute shell:"
echo "cp -r /opt/jenkins-projects/pg8/* ."
echo ""
echo "Maven:"
echo "Goals: clean package"
echo "POM: ${PROJECT_NAME}/pom.xml"
echo ""
echo "Ansible:"
echo "Playbook path: $PLAYBOOK"
echo "Inventory: /etc/ansible/hosts"
echo ""
echo "Archive artifacts:"
echo "${PROJECT_NAME}/target/*.jar"
echo ""


#ls /opt/jenkins-projects
#ls /opt/ansible/ansible-deploy
#sudo -u jenkins cat /opt/ansible/ansible-deploy/deploy.yml


