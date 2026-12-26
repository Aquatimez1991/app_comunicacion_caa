"""Crea una página local para escuchar y registrar la revisión humana, sin red."""
import argparse
import json
from pathlib import Path

from prepare_models import LAB


def build_page(runs: list[Path], output: Path | None = None, case_ids: list[str] | None = None) -> Path:
    records = []
    for run in runs:
        run = run.resolve()
        if run.parent != (LAB / "runs").resolve():
            raise ValueError("El ensayo debe estar en el laboratorio local")
        report = json.loads((run / "results.json").read_text(encoding="utf-8"))
        for row in report["cases"]:
            if case_ids and row["id"] not in case_ids:
                continue
            name = row["wav"]
            if Path(name).name != name or not (run / name).is_file():
                raise ValueError("Ruta de audio inválida o ausente")
            records.append({"run": run.name, "variant": run.name,
                "runtime_variant": report.get("runtime_variant", "exporter_unmodified"),
                "id": row["id"], "repeat": row["repeat"], "expected": row["text"],
                "critical": row["critical"], "sha256": row["wav_sha256"],
                "audio": f"runs/{run.name}/{name}", "duration_ms": row["audio_duration_ms"]})
    payload = json.dumps(records, ensure_ascii=False).replace("<", "\\u003c")
    if not records:
        raise ValueError("No hay audios para revisar")
    output = (output or LAB / "revision-voz.html").resolve()
    if output.parent != LAB.resolve() or output.suffix != ".html":
        raise ValueError("La página debe guardarse como HTML dentro del laboratorio")
    filename = json.dumps(output.with_suffix(".json").name).replace("<", "\\u003c")
    output.write_text(TEMPLATE.replace("__DATA__", payload).replace("__DOWNLOAD_NAME__", filename), encoding="utf-8")
    return output


TEMPLATE = r'''<!doctype html>
<html lang="es"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<meta http-equiv="Content-Security-Policy" content="default-src 'none'; script-src 'unsafe-inline'; style-src 'unsafe-inline'; media-src 'self' file:; connect-src 'none'; img-src 'none'">
<title>Revisión local de voz · Tuki Tuki</title>
<style>
body{font:18px/1.5 system-ui,sans-serif;color:#19302c;background:#f3f6f4;margin:0}
main{max-width:850px;margin:auto;padding:24px}h1{line-height:1.2}p{max-width:70ch}
article{background:white;border:1px solid #cad6d0;border-radius:14px;padding:20px;margin:18px 0}
label{display:block;margin:12px 0}input,select,button{font:inherit;padding:10px;border-radius:7px;border:1px solid #768e84;max-width:100%;box-sizing:border-box}
input,select{display:block;width:100%}button{cursor:pointer;background:#e3eee8;color:#143b2e;margin:6px 0;min-height:46px}
audio{width:100%}summary{cursor:pointer;padding:8px}.notice{background:#fff3d8;border-left:5px solid #9f671c;padding:14px}
.toolbar{position:sticky;top:0;background:#f3f6f4;padding:10px 0;border-bottom:1px solid #cad6d0;z-index:1}
.badge{font-size:15px;color:#6a4112}small{display:block}*:focus-visible{outline:3px solid #176b52;outline-offset:3px}
</style><main>
<h1>Escuchar la prueba de voz</h1>
<p>Son audios sintéticos de evaluación. Todavía no están habilitados en el comunicador.</p>
<p class="notice">Primero escucha y escribe lo que entiendes. Después abre el texto esperado y compara.
Una negación perdida, una necesidad cambiada o una frase cortada impiden aprobar ese caso.
Esta página no determina por sí sola si el sistema es adecuado para un niño.</p>
<div class="toolbar"><button id="save">Guardar revisión</button> <span id="progress" role="status"></span>
<label>Audios a mostrar<select id="filter"><option value="critical">Negaciones y necesidades</option><option value="all">Todos los mensajes</option></select></label>
<label>Ejecución<select id="variant"></select></label></div>
<p>La revisión se guarda en un JSON al pulsar el botón. No se envían datos a ningún servidor.
Antes de cerrar la página, guarda el archivo. Los campos pendientes no cuentan como aprobados.</p>
<section id="cases" aria-label="Audios de prueba"></section>
<script type="application/json" id="data">__DATA__</script>
<script>
const data=JSON.parse(document.getElementById('data').textContent);
const variantLabels={early_eos_guard:'INT8 con protección del inicio',exporter_unmodified:'INT8 original',fp32_early_eos_guard:'FP32 con protección del inicio',fp32_exporter_unmodified:'FP32 original',early_eos_guard_paused_prompt:'INT8 · referencia con pausa final'};
const variantSelect=document.getElementById('variant');
for(const run of [...new Set(data.map(row=>row.run))]){
  const row=data.find(item=>item.run===run),option=document.createElement('option');
  option.value=run;option.textContent=(variantLabels[row.runtime_variant]||row.runtime_variant)+' · '+run.slice(-6);variantSelect.append(option);
}
const values=new Map();
const key=r=>r.run+'/'+r.id+'/'+r.repeat;
function progress(){
  const done=[...values.values()].filter(r=>r.content && r.content!=='pending').length;
  document.getElementById('progress').textContent=done+' de '+data.length+' casos revisados';
}
function update(row,name,value){
  const id=key(row), record=values.get(id)||{run:row.run,id:row.id,repeat:row.repeat,wav_sha256:row.sha256,heard:'',content:'pending',similarity:'pending',notes:''};
  record[name]=value;values.set(id,record);progress();
}
function field(article,row,name,label,options){
  const wrapper=document.createElement('label');wrapper.textContent=label;
  const element=document.createElement(options?'select':'input');
  if(options)for(const [value,text] of options){const option=document.createElement('option');option.value=value;option.textContent=text;element.append(option);}
  element.value=(values.get(key(row))||{})[name]||(options?'pending':'');
  element.addEventListener('input',()=>update(row,name,element.value));wrapper.append(element);article.append(wrapper);
}
function render(){
  const container=document.getElementById('cases');container.replaceChildren();
  const critical=document.getElementById('filter').value==='critical', variant=document.getElementById('variant').value;
  data.filter(row=>(!critical||row.critical)&&row.variant===variant).forEach((row,index)=>{
    const article=document.createElement('article'), heading=document.createElement('h2');
    heading.textContent='Audio '+(index+1)+' · Toma '+row.repeat;article.append(heading);
    if(row.critical){const badge=document.createElement('p');badge.className='badge';badge.textContent='Mensaje prioritario: revisar contenido completo';article.append(badge);}
    const audio=document.createElement('audio');audio.controls=true;audio.preload='none';audio.src=row.audio;
    audio.addEventListener('play',()=>document.querySelectorAll('audio').forEach(other=>{if(other!==audio)other.pause();}));article.append(audio);
    field(article,row,'heard','¿Qué entendiste?',null);
    const details=document.createElement('details'),summary=document.createElement('summary'),expected=document.createElement('p');
    summary.textContent='Ver texto esperado después de escuchar';expected.textContent=row.expected;details.append(summary,expected);article.append(details);
    field(article,row,'content','Comparación del contenido',[
      ['pending','Pendiente'],['correct','Se entiende el mensaje completo'],['negation_error','Falta o cambia una negación'],
      ['need_error','Cambia una necesidad'],['cut','Se corta la frase'],['unintelligible','No se entiende'],['other_error','Otro error de contenido']]);
    field(article,row,'similarity','¿El padre reconoce parecido con su voz?',[
      ['pending','Pendiente / no puedo valorarlo'],['yes','Sí'],['no','No']]);
    field(article,row,'notes','Notas: ruido, cortes, pronunciación o palabras añadidas',null);
    container.append(article);
  });progress();
}
document.getElementById('filter').addEventListener('change',render);
document.getElementById('variant').addEventListener('change',render);
document.getElementById('save').addEventListener('click',()=>{
  const records=data.map(row=>values.get(key(row))||{run:row.run,id:row.id,repeat:row.repeat,wav_sha256:row.sha256,heard:'',content:'pending',similarity:'pending',notes:''});
  const result={kind:'human_review',saved_at:new Date().toISOString(),integration_approved:false,cases:records};
  const url=URL.createObjectURL(new Blob([JSON.stringify(result,null,2)],{type:'application/json'}));
  const link=document.createElement('a');link.href=url;link.download=__DOWNLOAD_NAME__;link.click();
  setTimeout(()=>URL.revokeObjectURL(url),1000);
});render();
</script></main></html>'''


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("runs", type=Path, nargs="+")
    parser.add_argument("--output", type=Path)
    parser.add_argument("--case-id", action="append")
    args = parser.parse_args()
    print(build_page(args.runs, args.output, args.case_id))


if __name__ == "__main__":
    main()
