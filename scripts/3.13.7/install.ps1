$ErrorActionPreference = "Stop"
# ビルドに失敗する4つのパッケージのインストールは別で実行する（参考: https://github.com/wlav/cppyy/issues/282）
Write-Output "absl-py==2.3.1
ac-library-python @ git+https://github.com/not522/ac-library-python@27fdbb71cd0d566bdeb12746db59c9d908c6b5d5
acl-cpp-python==0.6.2
bitarray==3.6.1
# cppyy==3.5.0
# cppyy-backend==1.15.3
# cppyy-cling==6.32.8
# CPyCppyy==1.13.0
Cython==3.1.3
filelock==3.19.1
fsspec==2025.7.0
gmpy2==2.2.1
immutabledict==4.2.1
Jinja2==3.1.6
joblib==1.5.1
lightgbm==4.6.0
llvmlite==0.44.0
MarkupSafe==3.0.2
more-itertools==10.7.0
mpmath==1.3.0
networkx==3.5
numpy==2.2.6
ortools==9.14.6206
pandas==2.3.2
polars==1.31.0
protobuf==6.31.1
PuLP==3.2.2
pyrsistent==0.20.0
python-dateutil==2.9.0.post0
pytz==2025.2
rustworkx==0.16.0
scikit-learn==1.7.1
scipy==1.16.1
shapely==2.1.1
six==1.17.0
sortedcontainers==2.4.0
sympy==1.14.0
threadpoolctl==3.6.0
typing_extensions==4.14.1
tzdata==2025.2
z3-solver==4.15.3.0" > freeze.txt

# upgrade pip and setuptools
python -m pip install -U setuptools pip

python -m pip install cppyy-cling==6.32.8 --no-deps --no-build-isolation --force-reinstall
python -m pip install cppyy-backend==1.15.3 --no-deps --no-build-isolation --force-reinstall
python -m pip install CPyCppyy==1.13.0 --no-deps --no-build-isolation --force-reinstall
python -m pip install cppyy==3.5.0 --no-deps --no-build-isolation --force-reinstall

python -m pip install -r .\freeze.txt

python -m pip install torch==2.8.0+cpu --index-url https://download.pytorch.org/whl/cpu

Invoke-WebRequest -Uri "https://files.pythonhosted.org/packages/1c/a0/e21f57604304aa03ebb8e098429222722ad99176a4f979d34af1d1ee80da/numba-0.61.2.tar.gz" -OutFile "numba.tar.gz"
New-Item -Path "numba" -ItemType Directory
tar -C numba --strip-components 1 -xf numba.tar.gz
Push-Location numba
(Get-Content setup.py) -replace 'ext_cuda_extras, ', '' | Set-Content setup.py
Remove-Item -Recurse -Force "numba/cuda"
python -m pip install .
Pop-Location

# clean up
python -m pip cache purge
