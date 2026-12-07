"""Collect COCO-format detections passed to loadRes during upstream evaluation (one line patched into each
upstream coco_eval.py). Later evaluations overwrite earlier ones per image, so the file holds the LAST eval
(the final epoch). Written at exit to $DUMP_DETS."""
import atexit, json, os
_D = {}
def add(results):
    if not os.environ.get("DUMP_DETS") or results is None or isinstance(results, str): return
    new = {}
    for r in results:
        new.setdefault(int(r["image_id"]), []).append({"image_id": int(r["image_id"]), "category_id": int(r["category_id"]),
                         "bbox": [float(v) for v in r["bbox"]], "score": float(r["score"])})
    _D.update(new)
@atexit.register
def _write():
    if _D and os.environ.get("DUMP_DETS"):
        json.dump([d for v in _D.values() for d in v], open(os.environ["DUMP_DETS"], "w"))
