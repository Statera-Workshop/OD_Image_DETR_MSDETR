#!/usr/bin/env bash
# Env detr_misc (clone of detr_detrex: torch 2.5.1, conda CUDA 12.4): LW-DETR, MS-DETR, Lite-DETR, Salience-DETR
set -eo pipefail
source "$(dirname "$0")/paths.sh"
eval "$(conda shell.bash hook)"
conda env list | grep -q "^detr_misc " || conda create -y -q -n detr_misc --clone detr_detrex
conda activate detr_misc; export CUDA_HOME=$CONDA_PREFIX TORCH_CUDA_ARCH_LIST="8.9"
printf "torch==2.5.1\ntorchvision==0.20.1\nnumpy<2\n" > /tmp/cons_misc.txt
python -m pip install -q timm fairscale accelerate albumentations submitit termcolor yapf addict terminaltables cython pycocotools "setuptools<81" -c /tmp/cons_misc.txt
clone(){ [ -d "$UP/$2" ] || git clone -q "https://github.com/$1" "$UP/$2"; git -C "$UP/$2" checkout -q "$3"; }
clone Atten4Vis/LW-DETR    LW-DETR       d5e6e6c4add2d24dafb965ced8b50163c50b9788
clone Atten4Vis/MS-DETR    MS-DETR       c015d65f57d87c7690af37026b0a693b320d5e01
clone IDEA-Research/Lite-DETR Lite-DETR  6392353c1f37ece35844d6578faffe307c9e737d
clone xiuqhou/Salience-DETR Salience-DETR 6262e05db14157084e7d4b39a1be9b647e9ef9ff
for o in LW-DETR/models/ops MS-DETR/models/ops Lite-DETR/models/dino/ops; do (cd "$UP/$o" && python setup.py -q build_ext --inplace > /dev/null 2>&1) && echo "built $o" || echo "BUILD_FAIL $o"; done
for f in LW-DETR/datasets/coco_eval.py MS-DETR/datasets/coco_eval.py Lite-DETR/datasets/coco_eval.py Salience-DETR/util/coco_eval.py; do
  grep -q fl36_dump "$UP/$f" || { sed -i -E 's/^(\s*coco_dt = .*loadRes\(self\.coco_gt, results\).*)$/\1; __import__("fl36_dump").add(results)/' "$UP/$f"
    grep -q fl36_dump "$UP/$f" && echo "${f%%/*} $f: one line added to pass evaluated detections to fl36_dump (export only)" >> "$UP/LOCAL_PATCHES.txt" || echo "PATCH_FAIL $f"; }
done
L=$FL36/coco_layout; mkdir -p $L/annotations
ln -sfn $FL36/JPEGImages $L/train2017; ln -sfn $FL36/JPEGImages $L/val2017
ln -sf $COCOJ/trainval.json $L/annotations/instances_train2017.json; ln -sf $COCOJ/test.json $L/annotations/instances_val2017.json
mkdir -p "$CKPT/misc"; D=$CKPT/misc
get(){ [ -s "$D/$1" ] || wget -q -O "$D/$1" "$2" || rm -f "$D/$1"; }
get LWDETR_small_60e_coco.pth "https://huggingface.co/xbsu/LW-DETR/resolve/main/pretrain_weights/LWDETR_small_60e_coco.pth?download=true"
get lite_r50_s3ex1_50.2.pth https://github.com/IDEA-Research/Lite-DETR/releases/download/litedetr/r50_s3ex1_50.2.pth
get salience_detr_resnet50_800_1333_coco_1x.pth https://github.com/xiuqhou/Salience-DETR/releases/download/v1.0.0/salience_detr_resnet50_800_1333_coco_1x.pth
[ -d "$D/msdetr" ] || gdown -q --folder 1DIwQfvnBpkLAbIT8MrHgH3NBy0XlWKq4 -O "$D/msdetr" || true
ls -R "$D/msdetr" 2>/dev/null | grep -i pth || echo "MSDETR_CKPT_MISSING"
(cd "$D" && find . -name "*.pth" -exec sha256sum {} + > SHA256SUMS)
echo "SETUP_MISC_OK"
