// Disposable controller on an isolated GitHub runner, bound to loopback only.
import jenkins.model.Jenkins
import hudson.security.SecurityRealm
import hudson.security.AuthorizationStrategy
import hudson.plugins.git.GitSCM
import hudson.plugins.git.BranchSpec
import hudson.plugins.git.UserRemoteConfig
import org.jenkinsci.plugins.workflow.job.WorkflowJob
import org.jenkinsci.plugins.workflow.cps.CpsScmFlowDefinition

def j = Jenkins.get()
j.setNumExecutors(1)
j.setLabelString('docker')
j.setSecurityRealm(SecurityRealm.NO_AUTHENTICATION)
j.setAuthorizationStrategy(AuthorizationStrategy.UNSECURED)
j.setCrumbIssuer(null)
def job = j.createProject(WorkflowJob, 'roboshop-release-smoke')
def scm = new GitSCM(
    [new UserRemoteConfig('https://github.com/dhanushgs7/roboshop-platform.git', null, null, null)],
    [new BranchSpec(System.getenv('REVISION'))],
    false, [], null, null, []
)
def definition = new CpsScmFlowDefinition(scm, 'cicd/jenkins/Jenkinsfile')
definition.setLightweight(false)
job.setDefinition(definition)
job.save()
j.save()
