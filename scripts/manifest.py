import hashlib,json,os
from pathlib import Path
out=Path('out');lock=json.loads(Path('sources.lock.json').read_text());kind=os.environ['CUSTOMIZE_TARGET']
manifest={'schema':1,'run_id':os.environ['GITHUB_RUN_ID'],'attempt':os.environ['GITHUB_RUN_ATTEMPT'],'head_sha':os.environ['GITHUB_SHA'],'build_hash':os.environ['CUSTOM_BUILD_HASH'],'target':os.environ['BUILD_TARGET'],'source':lock[kind],'customization_sha256':Path('customize.sha256').read_text().strip()}
(out/'BUILD.json').write_text(json.dumps(manifest,indent=2)+'\n')
(out/'SHA256SUMS').write_text(''.join(hashlib.sha256(p.read_bytes()).hexdigest()+'  '+p.name+'\n' for p in sorted(out.iterdir()) if p.is_file() and p.name!='SHA256SUMS'))
