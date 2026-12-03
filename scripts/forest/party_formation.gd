extends RefCounted
## Shared five-slot arrangement for the player's pets and elite patrols.
const POSTS=[Vector3(-7,0,3.5),Vector3(7,0,3.5),Vector3(0,0,-7),Vector3(-7,0,-3.5),Vector3(7,0,-3.5)]

static func summon_extent(radii:PackedFloat32Array)->float:
 var extent=1.0
 for i in mini(radii.size(),POSTS.size()):
  for j in i:
   # Arrival occupancy uses radius AABBs; allow enough room along at least one horizontal axis.
   var spacing=maxf(absf(POSTS[i].x-POSTS[j].x),absf(POSTS[i].z-POSTS[j].z))
   extent=maxf(extent,(radii[i]+radii[j]+.3)/spacing)
 return extent
