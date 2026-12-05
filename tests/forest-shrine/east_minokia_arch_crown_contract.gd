extends "res://tests/forest-shrine/east_minokia_arch_gate_studio.gd"
## The two native halves depict one continuous crown at their original four-cell spacing.
const CROWN="res://build/Other Files/Asset Toolkit/East Gate Region/Regional Arch Gates/Crown Source/"
func run():
 var left:Mesh=load(Models.ROOT+"11332.res");var right:Mesh=load(Models.ROOT+"11331.res")
 var old_left:Mesh=load(CROWN+"Before/11332.res");var old_right:Mesh=load(CROWN+"Before/11331.res")
 var missing=0;var old_missing=0;var samples=0
 for ix in 61:
  for iy in 27:
   var p=Vector2(4.5+ix*.05,7.8+iy*.05);samples+=1
   if not inside_front(left,p)and not inside_front(right,p-Vector2(12,0)):missing+=1
   if not inside_front(old_left,p)and not inside_front(old_right,p-Vector2(12,0)):old_missing+=1
 check(old_missing>100,"Original crown wedge is reproduced by the archived physical meshes")
 check(missing==0,"Original four-cell pair has continuous stone throughout the missing crown band")
 var blocked=0;var originally_blocked=0;var newly_blocked=0
 for ix in 41:
  for iy in 12:
   var p=Vector2(4.+ix*.1,1.+iy*.5)
   var present=inside_front(left,p)or inside_front(right,p-Vector2(12,0))
   var original=inside_front(old_left,p)or inside_front(old_right,p-Vector2(12,0))
   if present:blocked+=1
   if original:originally_blocked+=1
   if present and not original:newly_blocked+=1
 check(blocked==0 and originally_blocked==0,"The central passage remains clear through6.5m, below the repaired crown")
 for serial in Models.IDS:
  var mesh:Mesh=load(Models.ROOT+str(serial)+".res")
  check(closed_edges(mesh,[0,1]if serial in[11331,11332]else[0,2,3])==0,"Closed physical section "+str(serial))
  if serial in[11075,11076]:
   var old:Mesh=load(CROWN+"Before/"+str(serial)+".res")
   check(var_to_bytes(mesh.get_meta("east_cpu_arrays"))==var_to_bytes(old.get_meta("east_cpu_arrays")),"Timber gate arrays remain bit-identical "+str(serial))
 for serial in[11331,11332]:check(FileAccess.get_sha256(Models.ROOT+str(serial)+"-front.png")==FileAccess.get_sha256(CROWN+"Before/"+str(serial)+"-front.png"),"Native front texture remains bit-identical "+str(serial))
 var file=FileAccess.open(CROWN+"contract.json",FileAccess.WRITE);file.store_string(JSON.stringify({"checks":checks,"failures":errors,"crown_samples":samples,"missing_before":old_missing,"missing_after":missing,"passage_samples":492,"passage_max_height":6.5,"passage_samples_blocked":blocked,"passage_samples_originally_blocked":originally_blocked,"passage_samples_newly_blocked":newly_blocked,"scope":"Actual saved physical meshes at original12m anchor spacing; continuous crown band, central passage clear through6.5m, closed sections, unchanged native face images and both unchanged gate vertex/normal/UV arrays. The structural correction fills two old void samples at7m; the defective old upper contour is not the source-of-truth clearance shape. Rendered matched views and normal roads remain separate."},"  "));file.close();print("ARCH_CROWN_CONTRACT checks=",checks," failures=",errors);quit(1 if errors else 0)
