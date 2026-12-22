"""Package the 80 raw probe records in a single compressed file."""
from sweep import *
from deep import DEEP_KEYS
from control import CTRL
def main():
    rows=[dict(np.load('stress/'+model_name(k)+'.npz')) for k in KEYS]
    same=['reps','groups','ptr','modes','grid']
    assert all(np.array_equal(r[key],rows[0][key]) for key in same for r in rows)
    out={key:(rows[0][key] if key in same else np.stack([r[key] for r in rows])) for key in rows[0]}
    assert int(out['reps'])<=255 and out['counts'].max()<=out['reps']
    out['counts']=out['counts'].astype('uint8')
    np.savez_compressed('results/probes.npz',**out)
    files=[model_name(k) for k in KEYS+DEEP_KEYS]+['shuffle-'+model_name(k) for k in CTRL]
    histories={f:json.loads((D/(f+'.json')).read_text())['history'] for f in files}
    pathlib.Path('results/histories.json').write_text(json.dumps(histories,indent=1)+'\n')
if __name__=='__main__':main()
