#!/usr/bin/env python3
"""Compute frame-rate and wall-clock frame-time percentiles from Godot QA streams."""
from __future__ import annotations
import csv, json
from pathlib import Path
import numpy as np

ROOT=Path('REVIEW/stage_04_8_1/performance')
metrics=list(csv.DictReader((ROOT/'GODOT_RUNTIME_METRICS.csv').open()))
frames=list(csv.DictReader((ROOT/'GODOT_FRAME_TIMES.csv').open()))
if not metrics or not frames: raise SystemExit('Godot runtime telemetry is missing')
max_metric=max(float(r['elapsed_s']) for r in metrics if r.get('elapsed_s'))
max_frame=max(float(r['elapsed_s']) for r in frames if r.get('elapsed_s'))
# Android QA starts metrics after app initialization; the performance run is the final 600s.
metric_cut=max_metric-600.0
frame_cut=max_frame-600.0
selected_metrics=[]
for row in metrics:
 try:
  t=float(row['elapsed_s']); fps=float(row['fps'])
  if metric_cut<=t<=max_metric and fps>0: selected_metrics.append((t,fps,float(row['process_ms'])))
 except (KeyError,ValueError): continue
selected_frames=[]
for row in frames:
 try:
  t=float(row['elapsed_s']); ms=float(row['frame_time_ms'])
  if frame_cut<=t<=max_frame and 0.0<ms<1000.0: selected_frames.append((t,ms,float(row['engine_fps'])))
 except (KeyError,ValueError): continue
if not selected_metrics or not selected_frames: raise SystemExit('No valid frame data in final 10-minute window')
fps=np.array([v[1] for v in selected_metrics]); frame_ms=np.array([v[1] for v in selected_frames])
coverage=min(max_metric-min(v[0] for v in selected_metrics),max_frame-min(v[0] for v in selected_frames))
summary={
 'window_seconds':round(coverage,3),
 'fps_samples':len(fps),
 'frame_time_samples':len(frame_ms),
 'fps_mean':round(float(fps.mean()),3),
 'fps_p1_low':round(float(np.percentile(fps,1)),3),
 'fps_min':round(float(fps.min()),3),
 'frame_time_mean_ms':round(float(frame_ms.mean()),4),
 'frame_time_p95_ms':round(float(np.percentile(frame_ms,95)),4),
 'frame_time_p99_ms':round(float(np.percentile(frame_ms,99)),4),
 'frame_time_max_ms':round(float(frame_ms.max()),4),
 'engine_fps_at_frame_sample_mean':round(float(np.mean([v[2] for v in selected_frames])),3),
}
(ROOT/'PERFORMANCE_SUMMARY.json').write_text(json.dumps(summary,indent=2)+'\n')
with (ROOT/'PERFORMANCE_SUMMARY.csv').open('w',newline='') as f:
 w=csv.writer(f);w.writerow(['metric','value','unit','samples'])
 for key,value in summary.items():
  unit='seconds' if key=='window_seconds' else ('fps' if 'fps' in key else ('ms' if 'ms' in key else 'count'))
  count=len(fps) if 'fps' in key else (len(frame_ms) if 'frame_time' in key else '')
  w.writerow([key,value,unit,count])
report=f'''# Stage 04.8.1 — Godot Android performans ölçümü\n\nGerçek Android emülatöründe üretim ana sahnesini kullanan izole deterministic QA oyunuyla kesintisiz 10 dakikalık koşu. Ölçüm Godot render döngüsünden `Engine.get_frames_per_second()` ve her `_process` çağrısı arasındaki `Time.get_ticks_usec()` farkıyla alınmıştır. QA sahnesinde `Engine.time_scale = 2.0` olduğundan FPS örnekleri yaklaşık her 0,5 gerçek saniyede alınır; kare aralıkları ise monotonik duvar saatiyle ölçülür. QA koşusu 60 saniye dokunmasız görüntü, ardından gerçek Android dokunuşlarıyla hareket ve saldırı içerir.\n\n- Ölçülen pencere: {summary['window_seconds']} saniye\n- Godot FPS ortalaması: {summary['fps_mean']} ({summary['fps_samples']} FPS örneği)\n- P1 düşük FPS: {summary['fps_p1_low']}\n- En düşük gözlenen FPS: {summary['fps_min']}\n- Kare süresi ortalaması: {summary['frame_time_mean_ms']} ms\n- Kare süresi p95: {summary['frame_time_p95_ms']} ms\n- Kare süresi p99: {summary['frame_time_p99_ms']} ms\n- En uzun kare: {summary['frame_time_max_ms']} ms\n- Kare süresi örnekleri: {summary['frame_time_samples']}\n\nHam dosyalar: `GODOT_RUNTIME_METRICS.csv`, `GODOT_FRAME_TIMES.csv`; özet `PERFORMANCE_SUMMARY.csv`. Oturum boyunca ekran kaydı segmentleri alındı; p95/p99 bu emülatör kayıt koşulunu da kapsar.\n'''
(ROOT/'PERFORMANCE.md').write_text(report)
print(json.dumps(summary,indent=2))
