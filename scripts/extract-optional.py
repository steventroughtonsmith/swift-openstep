#!/usr/bin/env python3
# Provided 2026-12-03 Steven Troughton-Smith, High Caffeine Content. May freely be used for any purpose.

"""Keep the compiler-emitted Optional descriptor and its transitive dependencies."""
import re,sys
from pathlib import Path
source=Path(sys.argv[1]).read_text().splitlines()
symbol=r'@(?:"[^"\n]+"|[-A-Za-z$._0-9]+)'
units={};prelude=[];tail=[];i=0
while i<len(source):
 line=source[i]
 if line.startswith('define '):
  match=re.search(symbol,line);name=match[0];block=[line];i+=1
  while i<len(source):
   block.append(source[i]);i+=1
   if block[-1]=='}':break
  units[name]='\n'.join(block)
  continue
 if line.startswith('@') or line.startswith('declare '):
  name=re.search(symbol,line)[0];units[name]=line
 elif line.startswith(('target ','%')):prelude.append(line)
 elif line.startswith(('attributes ','!')):tail.append(line)
 i+=1
keep=set();todo=['@"$sSqMn"']
while todo:
 name=todo.pop()
 if name in keep:continue
 if name not in units:raise ValueError('Missing definition '+name)
 keep.add(name)
 todo.extend(n for n in re.findall(symbol,units[name]) if n!=name and n not in keep)
result=['; Compiler-emitted Optional metadata and value witnesses.']+prelude
for name in units:
 if name in keep:
  result.append(units[name].replace('linkonce_odr hidden','internal').replace('linkonce_odr','internal'))
result+=tail
Path(sys.argv[2]).write_text('\n\n'.join(result)+'\n')
print('Extracted',len(keep),'compiler-emitted units')
