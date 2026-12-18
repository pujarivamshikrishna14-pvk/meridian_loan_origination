from pathlib import Path
import xml.etree.ElementTree as ET, json, re, sys
ROOT=Path(__file__).resolve().parents[2]
B=ROOT/'force-app/main/default'
ns={'m':'http://soap.sforce.com/2006/04/metadata'}
errors=[]; total=0
def bal(s):
 s=re.sub(r'"(?:\\.|[^"\\])*"','""',s or '')
 return s.count('(')==s.count(')')
for p in ROOT.rglob('*.xml'):
 total+=1
 try:r=ET.parse(p).getroot()
 except Exception as exc:errors.append(f'{p.relative_to(ROOT)}: {exc}');continue
 for f in r.findall('.//m:errorConditionFormula',ns)+r.findall('.//m:formula',ns)+r.findall('.//m:formulaExpression',ns):
  if not bal(f.text):errors.append(f'{p.name}: unbalanced formula parentheses')
 if r.tag.endswith('}Flow'):
  names={child.findtext('m:name',namespaces=ns) for child in r if child.find('m:name',ns) is not None}
  for node in r.findall('.//m:targetReference',ns):
   if node.text not in names:errors.append(f'{p.name}: missing connector target {node.text}')
for p in list((B/'classes').glob('*.cls'))+list((B/'triggers').glob('*.trigger')):
 if not Path(str(p)+'-meta.xml').is_file():errors.append(f'{p.name}: missing companion metadata')
for p in (B/'lwc').iterdir():
 if p.is_dir():
  for ext in ['.js','.html','.js-meta.xml']:
   if not (p/(p.name+ext)).is_file():errors.append(f'{p.name}: missing {ext}')
for p in ROOT.rglob('*.json'):
 if ".vscode" in p.parts:continue  # VS Code JSONC
 try:json.loads(p.read_text())
 except Exception as exc:errors.append(f'{p.name}: invalid JSON {exc}')
# Assert key financial rules and deployment safety.
assert (B/'objects/Loan_Application__c/fields/Active_Applicant_Key__c.field-meta.xml').exists()
assert '2500000' in (B/'approvalProcesses/Loan_Application__c.Meridian_Tiered_Sanction_V2.approvalProcess-meta.xml').read_text()
assert 'Disabled' in (B/'customMetadata/Loan_Policy_Config.Default.md-meta.xml').read_text()
assert len(list((B/'lwc').iterdir()))==3
print(f'Checked {total} XML files; {len(errors)} error(s).')
for error in errors: print(error)
if errors: sys.exit(1)
print('Local structural checks passed. Salesforce compilation and Apex execution still require an authenticated org.')
