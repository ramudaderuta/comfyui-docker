#!/bin/sh
set -eu

image=${1:-comfyui-local:c9602625-cu133-py313-base}

(cd wheels && sha256sum -c manifest.sha256)

docker run --rm --gpus device=0 --entrypoint /bin/sh "$image" -ec '
python - <<"PY"
import pathlib
import subprocess
import sys

import torch
import torch.nn.functional as F

assert sys.version_info[:3] == (3, 13, 11), sys.version
assert sys.implementation.cache_tag == "cpython-313", sys.implementation.cache_tag
assert torch.version.cuda == "13.3", torch.version.cuda
assert torch.cuda.get_device_capability(0)[0] >= 10

torch_lib = pathlib.Path(torch.__file__).parent / "lib"
for name in ("libtorch_cuda.so", "libc10_cuda.so"):
    result = subprocess.run(["ldd", str(torch_lib / name)], check=True, text=True, capture_output=True)
    assert "not found" not in result.stdout, result.stdout

torch.cuda.set_device(0)
a = torch.randn((2048, 2048), device="cuda", dtype=torch.float16)
b = torch.randn((2048, 2048), device="cuda", dtype=torch.float16)
_ = a @ b
_ = F.conv2d(torch.randn((1, 8, 64, 64), device="cuda", dtype=torch.float16), torch.randn((8, 8, 3, 3), device="cuda", dtype=torch.float16))
torch.cuda.synchronize()
print({
    "python": sys.version,
    "cache_tag": sys.implementation.cache_tag,
    "torch": torch.__version__,
    "cuda": torch.version.cuda,
    "device": torch.cuda.get_device_name(0),
    "capability": torch.cuda.get_device_capability(0),
    "architectures": torch.cuda.get_arch_list(),
})
PY
python -m pip check
'
