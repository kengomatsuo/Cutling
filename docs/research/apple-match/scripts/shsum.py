import json,sys
d=json.load(sys.stdin)
print({k:d[k] for k in ('sheet_bg','sheet_bottom','sheet_height','sheet_width','sheet_right_inset','behind','sheet_top','side_inset','corner_fit_radius','corner_fit_rms_px','corner_extent')})
print('button',d['button'])
for i in d['icons']: print('icon',i)
for l in d['lines']: print('line',{k:l[k] for k in ('top','bottom','height','left','right','ink')},'glyph',l['first_glyph'])
