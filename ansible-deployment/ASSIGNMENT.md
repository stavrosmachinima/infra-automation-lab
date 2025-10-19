### Questions

1. Assume you are notified about a malfunction in our production system (the api is unreachable). Describe your course of action.
2. A bug occurred in one of our production systems due to a different library used from that in our development environment. What will you suggest as a measure for this to never happen again.

### Assignment 1

You are given this simple Flask application in flask.zip.
You need to get it up and running utilizing VMs (feel free to use any local hypervisor or cloud infra) based on the following guidelines using devops best practices.  
You must use Ansible as your provisioner to install and configure everything.

### Assignment 2
Write a Dockerfile for the application and bring up the complete stack utilizing docker-swarm.

#### Guidelines:

- Application should be installed under /opt/flask
- It is advised to use Ubuntu LTS 24.04 or Debian 12 as your base VM but feel free to use something different if more comfortable.
- The database should be initialized using initdb.py.
- Three instances of the application should run, each in a different VM.
- Each machine should register itself, when it's up, calling the /add_user endpoint.
- Only one endpoint should be exposed in http port 80 that will serve the flask application utilizing round-robin load balancing.
- You should be able to find the necessary libraries and system packages needed by looking through the app.
- You should not need to change the app code in any way.
- Should be able to override configuration options set in config.py.
- The app should be running as non-privileged user.
- App's logs should be captured to /opt/flask/log/application.log.

#### Deliverables:

- Ansible code in a zip. The zip file should have your name and surname. You may return the assignment via email reply to the email you received from us.
- Architecture Diagram that represents the topology of the deployment.
- Provide adequate documentation regarding the deployment procedure. 
- We should be able to execute the playbook and our app will be running and reachable on http port 80 at http://192.168.33.10 and http://devops.myapp.com


We'll evaluate the submission on simplicity, code quality, and use of best practices of the provisioning code. Feel free to ask any questions! Be creative and take liberties where you feel it will improve the deliverable!

** In a case you cannot complete  Assigment 1, proceed in Assigment 2 by mannually creating needed resources and provide alternative commands in order to initiallize and/or run your implementation.
