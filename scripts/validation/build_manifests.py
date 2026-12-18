from pathlib import Path
from collections import defaultdict
from xml.sax.saxutils import escape
base=Path(__file__).resolve().parents[2]; b=base/'force-app/main/default'
n='http://soap.sforce.com/2006/04/metadata'
def emit(name,types):
 chunks=[]
 for typ,items in sorted(types.items()):
  if items:chunks.append('    <types>\n'+''.join('        <members>'+escape(x)+'</members>\n' for x in sorted(set(items)))+'        <name>'+typ+'</name>\n    </types>')
 (base/'manifest'/name).write_text('<?xml version="1.0" encoding="UTF-8"?>\n<Package xmlns="'+n+'">\n'+'\n'.join(chunks)+'\n    <version>68.0</version>\n</Package>\n')
core=defaultdict(list)
mapping={'applications':('CustomApplication','.app-meta.xml'),'approvalProcesses':('ApprovalProcess','.approvalProcess-meta.xml'),'classes':('ApexClass','.cls-meta.xml'),'triggers':('ApexTrigger','.trigger-meta.xml'),'customMetadata':('CustomMetadata','.md-meta.xml'),'customPermissions':('CustomPermission','.customPermission-meta.xml'),'flexipages':('FlexiPage','.flexipage-meta.xml'),'flows':('Flow','.flow-meta.xml'),'layouts':('Layout','.layout-meta.xml'),'permissionsets':('PermissionSet','.permissionset-meta.xml'),'permissionsetgroups':('PermissionSetGroup','.permissionsetgroup-meta.xml'),'queues':('Queue','.queue-meta.xml'),'roles':('Role','.role-meta.xml'),'sharingRules':('SharingRules','.sharingRules-meta.xml'),'tabs':('CustomTab','.tab-meta.xml'),'workflows':('Workflow','.workflow-meta.xml')}
for folder,(typ,suffix) in mapping.items():
 for p in (b/folder).glob('*'+suffix):core[typ].append(p.name[:-len(suffix)].replace('%28','(').replace('%29',')'))
for p in (b/'objects').iterdir():
 if p.name.endswith(('__c','__mdt')):
  core['CustomObject'].append(p.name)
  # Explicit child components preserve fields/layout record types in manifest-driven deployments.
  for dir,typ,suffix in [('fields','CustomField','.field-meta.xml'),('validationRules','ValidationRule','.validationRule-meta.xml'),('recordTypes','RecordType','.recordType-meta.xml'),('listViews','ListView','.listView-meta.xml')]:
   for q in (p/dir).glob('*'+suffix):core[typ].append(p.name+'.'+q.name[:-len(suffix)])
 else:
  for q in (p/'fields').glob('*.field-meta.xml'):core['CustomField'].append(p.name+'.'+q.name[:-len('.field-meta.xml')])
core['LightningComponentBundle']=[p.name for p in (b/'lwc').iterdir() if p.is_dir()]
emit('package.xml',core)
analytics=defaultdict(list)
for p in (b/'reportTypes').glob('*.reportType-meta.xml'):analytics['ReportType'].append(p.name[:-len('.reportType-meta.xml')])
for p in (b/'reports').glob('*.reportFolder-meta.xml'):analytics['ReportFolder'].append(p.name[:-len('.reportFolder-meta.xml')])
for p in (b/'reports').rglob('*.report-meta.xml'):analytics['Report'].append(str(p.relative_to(b/'reports'))[:-len('.report-meta.xml')].replace('\\','/'))
for p in (b/'dashboards').glob('*.dashboardFolder-meta.xml'):analytics['DashboardFolder'].append(p.name[:-len('.dashboardFolder-meta.xml')])
for p in (b/'dashboards').rglob('*.dashboard-meta.xml'):analytics['Dashboard'].append(str(p.relative_to(b/'dashboards'))[:-len('.dashboard-meta.xml')].replace('\\','/'))
emit('analytics.xml',analytics)
optional={'PathAssistant':[p.name[:-len('.pathAssistant-meta.xml')] for p in (b/'pathAssistants').glob('*.pathAssistant-meta.xml')],'MatchingRules':['Loan_Application__c'],'DuplicateRule':['Loan_Application__c.Meridian_Exact_Intake_Reference'],'AssignmentRules':['Lead']}
emit('optional-config.xml',optional)
alltypes=defaultdict(list)
for m in (core,analytics,optional):
 for k,v in m.items():alltypes[k].extend(v)
emit('all.xml',alltypes)
