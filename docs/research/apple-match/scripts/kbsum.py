import json,sys
d=json.load(sys.stdin);print(d['panel']);print('first_row_top_gap',d['first_row_top_gap'],'last_key_to_panel_bottom',d['last_key_to_panel_bottom'],'row_gaps',d['row_gaps'])
for r in d['rows']: print(r)
fills={}
for k in d['keys']: fills.setdefault(k['fill'],[]).append(k)
for f,ks in fills.items(): print(f,len(ks),'corner',sorted(set(k['corner_fit'] for k in ks)),'below',ks[0]['below_px'])
for g in d['glyphs_outside_keys']: print('glyph',g)
